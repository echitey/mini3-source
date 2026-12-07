# MinIO – Project Report

## What it is

MinIO is a high‑performance, **S3‑compatible object storage server** written in Go (`go 1.24`, module `github.com/minio/minio`, AGPLv3).
It ships as a **single static binary** (`minio`) that exposes the S3 API on port `9000` and an embedded web Console (usually `9001`).

## How it works (the big picture)

```
HTTP request (S3 / Admin / STS)
   │
   ▼
Router + middlewares      cmd/routers.go, cmd/generic-handlers.go
   │                      (auth, signature v2/v4, throttling, tracing)
   ▼
API handlers              cmd/api-router.go → cmd/object-handlers.go, bucket-*.go
   │
   ▼
ObjectLayer (interface)   cmd/erasure-server-pool.go   ← one or more server pools
   │                      cmd/erasure-sets.go          ← each pool split into erasure sets
   │                      cmd/erasure-object.go        ← Reed‑Solomon data+parity shards
   ▼
StorageAPI (per drive)    cmd/xl-storage.go            ← local drive, writes xl.meta + parts
                          cmd/storage-rest-*.go        ← same API over the network (remote drives)
```

Key ideas:

- **Erasure coding**: every object is split into data + parity shards spread across the drives of an *erasure set*, so it survives drive/node loss. Metadata lives in an `xl.meta` file next to the data (`xl-storage-format-v2.go`).
- **Distributed mode**: you start the *same* command on every node listing all endpoints; nodes talk through internal REST/grid RPCs (`peer-rest-*`, `storage-rest-*`, `internal/grid`) and use distributed locks (`internal/dsync`).
- **Background services**: healing (`*heal*`), the data scanner for lifecycle/usage (`data-scanner.go`), replication, tiering, batch jobs, MRF (retry of partial writes).
- **Startup**: `main.go` → `cmd.Main()` → `serverMain()` (`cmd/server-main.go`) parses endpoints, formats/validates drives (`format-erasure.go`), builds the object layer and starts the HTTP server.

## Folder layout

| Folder / file | Purpose |
|---|---|
| `main.go` | Entry point – just calls `cmd.Main(os.Args)`. |
| `cmd/` | **The server itself** (~450 files, flat package). Grouped by filename prefix: `bucket-*` (policy, versioning, lifecycle, replication, notifications), `erasure-*` / `xl-*` (storage engine), `object-*` (S3 object API), `admin-*` (admin API used by `mc admin`), `iam*` / `sts-*` (users, policies, tokens), `metrics-*` (Prometheus), `metacache-*` (listing cache), `batch-*`, `tier-*`, `site-replication*`, `sftp*` (built‑in SFTP/FTP access), `signature-*` (S3 auth). Tests sit beside the code as `*_test.go`. |
| `internal/` | Reusable libraries used by `cmd`: `auth`, `crypto` + `kms` (SSE encryption), `config` (all config subsystems), `dsync`/`lock` (distributed locking), `grid` (inter‑node RPC), `event` (bucket notification targets: Kafka, NATS, webhook…), `s3select` (SQL over objects), `logger`, `http`, `hash`, `disk`, `bucket` (lifecycle/replication/object‑lock rules), etc. `internal/init` must be imported first. |
| `docs/` | Feature docs (distributed setup, erasure, TLS, KMS, IAM, STS, metrics, site replication, tuning…). Good place to read about a feature before its code. |
| `buildscripts/` | Build helpers (`gen-ldflags.go`, `cross-compile.sh`) and integration/verification scripts (healing, upgrades, multipart, replication) used by `make` targets. |
| `helm/`, `helm-releases/`, `index.yaml` | Helm chart for Kubernetes and its published releases. |
| `Dockerfile*`, `dockerscripts/` | Container images and the `docker-entrypoint.sh`. |
| `Makefile` | Build, lint, test and verification targets. |

## How to build

Requires Go 1.24 and `make` (Linux/macOS; on Windows use WSL or plain `go build`).

```sh
make build          # → ./minio  (CGO disabled, static binary)
make install        # also copies to $GOPATH/bin
make lint           # golangci-lint
make test           # lint + build + go test ./...
# without make:
go build -o minio .
```

## How to run

**Single node, single drive** – for development/evaluation only:

```sh
./minio server /data --console-address ":9001"
```

Default credentials are `minioadmin:minioadmin`; override them with:

```sh
export MINIO_ROOT_USER=admin MINIO_ROOT_PASSWORD=strong-password
```

**Container:**

```sh
docker run -p 9000:9000 -p 9001:9001 quay.io/minio/minio server /data --console-address ":9001"
```

**Expected production setup – distributed with erasure coding** (≥4 drives per server, run the same command on every node):

```sh
minio server http://node{1...4}.example.com/mnt/disk{1...4} --console-address ":9001"
```

Features such as versioning, object locking and replication **require erasure‑coded mode**. Kubernetes deployments are expected to use the MinIO Operator or the Helm chart in `helm/`.

**Talk to it** with any S3 SDK/tool or the MinIO client:

```sh
mc alias set local http://127.0.0.1:9000 minioadmin minioadmin
mc mb local/test && mc cp file.txt local/test/
```

Configuration is done through `MINIO_*` environment variables or at runtime with `mc admin config`.
