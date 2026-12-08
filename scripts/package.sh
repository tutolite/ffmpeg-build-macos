#!/usr/bin/env bash
# Packages the built executables into the archive that is attached to a GitHub
# release: ffmpeg-<version>-macos-<arch>.tar.xz plus a matching .sha256 file.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/functions.sh"
source "${PROJECT_ROOT}/scripts/versions.sh"

PKG_NAME="ffmpeg-${FFMPEG_VERSION}-macos-${TARGET_ARCH}"
STAGE="${RELEASE_DIR}/stage/${PKG_NAME}"
ARCHIVE="${RELEASE_DIR}/${PKG_NAME}.tar.xz"

for bin in ffmpeg ffprobe; do
    [[ -x "${INSTALL_DIR}/bin/${bin}" ]] || die "${INSTALL_DIR}/bin/${bin} not found - run ./build.sh first"
done

rm -rf "${RELEASE_DIR}/stage"
mkdir -p "${STAGE}/bin" "${STAGE}/licenses" "${RELEASE_DIR}"

cp "${INSTALL_DIR}/bin/ffmpeg" "${INSTALL_DIR}/bin/ffprobe" "${STAGE}/bin/"
cp "${PROJECT_ROOT}/LICENSE" "${PROJECT_ROOT}/README.md" "${STAGE}/"

# FFmpeg's own license text is shipped with every binary.
for f in COPYING.GPLv3 COPYING.LGPLv2.1; do
    [[ -f "${BUILD_DIR}/ffmpeg-${FFMPEG_VERSION}/${f}" ]] && \
        cp "${BUILD_DIR}/ffmpeg-${FFMPEG_VERSION}/${f}" "${STAGE}/licenses/" || \
        log_warn "license file ${f} not found, skipping"
done

{
    echo "package        : ${PKG_NAME}"
    echo "architecture   : ${TARGET_ARCH}"
    echo "built with     : macOS $(sw_vers -productVersion) on $(uname -m)"
    echo "deployment tgt : macOS ${MACOSX_DEPLOYMENT_TARGET} or newer"
    echo "compiler       : $(clang --version | head -n 1)"
    echo
    echo "versions"
    echo "  nasm         : ${NASM_VERSION}"
    echo "  pkg-config   : ${PKG_CONFIG_VERSION}"
    echo "  cmake        : ${CMAKE_VERSION}"
    echo "  ffmpeg       : ${FFMPEG_VERSION}"
    echo "  zlib         : ${ZLIB_VERSION}"
    echo "  openssl      : ${OPENSSL_VERSION}"
    echo "  lame         : ${LAME_VERSION}"
    echo "  libogg       : ${LIBOGG_VERSION}"
    echo "  libvorbis    : ${LIBVORBIS_VERSION}"
    echo "  opus         : ${OPUS_VERSION}"
    echo "  x264         : ${X264_VERSION}"
    echo "  x265         : ${X265_VERSION}"
    echo "  libvpx       : ${LIBVPX_VERSION}"
    echo "  freetype     : ${FREETYPE_VERSION}"
    echo "  harfbuzz     : ${HARFBUZZ_VERSION}"
    echo "  fribidi      : ${FRIBIDI_VERSION}"
    echo "  libass       : ${LIBASS_VERSION}"
    echo
    echo "ffmpeg -version"
    "${INSTALL_DIR}/bin/ffmpeg" -hide_banner -version
    echo
    echo "linked libraries"
    otool -L "${INSTALL_DIR}/bin/ffmpeg"
} > "${STAGE}/BUILD_INFO.txt"

( cd "${RELEASE_DIR}/stage" && tar -cJf "${ARCHIVE}" "${PKG_NAME}" )
( cd "${RELEASE_DIR}" && shasum -a 256 "$(basename "${ARCHIVE}")" > "${ARCHIVE}.sha256" )

log_info "archive : ${ARCHIVE}"
log_info "checksum: ${ARCHIVE}.sha256"
cat "${ARCHIVE}.sha256"
