#!/usr/bin/env bash
#
# Build MinIO (with the local console embedded) from source.
#
#   ./build.sh                      vendor + build minio for this machine -> dist/
#   ./build.sh --ui                 rebuild the console web UI first (console/portal-ui)
#   ./build.sh --mds --ui           also rebuild the design system (logo, colours) first
#   ./build.sh --console            also build the standalone console binary
#   ./build.sh --os linux --arch amd64
#   ./build.sh --docker myrepo/minio:1.0   build a container image (compiled inside Docker)
#   ./build.sh --docker myrepo/minio:1.0 --platforms linux/amd64,linux/arm64 --push
#                                   multi-arch image, pushed straight to the registry
#
# Run it from Git Bash / WSL / Linux / macOS.
#
# Why "go mod vendor" every time: minio/vendor holds a COPY of ../console
# (including the compiled UI). Without refreshing it, minio builds stale console code.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST="$ROOT/dist"

BUILD_UI=0
BUILD_MDS=0
BUILD_CONSOLE=0
DOCKER_TAG=""
DOCKER_PLATFORMS=""
DOCKER_PUSH=0
TARGET_OS="$(go env GOOS)"
TARGET_ARCH="$(go env GOARCH)"
RELEASE_PREFIX="${RELEASE_PREFIX:-RELEASE}"
# The global yarn shim on some machines is broken; npx always gets a working yarn 1.
YARN="${YARN:-npx --yes yarn@1.22.22}"

while [[ $# -gt 0 ]]; do
	case "$1" in
	--ui) BUILD_UI=1 ;;
	--mds) BUILD_MDS=1; BUILD_UI=1 ;;
	--console) BUILD_CONSOLE=1 ;;
	--os) TARGET_OS="$2"; shift ;;
	--arch) TARGET_ARCH="$2"; shift ;;
	--docker) DOCKER_TAG="$2"; shift ;;
	--platforms) DOCKER_PLATFORMS="$2"; shift ;;
	--push) DOCKER_PUSH=1 ;;
	-h | --help) sed -n '2,18p' "$0"; exit 0 ;;
	*) echo "unknown option: $1" >&2; exit 1 ;;
	esac
	shift
done

step() { printf '\n==> %s\n' "$*"; }

# ---------------------------------------------------------------- version info
# Version = commit time (UTC, RFC3339), the format MinIO expects.
if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
	COMMIT_ID="$(git -C "$ROOT" rev-parse HEAD)"
	VERSION="$(TZ=UTC git -C "$ROOT" log -1 --format=%cd --date=format-local:%Y-%m-%dT%H:%M:%SZ)"
	if [[ -n "$(git -C "$ROOT" status --porcelain)" ]]; then
		echo "WARNING: uncommitted changes - the version stamp points at the last commit."
	fi
else
	COMMIT_ID="unknown-commit"
	VERSION="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
fi
RELEASE_TAG="${RELEASE_PREFIX}.${VERSION//:/-}"
COPYRIGHT_YEAR="${VERSION:0:4}"

LDFLAGS="-s -w \
 -X github.com/minio/minio/cmd.Version=${VERSION} \
 -X github.com/minio/minio/cmd.ReleaseTag=${RELEASE_TAG} \
 -X github.com/minio/minio/cmd.CommitID=${COMMIT_ID} \
 -X github.com/minio/minio/cmd.ShortCommitID=${COMMIT_ID:0:12} \
 -X github.com/minio/minio/cmd.CopyrightYear=${COPYRIGHT_YEAR}"

echo "version: ${RELEASE_TAG}  commit: ${COMMIT_ID:0:12}  target: ${TARGET_OS}/${TARGET_ARCH}"

# ---------------------------------------------------------------- 1. web UI
MDS="$ROOT/console/portal-ui/third_party/mds"
if [[ $BUILD_MDS -eq 1 ]]; then
	step "Building design system (third_party/mds/src -> dist/)"
	(
		cd "$MDS"
		$YARN install --frozen-lockfile --ignore-scripts --network-timeout 600000
		$YARN build
	)
	# Its build tools include React: if they stay, yarn copies them into the console
	# together with mds, and two Reacts in one page break it ("useContext" of null).
	rm -rf "$MDS/node_modules"
fi

if [[ $BUILD_UI -eq 1 ]]; then
	step "Building console web UI (console/portal-ui -> build/)"
	(
		cd "$ROOT/console/portal-ui"
		# mds is a "file:" dependency: yarn does not re-copy it when third_party/mds
		# changes, so drop the installed copy to always pick up the current one.
		rm -rf node_modules/mds
		$YARN install --frozen-lockfile --check-files --network-timeout 600000
		rm -rf node_modules/mds/node_modules # see the note on mds above
		NODE_OPTIONS=--openssl-legacy-provider $YARN build
	)
fi

# ---------------------------------------------------------------- 2. vendor
step "Refreshing vendored dependencies (copies ../console into minio/vendor)"
(cd "$ROOT/console" && go mod vendor)
(cd "$ROOT/minio" && go mod vendor)

# ---------------------------------------------------------------- 3a. docker
if [[ -n "$DOCKER_TAG" ]]; then
	step "Building container image ${DOCKER_TAG}"
	BUILD_ARGS=(-f "$ROOT/Dockerfile"
		--build-arg VERSION="$VERSION"
		--build-arg RELEASE_TAG="$RELEASE_TAG"
		--build-arg COMMIT_ID="$COMMIT_ID"
		-t "$DOCKER_TAG")
	if [[ -n "$DOCKER_PLATFORMS" || $DOCKER_PUSH -eq 1 ]]; then
		# Multi-arch images cannot be loaded into the local daemon: buildx pushes them.
		[[ $DOCKER_PUSH -eq 1 ]] || { echo "--platforms needs --push" >&2; exit 1; }
		docker buildx build "${BUILD_ARGS[@]}" --platform "${DOCKER_PLATFORMS:-linux/amd64}" --push "$ROOT"
		echo; echo "Pushed ${DOCKER_TAG} (${DOCKER_PLATFORMS:-linux/amd64})"
		exit 0
	fi
	docker build "${BUILD_ARGS[@]}" "$ROOT"
	echo
	echo "Run it:  docker run -p 9000:9000 -p 9001:9001 -v minio-data:/data ${DOCKER_TAG}"
	exit 0
fi

# ---------------------------------------------------------------- 3b. binaries
EXT=""
[[ "$TARGET_OS" == "windows" ]] && EXT=".exe"
mkdir -p "$DIST"

step "Building minio"
(
	cd "$ROOT/minio"
	CGO_ENABLED=0 GOOS="$TARGET_OS" GOARCH="$TARGET_ARCH" GOFLAGS=-mod=vendor \
		go build -tags kqueue -trimpath -ldflags "$LDFLAGS" \
		-o "$DIST/minio-${TARGET_OS}-${TARGET_ARCH}${EXT}" .
)

if [[ $BUILD_CONSOLE -eq 1 ]]; then
	step "Building standalone console"
	(
		cd "$ROOT/console"
		CGO_ENABLED=0 GOOS="$TARGET_OS" GOARCH="$TARGET_ARCH" GOFLAGS=-mod=vendor \
			go build -tags kqueue -trimpath -ldflags "-s -w" \
			-o "$DIST/console-${TARGET_OS}-${TARGET_ARCH}${EXT}" ./cmd/console
	)
fi

step "Done"
ls -lh "$DIST"
echo
echo "Run it:  $DIST/minio-${TARGET_OS}-${TARGET_ARCH}${EXT} server <data-dir> --console-address :9001"
