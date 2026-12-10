# ffmpeg-build-macos

[![build](https://github.com/tutolite/ffmpeg-build-macos/actions/workflows/build.yml/badge.svg)](https://github.com/tutolite/ffmpeg-build-macos/actions/workflows/build.yml)
[![latest release](https://img.shields.io/github/v/release/tutolite/ffmpeg-build-macos?label=latest)](https://github.com/tutolite/ffmpeg-build-macos/releases/latest)
[![license](https://img.shields.io/github/license/tutolite/ffmpeg-build-macos)](LICENSE)

Self-contained `ffmpeg` and `ffprobe` executables for macOS, built from source
and published as GitHub Releases.

Every third party library (x264, x265, libvpx, libopus, OpenSSL, ...) is built
as a **static** archive and linked into the two executables, so the target
machine needs nothing installed - no Homebrew, no `DYLD_LIBRARY_PATH`, no dylibs
next to the binary. The only shared libraries that remain are the ones shipped
with macOS itself.

## Downloads

Pick the archive for your CPU from the
[latest release](https://github.com/tutolite/ffmpeg-build-macos/releases/latest):

| Target | CI runner | Asset |
| --- | --- | --- |
| Apple Silicon | `macos-15` | `ffmpeg-<version>-macos-arm64.tar.xz` |
| Intel (x86_64) | `macos-15-intel` | `ffmpeg-<version>-macos-x86_64.tar.xz` |

Both assets come with a matching `.sha256` file.

```sh
version=9.1
arch=arm64
base="https://github.com/tutolite/ffmpeg-build-macos/releases/download/v${version}"
file="ffmpeg-${version}-macos-${arch}"

curl -fLO "${base}/${file}.tar.xz"
curl -fLO "${base}/${file}.tar.xz.sha256"

shasum -a 256 -c "${file}.tar.xz.sha256"
tar -xf "${file}.tar.xz"
install -m755 "${file}/bin/ffmpeg"  /usr/local/bin/
install -m755 "${file}/bin/ffprobe" /usr/local/bin/

ffmpeg -version
```

The archives are not signed or notarized, so Gatekeeper may complain about an
unidentified developer on first run. Clear the quarantine flag with
`xattr -d com.apple.quarantine /usr/local/bin/ffmpeg` if that happens.

### What is inside

* `bin/ffmpeg`, `bin/ffprobe`
* `BUILD_INFO.txt` - dependency versions, compiler, the `ffmpeg -version`
  banner and the output of `otool -L`
* `LICENSE`, `README.md`
* `licenses/` - FFmpeg's own `COPYING.GPLv3` / `COPYING.LGPLv2.1`

Minimum supported macOS version is 11.0 (`MACOSX_DEPLOYMENT_TARGET`, override
it in the environment to change).

## Features

| Component | Purpose |
| --- | --- |
| x264 | H.264 encoder |
| x265 | HEVC encoder |
| libvpx | VP8/VP9 encoder and decoder, VP9 high bit depth |
| libopus | Opus audio |
| LAME | MP3 encoder |
| libvorbis + libogg | Vorbis audio |
| OpenSSL | `https`, `tls`, `rtmps` protocols |
| FreeType + HarfBuzz + FriBidi + libass | subtitles, `subtitles`/`ass` filters |
| zlib | gzip/PNG handling |
| VideoToolbox / AudioToolbox | hardware accelerated encode/decode |
| iconv | character set conversion |

Configured with `--enable-gpl --enable-version3`, `--enable-hardcoded-tables`,
`--disable-autodetect` (so no host library can leak in), `--disable-debug`,
`--disable-doc`, `--disable-ffplay` (it would pull in SDL2), and
`--pkg-config-flags=--static` so `Libs.private` is honoured. The resulting
binaries are `ffmpeg` and `ffprobe` only.

## Building locally

Requirements:

* macOS 11 or newer
* Xcode command line tools (`xcode-select --install`), `make`, `perl`,
  `curl`, `tar`
* a few GB of free disk space and a fair amount of patience - 17 sources are
  compiled, `ffmpeg` itself takes the longest

Nothing else: `nasm`, `pkg-config` and `cmake` are compiled from source by the
first three steps, so the build never touches Homebrew.

```sh
git clone https://github.com/tutolite/ffmpeg-build-macos.git
cd ffmpeg-build-macos
./build.sh --package
```

Results:

```
install/bin/ffmpeg                         # the executables
install/bin/ffprobe
dist/ffmpeg-<version>-macos-<arch>.tar.xz  # release archive (with --package)
dist/ffmpeg-<version>-macos-<arch>.tar.xz.sha256
log/<step>.log                             # per step build logs
```

Options (`./build.sh --help`):

```sh
./build.sh --list                  # the steps in order
./build.sh --only x265             # run a single step
./build.sh -j 8                    # limit parallelism
./build.sh --verbose               # stream output instead of writing log/
./build.sh --no-verify             # skip the post build checks
./build.sh --clean --package       # start from scratch and package
./scripts/clean.sh --all           # also delete the downloaded sources
```

Each step is guarded by a stamp file in `build/.stamps/`, so an interrupted
build resumes where it stopped. The steps run in this order:

```
nasm  pkg-config  cmake                       # build tools
zlib  openssl  lame  libogg  libvorbis  opus
x264  x265  libvpx  freetype  harfbuzz  fribidi  libass
ffmpeg                                        # links the static archives
```

Every `scripts/build-<name>.sh` is standalone and can be run directly
(`./scripts/build-x264.sh`); each one downloads its tarball into `sources/`,
unpacks it into `build/` and installs into `install/`.

### Post build checks

`scripts/verify-static.sh` runs at the end of `./build.sh` (skip with
`--no-verify`) and fails the build if either executable references a library
outside `/usr/lib` and `/System/Library`, contains an `LC_RPATH`, has the wrong
architecture, does not run, or lacks one of the expected encoders (`libx264`,
`libx265`, `libvpx-vp9`, `libopus`, `libmp3lame`, `libvorbis`), decoders, the
`https` protocol or the `subtitles`/`ass` filters. It then does a one second
encode with every external codec plus an `ffprobe` round trip, because a library
that only *links* but cannot run would otherwise reach a release. Skipped for
every `--only` step except `ffmpeg`.

### Versions

All versions live in [`scripts/versions.sh`](scripts/versions.sh); nothing else
in the repository pins a version, so that file is the single place to look.
Override any of them per invocation:

```sh
FFMPEG_VERSION=9.1 X265_VERSION=4.2 ./build.sh
```

Stamps are named `<step>-<version>.ok`, so bumping a version automatically
invalidates that step. Changing a version that others link against (OpenSSL,
zlib, x265, ...) can still leave stale objects behind - delete `build/.stamps/`
or use `--clean` when in doubt.

Three details are worth knowing about:

* `openssl` is configured with `--openssldir=/etc/ssl` so HTTPS certificate
  verification uses the CA bundle that ships with macOS.
* `libass` is built with `--disable-fontconfig`, so no font database has to
  exist at runtime; text is rendered through the fonts FFmpeg is pointed at.
* `harfbuzz` never appears in FFmpeg's configure flags - it reaches the link
  line through libass, whose `.pc` lists it in `Requires`. That is why it is
  built before libass in the step order.

`x264` is tracked as the moving `stable` branch rather than a tagged release, so
the x264 objects are not bit-for-bit reproducible over time. Everything else is
a pinned upstream tarball, downloaded into `sources/` and never patched, which
is what keeps Homebrew out of the build: a build is a function of
`scripts/versions.sh`, the Xcode command line tools and the x264 branch head.
CI caches `sources/` between runs; drop that cache to force fresh downloads.

## Continuous integration

`.github/workflows/build.yml` builds both architectures in a matrix on every
push to `main`, on every pull request and on every `v*` tag, then uploads the
archives as workflow artifacts (kept 14 days). A manual `workflow_dispatch` run
builds and uploads artifacts as well, but it never publishes a release: the
`release` job is gated on `refs/tags/v*`.

### Publishing a release

```sh
git tag -a v9.1 -m "FFmpeg 9.1"
git push origin v9.1
```

The `v*` tag starts the same matrix build; the `release` job then uploads both
archives and their checksums to the release for that tag. It runs
`gh release create --generate-notes` only when the release does not exist yet,
and always re-uploads with `--clobber`, so re-running the job repairs a release
without touching the tag.

Tag from the command line rather than the web UI: publishing a release in the
browser creates the release first and the assets appear only when the build
finishes, which leaves an empty release behind if the build fails. A plain
`git push` of the tag avoids that window and also gets the auto-generated notes.

## Repository layout

```
build.sh                    entry point, runs the steps and the checks
scripts/functions.sh        shared helpers (logging, download, stamps, flags)
scripts/versions.sh         pinned versions and source URLs
scripts/build-*.sh          one script per dependency, all statically linked
scripts/verify-static.sh    post build assertions (linking, arch, codecs)
scripts/package.sh          builds dist/ffmpeg-<version>-macos-<arch>.tar.xz
scripts/clean.sh            removes the build workspace
.github/workflows/build.yml CI matrix and release publishing
```

## Static linking on macOS

macOS cannot produce a fully static executable: there is no static `libSystem`
and `ld -static` is unsupported. "Static" here means every dependency is linked
in from a `.a` archive, so `otool -L install/bin/ffmpeg` lists only
`/usr/lib/*` and `/System/Library/*` entries - `libSystem.B.dylib`, `libc++.1`,
`libiconv.2`, `libhvf`, and the CoreMedia / VideoToolbox / AudioToolbox
frameworks - and that is exactly what the post build checks enforce.

## License

The build scripts in this repository are MIT licensed, see [LICENSE](LICENSE).

The produced binaries are **GPLv3**, because they combine FFmpeg with the GPL
licensed x264 and x265 encoders (`--enable-gpl --enable-version3`, which is also
what makes the Apache 2.0 licensed OpenSSL compatible). Redistributing them
means following the GPL: ship the license text and make the corresponding
source available. The source is the unmodified upstream tarballs listed in
`scripts/versions.sh`, reproducible with `./build.sh`; see `licenses/` inside
every archive.
