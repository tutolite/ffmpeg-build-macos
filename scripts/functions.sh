#!/usr/bin/env bash
# Shared helpers for the build scripts in this repository.
#
# Every script sources this file, so it must stay side-effect free apart from
# creating the workspace directories and exporting the environment that the
# upstream build systems rely on. All scripts are safe to run standalone from
# any working directory.

# ---------------------------------------------------------------------------
# workspace layout
# ---------------------------------------------------------------------------
PROJECT_ROOT="${PROJECT_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

SOURCE_DIR="${SOURCE_DIR:-${PROJECT_ROOT}/sources}"   # downloaded tarballs (git ignored)
BUILD_DIR="${BUILD_DIR:-${PROJECT_ROOT}/build}"       # unpacked sources and object files
INSTALL_DIR="${INSTALL_DIR:-${PROJECT_ROOT}/install}" # prefix of the static libraries
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/log}"             # per step build logs
RELEASE_DIR="${RELEASE_DIR:-${PROJECT_ROOT}/dist}"          # release archives

# Names are deliberately prefixed: upstream build systems use ARCH, JOBS and
# DIST_DIR themselves, so exporting those would silently break their install
# paths (libvpx does exactly that).
TARGET_ARCH="${TARGET_ARCH:-$(uname -m)}"
BUILD_JOBS="${BUILD_JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 4)}"

# Oldest macOS release the produced binaries should run on. arm64 machines
# require at least 11.0, so a single default covers both supported targets.
MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-11.0}"

export PROJECT_ROOT SOURCE_DIR BUILD_DIR INSTALL_DIR LOG_DIR RELEASE_DIR
export TARGET_ARCH BUILD_JOBS MACOSX_DEPLOYMENT_TARGET
export PATH="${INSTALL_DIR}/bin:${PATH}"
export PKG_CONFIG_PATH="${INSTALL_DIR}/lib/pkgconfig:${INSTALL_DIR}/share/pkgconfig:${PKG_CONFIG_PATH:-}"

# Keep the global compiler flags identical for every dependency so that a later
# `pkg-config --static` invocation in the ffmpeg step resolves to the libraries
# that were built here and not to something installed by Homebrew.
export CFLAGS="${CFLAGS:--O2 -fPIC -mmacosx-version-min=${MACOSX_DEPLOYMENT_TARGET}}"
export CXXFLAGS="${CXXFLAGS:-${CFLAGS}}"
export CPPFLAGS="${CPPFLAGS:--I${INSTALL_DIR}/include}"
export LDFLAGS="${LDFLAGS:--L${INSTALL_DIR}/lib -mmacosx-version-min=${MACOSX_DEPLOYMENT_TARGET}}"

mkdir -p "${SOURCE_DIR}" "${BUILD_DIR}" "${INSTALL_DIR}" "${LOG_DIR}"

STAMP_DIR="${BUILD_DIR}/.stamps"

# ---------------------------------------------------------------------------
# logging
# ---------------------------------------------------------------------------
if [[ -t 1 ]] && [[ -z "${NO_COLOR:-}" ]]; then
    C_RESET=$'\033[0m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'; C_BOLD=$'\033[1m'
else
    C_RESET=''; C_GREEN=''; C_YELLOW=''; C_RED=''; C_BOLD=''
fi

log_info()  { printf '%s[ info]%s %s\n' "${C_GREEN}"  "${C_RESET}" "$*"; }
log_warn()  { printf '%s[warn]%s %s\n' "${C_YELLOW}" "${C_RESET}" "$*" >&2; }
log_error() { printf '%s[error]%s %s\n' "${C_RED}"   "${C_RESET}" "$*" >&2; }
section()   { printf '\n%s==> %s%s\n' "${C_BOLD}" "$*" "${C_RESET}"; }
die()       { log_error "$*"; exit 1; }

# ---------------------------------------------------------------------------
# small utilities
# ---------------------------------------------------------------------------
have_cmd() { command -v "$1" >/dev/null 2>&1; }

require_cmd() {
    local missing=()
    for cmd in "$@"; do
        have_cmd "${cmd}" || missing+=("${cmd}")
    done
    if (( ${#missing[@]} > 0 )); then
        die "missing required command(s): ${missing[*]} - see the prerequisites section in README.md"
    fi
}

# download <url> <filename>
# Stores the archive in SOURCE_DIR and skips the transfer when it already exists.
download() {
    local url=$1 name=$2 dest="${SOURCE_DIR}/$2"
    if [[ -s "${dest}" ]]; then
        log_info "using cached ${name}"
        return 0
    fi
    log_info "downloading ${url}"
    # --show-error keeps failures visible in the logs while --silent suppresses
    # the progress meter, which would otherwise dominate them.
    curl --silent --show-error --fail --location --retry 3 --retry-delay 2 \
        --connect-timeout 20 --output "${dest}.part" "${url}" || {
        rm -f "${dest}.part"
        die "failed to download ${url}"
    }
    mv "${dest}.part" "${dest}"
}

# unpack <archive>
# Extracts the archive below BUILD_DIR and sets UNPACKED_DIR to the top level
# directory that was created.
unpack() {
    local archive="${SOURCE_DIR}/$1" dir
    [[ -f "${archive}" ]] || die "archive not found: ${archive}"
    dir=$(tar -tf "${archive}" | head -n 1 | cut -d/ -f1)
    [[ -n "${dir}" ]] || die "cannot determine top level directory of ${archive}"
    [[ -d "${BUILD_DIR}/${dir}" ]] && rm -rf "${BUILD_DIR:?}/${dir}"
    tar -xf "${archive}" -C "${BUILD_DIR}" || die "failed to unpack ${archive}"
    [[ -d "${BUILD_DIR}/${dir}" ]] || die "unexpected archive layout in ${archive}"
    UNPACKED_DIR="${BUILD_DIR}/${dir}"
    log_info "unpacked to ${UNPACKED_DIR}"
}

# ---------------------------------------------------------------------------
# step bookkeeping - keeps the build incremental and resumable
# ---------------------------------------------------------------------------
# begin_step <name> <version>
begin_step() {
    local name=$1 version=$2
    STEP_STAMP="${STAMP_DIR}/${name}-${version}.ok"
    if [[ -f "${STEP_STAMP}" ]]; then
        log_info "${name} ${version} already built, skipping (delete ${STEP_STAMP} to rebuild)"
        exit 0
    fi
}

finish_step() {
    mkdir -p "${STAMP_DIR}"
    touch "${STEP_STAMP}"
    log_info "stamp written: ${STEP_STAMP}"
}

# fresh_copy <directory-name>
# Removes a previous unpack of the same source so a rerun never mixes objects.
fresh_copy() {
    local dir="${BUILD_DIR}/$1"
    [[ -d "${dir}" ]] && rm -rf "${dir}"
    mkdir -p "${BUILD_DIR}"
}

# strip_build_flag <flag>
# Removes a flag from all generated build files below the current directory.
# Needed for old autotools projects that pass linker flags which current Xcode
# toolchains reject (e.g. -force_cpusubtype_ALL).
strip_build_flag() {
    local flag=$1 file
    [[ -n "${flag}" ]] || return 0
    while IFS= read -r file; do
        sed -i '' "s| *${flag}||g" "${file}"
    done < <(grep -rl -- "${flag}" . || true)
}

# cmake_flags - common flags for dependencies that use CMake
cmake_common_flags() {
    echo "-DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}" \
         "-DCMAKE_BUILD_TYPE=Release" \
         "-DCMAKE_OSX_ARCHITECTURES=${TARGET_ARCH}" \
         "-DCMAKE_OSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET}"
}
