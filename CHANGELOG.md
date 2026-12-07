# Changelog

All notable changes to mini3. Versions follow `MAJOR.MINOR.PATCH`
(see [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md#releasing)).

## 1.0.1 - 2026-12-07

### Added
- Source code of every release in the public repository
  [echitey/mini3-source](https://github.com/echitey/mini3-source) (AGPL), linked
  from the console login page ("Source code").

## 1.0.0 - 2026-12-07

First release of mini3: MinIO server with the MinIO Console embedded, built
entirely from this repository.

### Added
- Ready-to-use Docker Compose setups in `deploy/`: single server, and a 4-node
  distributed cluster behind nginx. Both include Prometheus, so every tab of the
  console **Metrics** page works.
- Container image `ghcr.io/echitey/mini3` for linux/amd64 and linux/arm64,
  built from source on every change and scanned for vulnerabilities.
- Documentation: install (including use inside an application's own compose
  project, and non-interactive registry credentials), operations,
  development/maintenance, backlog.

### Changed
- Branding: name **mini3**, temporary text logo, "ocean teal" colours, new icons,
  login page text, startup banner. MinIO copyright and AGPL notices are kept.
- The console embedded in the server is the locally maintained console
  (`console/`), not a downloaded release.
- In-place updates from MinIO's servers are off by default (`MINIO_UPDATE=off`).
- Upgraded third-party libraries with known vulnerabilities (golang.org/x/net,
  klauspost/compress, OpenTelemetry, gRPC, gobwas/ws, amqp091-go, Prometheus
  client and others); built with Go 1.26.

### Removed
- MinIO subscription (SUBNET) screens from the menu: License, Call Home, and the
  "Subscription" tools (Health, Performance, Profile, Inspect), which in this
  version only led to MinIO's registration page. The tools are planned to come
  back as "Diagnostics" (see [docs/BACKLOG.md](docs/BACKLOG.md)).
- Links to MinIO's GitHub, support and download pages on the login page.

### Known issues
- Console **Metrics**: only the Info tab works without Prometheus. Use the
  compose files or configure `MINIO_PROMETHEUS_URL` (docs/OPERATIONS.md).
- No `mc` command-line client in the image (docs/BACKLOG.md, item 3).
