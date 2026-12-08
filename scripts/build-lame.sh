#!/usr/bin/env bash
# LAME - MP3 encoder (libmp3lame).
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step lame "${LAME_VERSION}"
download "${URL_LAME}" "lame-${LAME_VERSION}.tar.gz"
unpack "lame-${LAME_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" \
    --disable-shared --enable-static \
    --disable-frontend --disable-decoder
make -j"${BUILD_JOBS}"
make install

finish_step
