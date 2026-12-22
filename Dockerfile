# MonkRun Nakama backend image.
# Render builds this Dockerfile from the repository root.
FROM registry.heroiclabs.com/heroiclabs/nakama:3.37.0

COPY backend/entrypoint.sh /nakama-entrypoint.sh

ENTRYPOINT ["/bin/sh", "/nakama-entrypoint.sh"]
