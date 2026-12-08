#!/usr/bin/env bash
# nasm - assembler for the x86/x86_64 SIMD code in x264, x265, libvpx and
# FFmpeg itself. Installed into INSTALL_DIR/bin, which is prepended to PATH.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step nasm "${NASM_VERSION}"
download "${URL_NASM}" "nasm-${NASM_VERSION}.tar.gz"
unpack "nasm-${NASM_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

# release tarballs ship a pre-generated configure script
[[ -f configure ]] || ./autogen.sh
./configure --prefix="${INSTALL_DIR}"
make -j"${BUILD_JOBS}"
make install

finish_step
