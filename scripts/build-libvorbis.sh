#!/usr/bin/env bash
# libvorbis - Vorbis audio encoder/decoder (needs libogg in INSTALL_DIR).
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step libvorbis "${LIBVORBIS_VERSION}"
[[ -f "${INSTALL_DIR}/lib/pkgconfig/ogg.pc" ]] || die "libogg must be built first"
download "${URL_LIBVORBIS}" "libvorbis-${LIBVORBIS_VERSION}.tar.gz"
unpack "libvorbis-${LIBVORBIS_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" --disable-shared --enable-static --disable-docs

# configure adds the Mach-O flag -force_cpusubtype_ALL on Darwin; Xcode's
# linker dropped it years ago and fails with "ld: unknown options".
strip_build_flag -force_cpusubtype_ALL

make -j"${BUILD_JOBS}"
make install

finish_step
