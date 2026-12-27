# Fittin Backend

Self-hosted Go backend intended to replace the previous Supabase runtime.

## Runtime Shape

- Go HTTP API
- PostgreSQL
- Local disk file storage for progress photos

## Environment

- `FITTIN_BACKEND_ADDR` default `:8081`
- `FITTIN_DATABASE_URL` required
- `FITTIN_JWT_SECRET` required
- `FITTIN_ACCESS_TOKEN_TTL_MINUTES` default `15`
- `FITTIN_REFRESH_TOKEN_TTL_DAYS` default `180` (rolling on refresh)
- `FITTIN_FILE_STORAGE_ROOT` default `./var/storage`
- `FITTIN_AGENT_UPSTREAM_TIMEOUT_SECONDS` default `120`
- `FITTIN_AGENT_MAX_REQUEST_BYTES` default `524288`
- `FITTIN_AGENT_MAX_RESPONSE_BYTES` default `8388608`
- `FITTIN_AGENT_MAX_CONCURRENT_PER_USER` default `2`
- `FITTIN_AGENT_RATE_LIMIT_PER_MINUTE` default `12` per user and per IP

## Routes

- `GET /healthz`
- `GET /readyz`
- `POST /v1/auth/sign-up`
- `POST /v1/auth/sign-in`
- `POST /v1/auth/refresh`
- `GET /v1/auth/session`
- `POST /v1/auth/sign-out`
- `GET /v1/sync/{table}`
- `POST /v1/sync/upsert/{table}`
- `DELETE /v1/sync/{table}/{id}`
- `POST /v1/files/progress-photos`
- `GET /v1/files/progress-photos/{photoId}`
- `POST /v1/agent/chat-completions` (authenticated, stateless Web relay)
- `POST /v2/sync` (2.0: sends and reads events of the account)
- `POST /v2/account/devices/sign-out`, `POST /v2/account/delete` (asks for the password)

Fittin 2.0 keeps an account as a list of events that only grows. The server
gives them numbers (`seq`) and never looks into them; the rules by which devices
end equal are in `next/crates/sync-protocol`. The tables of 1.x and `/v1/sync`
stay as they are. Deleting an account deletes both.

The Agent relay accepts `{providerBaseUrl, apiKey, payload}`. It only connects
to public HTTPS targets, pins validated DNS results, disables redirects and
environment proxies, and never stores or logs model credentials or traffic.

## Migrations

Apply `backend/migrations/*.sql` in lexical order before starting a newer
backend binary. Migration inputs containing real users or password hashes must
come from an encrypted path outside the repository; never commit them.

`backend/repairs/*.sql` are one-time data repairs, not migrations. Back up the
database first and run each one by hand; the file says when and why.

## Tests

The tests of the event log need a PostgreSQL that may be written to; each run
makes a schema of its own. Without one they are skipped. Never point this at a
database with real accounts.

```
FITTIN_TEST_DATABASE="postgres://tester@127.0.0.1:55432/postgres" go test ./...
```
