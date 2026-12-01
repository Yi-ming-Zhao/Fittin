package app

import (
	"context"
	"errors"
	"os"
	"testing"

	"github.com/jackc/pgx/v5/pgxpool"
)

func TestPlanConflictOfflineBranchesAndRetry(t *testing.T) {
	url := os.Getenv("FITTIN_TEST_DATABASE")
	if url == "" {
		t.Skip("requires disposable PostgreSQL")
	}
	ctx := context.Background()
	config, err := pgxpool.ParseConfig(url)
	if err != nil {
		t.Fatal(err)
	}
	config.MaxConns = 1 // Keep the private temporary table on one connection.
	pool, err := pgxpool.NewWithConfig(ctx, config)
	if err != nil {
		t.Fatal(err)
	}
	defer pool.Close()
	_, err = pool.Exec(ctx, `create temporary table plans(id text primary key,user_id text,name text,description text,source_plan_id text,is_built_in boolean,raw_json text,created_at timestamptz,updated_at timestamptz,deleted_at timestamptz,version integer,last_modified_by_device_id text)`)
	if err != nil {
		t.Fatal(err)
	}
	server := Server{db: pool}
	put := func(base, version int, device, payload string) error {
		_, err := server.upsertSyncRow(ctx, syncTableSpecs["plans"], map[string]any{"id": "p", "user_id": "u", "name": "Plan", "raw_json": payload, "version": version, "base_version": base, "last_modified_by_device_id": device})
		return err
	}
	if err := put(0, 1, "a", "one"); err != nil {
		t.Fatal(err)
	}
	if err := put(1, 2, "a", "two"); err != nil {
		t.Fatal(err)
	}
	if err := put(1, 5, "b", "stale five"); !errors.Is(err, errSyncVersionConflict) {
		t.Fatalf("stale base: %v", err)
	}
	if err := put(1, 2, "a", "mutated replay"); !errors.Is(err, errSyncVersionConflict) {
		t.Fatalf("mutated retry: %v", err)
	}
	if err := put(1, 2, "a", "two"); err != nil {
		t.Fatal(err)
	}
	if err := put(2, 5, "b", "fresh five"); err != nil {
		t.Fatal(err)
	}
}
