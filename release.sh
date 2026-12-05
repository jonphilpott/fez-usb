#!/bin/bash
# Builds the image from the latest FEZ release and publishes it, with the source archive when the system part changed.
#   ./release.sh [--source] [--dry-run]     the version is FEZ's: the image is named FEZ-usb-vX.Y.Z
# The source archive (legal.sh, 350 MB) is attached only when something that goes into the image or its sources changed since the last
# release that has one (documentation, release.sh, the QEMU test files and .gitignore do not count); --source forces it. SOURCE.txt on the image says to take the newest release that holds the archive.
set -e -o pipefail
cd "$(dirname "$0")"
FORCE=; DRY=
for a in "$@"; do case $a in --source) FORCE=1 ;; --dry-run) DRY=1 ;; *) echo "unknown option $a"; exit 2 ;; esac; done
[ -z "$(git status --porcelain)" ] || { echo "uncommitted changes: commit them first"; exit 1; }
TAG=$(curl -fsSI https://github.com/jonphilpott/fez/releases/latest | tr -d '\r' | awk 'tolower($1)=="location:" {n=split($2,p,"/"); print p[n]}')
V=${TAG#v}; echo "FEZ release: $TAG"
gh release view "$TAG" > /dev/null 2>&1 && { echo "this repository already has a release $TAG"; exit 1; }
SRC_TAG=
for t in $(git tag --list 'v*' --sort=-v:refname); do
  gh release view "$t" --json assets -q '.assets[].name' 2> /dev/null | grep -q '^FEZ-usb-source-' && { SRC_TAG=$t; break; }
done
WANT_SRC=1
[ -z "$FORCE" ] && [ -n "$SRC_TAG" ] && git diff --quiet "$SRC_TAG" HEAD -- . ':!SOURCE.txt' ':!README.md' ':!release.sh' ':!run-qemu.sh' ':!Dockerfile.qemu' ':!.gitignore' && WANT_SRC=
echo "source archive: ${WANT_SRC:-not needed (unchanged since $SRC_TAG)}"
[ -z "$DRY" ] || exit 0
FEZ_TAG=$TAG ./build.sh > dist-build.log 2>&1
./make-image.sh > /dev/null
mkdir -p dist; cp out/fez.img dist/FEZ-usb-v$V.img
(cd dist && rm -f FEZ-usb-v$V.zip && zip -q FEZ-usb-v$V.zip FEZ-usb-v$V.img) && rm dist/FEZ-usb-v$V.img
FILES=dist/FEZ-usb-v$V.zip
[ -z "$WANT_SRC" ] || { FEZ_TAG=$TAG ./legal.sh > /dev/null; cp out/FEZ-usb-source.tar.gz dist/FEZ-usb-source-v$V.tar.gz; FILES="$FILES dist/FEZ-usb-source-v$V.tar.gz"; }
git tag "$TAG"
git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push -q origin main "$TAG"      # log in to GitHub as gh does
gh release create "$TAG" --title "FEZ USB image $V" --notes "Live USB image built from FEZ $TAG: https://github.com/jonphilpott/fez/releases/tag/$TAG" $FILES
