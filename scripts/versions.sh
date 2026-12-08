#!/usr/bin/env bash
# Pinned versions of every component that ends up in the release archives.
#
# Override any of them on the command line, e.g.
#   FFMPEG_VERSION=7.1-1 ./build.sh
# Remember to delete the matching stamp file in build/.stamps/ (or run
# `./build.sh --clean`) after changing a version.

# target application
FFMPEG_VERSION="${FFMPEG_VERSION:-7.1}"

# build tools - compiled from source as well, macOS ships none of them
NASM_VERSION="${NASM_VERSION:-2.16.01}"
PKG_CONFIG_VERSION="${PKG_CONFIG_VERSION:-0.29.2}"
CMAKE_VERSION="${CMAKE_VERSION:-3.28.3}"

# third party libraries - keep in sync with the table in README.md
ZLIB_VERSION="${ZLIB_VERSION:-1.3.1}"
OPENSSL_VERSION="${OPENSSL_VERSION:-3.4.0}"
LAME_VERSION="${LAME_VERSION:-3.100}"
LIBOGG_VERSION="${LIBOGG_VERSION:-1.3.5}"
LIBVORBIS_VERSION="${LIBVORBIS_VERSION:-1.3.7}"
OPUS_VERSION="${OPUS_VERSION:-1.4}"
X264_VERSION="${X264_VERSION:-stable}"
X265_VERSION="${X265_VERSION:-3.6}"
LIBVPX_VERSION="${LIBVPX_VERSION:-1.14.1}"
FREETYPE_VERSION="${FREETYPE_VERSION:-2.13.3}"
HARFBUZZ_VERSION="${HARFBUZZ_VERSION:-8.5.0}"
FRIBIDI_VERSION="${FRIBIDI_VERSION:-1.0.13}"
LIBASS_VERSION="${LIBASS_VERSION:-0.17.3}"

export NASM_VERSION PKG_CONFIG_VERSION CMAKE_VERSION
export FFMPEG_VERSION ZLIB_VERSION OPENSSL_VERSION LAME_VERSION LIBOGG_VERSION \
       LIBVORBIS_VERSION OPUS_VERSION X264_VERSION X265_VERSION LIBVPX_VERSION \
       FREETYPE_VERSION HARFBUZZ_VERSION FRIBIDI_VERSION LIBASS_VERSION

# Upstream source locations.
URL_NASM="https://www.nasm.us/pub/nasm/releasebuilds/${NASM_VERSION}/nasm-${NASM_VERSION}.tar.gz"
URL_PKG_CONFIG="https://pkg-config.freedesktop.org/releases/pkg-config-${PKG_CONFIG_VERSION}.tar.gz"
URL_CMAKE="https://cmake.org/files/v$(echo "${CMAKE_VERSION}" | cut -d. -f1-2)/cmake-${CMAKE_VERSION}.tar.gz"
URL_ZLIB="https://zlib.net/fossils/zlib-${ZLIB_VERSION}.tar.gz"
URL_OPENSSL="https://www.openssl.org/source/openssl-${OPENSSL_VERSION}.tar.gz"
URL_LAME="https://downloads.sourceforge.net/project/lame/lame/${LAME_VERSION}/lame-${LAME_VERSION}.tar.gz"
URL_LIBOGG="https://downloads.xiph.org/releases/ogg/libogg-${LIBOGG_VERSION}.tar.gz"
URL_LIBVORBIS="https://downloads.xiph.org/releases/vorbis/libvorbis-${LIBVORBIS_VERSION}.tar.gz"
URL_OPUS="https://downloads.xiph.org/releases/opus/opus-${OPUS_VERSION}.tar.gz"
URL_X264="https://code.videolan.org/videolan/x264/-/archive/${X264_VERSION}/x264-${X264_VERSION}.tar.gz"
URL_X265="https://bitbucket.org/multicoreware/x265_git/downloads/x265_${X265_VERSION}.tar.gz"
URL_LIBVPX="https://github.com/webmproject/libvpx/archive/refs/tags/v${LIBVPX_VERSION}.tar.gz"
URL_FREETYPE="https://download.savannah.gnu.org/releases/freetype/freetype-${FREETYPE_VERSION}.tar.xz"
URL_HARFBUZZ="https://github.com/harfbuzz/harfbuzz/releases/download/${HARFBUZZ_VERSION}/harfbuzz-${HARFBUZZ_VERSION}.tar.xz"
URL_FRIBIDI="https://github.com/fribidi/fribidi/releases/download/v${FRIBIDI_VERSION}/fribidi-${FRIBIDI_VERSION}.tar.xz"
URL_LIBASS="https://github.com/libass/libass/releases/download/${LIBASS_VERSION}/libass-${LIBASS_VERSION}.tar.xz"
URL_FFMPEG="https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"

export URL_NASM URL_PKG_CONFIG URL_CMAKE
export URL_ZLIB URL_OPENSSL URL_LAME URL_LIBOGG URL_LIBVORBIS URL_OPUS URL_X264 \
       URL_X265 URL_LIBVPX URL_FREETYPE URL_FRIBIDI URL_LIBASS URL_FFMPEG
