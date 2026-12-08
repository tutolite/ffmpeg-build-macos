#!/usr/bin/env bash
# libopus - Opus audio encoder/decoder.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step opus "${OPUS_VERSION}"
download "${URL_OPUS}" "opus-${OPUS_VERSION}.tar.gz"
unpack "opus-${OPUS_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" \
    --disable-shared --enable-static \
    --disable-doc --disable-extra-programs
make -j"${BUILD_JOBS}"
make install

finish_step
