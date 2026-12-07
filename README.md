# mini3

S3-compatible object storage, with a web console. mini3 is a maintained
distribution of [MinIO](https://github.com/minio/minio) (server) and the MinIO
Console, built entirely from this repository and licensed under the
**GNU AGPL v3** (see [Licensing](#licensing)).

| Where | What |
|---|---|
| S3 API | port **9000**: any S3 client or SDK (aws cli, rclone, boto3, ...) |
| Console | port **9001**: buckets, users, policies, metrics, logs |
| Image | `ghcr.io/echitey/mini3` (`:latest` = newest release, `:X.Y.Z` = fixed version, `:edge` = newest main build) |

## Run it

**With Docker** (recommended; includes Prometheus for the console metrics):

```bash
cd deploy/single
cp .env.example .env        # set MINI3_ROOT_USER / MINI3_ROOT_PASSWORD
docker compose up -d
```

Open http://localhost:9001. For a fault-tolerant 4-node cluster use
`deploy/distributed`. Details: [docs/INSTALL.md](docs/INSTALL.md).

**From a local build** (Windows PowerShell):

```powershell
.\build.ps1                                   # builds dist\minio-windows-amd64.exe
$env:MINIO_ROOT_USER = "admin"
$env:MINIO_ROOT_PASSWORD = "change-me-please"
.\dist\minio-windows-amd64.exe server .\data --console-address :9001
```

Then open http://localhost:9001. The `$env:` values only last for that
PowerShell window.

`build.ps1` always uses Git Bash, never WSL. If PowerShell refuses to run
scripts, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` once.
On Linux/macOS/Git Bash use `./build.sh` directly.

## Build

```powershell
.\build.ps1                       # server binary for this machine -> dist\
.\build.ps1 --ui                  # rebuild the console web UI first
.\build.ps1 --mds                 # also rebuild the design system (logo, colours)
.\build.ps1 --os linux --arch arm64
.\build.ps1 --docker mini3:dev    # container image (compiled inside Docker)
.\build.ps1 --help
```

Builds are offline and reproducible: all Go dependencies are vendored.
How the pieces fit together: [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## Documentation

| Document | For |
|---|---|
| [docs/INSTALL.md](docs/INSTALL.md) | Installing for a client: single server, cluster, TLS, upgrades |
| [docs/OPERATIONS.md](docs/OPERATIONS.md) | Running it: metrics/Prometheus, health checks, logs, backups |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | Maintaining it: layout, building, branding, CI/CD, releases, dependency upgrades |
| [docs/BACKLOG.md](docs/BACKLOG.md) | Known gaps and planned work |
| [CHANGELOG.md](CHANGELOG.md) | What changed in each version |

## Repository layout

```
minio/            server (Go module github.com/minio/minio), vendored deps
console/          console API (Go) + web UI (console/portal-ui, React)
  portal-ui/third_party/mds/   design system (logo, colours), vendored
deploy/           docker compose: single/ and distributed/
docs/             documentation
build.sh          build script (build.ps1 = PowerShell wrapper)
Dockerfile        container image, built from source
.github/workflows CI: tests, security scans, image publishing
```

## Licensing

mini3 is based on MinIO and the MinIO Console, (c) MinIO, Inc., licensed under
the GNU AGPL v3. mini3's changes are under the same license. In short:

- Keep the copyright and license notices (in the code, `minio/LICENSE`, the
  image's `/licenses`, and the startup banner).
- Anyone who uses mini3 **over a network** must be able to get its complete
  source code (AGPL section 13). See `SOURCE_URL` in
  [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md#branding).
- "MinIO" is a trademark of MinIO, Inc.: mini3 is not affiliated with or
  endorsed by MinIO, Inc.

This is a summary, not legal advice.
