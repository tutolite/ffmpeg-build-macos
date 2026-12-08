#!/usr/bin/env bash
# Removes build artefacts. Pass --all to drop the downloaded sources as well.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"

rm -rf "${BUILD_DIR}" "${INSTALL_DIR}" "${LOG_DIR}" "${RELEASE_DIR}"
log_info "removed build/, install/, log/ and dist/"

if [[ "${1:-}" == "--all" ]]; then
    rm -rf "${SOURCE_DIR}"
    log_info "removed sources/"
fi
