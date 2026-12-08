#!/usr/bin/env bash
# GNU FriBidi - bidirectional text support for subtitles.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step fribidi "${FRIBIDI_VERSION}"
download "${URL_FRIBIDI}" "fribidi-${FRIBIDI_VERSION}.tar.xz"
unpack "fribidi-${FRIBIDI_VERSION}.tar.xz"
cd "${UNPACKED_DIR}"

./configure --prefix="${INSTALL_DIR}" --disable-shared --enable-static --disable-docs
make -j"${BUILD_JOBS}"
make install

finish_step
