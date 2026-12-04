#!/bin/sh
# Runs inside the build container (started by build.sh). Configures Buildroot with this tree and builds.
set -e
BR=/build/buildroot-2026.02.3
OUT=/build/out
BR_SHA256=65528a544f1e07c2f5ec487beca483bd380a6af8351a45f3649a19a0e8b63de2
# A new build volume has no Buildroot yet: download it, check it, and unpack it (via a scratch folder, so a cut-off run leaves nothing half done).
if [ ! -d "$BR" ]; then
  rm -rf /build/br-tmp && mkdir /build/br-tmp
  wget -q -O /build/br-tmp/br.tar.gz "https://buildroot.org/downloads/${BR##*/}.tar.gz"
  echo "$BR_SHA256  /build/br-tmp/br.tar.gz" | sha256sum -c -
  tar -xzf /build/br-tmp/br.tar.gz -C /build/br-tmp
  mv "/build/br-tmp/${BR##*/}" "$BR" && rm -rf /build/br-tmp
fi
make -C "$BR" O="$OUT" BR2_EXTERNAL=/fez fez_x86_64_defconfig
# FEZ is rebuilt from the fresh copy of the tree every time (it takes seconds); everything else is reused.
make -C "$OUT" FEZ_SRCDIR=/build/fez-src fez-dirclean
make -C "$OUT" FEZ_SRCDIR=/build/fez-src "$@"
