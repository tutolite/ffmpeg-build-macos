#!/usr/bin/env bash
# CMake - build system of x265 and libass. Bootstrap from source so that no
# pre-installed cmake is required on the machine.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step cmake "${CMAKE_VERSION}"
download "${URL_CMAKE}" "cmake-${CMAKE_VERSION}.tar.gz"
unpack "cmake-${CMAKE_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

# cmake bootstraps itself with its bundled copy of zlib, whose zutil.h defines
# a `fdopen` macro on macOS when stdio.h has already declared the function. The
# SDK declaration is then mangled by the preprocessor and the build fails with
# "expected identifier or '('". Defining the macro in advance keeps zutil.h from
# redefining it; the bundled zlib is only used inside cmake itself.
STEP_CFLAGS="${CFLAGS} -Dfdopen=fdopen"

CFLAGS="${STEP_CFLAGS}" ./bootstrap --prefix="${INSTALL_DIR}" --parallel="${BUILD_JOBS}" --no-debugger
make -j"${BUILD_JOBS}"
make install

finish_step
