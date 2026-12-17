package app

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"testing"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

const arrivalMigration = "20261218_000005_stamp_arrival_time.sql"

// syncTestServer applies the real migrations, in order, in a schema of its own.
// Migrations from `before` onward are left out; pass "" to apply all of them.
func syncTestServer(t *testing.T, before string) *Server {
	t.Helper()
	dsn := os.Getenv("FITTIN_TEST_DATABASE")
	if dsn == "" {
		t.Skip("requires disposable PostgreSQL")
	}
	ctx := context.Background()
	admin, err := pgxpool.New(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	schema := fmt.Sprintf("sync_%d", time.Now().UnixNano())
	if _, err := admin.Exec(ctx, "create schema "+schema); err != nil {
		t.Fatal(err)
	}
	config, err := pgxpool.ParseConfig(dsn)
	if err != nil {
		t.Fatal(err)
	}
	config.ConnConfig.RuntimeParams["search_path"] = schema
	pool, err := pgxpool.NewWithConfig(ctx, config)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		pool.Close()
		if _, err := admin.Exec(ctx, "drop schema "+schema+" cascade"); err != nil {
			t.Error(err)
		}
		admin.Close()
	})
	server := &Server{db: pool}
	files, err := filepath.Glob(filepath.Join("..", "..", "migrations", "*.sql"))
	if err != nil || len(files) == 0 {
		t.Fatalf("no migrations found: %v", err)
	}
	sort.Strings(files)
	for _, file := range files {
		if before != "" && filepath.Base(file) >= before {
			continue
		}
		runSQLFile(t, server, file)
	}
	if _, err := pool.Exec(ctx, `insert into users (id, email, password_hash) values ('u', 'u@example.com', 'x')`); err != nil {
		t.Fatal(err)
	}
	return server
}

func runSQLFile(t *testing.T, server *Server, file string) {
	t.Helper()
	contents, err := os.ReadFile(file)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := server.db.Exec(context.Background(), string(contents)); err != nil {
		t.Fatalf("%s: %v", filepath.Base(file), err)
	}
}

// legacyDevice syncs one table the way the released 1.x apps do (sync_service.dart):
// the cursor is the newest updated_at it received, and it asks again from 2 s earlier.
type legacyDevice struct {
	t      *testing.T
	server *Server
	table  string
	cursor *time.Time
	have   map[string]int
}

func newDevice(t *testing.T, server *Server, table string) *legacyDevice {
	return &legacyDevice{t: t, server: server, table: table, have: map[string]int{}}
}

func (d *legacyDevice) call(method, path string, body any, handler http.HandlerFunc) map[string]any {
	d.t.Helper()
	encoded, err := json.Marshal(body)
	if err != nil {
		d.t.Fatal(err)
	}
	request := httptest.NewRequest(method, path, bytes.NewReader(encoded))
	request.Header.Set("Content-Type", "application/json")
	request = request.WithContext(context.WithValue(request.Context(), contextKeyUserID{}, "u"))
	recorder := httptest.NewRecorder()
	handler(recorder, request)
	if recorder.Code != http.StatusOK {
		d.t.Fatalf("%s %s: %d %s", method, path, recorder.Code, recorder.Body.String())
	}
	var payload map[string]any
	if err := json.Unmarshal(recorder.Body.Bytes(), &payload); err != nil {
		d.t.Fatal(err)
	}
	return payload
}

// push uploads a record that happened at `at`. 1.x sends that time as updated_at too.
func (d *legacyDevice) push(id string, at time.Time, version int) {
	d.t.Helper()
	stamp := at.UTC().Format(time.RFC3339Nano)
	row := map[string]any{"id": id, "user_id": "u", "created_at": stamp, "updated_at": stamp, "version": version}
	if d.table == "workout_logs" {
		row["instance_id"], row["workout_id"], row["workout_name"] = "i", "w", "Squat day"
		row["raw_json"], row["completed_at"] = "{}", stamp
	} else {
		row["timestamp"], row["weight_kg"] = stamp, 90.5
	}
	d.call(http.MethodPost, "/v1/sync/upsert/"+d.table, row, d.server.handleSyncUpsert)
}

// pull returns how many rows were downloaded.
func (d *legacyDevice) pull() int {
	d.t.Helper()
	count := 0
	var newest *time.Time
	var next map[string]any
	for {
		query := url.Values{"limit": {"3"}}
		if d.cursor != nil {
			query.Set("since", d.cursor.Add(-2*time.Second).UTC().Format(time.RFC3339Nano))
		}
		if next != nil {
			query.Set("cursorUpdatedAt", next["updatedAt"].(string))
			query.Set("cursorId", next["id"].(string))
		}
		page := d.call(http.MethodGet, "/v1/sync/"+d.table+"?"+query.Encode(), nil, d.server.handleSync)
		for _, raw := range page["rows"].([]any) {
			row := raw.(map[string]any)
			updated, err := time.Parse(time.RFC3339, row["updated_at"].(string))
			if err != nil {
				d.t.Fatal(err)
			}
			if newest == nil || updated.After(*newest) {
				newest = &updated
			}
			d.have[row["id"].(string)] = int(row["version"].(float64))
			count++
		}
		if page["hasMore"] != true {
			break
		}
		next = page["nextCursor"].(map[string]any)
	}
	if newest != nil {
		d.cursor = newest
	}
	return count
}

func TestLateAndEditedRecordsReachOtherDevices(t *testing.T) {
	monday := time.Now().AddDate(0, 0, -5)
	tuesday := monday.AddDate(0, 0, 1)
	for _, table := range []string{"workout_logs", "body_metrics"} {
		// The same steps against the old schema must fail, or this proves nothing.
		for _, schema := range []struct {
			name, before string
			fixed        bool
		}{{"old schema loses them", arrivalMigration, false}, {"current schema", "", true}} {
			t.Run(table+"/"+schema.name, func(t *testing.T) {
				server := syncTestServer(t, schema.before)
				phone, tablet := newDevice(t, server, table), newDevice(t, server, table)

				tablet.push("tuesday", tuesday, 1)
				tablet.pull()
				phone.push("monday", monday, 1) // was offline until now
				tablet.pull()
				if got := tablet.have["monday"] == 1; got != schema.fixed {
					t.Fatalf("late upload reached the tablet = %v, want %v", got, schema.fixed)
				}

				phone.push("tuesday", tuesday, 2)
				phone.push("monday", monday, 2)
				tablet.pull()
				if got := tablet.have["monday"] == 2; got != schema.fixed {
					t.Fatalf("later edit reached the tablet = %v, want %v", got, schema.fixed)
				}
			})
		}
	}
}

func TestDeviceWithFutureCursorReceivesNewRecords(t *testing.T) {
	server := syncTestServer(t, "")
	phone, tablet := newDevice(t, server, "workout_logs"), newDevice(t, server, "workout_logs")
	ahead := time.Now().AddDate(1, 0, 0)
	tablet.cursor = &ahead
	phone.push("today", time.Now(), 1)
	tablet.pull()
	if tablet.have["today"] != 1 {
		t.Fatal("a cursor from a wrong clock still hides new workouts")
	}
	if tablet.cursor.After(time.Now()) {
		t.Fatal("the bad cursor was not replaced")
	}
}

func TestMigrationRestampsRowsFromTheFuture(t *testing.T) {
	server := syncTestServer(t, arrivalMigration)
	device := newDevice(t, server, "workout_logs")
	device.push("ahead", time.Now().AddDate(1, 0, 0), 1)
	runSQLFile(t, server, filepath.Join("..", "..", "migrations", arrivalMigration))
	device.pull()
	if device.cursor == nil || device.cursor.After(time.Now()) {
		t.Fatalf("cursor is still in the future: %v", device.cursor)
	}
}

func TestRepairResendsMissedHistoryOnce(t *testing.T) {
	for _, table := range []string{"workout_logs", "body_metrics"} {
		t.Run(table, func(t *testing.T) {
			server := syncTestServer(t, arrivalMigration)
			phone, tablet := newDevice(t, server, table), newDevice(t, server, table)
			start := time.Now().AddDate(0, 0, -30)
			tablet.push("newest", start.AddDate(0, 0, 20), 1)
			tablet.pull()
			for day := range 8 {
				phone.push(fmt.Sprintf("missed-%d", day), start.AddDate(0, 0, day), 1)
			}
			tablet.pull()
			if len(tablet.have) != 1 {
				t.Fatalf("expected the old schema to hide the late rows, have %v", tablet.have)
			}

			runSQLFile(t, server, filepath.Join("..", "..", "migrations", arrivalMigration))
			runSQLFile(t, server, filepath.Join("..", "..", "repairs", "20261218_resend_missed_history.sql"))
			tablet.pull()
			if len(tablet.have) != 9 {
				t.Fatalf("missed rows were not resent, have %v", tablet.have)
			}
			if again := tablet.pull(); again > 1 {
				t.Fatalf("%d rows downloaded again on the next sync", again)
			}

			// The repair's exception must not outlive its transaction.
			phone.push("after", start, 1)
			tablet.pull()
			if tablet.have["after"] != 1 {
				t.Fatal("arrival stamping stayed off after the repair")
			}
		})
	}
}

func TestEverySyncedTableIsStamped(t *testing.T) {
	server := syncTestServer(t, "")
	for table := range syncTableSpecs {
		var stamped bool
		err := server.db.QueryRow(context.Background(),
			`select exists(select 1 from pg_trigger where tgrelid = to_regclass($1::text) and tgname = 'stamp_arrival' and tgenabled = 'O')`,
			table).Scan(&stamped)
		if err != nil {
			t.Fatal(err)
		}
		if !stamped {
			t.Errorf("%s has no arrival trigger", table)
		}
	}
}
