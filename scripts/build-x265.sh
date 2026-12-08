#!/usr/bin/env bash
# x265 - HEVC encoder. GPL, therefore the release binaries are GPL as well.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step x265 "${X265_VERSION}"

# x265 3.6 is pinned on purpose: since 4.0 the release bumps X265_BUILD to 215
# (>= 210), which makes FFmpeg's libx265 wrapper switch to the multi-layer
# output API. x265 4.x does not implement it - x265_encoder_encode still takes a
# single x265_picture* - so FFmpeg writes the layer pointer array into the
# picture struct and crashes while dereferencing the result. 3.6 reports
# X265_BUILD 209 and uses the single picture path FFmpeg expects.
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
