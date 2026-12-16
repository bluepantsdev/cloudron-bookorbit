# ──────────────────────────────────────────────────────────────────────────────
# BookOrbit — Cloudron package
#
# Built on the official upstream image rather than cloudron/base: upstream
# ships an Alpine image with Node, poppler, ffmpeg, kepubify and a Python venv
# already wired up, and its native modules are built for musl. Rebuilding all
# of that on Ubuntu would mean maintaining upstream's build ourselves.
#
# Cloudron specifics handled here and in start.sh:
#   • Read-only root filesystem: everything writable lives in /app/data
#     (localstorage addon) or /tmp.
#   • Database comes from the postgresql addon (needs the "vector",
#     "pg_trgm", "uuid-ossp" and "unaccent" extensions).
# ──────────────────────────────────────────────────────────────────────────────

ARG BOOKORBIT_VERSION=3.12.0
FROM ghcr.io/bookorbit/bookorbit:${BOOKORBIT_VERSION}@sha256:c0f918854cfe3c19f2e7f0480e38ddadb0a577d182c902ecc7f0dffc0e634a92

LABEL org.opencontainers.image.title="BookOrbit" \
      org.opencontainers.image.description="Self-hosted library for ebooks, PDFs, audiobooks and comics, packaged for Cloudron." \
      org.opencontainers.image.authors="Shaun Sundquist <support@bluepants.dev>" \
      org.opencontainers.image.version="3.12.0-6"

USER root

# Cloudron's web terminal and `cloudron exec` open /bin/bash, which Alpine lacks.
RUN apk add --no-cache bash

COPY start.sh /app/pkg/start.sh
RUN chmod +x /app/pkg/start.sh

WORKDIR /app
EXPOSE 3000

# Keep upstream's tini as PID 1 so signals reach node.
ENTRYPOINT ["/sbin/tini", "-s", "--"]
CMD ["/app/pkg/start.sh"]
