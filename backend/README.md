# MonkRun Nakama backend

This folder contains the Render container startup script for the Nakama game backend.

## Render configuration

- Service type: Web Service
- Runtime: Docker
- Dockerfile path: `Dockerfile` (repository root)
- Docker build context: `.`
- Instance: Free for development/testing only
- Health/API/WebSocket port: Render's `PORT` (normally 10000)

## Required Render environment variables

Set these in Render's Environment page. Never commit their values to GitHub.

- `DATABASE_URL`: Neon **direct** PostgreSQL connection string for database `nakama` on the intended branch. Use the direct endpoint (not the hostname containing `-pooler`) and keep `sslmode=require` in the query.
- `NAKAMA_SERVER_KEY`: a long random secret used by game clients to authenticate to the Nakama socket API. This value must also be configured in the game client; it is not a player password.
- `NAKAMA_SESSION_ENCRYPTION_KEY`: a separate long random secret.
- `NAKAMA_RUNTIME_HTTP_KEY`: a separate long random secret.

The old custom `MonkRun` environment variable is not read by this container and can be removed.

## Startup

The entrypoint converts Neon's PostgreSQL URL into Nakama's documented database-address format, runs Nakama's database migrations, then starts Nakama with its HTTP/WebSocket socket on Render's assigned port.

## Important limitations

Render Free web services sleep after inactivity and are for testing, not production multiplayer. Nakama's WebSocket API can use the forwarded HTTP port, but Render does not expose Nakama's additional gRPC ports publicly. The initial integration is intended for the Godot client using Nakama's HTTP and WebSocket APIs.

Do not expose Nakama's developer console publicly. Do not put database credentials or private keys in the Godot project or GitHub.
