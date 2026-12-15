BookOrbit needs a one-time setup token to create the owner account.

1. Open the app's **Web Terminal** and run `cat /app/data/secrets.env`.
2. Copy the `SETUP_BOOTSTRAP_TOKEN` value and paste it into the setup page at $CLOUDRON-APP-ORIGIN.
3. Put your books in `/app/data/books` (upload with the File Manager), then create a library pointing at that folder.

Extra BookOrbit settings can go in `/app/data/env.sh` (one `NAME=value` per line). Restart the app after editing it.
