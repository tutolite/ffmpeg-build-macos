#!/usr/bin/env bash
# pkg-config - resolves the .pc files of the static libraries during the FFmpeg
# configure run. macOS does not ship pkg-config, and the build must not depend
# on Homebrew, so it is compiled here (bundled glib, no other dependencies).
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step pkg-config "${PKG_CONFIG_VERSION}"
download "${URL_PKG_CONFIG}" "pkg-config-${PKG_CONFIG_VERSION}.tar.gz"
unpack "pkg-config-${PKG_CONFIG_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

# The bundled glib (2.40, from 2013) predates clang's -Wint-conversion and
# -Wincompatible-function-pointer-types defaults, which are errors since
# Xcode 12/14. Downgrade them for this step only.
STEP_CFLAGS="${CFLAGS} -Wno-int-conversion -Wno-incompatible-function-pointer-types"

CFLAGS="${STEP_CFLAGS}" ./configure --prefix="${INSTALL_DIR}" \
    --with-internal-glib \
    --with-pc-path="${INSTALL_DIR}/lib/pkgconfig:${INSTALL_DIR}/share/pkgconfig" \
    --disable-host-tool
make -j"${BUILD_JOBS}" CFLAGS="${STEP_CFLAGS}"
make install

finish_step
