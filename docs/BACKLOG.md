# Backlog

Known gaps and planned work, most useful first. Effort: S = hours, M = a day or
two, L = a week or more.

## 1. Unlock the diagnostics tools (former "Subscription" menu): M

The console had a **Subscription** menu with four tools. All four call admin APIs
of our own server, and nothing in them needs MinIO, Inc. But in this console
version each tool is locked behind a MinIO **SUBNET** registration (paid
subscription): the Start button sends the user to MinIO's sign-up page
(`/support/register`). The menu is therefore **hidden** for now
(`console/portal-ui/src/screens/Console/valid-routes.tsx`).

| Tool | What it does | Server side | To unlock |
|---|---|---|---|
| **Health** | Collects a diagnostics report (hardware, OS, drives, network, config, errors) of every node; downloadable as `diagnostic.json.gz` | websocket `/ws/health-info` -> admin API `HealthInfo` | remove the registration check in `HealthInfo/HealthInfo.tsx`; remove the automatic upload to SUBNET in `console/restapi/admin_health_info.go` (`sendHealthInfoToSubnet`, called on every run; it fails today because the SUBNET URL is blanked) |
| **Performance** | Speed test: object PUT/GET throughput across the cluster, drive and network tests | websocket `/ws/speedtest` -> admin API `Speedtest` | remove the check in `Speedtest/Speedtest.tsx` |
| **Profile** | CPU, memory, block, mutex, goroutine profiles of all nodes, downloaded as a zip (Go pprof) | admin API `Profile` | remove the check in `Support/Profile.tsx` |
| **Inspect** | Downloads the raw internal files of one object from every drive (encrypted zip), to debug corruption | admin API `Inspect` (distributed setups only) | remove the check in `Tools/Inspect.tsx`; document decryption with `minio/docs/debugging/inspect` |

Then put the four entries back into the menu under a **Diagnostics** group, and
remove the "Register cluster" banners (`RegisterCluster compactMode`) from these
screens. Test each tool on a single server and on `deploy/distributed`.

Related clean-up (S): the remaining SUBNET screens and texts
(`screens/Console/Support/*`, `screens/Console/License/*`, `pkg/subnet`) are no
longer reachable from the menu; delete them once the tools above work without them.

## 2. Publish the source for AGPL compliance: S, needs a decision

AGPL section 13: users of mini3 over a network must be offered the source. The
repository is private, so the login page has no "Source code" link yet.
Options: a public mirror (e.g. a public GitHub repository updated on each
release), or a page explaining how clients can request the source. Then set
`SOURCE_URL` in `console/portal-ui/src/branding.ts`.

## 3. Command-line admin client (`mc`): M

Admin tasks without the console (scripts, `mc admin prometheus generate`, heal,
decommission, batch jobs) need `mc`. It is **not** in the image: `github.com/minio/mc`
was archived in November 2025 (last release August 2025), so it would bring
unpatched dependencies (the image scan would block it) and a second unmaintained
codebase. Options:
- **Fork `mc` like the console** (vendored, upgraded deps, built in the Dockerfile).
  Most complete; most maintenance.
- Ship only what is needed: e.g. a tiny tool that generates the Prometheus
  bearer token (it is a JWT signed with the root credentials).
- Use the console for admin work and any S3 tool (aws cli, rclone) for data.

## 4. Investigate the intermittent `TestServerSuite` failure: M

On GitHub runners `TestServerSuite` sometimes fails with `connection reset by peer`
/ `EOF` on the first request of `TestMultipleObjects`, right after
`TestObjectGetAnonymous` (2 of 5 runs after the December 2026 dependency upgrade,
none before; never on Windows). CI now retries failed tests. Next step: run
`go test -count=50 -run 'TestServerSuite$' ./cmd/` on a Linux machine with
4+ CPUs and 8 GB RAM, with and without the dependency upgrade (commit `ea495e3`),
to find out whether it is the runner or a real regression.

## 5. Web UI toolchain: M

The UI is built with Create React App (`react-scripts`) on Node 20. Node 20 is
out of support. Try Node 22 (`NODE_OPTIONS=--openssl-legacy-provider` may still
be needed); longer term, move the build to Vite. Also review `yarn audit` for the
UI's JavaScript dependencies (not covered by govulncheck/Trivy, which only see
the compiled bundle).

## 6. Final logo: S

Replace the temporary text logo and icons when the design exists (steps in
[DEVELOPMENT.md](DEVELOPMENT.md#branding)).

## 7. Smaller items: S each

- **Help menu** (the "?" button) links to MinIO's documentation, videos and blog
  (`screens/Console/HelpMenu.tsx`), and the sidebar "Documentation" entry too.
  Point them to your own docs when they exist.
- **Login page** promo text ("High-Performance Object Store") and background
  video: replace with your own wording/artwork.
- **Dark mode**: the theme was tinted but not reviewed screen by screen.
- **Startup banner** still prints `Docs: https://docs.min.io`; set to your docs URL.
- **Metrics endpoint auth**: the compose files use `MINIO_PROMETHEUS_AUTH_TYPE=public`;
  switch to a bearer token once item 3 provides a way to generate it.
