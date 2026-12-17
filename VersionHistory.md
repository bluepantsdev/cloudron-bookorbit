[3.12.0]
* Initial Cloudron package of upstream BookOrbit v3.12.0, built on the official upstream image.
* Uses the Cloudron PostgreSQL addon (needs the pgvector `vector` extension) and keeps library, covers and generated secrets in `/app/data`.
* Build script works with macOS sed and grep.
* Libraries can use Cloudron volumes mounted under `/media`, not just `/app/data/books`.
