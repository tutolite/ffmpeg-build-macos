#!/usr/bin/env bash
# FFmpeg - links every static library built by the previous steps into the
# final ffmpeg/ffprobe executables.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

begin_step ffmpeg "${FFMPEG_VERSION}"

for pc in x264 x265 vpx opus vorbis freetype2 fribidi libass openssl zlib; do
    [[ -f "${INSTALL_DIR}/lib/pkgconfig/${pc}.pc" ]] || die "missing ${pc}.pc - build the dependencies first"
done

download "${URL_FFMPEG}" "ffmpeg-${FFMPEG_VERSION}.tar.xz"
unpack "ffmpeg-${FFMPEG_VERSION}.tar.xz"
cd "${UNPACKED_DIR}"

# Notes on the flags below:
#   --pkg-config-flags="--static"  makes configure honour Libs.private so the
#                                  static libraries are linked transitively.
#   --disable-autodetect           prevents Homebrew or the system from leaking
#                                  extra dynamic dependencies into the binary.
#   --enable-version3              x264/x265 are GPLv2-or-later; GPLv3 is the
#                                  variant that is compatible with the Apache
#                                  2.0 licensed OpenSSL.
CONFIGURE_FLAGS=(
    --prefix="${INSTALL_DIR}"
    --pkg-config-flags=--static
    --extra-cflags="-I${INSTALL_DIR}/include"
    --extra-ldflags="-L${INSTALL_DIR}/lib"
    --enable-static
    --disable-shared
    --disable-autodetect
    --disable-debug
    --disable-doc
    --disable-ffplay
    --enable-gpl
    --enable-version3
    --enable-iconv
    --enable-zlib
    --enable-openssl
    --enable-libx264
    --enable-libx265
    --enable-libvpx
    --enable-libopus
    --enable-libmp3lame
    --enable-libvorbis
    --enable-libfreetype
    --enable-libfribidi
    --enable-libass
    --enable-videotoolbox
    --enable-audiotoolbox
    --enable-hardcoded-tables
    --extra-version="macos-${TARGET_ARCH}"
)

log_info "configure ${CONFIGURE_FLAGS[*]}"
./configure "${CONFIGURE_FLAGS[@]}"

# The configure output is the only record of what actually got enabled, so it
# is kept next to the binary for the packaging step.
cp ffbuild/config.log "${LOG_DIR}/ffmpeg-configure.log" 2>/dev/null || true

make -j"${BUILD_JOBS}"
make install

for bin in ffmpeg ffprobe; do
    [[ -x "${INSTALL_DIR}/bin/${bin}" ]] || die "${INSTALL_DIR}/bin/${bin} was not produced"
done

finish_step
