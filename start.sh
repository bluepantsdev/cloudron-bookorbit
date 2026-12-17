#!/bin/sh
# BookOrbit start script for Cloudron.
# Maps Cloudron addon variables onto BookOrbit's settings, keeps generated
# secrets in /app/data, then hands over to upstream's entrypoint, which runs
# database migrations and starts the server as the node user (UID 1000).

set -eu

log() { echo "==> BookOrbit (Cloudron): $*"; }

DATA=/app/data
SECRETS="$DATA/secrets.env"

# Create upstream's data folders here too: its entrypoint would otherwise make
# them as root after the chown below, and the first start would fail.
mkdir -p "$DATA/app/covers" "$DATA/app/book-bucket" "$DATA/books"

# ── Secrets: generated once on first start, kept across updates and restores ──
gen() { head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n'; }

if [ ! -f "$SECRETS" ]; then
  log "first start: generating secrets in $SECRETS"
  umask 077
  {
    echo "JWT_SECRET=$(gen)"
    echo "SETUP_BOOTSTRAP_TOKEN=$(gen | cut -c1-32)"
    echo "EMAIL_ENCRYPTION_KEY=$(gen)"
    echo "MIGRATION_ENCRYPTION_KEY=$(gen)"
    echo "BOOK_REQUEST_ENCRYPTION_KEY=$(gen)"
    echo "AI_ENCRYPTION_KEY=$(gen)"
  } > "$SECRETS"
  umask 022
fi
set -a
. "$SECRETS"
set +a

# ── Cloudron addons ───────────────────────────────────────────────────────────
export DATABASE_URL="$CLOUDRON_POSTGRESQL_URL"
export APP_URL="$CLOUDRON_APP_ORIGIN"
export CLIENT_URL="$CLOUDRON_APP_ORIGIN"

# ── Paths: everything writable under /app/data ────────────────────────────────
export APP_DATA_PATH="$DATA/app"
# One folder only, so use / to reach both /app/data/books and Cloudron volumes
# under /media. BookOrbit itself still refuses /etc, /proc, /sys, /dev, /run and
# /root. Set LIBRARY_BROWSE_ROOT=/app/data/books in env.sh to narrow it again.
export LIBRARY_BROWSE_ROOT=/
export HOME=/tmp
export PUID=1000 PGID=1000
export NODE_ENV=production PORT=3000

# Upstream only fixes ownership under /data, so do it here for /app/data.
chown 1000:1000 "$DATA"
for _dir in "$DATA/app" "$DATA/books"; do
  if [ -d "$_dir" ]; then
    find "$_dir" \( ! -user 1000 -o ! -group 1000 \) -exec chown 1000:1000 {} +
  fi
done

# ── Optional overrides: put extra BookOrbit settings in /app/data/env.sh ──────
if [ -f "$DATA/env.sh" ]; then
  log "loading overrides from $DATA/env.sh"
  set -a
  . "$DATA/env.sh"
  set +a
fi

log "setup token for the first-run owner account is in $SECRETS (only usable until an owner exists)"

cd /app
exec sh /app/entrypoint.sh
