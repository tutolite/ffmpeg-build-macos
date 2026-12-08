#!/usr/bin/env bash
# FreeType - font rasterizer required by libass (subtitles) and the
# drawtext filter.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step freetype "${FREETYPE_VERSION}"
download "${URL_FREETYPE}" "freetype-${FREETYPE_VERSION}.tar.xz"
unpack "freetype-${FREETYPE_VERSION}.tar.xz"
cd "${UNPACKED_DIR}"

# Only zlib is wired in; the other optional dependencies would pull in
# additional libraries we do not ship.
./configure --prefix="${INSTALL_DIR}" \
    --disable-shared --enable-static \
    --without-harfbuzz --without-brotli --without-bzip2 --without-png \
    --with-zlib=yes
make -j"${BUILD_JOBS}"
make install

finish_step
