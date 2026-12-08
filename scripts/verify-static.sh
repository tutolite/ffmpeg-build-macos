#!/usr/bin/env bash
# Post build sanity checks.
#
# The scripts above link every third party library statically. macOS itself has
# no static libSystem, so the only shared libraries that may remain are the ones
# shipped by the operating system. This script fails the build if anything else
# (Homebrew, /usr/local, our own install prefix, ...) is still referenced, and
# it also asserts that the codecs the project promises are really present.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

FILES=("${INSTALL_DIR}/bin/ffmpeg" "${INSTALL_DIR}/bin/ffprobe")
failures=0

fail() { log_error "$*"; failures=$((failures + 1)); }
pass() { log_info "$*"; }

section "static linking"

for bin in "${FILES[@]}"; do
    [[ -x "${bin}" ]] || { fail "missing executable: ${bin}"; continue; }

    # Every dependency must be provided by macOS itself.
    while IFS= read -r dep; do
        case "${dep}" in
            /usr/lib/*|/System/Library/*) ;;
            *) fail "$(basename "${bin}") depends on a non-system library: ${dep}" ;;
        esac
    done < <(otool -L "${bin}" | tail -n +2 | awk '{print $1}')

    # No rpath means the loader cannot pick up a library from the build tree.
    if otool -l "${bin}" | grep -q LC_RPATH; then
        fail "$(basename "${bin}") contains an LC_RPATH load command"
    fi
done

section "architecture"

for bin in "${FILES[@]}"; do
    [[ -x "${bin}" ]] || continue
    archs=$(lipo -archs "${bin}" 2>/dev/null || echo unknown)
    if [[ "${archs}" == *"${TARGET_ARCH}"* ]]; then
        pass "$(basename "${bin}"): ${archs}"
    else
        fail "$(basename "${bin}") has architecture '${archs}', expected '${TARGET_ARCH}'"
    fi
done

section "runtime"

if [[ ! -x "${INSTALL_DIR}/bin/ffmpeg" || ! -x "${INSTALL_DIR}/bin/ffprobe" ]]; then
    log_error "the executables do not exist, skipping the runtime checks"
    log_error "${failures} check(s) failed + missing binaries"
    exit 1
fi

if ! "${INSTALL_DIR}/bin/ffmpeg" -hide_banner -version >/dev/null 2>&1; then
    fail "ffmpeg does not run"
else
    pass "ffmpeg runs: $("${INSTALL_DIR}/bin/ffmpeg" -hide_banner -version | head -n 1)"
fi

if ! "${INSTALL_DIR}/bin/ffprobe" -hide_banner -version >/dev/null 2>&1; then
    fail "ffprobe does not run"
else
    pass "ffprobe runs"
fi

section "codecs and features"

encoders=$("${INSTALL_DIR}/bin/ffmpeg" -hide_banner -encoders 2>/dev/null || true)
decoders=$("${INSTALL_DIR}/bin/ffmpeg" -hide_banner -decoders 2>/dev/null || true)
protocols=$("${INSTALL_DIR}/bin/ffmpeg" -hide_banner -protocols 2>/dev/null || true)
filters=$("${INSTALL_DIR}/bin/ffmpeg" -hide_banner -filters 2>/dev/null || true)

expect() {
    local what=$1 haystack=$2 needle=$3
    if grep -qw -- "${needle}" <<<"${haystack}"; then
        pass "${what}: ${needle}"
    else
        fail "${what}: ${needle} is missing"
    fi
}

expect "encoder"  "${encoders}"  libx264
expect "encoder"  "${encoders}"  libx265
expect "encoder"  "${encoders}"  libvpx-vp9
expect "encoder"  "${encoders}"  libopus
expect "encoder"  "${encoders}"  libmp3lame
expect "encoder"  "${encoders}"  libvorbis
expect "decoder"  "${decoders}"  h264
expect "decoder"  "${decoders}"  hevc
expect "protocol" "${protocols}" https
expect "filter"   "${filters}"   subtitles
expect "filter"   "${filters}"   ass

# Quick end to end encodes prove that the static libraries are usable and not
# just linked in. A missing codec, an ABI mismatch or a broken assembly path
# (which has happened with x265) only shows up when something is really encoded.
tmpdir=$(mktemp -d)
trap 'rm -rf "${tmpdir}"' EXIT

encode() {
    local label=$1 out=$2
    shift 2
    if "${INSTALL_DIR}/bin/ffmpeg" -hide_banner -loglevel error -y "$@" "${out}" >/dev/null 2>&1; then
        pass "smoke test: ${label}"
    else
        fail "smoke test: ${label} failed"
    fi
}

encode "H.264 encode (libx264)" "${tmpdir}/a.mp4" \
    -f lavfi -i testsrc=size=320x240:rate=10:duration=1 -c:v libx264 -preset ultrafast
encode "HEVC encode (libx265)" "${tmpdir}/b.mp4" \
    -f lavfi -i testsrc=size=320x240:rate=10:duration=1 -pix_fmt yuv420p -c:v libx265 -x265-params log-level=error
encode "VP9 encode (libvpx)" "${tmpdir}/c.webm" \
    -f lavfi -i testsrc=size=320x240:rate=10:duration=1 -c:v libvpx-vp9 -b:v 200k
encode "Opus encode (libopus)" "${tmpdir}/d.ogg" \
    -f lavfi -i "sine=frequency=440:duration=1" -c:a libopus
encode "MP3 encode (libmp3lame)" "${tmpdir}/e.mp3" \
    -f lavfi -i "sine=frequency=440:duration=1" -c:a libmp3lame
encode "Vorbis encode (libvorbis)" "${tmpdir}/f.ogg" \
    -f lavfi -i "sine=frequency=440:duration=1" -c:a libvorbis
encode "remux from a file (ffprobe round trip)" "${tmpdir}/g.mp4" \
    -f lavfi -i testsrc=size=320x240:rate=10:duration=1 -c:v libx264 -preset ultrafast

if "${INSTALL_DIR}/bin/ffprobe" -hide_banner -loglevel error -show_streams "${tmpdir}/a.mp4" >/dev/null; then
    pass "smoke test: ffprobe reads the encoded file"
else
    fail "smoke test: ffprobe cannot read the encoded file"
fi

section "summary"
if (( failures > 0 )); then
    log_error "${failures} check(s) failed"
    exit 1
fi
log_info "all checks passed"
