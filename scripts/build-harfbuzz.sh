#!/usr/bin/env bash
# HarfBuzz - text shaping. Required by libass since 0.17 for correct rendering
# of complex scripts (Arabic, Indic, ...) in subtitles.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step harfbuzz "${HARFBUZZ_VERSION}"
require_cmd cmake
[[ -f "${INSTALL_DIR}/lib/pkgconfig/freetype2.pc" ]] || die "freetype must be built first"
download "${URL_HARFBUZZ}" "harfbuzz-${HARFBUZZ_VERSION}.tar.xz"
unpack "harfbuzz-${HARFBUZZ_VERSION}.tar.xz"

# out of tree build; glib, icu, graphite2 and cairo are switched off on purpose
# so that no additional library has to be shipped.
build="${UNPACKED_DIR}/build"
mkdir -p "${build}"
cd "${build}"
# shellcheck disable=SC2046
cmake -G "Unix Makefiles" \
    $(cmake_common_flags) \
    -DBUILD_SHARED_LIBS=OFF \
    -DHB_BUILD_UTILS=OFF \
    -DHB_BUILD_SUBSET=OFF \
    -DHB_BUILD_TESTS=OFF \
    -DHB_HAVE_FREETYPE=ON \
    -DHB_HAVE_GLIB=OFF \
    -DHB_HAVE_ICU=OFF \
    -DHB_HAVE_GRAPHITE2=OFF \
    -DHB_HAVE_CAIRO=OFF \
    "${UNPACKED_DIR}"
make -j"${BUILD_JOBS}"
make install

finish_step
