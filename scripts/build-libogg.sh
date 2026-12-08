#!/usr/bin/env bash
# libogg - container library required by libvorbis.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step libogg "${LIBOGG_VERSION}"
download "${URL_LIBOGG}" "libogg-${LIBOGG_VERSION}.tar.gz"
unpack "libogg-${LIBOGG_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" --disable-shared --enable-static
make -j"${BUILD_JOBS}"
make install

finish_step
