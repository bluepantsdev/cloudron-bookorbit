# Deployment Guide — BookOrbit

This guide covers building and deploying the BookOrbit Cloudron package.

---

## Quick start

```bash
# Make changes, then:
git commit -am "Update bookorbit"
git push origin main

# Build (with version management)
./cloudron-build.sh

# When ready to publish to the community:
./cloudron-publish.sh
```

---

## Version scheme

Cloudron-BookOrbit is a **repackaged third-party app**: it wraps [upstream BookOrbit](https://github.com/bookorbit/bookorbit) and uses the `N.N.N-N` version format:

- `N.N.N` — upstream BookOrbit version (e.g. `3.12.0`)
- `-N` — BluePants packaging iteration (`-1` was the first BluePants release; `-2` was the second; etc.)

Whatever the format, the version must agree across three files. The `cloudron-build.sh`
script verifies this on every run and prompts you to sync any drift before building:

| File | Role |
|---|---|
| `CloudronManifest.json` | `"version"` field |
| `version.txt`           | Authoritative repo-root version file |
| `Dockerfile`            | `org.opencontainers.image.version` label |

---

## Cloudron CLI versions

| What you are doing | Minimum CLI | Notes |
|---|---|---|
| `cloudron update` / `install` / `login` against my.korpit.net | **9.0.4** (current) | `npm install -g cloudron`. Needs Node.js ≥ 20.11. |
| Build on the legacy **Build Service** app at `build.korpit.net` (today's setup) | **8.x** (8.4.0) | CLI 9 removed `cloudron build`. Keep a CLI 8 next to CLI 9 as `cloudron8` (see below). |
| Build on the new **Container Registry** app (Cloudron ≥ 10) | **9.0.3+** | `cloudron builder build`. Not installed on korpit yet. |

Install both side by side (no sudo):

```bash
# CLI 9 as the default `cloudron`
npm install -g cloudron            # or: npm install -g --prefix ~/.local/npm cloudron

# CLI 8 kept only for the legacy Build Service, exposed as `cloudron8`
npm install -g --prefix ~/.local/cloudron8 cloudron@8.4.0
ln -sf ~/.local/cloudron8/bin/cloudron ~/.local/bin/cloudron8
```

If `cloudron8` is not on your PATH, `cloudron-build.sh` falls back to `npx -y cloudron@8.4.0`.

---

## Deployment configuration

Edit `deployment.config` to customize your deployment:

```bash
# Docker registry URL where legacy builds are pushed
REGISTRY_IMAGE_BASE="registry.korpit.net/bookorbit"

# Optional: default app location for one-click deployment
# Leave empty to prompt during build
DEFAULT_APP_LOCATION="bookorbit.example.com"

# Build backend: auto | builder | legacy
#   auto    = builder when the CLI is 9+ and BUILDER_REGISTRY_URL is set, else legacy
BUILD_BACKEND="auto"

# CLI 9 Container Registry app (leave empty until it is installed)
BUILDER_REGISTRY_URL=""           # e.g. "https://cr.korpit.net"
BUILDER_REPOSITORY=""             # default: "bookorbit"

# Legacy Build Service and the CLI 8 command used for it
LEGACY_BUILD_SERVICE_URL="https://build.korpit.net"
LEGACY_CLOUDRON_CLI=""            # default: cloudron8, else npx -y cloudron@8.4.0
```

Environment overrides: `CLOUDRON_BUILD_TOKEN` (legacy Build Service token; otherwise
CLI 8 uses its saved `cloudron build login`) and `DRY_RUN=1` (print the build/deploy
commands instead of running them).

---

## One-time infrastructure setup

These steps are infrastructure-wide (shared with the other `cloudron-*` repos under BluePants).
If you've already done them for another repo, skip to **Building the image** below.

There are two ways to build. The korpit Cloudron currently uses **Option A**.

### Option A (current): Build Service + Docker Registry, with CLI 8

#### A1. Docker Registry

The Docker Registry app provides a private Docker Registry v2 instance where built images are stored.

1. Open your Cloudron admin panel → **App Store**.
2. Search for **Docker Registry** and install it at your chosen domain (korpit: `registry.korpit.net`).
3. Once running, open the app's **Settings** tab and create at least one user:
   - **Username** — e.g. `builder` (used by the build service to push images)
   - **Password** — generate a strong password and save it somewhere safe

#### A2. Build Service

The Build Service app builds the image remotely (no local Docker needed) and pushes it to the registry.

1. Open your Cloudron admin panel → **App Store**.
2. Install the **Build Service** (Docker Builder) app at your chosen domain (korpit: `build.korpit.net`).
3. Open its web UI, log in, and copy the build token.

**Configure the Cloudron CLI 8:**

```bash
cloudron8 build login https://build.korpit.net   # paste the build token when asked

# Check it works and points at your registry
cd /path/to/cloudron-bookorbit
cloudron8 build --repository registry.korpit.net/bookorbit --tag init-check
```

#### A3. Allow Cloudron to pull from the private registry

```bash
cloudron registry add \
  --registry registry.korpit.net \
  --username <username> \
  --password <password>
```

> Or add credentials in the Cloudron admin under **Settings → Docker Registries**.

### Option B (CLI 9): Container Registry app on Cloudron 10

Cloudron 10 ships a **Container Registry** app that combines the registry and the
builder (builds run in BuildKit inside the app). CLI 9's `cloudron builder` only talks
to this app; it cannot use `build.korpit.net`.

1. Install **Container Registry** from the App Store (e.g. at `cr.korpit.net`).
2. In the app, create an app password for the CLI.
3. Log the CLI in once and add the registry's pull credentials to Cloudron:

   ```bash
   cloudron builder login https://cr.korpit.net   # paste the app password
   cloudron registry add --registry cr.korpit.net --username <user> --password <app-password>
   ```

4. Set `BUILDER_REGISTRY_URL="https://cr.korpit.net"` in `deployment.config`.
   `cloudron-build.sh` then uses `cloudron builder build` automatically, and images
   become `cr.korpit.net/bookorbit:<version>`.

Once Option B works, the Build Service and old Docker Registry apps can be retired and
CLI 8 is no longer needed.

---

## Building the image

### With the wrapper (recommended)

```bash
# Handles version consistency, prompts for a new version, updates all three
# version files, builds, then offers to deploy.
./cloudron-build.sh
```

The script will:

1. Check that `CloudronManifest.json`, `version.txt`, and the `Dockerfile` label all agree on the current version.
2. Suggest the next version (auto-increment based on the format) and let you accept or override.
3. Update all three files in lockstep.
4. Detect the CLI version and pick a build backend:
   - **builder** (CLI 9 + `BUILDER_REGISTRY_URL` set):
     `cloudron builder --registry-url <url> build --repository bookorbit --tag <new-version>`
   - **legacy** (otherwise):
     `cloudron8 build --build-service-url https://build.korpit.net build --repository registry.korpit.net/bookorbit --tag <new-version>`
5. Detect whether an instance is already installed and offer to deploy/update or install fresh.

Preview without building: `DRY_RUN=1 ./cloudron-build.sh` (still updates the version files;
revert them with `git checkout -- CloudronManifest.json version.txt Dockerfile`).

**Manual equivalent (no version management):**

```bash
# Legacy Build Service (today)
cloudron8 build --repository registry.korpit.net/bookorbit --tag <version>

# CLI 9 Container Registry
cloudron builder build --repository bookorbit --tag <version>
```

### Other ways to build with CLI 9

- **Build on the Cloudron server itself:** `cloudron update --app bookorbit.korpit.net`
  with no `--image` uploads the source and builds it on the server. Fine for a quick
  private update, but no registry image is produced, so it can't be published.
- **Local Docker:** `docker build -t registry.korpit.net/bookorbit:<version> . && docker push …`,
  then `cloudron update --app … --image …`. Needs Docker on your machine.

---

## Deployment workflow

### First installation

```bash
./cloudron-build.sh
# When prompted, choose to install and provide subdomain + domain.
```

Or manually:

```bash
cloudron install --location bookorbit.example.com --image registry.korpit.net/bookorbit:<version>
```

### Updating an existing installation

```bash
./cloudron-build.sh
# When prompted, choose to deploy to the existing installation.
```

Or manually:

```bash
cloudron update --app bookorbit.example.com --image registry.korpit.net/bookorbit:<new-version>

# CLI 9 only: reuse the image from the last `cloudron builder build`
cloudron update --app bookorbit.example.com --last-build
```

---

## Publishing to the community

When ready to publish a version for community use:

```bash
# 1. Make sure the version is built and tagged
./cloudron-build.sh

# 2. Publish the version to CloudronVersions.json
./cloudron-publish.sh

# 3. Commit the changes
git add CloudronVersions.json
git commit -m "Publish version <version>"
git push

# 4. Host CloudronVersions.json at a public URL
# Users add the URL in their Cloudron dashboard under Community apps.
```

> If `CloudronVersions.json` does not exist yet, initialise it with
> `cloudron versions init`. The publish wrapper expects this file.

---

## Releasing a new version

### 1. Edit `version.txt`

```bash
echo "<new-version>" > version.txt
```

### 2. Build and deploy

```bash
./cloudron-build.sh
```

The script auto-detects the version in `version.txt`, suggests the next increment,
updates `CloudronManifest.json` and the `Dockerfile` label, builds the image,
and offers to deploy.

### 3. Publish when ready

```bash
./cloudron-publish.sh
```

---

## Automation scripts

### cloudron-build.sh

Wrapper for building with automatic version management.

**Features:**
- Checks version consistency across `CloudronManifest.json`, `version.txt`, `Dockerfile`.
- Auto-increments `N.N.N` and `N.N.N-N` formats.
- Updates all three version files in lockstep.
- Detects the Cloudron CLI version and builds via the Container Registry (CLI 9) or the legacy Build Service at build.korpit.net (CLI 8).
- Detects existing installations and offers to deploy.
- Offers to install on first run.

**Configuration:** Edit `deployment.config` (see **Deployment configuration** above).

### cloudron-publish.sh

Wrapper for publishing to the community registry.

**Features:**
- Adds version to `CloudronVersions.json`.
- Handles updates to existing version entries.
- Provides distribution instructions.

---

## Troubleshooting

### Build service authentication failed

Legacy Build Service (CLI 8):

```bash
cloudron8 build login https://build.korpit.net   # paste the build token when asked
# or for one run: CLOUDRON_BUILD_TOKEN=<token> ./cloudron-build.sh
```

Container Registry (CLI 9): `cloudron builder login https://cr.korpit.net`.

### `error: unknown command 'build'`

You are running CLI 9, which removed `cloudron build`. Use `cloudron8` (see
**Cloudron CLI versions**) or switch to the Container Registry (Option B).

### Cloudron can't pull the image

Verify registry credentials in the Cloudron admin under **Settings → Docker Registries**, or re-add:

```bash
cloudron registry add --registry registry.korpit.net --username <user> --password <pass>
```

### Version mismatch reported

The `cloudron-build.sh` script considers `version.txt` authoritative. If the manifest or Dockerfile drift,
edit `version.txt` to the correct value and re-run the script — it will sync the other two for you.

---

## See also

- [Cloudron packaging docs](https://docs.cloudron.io/packaging/)
- [CloudronManifest.json reference](https://docs.cloudron.io/packaging/manifest)
- [Docker Registry package](https://docs.cloudron.io/packages/docker-registry)
- [Docker Builder package](https://docs.cloudron.io/packages/docker-builder)
- [Container Registry announcement (Cloudron 10)](https://blog.cloudron.io/container-registry/)
- [Cloudron CLI on npm](https://www.npmjs.com/package/cloudron)
