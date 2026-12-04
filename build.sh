#!/bin/bash
# Builds the live USB image. Needs Docker (Colima works); takes an hour or more the first time and minutes after.
#   ./build.sh                 build everything from the latest FEZ release: results in the Docker volume fez-os-build, copied to out/
#   ./build.sh fez-rebuild     only rebuild FEZ, then repack
#   FEZ_TAG=v0.5.20 ./build.sh use that release of FEZ instead of the latest
#   FEZ_SRC=~/git/fez ./build.sh  use a local checkout of FEZ (uncommitted edits too), for trying a change before it is released
# The build lives in a Docker volume, not in this repository: Buildroot needs Linux and tens of gigabytes.
set -e
cd "$(dirname "$0")"
REPO=jonphilpott/fez
docker build -q -t fez-os-build . > /dev/null

# 1. Get FEZ's source into a scratch folder: a local checkout if FEZ_SRC is set, otherwise the release's tarball from GitHub.
SRC=$(mktemp -d); trap 'rm -rf "$SRC"' EXIT
if [ -n "$FEZ_SRC" ]; then
  (cd "$FEZ_SRC" && git ls-files -z -co --exclude-standard | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done \
    | COPYFILE_DISABLE=1 tar --no-xattrs --null -T - -cf -) | tar -xf - -C "$SRC"
  echo "FEZ source: $FEZ_SRC (local)"
else
  # github.com/OWNER/REPO/releases/latest redirects to .../releases/tag/vX.Y.Z; the last part of that address is the tag.
  TAG=${FEZ_TAG:-$(curl -fsSI "https://github.com/$REPO/releases/latest" | tr -d '\r' | awk 'tolower($1)=="location:" {n=split($2,p,"/"); print p[n]}')}
  [ -n "$TAG" ] || { echo "could not find the latest FEZ release"; exit 1; }
  echo "FEZ source: release $TAG"
  curl -fsSL "https://github.com/$REPO/archive/refs/tags/$TAG.tar.gz" | tar -xzf - -C "$SRC" --strip-components=1
fi

# 2. Copy it into the build volume, then build.
tar -cf - -C "$SRC" . | docker run --rm -i -v fez-os-build:/build fez-os-build sh -c 'rm -rf /build/fez-src && mkdir /build/fez-src && tar -xf - -C /build/fez-src'
docker run --rm -t -v fez-os-build:/build -v "$PWD":/fez:ro fez-os-build /fez/in-container.sh "$@"
mkdir -p out
docker run --rm -v fez-os-build:/build fez-os-build sh -c 'cat /build/out/images/bzImage' > out/bzImage
ls -l out
