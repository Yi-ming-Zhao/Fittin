package app

import (
	"context"
	"encoding/json"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

// What the app of 2.0 sends, written by next/crates/api/tests/account_routes.rs. The server
// has to take it as it is, and give it back byte for byte.
func TestPrivateRouteOfTheCore(t *testing.T) {
	raw, err := os.ReadFile("testdata/core_route.json")
	if err != nil {
		t.Fatal(err)
	}
	var sent struct {
		ID      string `json:"id"`
		Session string `json:"session"`
		Parts   []struct {
			Hash string `json:"hash"`
			Body string `json:"body"`
		} `json:"parts"`
	}
	if err := json.Unmarshal(raw, &sent); err != nil {
		t.Fatal(err)
	}
	s := &Server{cfg: Config{FileStorageRoot: t.TempDir()}}
	owner := "22222222-2222-4222-8222-222222222222"
	request := func(user, method, path, body string) *httptest.ResponseRecorder {
		r := httptest.NewRequest(method, "/v1/private-routes/"+path, strings.NewReader(body))
		r = r.WithContext(context.WithValue(r.Context(), contextKeyUserID{}, user))
		w := httptest.NewRecorder()
		s.handlePrivateRoute(w, r)
		return w
	}
	hashes := []string{}
	for _, part := range sent.Parts {
		if got := request(owner, "PUT", sent.ID+"/chunks/"+part.Hash, part.Body); got.Code != 201 {
			t.Fatalf("part: %d %s", got.Code, got.Body.String())
		}
		hashes = append(hashes, part.Hash)
	}
	manifest := func(version int) string {
		body, _ := json.Marshal(map[string]any{"expectedVersion": version, "session": json.RawMessage(sent.Session), "chunks": hashes})
		return string(body)
	}
	if got := request(owner, "PUT", sent.ID+"/manifest", manifest(0)); got.Code != 200 {
		t.Fatalf("manifest: %d %s", got.Code, got.Body.String())
	}
	for _, part := range sent.Parts {
		if got := request(owner, "GET", sent.ID+"/chunks/"+part.Hash, ""); got.Code != 200 || got.Body.String() != part.Body {
			t.Fatalf("back: %d", got.Code)
		}
	}
	if got := request("33333333-3333-4333-8333-333333333333", "GET", sent.ID+"/manifest", ""); got.Code != 404 {
		t.Fatalf("another account: %d", got.Code)
	}
	list := request(owner, "GET", "", "")
	if list.Code != 200 || !strings.Contains(list.Body.String(), sent.ID) || strings.Contains(list.Body.String(), `"incomplete":true`) {
		t.Fatalf("list: %d %s", list.Code, list.Body.String())
	}
	if got := request(owner, "DELETE", sent.ID+"/manifest?version=1", ""); got.Code != 204 {
		t.Fatalf("delete: %d", got.Code)
	}
	// Sent again it follows what was deleted.
	for _, part := range sent.Parts {
		request(owner, "PUT", sent.ID+"/chunks/"+part.Hash, part.Body)
	}
	if got := request(owner, "PUT", sent.ID+"/manifest", manifest(2)); got.Code != 200 {
		t.Fatalf("again: %d %s", got.Code, got.Body.String())
	}
}
