# Cloudron-BookOrbit

A Cloudron package for [BookOrbit](https://github.com/bookorbit/bookorbit): a self-hosted library for ebooks, PDFs, audiobooks and comics.

---

## How the package works

- **Image:** built on the official `ghcr.io/bookorbit/bookorbit` image (pinned by digest), with a Cloudron `start.sh` on top.
- **Database:** Cloudron `postgresql` addon. BookOrbit creates the `uuid-ossp`, `pg_trgm`, `unaccent` and `vector` (pgvector) extensions on first start.
- **Storage** (`localstorage` addon, all under `/app/data`):

| Path | Contents |
|---|---|
| `/app/data/books` | Your library files |
| `/app/data/app` | Covers, book bucket and other BookOrbit data |
| `/app/data/secrets.env` | Secrets generated on first start (JWT, setup token, encryption keys) |
| `/app/data/env.sh` | Optional: your own extra BookOrbit settings |

- **Volumes:** Cloudron volumes mounted into the app appear under `/media/<volume name>` and can be used as library folders. They are not part of the app backup, and the start script does not change their ownership (BookOrbit runs as UID 1000). To limit the folder picker to the app's own books, set `LIBRARY_BROWSE_ROOT=/app/data/books` in `env.sh`.

- **First run:** the setup token is in `/app/data/secrets.env` (Web Terminal or File Manager).

---

## Deployment

See [docs/Deployment.md](docs/Deployment.md). Quick workflow:

```bash
./cloudron-build.sh     # version check, build, optional deploy
./cloudron-publish.sh   # when ready to publish to the community
```

---

## Version scheme

BluePants repackaged-app format `N.N.N-N`: upstream BookOrbit version, then packaging iteration. See [VersionHistory.md](VersionHistory.md).
