#!/usr/bin/env bash
#
# Builds self contained ffmpeg and ffprobe executables for macOS.
#
# Every third party dependency is compiled from source as a static library and
# linked into the executables, so the result only depends on the libraries that
# ship with macOS itself.
#
# Usage: ./build.sh [options]
#   -j, --jobs N     parallel compile jobs (default: number of CPU cores)
#   -p, --package    also build the release archive in dist/
#   -c, --clean      remove build/, install/, log/ and dist/ before starting
#       --only STEP  build a single step (see --list)
#       --list       print the build steps in order and exit
#       --verbose    stream the per step output instead of writing it to log/
#       --no-verify  skip the post build sanity checks
#   -h, --help       show this help

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

# build tools first, then the libraries in dependency order, ffmpeg last
STEPS=(nasm pkg-config cmake zlib openssl lame libogg libvorbis opus \
       x264 x265 libvpx freetype harfbuzz fribidi libass ffmpeg)

PACKAGE=0
VERIFY=1
ONLY=""
VERBOSE=0

usage() { awk 'NR > 2 { if (!/^#/) exit; sub(/^# ?/, ""); print }' "$0"; }

while (( $# > 0 )); do
    case "$1" in
        -j|--jobs)      BUILD_JOBS="$2"; shift 2 ;;
        -j*)            BUILD_JOBS="${1#-j}"; shift ;;
        -p|--package)   PACKAGE=1; shift ;;
        -c|--clean)     "${PROJECT_ROOT}/scripts/clean.sh"; shift ;;
        --only)         ONLY="$2"; shift 2 ;;
        --list)         printf '%s\n' "${STEPS[@]}"; exit 0 ;;
        --verbose)      VERBOSE=1; shift ;;
        --no-verify)    VERIFY=0; shift ;;
        -h|--help)      usage; exit 0 ;;
        *)              die "unknown option: $1 (see --help)" ;;
    esac
done

export BUILD_JOBS VERBOSE
[[ "${BUILD_JOBS}" =~ ^[0-9]+$ ]] || die "--jobs expects a number, got '${BUILD_JOBS}'"

if [[ -n "${ONLY}" ]]; then
    case " ${STEPS[*]} " in
        *" ${ONLY} "*) STEPS=("${ONLY}") ;;
        *) die "unknown step '${ONLY}' (see --list)" ;;
    esac
fi

# run_step <name>
# Runs scripts/build-<name>.sh, capturing its output in log/<name>.log unless
# --verbose was given. On failure the tail of that log is printed.
run_step() {
    local name=$1 script="${PROJECT_ROOT}/scripts/build-$1.sh" start log
    start=$(date +%s)
    log="${LOG_DIR}/${name}.log"
    section "build ${name}"
    if (( VERBOSE )); then
        "$script" || die "step '${name}' failed"
    else
        if ! "$script" >"${log}" 2>&1; then
            log_error "step '${name}' failed - last 60 lines of ${log}:"
            tail -n 60 "${log}" >&2
            die "step '${name}' failed"
        fi
    fi
    log_info "build ${name} finished in $(( $(date +%s) - start ))s"
}

section "environment"
log_info "project          : ${PROJECT_ROOT}"
log_info "architecture     : ${TARGET_ARCH}"
log_info "macOS            : $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
log_info "deployment target: ${MACOSX_DEPLOYMENT_TARGET}"
log_info "compiler         : $(clang --version | head -n 1)"
log_info "jobs             : ${BUILD_JOBS}"
log_info "ffmpeg           : ${FFMPEG_VERSION}"

section "prerequisites"
# Xcode command line tools plus the tools that ship with macOS are all that is
# required; nasm, pkg-config and cmake are built by the first steps.
command -v xcrun >/dev/null 2>&1 || die "Xcode command line tools are missing - run 'xcode-select --install'"
xcrun --find clang >/dev/null 2>&1 || die "no C compiler found - run 'xcode-select --install'"
require_cmd curl tar make perl
log_info "compiler         : $(xcrun --find clang)"
log_info "make             : $(command -v make)"

BUILD_START=$(date +%s)
for step in "${STEPS[@]}"; do
    run_step "${step}"
done

if (( VERIFY )) && [[ -z "${ONLY}" || "${ONLY}" == ffmpeg ]]; then
    section "verify"
    "${PROJECT_ROOT}/scripts/verify-static.sh"
fi

if (( PACKAGE )); then
    section "package"
    "${PROJECT_ROOT}/scripts/package.sh"
fi

section "done"
log_info "total build time: $(( $(date +%s) - BUILD_START ))s"
log_info "binaries: ${INSTALL_DIR}/bin"
