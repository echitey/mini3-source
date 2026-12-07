# Builds MinIO (with the local console embedded) entirely from this repository.
# Nothing is downloaded from MinIO: Go dependencies come from minio/vendor.
#
# Normally invoked by:  ./build.sh --docker myrepo/minio:tag
# Or directly:          docker build -t myrepo/minio:dev .
#
# Run ./build.sh (or "go mod vendor" in minio/) first after changing console code,
# so minio/vendor contains the current console.

# ------------------------------------------------------------------ build stage
# Runs on the build machine's own architecture and cross-compiles for the
# target (TARGETOS/TARGETARCH are set by BuildKit, e.g. linux/arm64) - no emulation.
FROM --platform=$BUILDPLATFORM golang:1.26-alpine AS build

ARG TARGETOS=linux
ARG TARGETARCH=amd64
ARG VERSION=DEVELOPMENT.GOGET
ARG RELEASE_TAG=DEVELOPMENT.GOGET
ARG COMMIT_ID=DEVELOPMENT.GOGET

RUN apk add --no-cache ca-certificates

# Offline, vendored, reproducible build.
ENV CGO_ENABLED=0 \
    GOFLAGS=-mod=vendor \
    GOPROXY=off \
    GOTOOLCHAIN=local

WORKDIR /src
COPY console ./console
COPY minio ./minio

WORKDIR /src/minio
RUN COPYRIGHT_YEAR="$(echo "$VERSION" | cut -c1-4)" && \
    GOOS="$TARGETOS" GOARCH="$TARGETARCH" go build -tags kqueue -trimpath \
      -ldflags "-s -w \
        -X github.com/minio/minio/cmd.Version=${VERSION} \
        -X github.com/minio/minio/cmd.ReleaseTag=${RELEASE_TAG} \
        -X github.com/minio/minio/cmd.CommitID=${COMMIT_ID} \
        -X github.com/minio/minio/cmd.ShortCommitID=$(echo "$COMMIT_ID" | cut -c1-12) \
        -X github.com/minio/minio/cmd.CopyrightYear=${COPYRIGHT_YEAR}" \
      -o /out/minio .

# ---------------------------------------------------------------- runtime stage
FROM registry.access.redhat.com/ubi9/ubi-micro:latest

ARG RELEASE_TAG=DEVELOPMENT.GOGET

LABEL name="object-storage" \
      version="${RELEASE_TAG}" \
      release="${RELEASE_TAG}" \
      summary="S3-compatible object storage (custom build of MinIO, AGPLv3)"

# Docker-secrets friendly credential files, same as the upstream image.
ENV MINIO_ACCESS_KEY_FILE=access_key \
    MINIO_SECRET_KEY_FILE=secret_key \
    MINIO_ROOT_USER_FILE=access_key \
    MINIO_ROOT_PASSWORD_FILE=secret_key \
    MINIO_KMS_SECRET_KEY_FILE=kms_master_key \
    MINIO_CONFIG_ENV_FILE=config.env \
    MINIO_UPDATE=off

COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build /out/minio /usr/bin/minio
COPY minio/dockerscripts/docker-entrypoint.sh /usr/bin/docker-entrypoint.sh
COPY minio/LICENSE /licenses/LICENSE
COPY minio/CREDITS /licenses/CREDITS
COPY console/CREDITS /licenses/CREDITS.console

EXPOSE 9000 9001
VOLUME ["/data"]

ENTRYPOINT ["/usr/bin/docker-entrypoint.sh"]
CMD ["minio", "server", "/data", "--console-address", ":9001"]
