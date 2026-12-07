# Installing mini3

Three ways to run mini3, from simplest to most robust:

| Setup | Use for | Survives |
|---|---|---|
| [Single server](#single-server) | development, small installs, evaluation | nothing: one drive, no redundancy |
| [Distributed, one machine](#distributed-cluster) | testing a cluster setup | drive failures (not machine failure) |
| [Distributed, several machines](#several-machines) | production | loss of a node or several drives |

Kubernetes: the Helm chart is in `minio/helm/minio` (image already set to
`ghcr.io/echitey/mini3`).

## Before you start

- **Docker** with the compose plugin (`docker compose version`).
- **Access to the image.** The image is private: log in once on each machine
  with a GitHub token that has the `read:packages` scope:
  ```bash
  echo <TOKEN> | docker login ghcr.io -u <github-user> --password-stdin
  ```
  For a client, create a token on a GitHub account that is used only for pulling,
  or copy images to the client's own registry (`docker pull` / `docker tag` / `docker push`).
- **Pick a fixed version** for clients (`MINI3_TAG=1.0.0`), not `latest`, so an
  upgrade only happens when you decide.

## Single server

```bash
cd deploy/single
cp .env.example .env
# edit .env: MINI3_ROOT_USER, MINI3_ROOT_PASSWORD (long and random), MINI3_TAG
docker compose up -d
docker compose ps          # mini3 should become "healthy" within a minute
```

- Console: `http://<host>:9001`; S3 API: `http://<host>:9000`.
- Data lives in the Docker volume `mini3_mini3-data`. To use a host folder or a
  dedicated disk instead, replace `mini3-data:/data` with e.g. `/srv/mini3:/data`.
- Prometheus starts alongside it, so the console **Metrics** page works fully
  (see [OPERATIONS.md](OPERATIONS.md#metrics-and-prometheus)).

## Distributed cluster

`deploy/distributed` runs 4 nodes with 2 drives each (8 drives, erasure coded),
nginx as the single entry point, and Prometheus:

```bash
cd deploy/distributed
cp .env.example .env       # same variables as the single setup
docker compose up -d
```

With 8 drives, the default erasure setting keeps data readable with up to
4 drives (or a whole node) lost, and writable with up to 3 lost.

### Several machines

For real fault tolerance each node needs its own machine:

1. Give the machines resolvable names (DNS or `/etc/hosts` on every machine),
   e.g. `mini3-1` ... `mini3-4`.
2. On every machine run the same server command with the same credentials:
   ```bash
   minio server --console-address :9001 http://mini3-{1...4}/data{1...2}
   ```
   using the `mini3-1` service of `deploy/distributed/docker-compose.yml` as a
   template (one node per machine, `network_mode: host` or published ports 9000/9001).
3. Put a load balancer in front (the `nginx.conf` in `deploy/distributed` works
   with real hostnames).

Requirements for production clusters:
- Same number and size of drives on every node; one drive = one filesystem (XFS
  recommended), never RAID or a shared/network filesystem.
- Clocks in sync (NTP) on all machines.
- Fast, reliable network between the nodes.
- The node list in the command cannot be changed later; to grow, add a whole
  new **server pool** (a second `http://...` list in the same command).

## TLS (HTTPS)

Either terminate TLS on a reverse proxy (nginx, Traefik, a cloud load balancer)
in front of ports 9000/9001, or let mini3 serve HTTPS itself:

1. Put `public.crt` and `private.key` in a folder, e.g. `./certs`.
2. Mount it: `- ./certs:/root/.minio/certs:ro` (in the mini3 service).
3. Restart. The API and console now answer on `https://`.

For a distributed setup every node needs a certificate valid for its hostname,
and Prometheus/nginx must then use `https://` targets.

## Behind a domain or reverse proxy

When clients reach mini3 through a domain, tell the server its public URLs
(add to the mini3 service `environment`):

```yaml
MINIO_SERVER_URL: https://s3.example.com            # public S3 API URL
MINIO_BROWSER_REDIRECT_URL: https://console.example.com  # public console URL
```

The proxy must pass websockets for the console (see `deploy/distributed/nginx.conf`).

## Inside your own compose project

To give an application its own S3 storage, copy the `mini3` and `prometheus`
services (and `prometheus.yml`) from `deploy/single` into the application's
compose file, then point the application at the service name:

```yaml
services:
  mini3:
    # ... as in deploy/single/docker-compose.yml, healthcheck included ...

  app:
    environment:
      S3_ENDPOINT: http://mini3:9000   # service name, not localhost
      S3_ACCESS_KEY: ${APP_S3_ACCESS_KEY}
      S3_SECRET_KEY: ${APP_S3_SECRET_KEY}
      S3_FORCE_PATH_STYLE: "true"      # most S3 SDKs need path-style URLs here
    depends_on:
      mini3:
        condition: service_healthy
```

- Give the application its own access key (console > Access Keys), not the root login.
- If only containers use the S3 API, remove the `9000` port mapping: the API
  (and the public metrics endpoint) then stays inside the compose network.

## Pull credentials without an interactive login

Docker Compose has no per-service registry credentials: pulls always use the
Docker credentials of the machine (`~/.docker/config.json`). The GitHub token is
what gets stored there, so "using a token" means one of:

- **Scripted login** (CI, provisioning): no prompt, token from a variable or file.
  ```bash
  echo "$GHCR_TOKEN" | docker login ghcr.io -u <github-user> --password-stdin
  ```
- **Write the credentials file directly** (e.g. from Ansible/cloud-init):
  ```json
  { "auths": { "ghcr.io": { "auth": "<base64 of github-user:token>" } } }
  ```
  `printf '%s' 'github-user:TOKEN' | base64` gives the value.
- **Per project, without touching the user's config**: keep a separate config
  folder and point Docker at it.
  ```bash
  DOCKER_CONFIG=./.docker docker compose pull   # add .docker/ to .gitignore
  ```
- **No credentials at all**: make the `mini3` package public in GitHub
  (Packages > mini3 > Package settings > Change visibility), or mirror the image
  to the client's own registry.

Use a classic token with only `read:packages`, on an account used only for pulls.
On Kubernetes the same token goes into an `imagePullSecrets` secret
(`kubectl create secret docker-registry ghcr --docker-server=ghcr.io ...`).

## Upgrading

```bash
# edit .env: MINI3_TAG=<new version>
docker compose pull
docker compose up -d
```

- Read [CHANGELOG.md](../CHANGELOG.md) first.
- A distributed cluster must run one version on all nodes: restart all nodes
  together (compose does this). Expect a short interruption.
- Data stays in the volumes. To roll back, set the previous `MINI3_TAG` and run
  the same two commands (only within the same major version).

## Without Docker

Build the binary (`./build.sh --os linux --arch amd64`, see the main README) and
run it as a service, e.g. with systemd:

```ini
# /etc/systemd/system/mini3.service
[Unit]
Description=mini3 object storage
After=network-online.target
Wants=network-online.target

[Service]
User=mini3
EnvironmentFile=/etc/default/mini3
ExecStart=/usr/local/bin/minio server $MINI3_VOLUMES --console-address :9001
Restart=always
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

```bash
# /etc/default/mini3
MINIO_ROOT_USER=admin
MINIO_ROOT_PASSWORD=change-me-to-a-long-random-password
MINI3_VOLUMES=/srv/mini3
MINIO_UPDATE=off
```
