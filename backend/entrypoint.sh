#!/bin/sh
set -eu

: "${DATABASE_URL:?Set DATABASE_URL to the Neon direct PostgreSQL connection string}"
: "${NAKAMA_SERVER_KEY:?Set a private NAKAMA_SERVER_KEY in Render}"
: "${NAKAMA_SESSION_ENCRYPTION_KEY:?Set a private NAKAMA_SESSION_ENCRYPTION_KEY in Render}"
: "${NAKAMA_RUNTIME_HTTP_KEY:?Set a private NAKAMA_RUNTIME_HTTP_KEY in Render}"

PORT="${PORT:-10000}"

# Nakama expects username:password@host:port/database. Neon supplies a
# PostgreSQL URL; remove its scheme and add PostgreSQL's default port when
# the URL does not include one. Keep query parameters such as sslmode=require.
DB_ADDRESS="$(printf '%s' "$DATABASE_URL" | sed -E 's#^postgres(ql)?://##; s#@([^/:?]+)(/[^?]*)#@\1:5432\2#')"

echo "Running Nakama database migrations..."
/nakama/nakama migrate up --database.address "$DB_ADDRESS"

echo "Starting MonkRun Nakama backend on port $PORT..."
exec /nakama/nakama \
  --name monk-run \
  --database.address "$DB_ADDRESS" \
  --socket.port "$PORT" \
  --socket.server_key "$NAKAMA_SERVER_KEY" \
  --session.encryption_key "$NAKAMA_SESSION_ENCRYPTION_KEY" \
  --runtime.http_key "$NAKAMA_RUNTIME_HTTP_KEY" \
  --logger.level INFO
