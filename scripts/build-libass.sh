#!/usr/bin/env bash
# libass - SRT/SSA/ASS subtitle rendering used by the subtitles and ass
# filters. Built without fontconfig, so no system font database has to exist at
# runtime. HarfBuzz is picked up from the static prefix through pkg-config and
# ends up in the Requires line of libass.pc; that is also how it reaches the
# ffmpeg link line, since FFmpeg has no configure flag for it.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step libass "${LIBASS_VERSION}"
[[ -f "${INSTALL_DIR}/lib/pkgconfig/freetype2.pc" ]] || die "freetype must be built first"
[[ -f "${INSTALL_DIR}/lib/pkgconfig/fribidi.pc" ]]   || die "fribidi must be built first"
download "${URL_LIBASS}" "libass-${LIBASS_VERSION}.tar.xz"
unpack "libass-${LIBASS_VERSION}.tar.xz"
cd "${UNPACKED_DIR}"

# HarfBuzz is only picked up through pkg-config, and PKG_CONFIG_PATH points at
# ${INSTALL_DIR} exclusively, so it cannot leak in from the host.
./configure --prefix="${INSTALL_DIR}" \
    --disable-shared --enable-static \
    --disable-fontconfig

strip_build_flag -force_cpusubtype_ALL

make -j"${BUILD_JOBS}"
make install

finish_step
