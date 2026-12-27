package app

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"golang.org/x/crypto/bcrypt"
)

// The account of Fittin 2.0: a list of events that only grows. This server gives them their
// numbers and hands them out; it never looks into them. What they mean, and why devices end
// with the same data, is in next/crates/sync-protocol.

const (
	syncProtocol = 1

	// A device sends half of these at most.
	maxPushEvents    = 1000
	maxPushBodyBytes = 4 << 20

	maxEventBytes  = 1 << 20
	maxAnswerBytes = 2 << 20
	answerEvents   = 1000

	// Many times what decades of training need; a broken app does not fill the disk.
	maxAccountBytes = 512 << 20
)

func (s *Server) handleEventLog(mux *http.ServeMux) {
	mux.HandleFunc("/v2/sync", s.withNoStore(s.withAuth(s.handleEventSync)))
	mux.HandleFunc("/v2/account/devices/sign-out", s.withNoStore(s.withAuth(s.handleDeviceSignOut)))
	mux.HandleFunc("/v2/account/delete", s.withNoStore(s.withAuth(s.handleAccountDelete)))
}

type syncDevice struct {
	ID   string `json:"id"`
	Name string `json:"name"`
}

type syncPush struct {
	Protocol int               `json:"protocol"`
	Device   syncDevice        `json:"device"`
	After    int64             `json:"after"`
	Events   []json.RawMessage `json:"events"`
}

// eventHead is all this server reads of an event.
type eventHead struct {
	Seq    json.RawMessage `json:"seq"`
	ID     string          `json:"id"`
	Kind   string          `json:"kind"`
	Key    *string         `json:"key"`
	Base   *int64          `json:"base"`
	Device string          `json:"device"`
	Format int64           `json:"format"`
	Body   json.RawMessage `json:"body"`
}

type refusedEvent struct {
	ID  string `json:"id"`
	Why string `json:"why"`
}

type seenDevice struct {
	ID     string `json:"id"`
	Name   string `json:"name"`
	SeenAt int64  `json:"seen_at"`
}

type syncAnswer struct {
	After   int64             `json:"after"`
	Events  []json.RawMessage `json:"events"`
	Upto    int64             `json:"upto"`
	More    bool              `json:"more"`
	Refused []refusedEvent    `json:"refused"`
	Devices []seenDevice      `json:"devices"`
}

var errServerBehind = errors.New("the device has read more events than there are")

// validSyncName: something a person or an app can be shown, that also fits in the database.
func validSyncName(text string, most int) bool {
	if text == "" || len(text) > most || !utf8.ValidString(text) {
		return false
	}
	return !strings.ContainsFunc(text, unicode.IsControl)
}

// whyRefused says what is wrong with an event, or "" when it can be kept. lastSeq: the last
// event of the account. One that names a later one would hide what others did.
func whyRefused(raw json.RawMessage, head eventHead, lastSeq int64) string {
	switch {
	case len(raw) > maxEventBytes:
		return "too_large"
	case !utf8.Valid(raw), len(head.Seq) > 0, !validSyncName(head.Kind, 40), head.Key == nil,
		!validSyncName(head.Device, 200), head.Format < 1, len(head.Body) == 0,
		head.Base == nil || *head.Base < 0 || *head.Base > lastSeq:
		return "invalid"
	}
	return ""
}

// handleEventSync takes what a device did and answers with what is new for it, in one go.
// Sending the same again, because the answer was lost, changes nothing.
func (s *Server) handleEventSync(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeError(w, http.StatusMethodNotAllowed, "method_not_allowed", "method not allowed")
		return
	}
	userID, _ := r.Context().Value(contextKeyUserID{}).(string)
	sessionID, _ := r.Context().Value(contextKeySessionID{}).(string)
	var push syncPush
	if err := decodeJSONBody(w, r, &push, maxPushBodyBytes); err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			writeError(w, http.StatusRequestEntityTooLarge, "push_too_large", "send fewer events at once")
			return
		}
		writeError(w, http.StatusBadRequest, "invalid_push", "invalid sync request")
		return
	}
	if push.Protocol < syncProtocol {
		writeError(w, http.StatusUpgradeRequired, "app_too_old", "this version of the app cannot sync any more")
		return
	}
	push.Device.Name = strings.TrimSpace(push.Device.Name)
	if push.Protocol > syncProtocol || push.After < 0 || len(push.Events) > maxPushEvents ||
		!validSyncName(push.Device.ID, 200) || !validSyncName(push.Device.Name, 200) {
		writeError(w, http.StatusBadRequest, "invalid_push", "invalid sync request")
		return
	}
	answer, err := s.syncEvents(r.Context(), userID, sessionID, push)
	switch {
	case errors.Is(err, errServerBehind):
		writeError(w, http.StatusConflict, "server_behind", "the server has fewer events than the device")
	case err != nil:
		writeError(w, http.StatusServiceUnavailable, "database_unavailable", "sync is temporarily unavailable")
	default:
		writeJSON(w, http.StatusOK, answer)
	}
}

func (s *Server) syncEvents(ctx context.Context, userID, sessionID string, push syncPush) (syncAnswer, error) {
	answer := syncAnswer{
		After: push.After, Upto: push.After,
		Events: []json.RawMessage{}, Refused: []refusedEvent{}, Devices: []seenDevice{},
	}
	tx, err := s.db.Begin(ctx)
	if err != nil {
		return answer, err
	}
	defer tx.Rollback(ctx)

	if _, err := tx.Exec(ctx, `insert into sync_heads (user_id) values ($1) on conflict do nothing`, userID); err != nil {
		return answer, err
	}
	// Two devices of one account wait for each other here.
	var lastSeq, bytesUsed int64
	err = tx.QueryRow(ctx, `select last_seq, bytes from sync_heads where user_id = $1 for update`, userID).
		Scan(&lastSeq, &bytesUsed)
	if err != nil {
		return answer, err
	}
	if push.After > lastSeq {
		return answer, errServerBehind
	}

	own, refused, err := addEvents(ctx, tx, userID, push.Events, lastSeq, bytesUsed)
	if err != nil {
		return answer, err
	}
	answer.Refused = refused
	if err := readEvents(ctx, tx, userID, own, &answer); err != nil {
		return answer, err
	}
	if err := seeDevice(ctx, tx, userID, sessionID, push.Device); err != nil {
		return answer, err
	}
	if answer.Devices, err = listDevices(ctx, tx, userID); err != nil {
		return answer, err
	}
	return answer, tx.Commit(ctx)
}

// addEvents puts new events at the end of the account. It gives all it was sent by their ids,
// also those that were there already: the device has these and needs only their numbers.
func addEvents(
	ctx context.Context, tx pgx.Tx, userID string, events []json.RawMessage, lastSeq, bytesUsed int64,
) (map[string]string, []refusedEvent, error) {
	own := map[string]string{}
	refused := []refusedEvent{}
	var ids, bodies []string
	for _, raw := range events {
		var head eventHead
		// Without an id the device cannot be told which one it was.
		if err := json.Unmarshal(raw, &head); err != nil || !validSyncName(head.ID, 300) {
			refused = append(refused, refusedEvent{ID: head.ID, Why: "invalid"})
			continue
		}
		if _, twice := own[head.ID]; twice {
			continue
		}
		var compact bytes.Buffer
		if err := json.Compact(&compact, raw); err != nil {
			return nil, nil, err
		}
		why := whyRefused(compact.Bytes(), head, lastSeq)
		if why == "" && bytesUsed+int64(compact.Len()) > maxAccountBytes {
			why = "account_full"
		}
		if why != "" {
			refused = append(refused, refusedEvent{ID: head.ID, Why: why})
			continue
		}
		own[head.ID] = compact.String()
		ids = append(ids, head.ID)
		bodies = append(bodies, compact.String())
	}
	if len(ids) == 0 {
		return own, refused, nil
	}
	rows, err := tx.Query(ctx, `
		insert into sync_events (user_id, seq, id, event)
		select $1, $2 + row_number() over (order by sent.place), sent.id, sent.event::json
		  from unnest($3::text[], $4::text[]) with ordinality as sent(id, event, place)
		 where not exists (select 1 from sync_events known where known.user_id = $1 and known.id = sent.id)
		returning seq, octet_length(event::text)`, userID, lastSeq, ids, bodies)
	if err != nil {
		return nil, nil, err
	}
	var seq, size, added int64
	_, err = pgx.ForEachRow(rows, []any{&seq, &size}, func() error {
		added++
		bytesUsed += size
		return nil
	})
	if err != nil {
		return nil, nil, err
	}
	_, err = tx.Exec(ctx, `update sync_heads set last_seq = $2, bytes = $3 where user_id = $1`,
		userID, lastSeq+added, bytesUsed)
	return own, refused, err
}

// readEvents fills in the events after answer.After, as many as fit in one answer. An event that
// was sent with the same id but is not the same, because another device was first, is told whole.
func readEvents(ctx context.Context, tx pgx.Tx, userID string, own map[string]string, answer *syncAnswer) error {
	rows, err := tx.Query(ctx, `
		select seq, id, event::text from sync_events
		 where user_id = $1 and seq > $2 order by seq limit $3`, userID, answer.After, answerEvents+1)
	if err != nil {
		return err
	}
	defer rows.Close()
	size := 0
	for rows.Next() {
		var seq int64
		var id, event string
		if err := rows.Scan(&seq, &id, &event); err != nil {
			return err
		}
		head := map[string]any{"seq": seq}
		isOwn := own[id] == event
		if isOwn {
			head["id"] = id
		}
		encoded, err := json.Marshal(head)
		if err != nil {
			return err
		}
		if !isOwn {
			// {"seq":7} and {"id":…} become {"seq":7,"id":…}: the event is not read again.
			encoded = append(append(encoded[:len(encoded)-1], ','), event[1:]...)
		}
		// One event always fits, or the device would never get past it.
		if len(answer.Events) > 0 && (len(answer.Events) == answerEvents || size+len(encoded) > maxAnswerBytes) {
			answer.More = true
			break
		}
		size += len(encoded)
		answer.Events = append(answer.Events, encoded)
		answer.Upto = seq
	}
	rows.Close()
	return rows.Err()
}

func seeDevice(ctx context.Context, tx pgx.Tx, userID, sessionID string, device syncDevice) error {
	_, err := tx.Exec(ctx, `
		insert into sync_devices (user_id, id, name, seen_at) values ($1, $2, $3, now())
		on conflict (user_id, id) do update set name = excluded.name, seen_at = excluded.seen_at`,
		userID, device.ID, device.Name)
	if err != nil {
		return err
	}
	// So that this device can be signed out from another one.
	_, err = tx.Exec(ctx, `
		update auth_sessions set device_id = $3
		 where id = $1 and user_id = $2 and device_id is distinct from $3`, sessionID, userID, device.ID)
	return err
}

// listDevices gives the devices that are signed in, the one that synced last first.
func listDevices(ctx context.Context, tx pgx.Tx, userID string) ([]seenDevice, error) {
	rows, err := tx.Query(ctx, `
		select id, name, seen_at from sync_devices device
		 where user_id = $1 and exists (
		   select 1 from auth_sessions session
		    where session.user_id = $1 and session.device_id = device.id
		      and session.revoked_at is null and session.expires_at > now())
		 order by seen_at desc, id limit 50`, userID)
	if err != nil {
		return nil, err
	}
	devices := []seenDevice{}
	var device seenDevice
	var seenAt time.Time
	_, err = pgx.ForEachRow(rows, []any{&device.ID, &device.Name, &seenAt}, func() error {
		device.SeenAt = seenAt.UnixMilli()
		devices = append(devices, device)
		return nil
	})
	return devices, err
}

// handleDeviceSignOut signs a lost device out. What is on it stays there.
func (s *Server) handleDeviceSignOut(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeError(w, http.StatusMethodNotAllowed, "method_not_allowed", "method not allowed")
		return
	}
	var request struct {
		Device string `json:"device"`
	}
	if err := decodeJSONBody(w, r, &request, 4<<10); err != nil || !validSyncName(request.Device, 200) {
		writeError(w, http.StatusBadRequest, "invalid_device", "which device?")
		return
	}
	userID, _ := r.Context().Value(contextKeyUserID{}).(string)
	found, err := s.signDeviceOut(r.Context(), userID, request.Device)
	switch {
	case err != nil:
		writeError(w, http.StatusServiceUnavailable, "database_unavailable", "sign-out is temporarily unavailable")
	case !found:
		writeError(w, http.StatusNotFound, "device_not_found", "this account has no such device")
	default:
		writeJSON(w, http.StatusOK, map[string]any{"ok": true})
	}
}

func (s *Server) signDeviceOut(ctx context.Context, userID, device string) (bool, error) {
	tx, err := s.db.Begin(ctx)
	if err != nil {
		return false, err
	}
	defer tx.Rollback(ctx)
	deleted, err := tx.Exec(ctx, `delete from sync_devices where user_id = $1 and id = $2`, userID, device)
	if err != nil || deleted.RowsAffected() == 0 {
		return false, err
	}
	if _, err := tx.Exec(ctx, `
		update auth_sessions set revoked_at = now()
		 where user_id = $1 and device_id = $2 and revoked_at is null`, userID, device); err != nil {
		return false, err
	}
	return true, tx.Commit(ctx)
}

// Everything of a lifter that does not go by itself with their row in users.
var accountTables = []string{
	"plans", "plan_instances", "workout_logs", "body_metrics", "progress_photos", "user_content",
}

// handleAccountDelete deletes the account and everything in it, that of 1.x too. The password
// is asked for once more: a phone that lies open on a bench is signed in.
func (s *Server) handleAccountDelete(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeError(w, http.StatusMethodNotAllowed, "method_not_allowed", "method not allowed")
		return
	}
	var request struct {
		Password string `json:"password"`
	}
	if err := decodeJSONBody(w, r, &request, 4<<10); err != nil {
		writeError(w, http.StatusBadRequest, "invalid_request", "invalid request")
		return
	}
	userID, _ := r.Context().Value(contextKeyUserID{}).(string)
	user, err := s.lookupUserByID(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusServiceUnavailable, "database_unavailable", "account service is temporarily unavailable")
		return
	}
	if len(request.Password) > 72 ||
		bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(request.Password)) != nil {
		writeError(w, http.StatusForbidden, "invalid_credentials", "invalid credentials")
		return
	}
	// Its name is part of a path that is about to be deleted.
	_, err = uuid.Parse(userID)
	directory, pathErr := safeStoragePath(s.cfg.FileStorageRoot, filepath.Join("users", userID))
	if err != nil || pathErr != nil {
		writeError(w, http.StatusInternalServerError, "invalid_owner", "the files of this account cannot be found")
		return
	}
	if err := s.deleteAccount(r.Context(), userID); err != nil {
		writeError(w, http.StatusServiceUnavailable, "database_unavailable", "account service is temporarily unavailable")
		return
	}
	// The account is gone, so the lifter cannot ask again: whoever runs the server has to know.
	if err := os.RemoveAll(directory); err != nil {
		log.Printf("deleted account %s, but its files are left: %v", userID, err)
	}
	if isWebAuthClient(r) {
		clearRefreshCookie(w, r)
	}
	writeJSON(w, http.StatusOK, map[string]any{"ok": true})
}

func (s *Server) deleteAccount(ctx context.Context, userID string) error {
	tx, err := s.db.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	for _, table := range accountTables {
		if _, err := tx.Exec(ctx, "delete from "+table+" where user_id = $1", userID); err != nil {
			return err
		}
	}
	if _, err := tx.Exec(ctx, `delete from users where id = $1`, userID); err != nil {
		return err
	}
	return tx.Commit(ctx)
}
