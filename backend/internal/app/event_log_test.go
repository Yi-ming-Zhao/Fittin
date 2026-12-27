package app

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"
)

const testPassword = "made-up-password"

// eventServer has the real routes and the real sign-in, on a database of its own.
func eventServer(t *testing.T) (*Server, http.Handler) {
	server := syncTestServer(t, "")
	server.cfg = Config{
		JWTSecret: "test-secret", FileStorageRoot: t.TempDir(), RateLimitPerMin: 100_000,
		AccessTokenTTL: time.Minute, RefreshTokenTTL: time.Hour,
	}
	server.rateByIP = map[string]rateWindow{}
	mux := http.NewServeMux()
	mux.HandleFunc("/v1/auth/sign-up", server.handleSignUp)
	mux.HandleFunc("/v1/auth/sign-in", server.handleSignIn)
	mux.HandleFunc("/v1/auth/sign-out", server.withAuth(server.handleSignOut))
	server.handleEventLog(mux)
	return server, server.withRateLimit(mux)
}

// phone is a device of an account, signed in.
type phone struct {
	t       *testing.T
	handler http.Handler
	id      string
	token   string
	user    string
	cursor  int64
}

func signIn(t *testing.T, handler http.Handler, path, email, device string) *phone {
	t.Helper()
	p := &phone{t: t, handler: handler, id: device}
	status, answer := p.call(path, map[string]any{"email": email, "password": testPassword})
	if status >= 300 {
		t.Fatalf("%s: %d %v", path, status, answer)
	}
	p.token = answer["accessToken"].(string)
	p.user = answer["user"].(map[string]any)["id"].(string)
	return p
}

func newAccount(t *testing.T, handler http.Handler, name string) *phone {
	t.Helper()
	return signIn(t, handler, "/v1/auth/sign-up", name+"@example.com", name+"-phone")
}

func (p *phone) call(path string, body any) (int, map[string]any) {
	p.t.Helper()
	encoded, ok := body.(string)
	if !ok {
		raw, err := json.Marshal(body)
		if err != nil {
			p.t.Fatal(err)
		}
		encoded = string(raw)
	}
	request := httptest.NewRequest(http.MethodPost, path, strings.NewReader(encoded))
	request.Header.Set("X-Fittin-Auth-Version", "2")
	if p.token != "" {
		request.Header.Set("Authorization", "Bearer "+p.token)
	}
	recorder := httptest.NewRecorder()
	p.handler.ServeHTTP(recorder, request)
	var answer map[string]any
	if err := json.Unmarshal(recorder.Body.Bytes(), &answer); err != nil {
		p.t.Fatalf("%s: %d %q", path, recorder.Code, recorder.Body.String())
	}
	return recorder.Code, answer
}

func (p *phone) event(id string) map[string]any {
	return map[string]any{
		"id": id, "kind": "gym", "key": "home", "base": p.cursor, "device": p.id,
		"at": 1_766_000_000_000, "format": 1, "body": map[string]any{"n": 1.5},
	}
}

func (p *phone) push(after int64, events ...any) (int, map[string]any) {
	p.t.Helper()
	if events == nil {
		events = []any{}
	}
	return p.call("/v2/sync", map[string]any{
		"protocol": 1, "device": map[string]any{"id": p.id, "name": "Phone " + p.id},
		"after": after, "events": events,
	})
}

// sync sends events, reads all there is, and gives the ids that came with their numbers.
func (p *phone) sync(events ...any) []string {
	p.t.Helper()
	got := []string{}
	for {
		status, answer := p.push(p.cursor, events...)
		if status != http.StatusOK {
			p.t.Fatalf("sync: %d %v", status, answer)
		}
		for _, item := range answer["events"].([]any) {
			event := item.(map[string]any)
			got = append(got, fmt.Sprintf("%v %v", event["seq"], event["id"]))
		}
		p.cursor = int64(answer["upto"].(float64))
		if answer["more"] != true {
			return got
		}
		events = nil
	}
}

func refusals(answer map[string]any) string {
	var all []string
	for _, item := range answer["refused"].([]any) {
		refused := item.(map[string]any)
		all = append(all, fmt.Sprintf("%v:%v", refused["id"], refused["why"]))
	}
	return strings.Join(all, " ")
}

func wantIDs(t *testing.T, got []string, want ...string) {
	t.Helper()
	if strings.Join(got, "|") != strings.Join(want, "|") {
		t.Fatalf("got %q, want %q", got, want)
	}
}

func TestEventsGetNumbersAndReachTheOtherDevice(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	b := signIn(t, handler, "/v1/auth/sign-in", "a@example.com", "a-tablet")
	status, answer := a.push(0, a.event("a:1"), a.event("a:2"))
	if status != 200 || answer["upto"] != 2.0 || answer["after"] != 0.0 || answer["more"] != false {
		t.Fatalf("%d %v", status, answer)
	}
	// Its own events come back as numbers only.
	own := answer["events"].([]any)[0].(map[string]any)
	if len(own) != 2 || own["seq"] != 1.0 || own["id"] != "a:1" {
		t.Fatalf("own event: %v", own)
	}
	status, answer = b.push(0, b.event("b:1"))
	if status != 200 || answer["upto"] != 3.0 {
		t.Fatalf("%d %v", status, answer)
	}
	first := answer["events"].([]any)[0].(map[string]any)
	want := a.event("a:1")
	want["seq"] = 1
	gotText, _ := json.Marshal(first)
	wantText, _ := json.Marshal(want)
	if !bytes.Equal(gotText, wantText) {
		t.Fatalf("the event changed on the way: %s, sent %s", gotText, wantText)
	}
	names := answer["devices"].([]any)
	if len(names) != 2 || names[0].(map[string]any)["name"] != "Phone a-tablet" {
		t.Fatalf("devices: %v", names)
	}
}

func TestSendingAgainAddsNothing(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	// The answer to this is lost.
	a.push(0, a.event("a:1"), a.event("a:2"))
	wantIDs(t, a.sync(a.event("a:1"), a.event("a:2"), a.event("a:3"), a.event("a:3")),
		"1 a:1", "2 a:2", "3 a:3")
	wantIDs(t, a.sync())
}

func TestAnEventAnotherDeviceSentFirstIsToldWhole(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	b := signIn(t, handler, "/v1/auth/sign-in", "a@example.com", "a-tablet")
	a.sync(a.event("command:w:1"))
	_, answer := b.push(0, b.event("command:w:1"))
	events := answer["events"].([]any)
	if len(events) != 1 || events[0].(map[string]any)["device"] != a.id {
		t.Fatalf("%v", events)
	}
}

func TestNobodyReadsOrWritesTheAccountOfAnother(t *testing.T) {
	_, handler := eventServer(t)
	a, b := newAccount(t, handler, "a"), newAccount(t, handler, "b")
	a.sync(a.event("same"), a.event("a:2"))
	// The same id in two accounts are two events.
	wantIDs(t, b.sync(b.event("same")), "1 same")
	wantIDs(t, b.sync())
	// A number of the other account is one this account does not have.
	if status, answer := b.push(2); status != 409 || answer["code"] != "server_behind" {
		t.Fatalf("%d %v", status, answer)
	}
	// Naming an account does not help: the token says whose it is.
	status, answer := b.call("/v2/sync", map[string]any{
		"protocol": 1, "device": map[string]any{"id": a.id, "name": "x"}, "after": 0,
		"events": []any{}, "user_id": a.user, "account": a.user,
	})
	if status != 200 || len(answer["events"].([]any)) != 1 || len(answer["devices"].([]any)) != 1 {
		t.Fatalf("%d %v", status, answer)
	}
	// Nor can a device of another account be signed out, even one of the same id.
	if status, _ := b.call("/v2/account/devices/sign-out", map[string]any{"device": "a-other"}); status != 404 {
		t.Fatalf("signed out a device it does not have: %d", status)
	}
	if status, _ := b.call("/v2/account/devices/sign-out", map[string]any{"device": a.id}); status != 200 {
		t.Fatalf("its own device of that id: %d", status)
	}
	wantIDs(t, a.sync(), []string{}...)
	if status, _ := a.push(2); status != 200 {
		t.Fatalf("the other account was signed out: %d", status)
	}
}

func TestWithoutATokenNothingIsAnswered(t *testing.T) {
	_, handler := eventServer(t)
	stranger := &phone{t: t, handler: handler, id: "x"}
	for _, path := range []string{"/v2/sync", "/v2/account/devices/sign-out", "/v2/account/delete"} {
		if status, answer := stranger.call(path, map[string]any{}); status != 401 {
			t.Errorf("%s: %d %v", path, status, answer)
		}
		request := httptest.NewRequest(http.MethodGet, path, nil)
		request.Header.Set("Authorization", "Bearer "+newAccountOnce(t, handler).token)
		recorder := httptest.NewRecorder()
		handler.ServeHTTP(recorder, request)
		if recorder.Code != http.StatusMethodNotAllowed {
			t.Errorf("GET %s: %d", path, recorder.Code)
		}
	}
}

var onceNumber int

func newAccountOnce(t *testing.T, handler http.Handler) *phone {
	onceNumber++
	return newAccount(t, handler, fmt.Sprintf("once%d", onceNumber))
}

func TestWhatCannotBeKeptIsRefusedAndTheRestIsKept(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	change := func(id string, how func(map[string]any)) map[string]any {
		event := a.event(id)
		how(event)
		return event
	}
	_, answer := a.push(0,
		a.event("good:1"),
		change("huge", func(e map[string]any) { e["body"] = strings.Repeat("x", maxEventBytes) }),
		change("no kind", func(e map[string]any) { delete(e, "kind") }),
		change("no key", func(e map[string]any) { delete(e, "key") }),
		change("no body", func(e map[string]any) { delete(e, "body") }),
		change("no format", func(e map[string]any) { delete(e, "format") }),
		change("own number", func(e map[string]any) { e["seq"] = 1 }),
		// It says it has read what nobody wrote yet, so it would win over all of it.
		change("from the future", func(e map[string]any) { e["base"] = 1 }),
		change("bad base", func(e map[string]any) { e["base"] = -1 }),
		change("", func(map[string]any) {}),
		change("two\nlines", func(map[string]any) {}),
		"no event",
		a.event("good:2"),
	)
	want := "huge:too_large no kind:invalid no key:invalid no body:invalid no format:invalid " +
		"own number:invalid from the future:invalid bad base:invalid :invalid two\nlines:invalid :invalid"
	if got := refusals(answer); got != want {
		t.Fatalf("refused %q\nwant %q", got, want)
	}
	if answer["upto"] != 2.0 {
		t.Fatalf("the good ones: %v", answer["events"])
	}
	// Bytes that are no text would make the database refuse the whole push.
	broken := `{"protocol":1,"device":{"id":"p","name":"P"},"after":2,"events":[
		{"id":"raw","kind":"gym","key":"k","base":0,"device":"p","at":1,"format":1,"body":"` + "\xff" + `"},
		{"id":"nul","kind":"gym","key":"k","base":0,"device":"p","at":1,"format":1,"body":"\u0000"}]}`
	status, answer := a.call("/v2/sync", broken)
	if status != 200 || refusals(answer) != "raw:invalid" || answer["upto"] != 3.0 {
		t.Fatalf("%d %v", status, answer)
	}
}

func TestAFullAccountTakesNoMoreButStillAnswers(t *testing.T) {
	server, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	a.sync(a.event("a:1"))
	if _, err := server.db.Exec(context.Background(),
		`update sync_heads set bytes = $1`, maxAccountBytes); err != nil {
		t.Fatal(err)
	}
	status, answer := a.push(0, a.event("a:2"))
	if status != 200 || refusals(answer) != "a:2:account_full" || answer["upto"] != 1.0 {
		t.Fatalf("%d %v", status, answer)
	}
}

func TestALongAccountIsReadInPagesWithoutHoles(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	for start := 0; start < 2100; start += 700 {
		var events []any
		for i := start; i < start+700; i++ {
			events = append(events, a.event(fmt.Sprintf("a:%d", i)))
		}
		a.sync(events...)
	}
	// Few but large ones: the size of an answer has an end too.
	for i := range 5 {
		large := a.event(fmt.Sprintf("large:%d", i))
		large["body"] = strings.Repeat("x", maxEventBytes-1000)
		a.sync(large)
	}
	b := signIn(t, handler, "/v1/auth/sign-in", "a@example.com", "b")
	got := b.sync()
	if len(got) != 2105 {
		t.Fatalf("%d events", len(got))
	}
	for i, event := range got {
		if !strings.HasPrefix(event, fmt.Sprintf("%d ", i+1)) {
			t.Fatalf("number %d is %q", i+1, event)
		}
	}
}

func TestManyDevicesAtOnceGetNumbersWithoutHoles(t *testing.T) {
	_, handler := eventServer(t)
	first := newAccount(t, handler, "a")
	var wait sync.WaitGroup
	for at := range 6 {
		device := signIn(t, handler, "/v1/auth/sign-in", "a@example.com", fmt.Sprintf("d%d", at))
		wait.Add(1)
		go func() {
			defer wait.Done()
			for n := range 15 {
				device.sync(device.event(fmt.Sprintf("%s:%d", device.id, n)))
			}
		}()
	}
	wait.Wait()
	got := first.sync()
	if len(got) != 90 {
		t.Fatalf("%d events", len(got))
	}
	for i, event := range got {
		if !strings.HasPrefix(event, fmt.Sprintf("%d ", i+1)) {
			t.Fatalf("number %d is %q", i+1, event)
		}
	}
}

func TestWrongPushesAreRefused(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	device := map[string]any{"id": "p", "name": "P"}
	push := func(protocol, after any, device any, events any) map[string]any {
		return map[string]any{"protocol": protocol, "after": after, "device": device, "events": events}
	}
	many := make([]any, maxPushEvents+1)
	for i := range many {
		many[i] = a.event(fmt.Sprint(i))
	}
	for name, test := range map[string]struct {
		body   any
		status int
		code   string
	}{
		"an old app":       {push(0, 0, device, nil), 426, "app_too_old"},
		"a newer app":      {push(2, 0, device, nil), 400, "invalid_push"},
		"before the start": {push(1, -1, device, nil), 400, "invalid_push"},
		"no device":        {push(1, 0, map[string]any{"id": "", "name": "P"}, nil), 400, "invalid_push"},
		"no name":          {push(1, 0, map[string]any{"id": "p", "name": "  "}, nil), 400, "invalid_push"},
		"too many":         {push(1, 0, device, many), 400, "invalid_push"},
		"no JSON":          {"{", 400, "invalid_push"},
		"too large":        {`{"x":"` + strings.Repeat("x", maxPushBodyBytes) + `"}`, 413, "push_too_large"},
	} {
		status, answer := a.call("/v2/sync", test.body)
		if status != test.status || answer["code"] != test.code {
			t.Errorf("%s: %d %v", name, status, answer)
		}
	}
	wantIDs(t, a.sync())
}

func TestADeviceCanBeSignedOutFromAnotherOne(t *testing.T) {
	_, handler := eventServer(t)
	a := newAccount(t, handler, "a")
	lost := signIn(t, handler, "/v1/auth/sign-in", "a@example.com", "lost")
	a.sync()
	lost.sync(lost.event("lost:1"))
	status, _ := a.call("/v2/account/devices/sign-out", map[string]any{"device": "lost"})
	if status != 200 {
		t.Fatalf("sign out: %d", status)
	}
	if status, answer := lost.push(0); status != 401 || answer["code"] != "session_invalid" {
		t.Fatalf("it can still sync: %d %v", status, answer)
	}
	_, answer := a.push(0)
	if devices := answer["devices"].([]any); len(devices) != 1 {
		t.Fatalf("still in the list: %v", devices)
	}
	wantIDs(t, a.sync(), "1 lost:1")
	// A device that signs itself out is not in the list either.
	other := signIn(t, handler, "/v1/auth/sign-in", "a@example.com", "other")
	other.sync()
	other.call("/v1/auth/sign-out", map[string]any{})
	if _, answer = a.push(1); len(answer["devices"].([]any)) != 1 {
		t.Fatalf("signed out, but in the list: %v", answer["devices"])
	}
}

func TestDeletingAnAccountTakesAllOfItAndNothingElse(t *testing.T) {
	server, handler := eventServer(t)
	a, b := newAccount(t, handler, "a"), newAccount(t, handler, "b")
	a.sync(a.event("1"))
	b.sync(b.event("1"))
	ctx := context.Background()
	for _, user := range []string{a.user, b.user} {
		for _, query := range []string{
			`insert into plans (id, user_id, raw_json) values ('plan ' || $1, $1, '{}')`,
			`insert into plan_instances (id, user_id, template_id, current_states_json, training_max_profile_json, engine_state_json) values ('i ' || $1, $1, 't', '{}', '{}', '{}')`,
			`insert into workout_logs (id, user_id, instance_id, workout_id, raw_json, completed_at) values ('l ' || $1, $1, 'i', 'w', '{}', now())`,
			`insert into body_metrics (id, user_id, timestamp) values ('m ' || $1, $1, now())`,
			`insert into progress_photos (id, user_id, captured_at, storage_path) values ('p ' || $1, $1, now(), 'x')`,
			`insert into user_content (id, user_id, kind, payload_json) values ('c ' || $1, $1, 'customExercise', '{}')`,
		} {
			if _, err := server.db.Exec(ctx, query, user); err != nil {
				t.Fatalf("%s: %v", query, err)
			}
		}
		folder := filepath.Join(server.cfg.FileStorageRoot, "users", user, "private_routes")
		if err := os.MkdirAll(folder, 0o700); err != nil {
			t.Fatal(err)
		}
	}
	status, answer := a.call("/v2/account/delete", map[string]any{"password": "not the password"})
	if status != 403 || answer["code"] != "invalid_credentials" {
		t.Fatalf("%d %v", status, answer)
	}
	a.sync()
	if status, answer = a.call("/v2/account/delete", map[string]any{"password": testPassword}); status != 200 {
		t.Fatalf("%d %v", status, answer)
	}
	// Whatever table there will be, nothing of the account may be left in it.
	rows, err := server.db.Query(ctx, `
		select table_name from information_schema.columns
		 where table_schema = current_schema() and column_name = 'user_id'`)
	if err != nil {
		t.Fatal(err)
	}
	var tables []string
	for rows.Next() {
		var table string
		if err := rows.Scan(&table); err != nil {
			t.Fatal(err)
		}
		tables = append(tables, table)
	}
	if len(tables) < 10 {
		t.Fatalf("tables: %v", tables)
	}
	for _, table := range tables {
		var left, others int
		if err := server.db.QueryRow(ctx, "select count(*) filter (where user_id = $1), count(*) filter (where user_id = $2) from "+table,
			a.user, b.user).Scan(&left, &others); err != nil {
			t.Fatal(err)
		}
		if left != 0 || others == 0 {
			t.Errorf("%s: %d left, %d of the other account", table, left, others)
		}
	}
	if _, err := os.Stat(filepath.Join(server.cfg.FileStorageRoot, "users", a.user)); !os.IsNotExist(err) {
		t.Errorf("files are left: %v", err)
	}
	if _, err := os.Stat(filepath.Join(server.cfg.FileStorageRoot, "users", b.user)); err != nil {
		t.Errorf("the files of the other account: %v", err)
	}
	if status, _ := a.push(0); status != 401 {
		t.Errorf("the token of a deleted account: %d", status)
	}
	wantIDs(t, b.sync())
}

func TestGuessingAPasswordOnTheNewRoutesIsLimitedToo(t *testing.T) {
	for _, path := range []string{"/v2/account/delete", "/v2/sync"} {
		if !isRateLimitedRequest(httptest.NewRequest(http.MethodPost, path, nil)) {
			t.Errorf("%s has no limit", path)
		}
	}
}
