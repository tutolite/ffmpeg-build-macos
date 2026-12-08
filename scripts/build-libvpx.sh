#!/usr/bin/env bash
# libvpx - VP8/VP9 encoder and decoder.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step libvpx "${LIBVPX_VERSION}"
download "${URL_LIBVPX}" "libvpx-${LIBVPX_VERSION}.tar.gz"
unpack "libvpx-${LIBVPX_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

# The target is always spelled out. libvpx' auto detection parses the Darwin
# kernel version out of `gcc -dumpmachine` and only knows the values darwin10 to
# darwin23; on anything newer it silently falls back to 'generic-gnu', which
# disables every SIMD path. darwin23 (macOS 14) is the newest supported entry and
# is a superset of what we need, so newer kernels are clamped to it.
darwin_major=$(uname -r | cut -d. -f1)
(( darwin_major > 23 )) && darwin_major=23
(( darwin_major < 20 )) && darwin_major=20

case "${TARGET_ARCH}" in
    arm64|x86_64) target="${TARGET_ARCH}-darwin${darwin_major}-gcc" ;;
    *)            die "unsupported architecture for libvpx: ${TARGET_ARCH}" ;;
esac
log_info "libvpx target: ${target}"

./configure --prefix="${INSTALL_DIR}" --target="${target}" \
    --disable-shared --enable-static \
    --disable-examples --disable-tools --disable-docs --disable-unit-tests \
    --disable-webm-io --enable-vp9-highbitdepth
make -j"${BUILD_JOBS}"
make install

finish_step
