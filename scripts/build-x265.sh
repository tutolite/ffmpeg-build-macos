#!/usr/bin/env bash
# x265 - HEVC encoder. GPL, therefore the release binaries are GPL as well.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step x265 "${X265_VERSION}"

# The version comes from scripts/versions.sh and needs no special handling.
# Note that x265 has broken the FFmpeg wrapper before (the multi-layer output
# API around X265_BUILD 210), which is invisible at link time and only shows up
# on the first encoded frame - scripts/verify-static.sh encodes a one second
# HEVC clip, so an ABI mismatch fails the build instead of reaching a release.
require_cmd cmake nasm
download "${URL_X265}" "x265_${X265_VERSION}.tar.gz"
unpack "x265_${X265_VERSION}.tar.gz"
src="${UNPACKED_DIR}/source"

# out of tree build keeps the extracted source pristine
build="${UNPACKED_DIR}/build"
mkdir -p "${build}"
cd "${build}"
# shellcheck disable=SC2046
cmake -G "Unix Makefiles" \
    $(cmake_common_flags) \
    -DENABLE_SHARED=OFF \
    -DENABLE_CLI=OFF \
    -DENABLE_ASSEMBLY=ON \
    -DEXPORT_C_API=ON \
    "${src}"
make -j"${BUILD_JOBS}"
make install

finish_step
