#!/usr/bin/env bash
# OpenSSL - TLS backend for https, tls and rtmps protocols.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step openssl "${OPENSSL_VERSION}"
require_cmd perl
download "${URL_OPENSSL}" "openssl-${OPENSSL_VERSION}.tar.gz"
unpack "openssl-${OPENSSL_VERSION}.tar.gz"
cd "${UNPACKED_DIR}"

case "${TARGET_ARCH}" in
    arm64)  target="darwin64-arm64-cc" ;;
    x86_64) target="darwin64-x86_64-cc" ;;
    *)      die "unsupported architecture for OpenSSL: ${TARGET_ARCH}" ;;
esac

# no-shared keeps libcrypto.a/libssl.a self contained; install_sw skips the man
# pages which we never ship.
#
# openssldir is the macOS system location so HTTPS certificate verification
# works out of the box: OpenSSL then looks for the CA bundle in
# /etc/ssl/cert.pem, which Apple ships and updates. Pointing it at
# ${INSTALL_DIR}/ssl would bake a path into the binary that does not exist on
# the machine that downloads the release.
./Configure "${target}" no-shared no-tests no-legacy \
    --prefix="${INSTALL_DIR}" \
    --openssldir=/etc/ssl \
    --libdir=lib
make -j"${BUILD_JOBS}"
make install_sw

finish_step
