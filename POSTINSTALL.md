BookOrbit needs a one-time setup token to create the owner account.

1. Open the app's **Web Terminal** and run `cat /app/data/secrets.env`.
2. Copy the `SETUP_BOOTSTRAP_TOKEN` value and paste it into the setup page at $CLOUDRON-APP-ORIGIN.
3. Put your books in `/app/data/books` (upload with the File Manager), then create a library pointing at that folder.

**Books on a Cloudron volume:** add the volume in the app's **Storage** settings under **Mounts**, then create a library pointing at `/media/<volume name>`. BookOrbit runs as user ID 1000, so that user needs read access to the files, and write access if BookOrbit should move or rename them. Cloudron does not include mounted volumes in app backups.

Extra BookOrbit settings can go in `/app/data/env.sh` (one `NAME=value` per line). Restart the app after editing it.
