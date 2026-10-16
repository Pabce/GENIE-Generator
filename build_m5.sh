#!/usr/bin/env bash
# Incremental build; rerunning retains completed objects. Logs are timestamped.
set -eo pipefail
cd /Users/pbarham/opt/genie-dev
source ./setup_m5.sh
mkdir -p build/m5 bin lib
for name in libPythia6.dylib libEGPythia6.dylib; do
  test -f "$TPYTHIA6/lib/$name"
  if [ ! -e "lib/$name" ] && [ ! -L "lib/$name" ]; then
    ln -s "$TPYTHIA6/lib/$name" "lib/$name"
  fi
done
if [ ! -f src/make/Make.config ] || [ "${1:-}" = --configure ]; then
  ./configure --prefix="$GENIE/build/m5/install" --with-compiler=clang \
    --disable-lhapdf5 --enable-lhapdf6 --enable-pythia6 \
    --with-pythia6-lib="$TPYTHIA6/lib" \
    --with-lhapdf6-inc=/opt/homebrew/opt/lhapdf/include \
    --with-lhapdf6-lib=/opt/homebrew/opt/lhapdf/lib \
    --with-libxml2-inc=/opt/homebrew/opt/libxml2/include/libxml2 \
    --with-libxml2-lib=/opt/homebrew/opt/libxml2/lib \
    --with-log4cpp-inc=/opt/homebrew/opt/log4cpp/include \
    --with-log4cpp-lib=/opt/homebrew/opt/log4cpp/lib \
    2>&1 | tee "build/m5/configure-$(date +%Y%m%d-%H%M%S).log"
fi
make -j"${GENIE_BUILD_JOBS:-12}" 2>&1 | tee "build/m5/build-$(date +%Y%m%d-%H%M%S).log"
