#!/usr/bin/env bash
# Build the three images (fakeco-services:dev, fakeco-web:dev,) and save them to .build/fakeco-images.tar.gz,
# for a cluster without a registry (import it with `k3s ctr -n k8s.io images import`).
# DOCKER="sudo docker" when your user may not use the Docker socket.
# The services image carries the build's version, which every service and the load generator report as service.version: the git commit,
# with -dirty-<UTC time> when services/ has changes that are not committed. FAKECO_BUILD_VERSION=<version> sets it instead.
set -euo pipefail
cd "$(dirname "$0")/.."
DOCKER=${DOCKER:-docker}
now=$(date -u +%Y%m%dT%H%M%SZ)
if commit=$(git rev-parse --short HEAD 2>/dev/null); then
  [ -z "$(git status --porcelain -- services)" ] || commit="$commit-dirty-$now"
else
  commit="build-$now"   # not a git checkout
fi
VERSION=${FAKECO_BUILD_VERSION:-$commit}
python3 scripts/render_services.py
$DOCKER build -q -t fakeco-services:dev --build-arg FAKECO_BUILD_VERSION="$VERSION" services
$DOCKER build -q -t fakeco-web:dev web
mkdir -p .build
$DOCKER save fakeco-services:dev fakeco-web:dev | gzip -1 > .build/fakeco-images.tar.gz
ls -lh .build/fakeco-images.tar.gz
echo "service.version of this build: $VERSION"
