#!/usr/bin/env bash
# x264 - H.264 encoder. GPL, therefore the release binaries are GPL as well.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step x264 "${X264_VERSION}"
require_cmd nasm
download "${URL_X264}" "x264-${X264_VERSION}.tar.gz"
unpack "x264-${X264_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" \
    --enable-static --disable-shared \
    --disable-cli --enable-pic
make -j"${BUILD_JOBS}"
make install

finish_step
