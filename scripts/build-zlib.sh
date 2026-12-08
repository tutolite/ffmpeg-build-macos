#!/usr/bin/env bash
# zlib - compression used by the PNG/ID3/mov demuxers and by OpenSSL.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step zlib "${ZLIB_VERSION}"
download "${URL_ZLIB}" "zlib-${ZLIB_VERSION}.tar.gz"
unpack "zlib-${ZLIB_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" --static
make -j"${BUILD_JOBS}"
make install

finish_step
