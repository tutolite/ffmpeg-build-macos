# ffmpeg-build-macos

[![build](https://github.com/tutolite/ffmpeg-build-macos/actions/workflows/build.yml/badge.svg)](https://github.com/tutolite/ffmpeg-build-macos/actions/workflows/build.yml)
[![latest release](https://img.shields.io/github/v/release/tutolite/ffmpeg-build-macos?label=latest)](https://github.com/tutolite/ffmpeg-build-macos/releases/latest)
[![license](https://img.shields.io/github/license/tutolite/ffmpeg-build-macos)](LICENSE)

Self-contained `ffmpeg` and `ffprobe` executables for macOS, built from source
and published as GitHub Releases.

Every third party library (x264, x265, libvpx, libopus, OpenSSL, ...) is compiled
as a **static** library and linked into the two executables, so nothing has to be
installed on the target machine - no Homebrew, no `DYLD_LIBRARY_PATH`, no dylibs
next to the binary. The only shared libraries that remain are the ones that are
part of macOS itself.

## Downloads

Pick the archive for your CPU from the
[latest release](https://github.com/tutolite/ffmpeg-build-macos/releases/latest):

| Target | Runner | File |
| --- | --- | --- |
| Apple Silicon (M1/M2/M3/M4) | `macos-15` | `ffmpeg-<version>-macos-arm64.tar.xz` |
| Intel (x86_64) | `macos-15-intel` | `ffmpeg-<version>-macos-x86_64.tar.xz` |

```sh
# adjust the version and architecture to the release you are downloading
version=7.1
arch=arm64

curl -fLO "https://github.com/tutolite/ffmpeg-build-macos/releases/download/v${version}/ffmpeg-${version}-macos-${arch}.tar.xz"
curl -fLO "https://github.com/tutolite/ffmpeg-build-macos/releases/download/v${version}/ffmpeg-${version}-macos-${arch}.tar.xz.sha256"

shasum -a 256 -c "ffmpeg-${version}-macos-${arch}.tar.xz.sha256"
tar -xf "ffmpeg-${version}-macos-${arch}.tar.xz"
install -m755 "ffmpeg-${version}-macos-${arch}/bin/ffmpeg"  /usr/local/bin/
install -m755 "ffmpeg-${version}-macos-${arch}/bin/ffprobe" /usr/local/bin/

ffmpeg -version
```

The archives are not signed or notarized, so on first run Gatekeeper may
complain about an unidentified developer. Clear the quarantine flag with
`xattr -d com.apple.quarantine /usr/local/bin/ffmpeg` if that happens.

### What is inside

* `bin/ffmpeg`, `bin/ffprobe`
* `BUILD_INFO.txt` - exact dependency versions, the compiler, the `FFmpeg
  -version` banner and the list of linked libraries
* `LICENSE`, `licenses/` - licenses of this repository and of FFmpeg

## Features

| Component | Purpose |
| --- | --- |
| x264 | H.264 encoder |
| x265 | HEVC encoder |
| libvpx | VP8/VP9 encoder and decoder |
| libopus | Opus audio |
| LAME | MP3 encoder |
| libvorbis + libogg | Vorbis audio |
| OpenSSL | `https`, `tls`, `rtmps` protocols |
| FreeType + HarfBuzz + FriBidi + libass | subtitles, `subtitles`/`ass` filters |
| zlib | gzip/PNG handling |
| VideoToolbox / AudioToolbox | hardware accelerated encode/decode on macOS |
| iconv | character set conversion |

Also enabled: `--enable-gpl --enable-version3`, `--enable-hardcoded-tables`,
static-only build (`--enable-static --disable-shared`), no `ffplay` (it would
need SDL2), no `ffmpeg` debug symbols, `--disable-autodetect` so the build never
picks up an accidental library from the host.

Minimum supported macOS version is 11.0 (`MACOSX_DEPLOYMENT_TARGET`).

## Building locally

Requirements:

* macOS 11 or newer
* Xcode command line tools, `xcode-select --install`
* about 3 GB of free disk space and ~30 minutes of CPU time

Nothing else: `nasm`, `pkg-config` and `cmake` are compiled from source by the
first three steps, so the build never touches Homebrew or a pre-installed
toolchain. `curl`, `tar`, `make` and `perl` come with macOS or the command line
tools.

```sh
git clone https://github.com/tutolite/ffmpeg-build-macos.git
cd ffmpeg-build-macos
./build.sh --package
```

The result ends up in:

```
install/bin/ffmpeg                 # the executable
install/bin/ffprobe
dist/ffmpeg-7.1-macos-arm64.tar.xz # release archive (with --package)
dist/ffmpeg-7.1-macos-arm64.tar.xz.sha256
log/<step>.log                     # per step build logs
```

`./build.sh` runs these steps in order, each one guarded by a stamp file in
`build/.stamps/` so an interrupted build resumes where it stopped:

```
nasm  pkg-config  cmake                    # build tools
zlib  openssl  lame  libogg  libvorbis  opus
x264  x265  libvpx  freetype  harfbuzz  fribidi  libass
ffmpeg
```

### Pinned dependency notes

* `x265` is pinned to **3.6** on purpose. Since 4.0 the release bumps
  `X265_BUILD` to 215, which makes FFmpeg's libx265 wrapper switch to the
  multi-layer output API (`x265_picture **`), but x265 4.x still implements the
  single picture signature (`x265_picture *`). The result is a segfault on the
  first encoded frame. 3.6 reports `X265_BUILD 209`, so FFmpeg uses the code
  path that matches the library. `scripts/verify-static.sh` encodes a frame with
  every external encoder, which catches exactly this kind of ABI mismatch.
* `harfbuzz` is required because libass 0.17 no longer builds without it.
* `openssl` is configured with `--openssldir=/etc/ssl` so HTTPS certificate
  verification uses the CA bundle that ships with macOS.

Useful options:

```sh
./build.sh --list                  # show the steps in order
./build.sh --only x265             # run a single step
./build.sh -j 8                    # limit the parallelism
./build.sh --verbose               # stream output instead of writing log/
./build.sh --clean --package       # start from scratch and package
./scripts/clean.sh --all           # also delete the downloaded sources
```

Post build checks run automatically (`scripts/verify-static.sh`). They fail the
build if the executables reference a non-system library, contain an `LC_RPATH`,
have the wrong architecture, or are missing an expected encoder, protocol or
filter. Every external codec is then exercised with a one second encode
(H.264, HEVC, VP9, Opus, MP3, Vorbis) plus an `ffprobe` round trip, because a
library that only links but cannot run would otherwise reach a release.

### Versions

All versions are pinned in [`scripts/versions.sh`](scripts/versions.sh) and can
be overridden per invocation:

```sh
FFMPEG_VERSION=7.1 X265_VERSION=4.1 ./build.sh
```

After changing a version, delete `build/.stamps/` (or use `--clean`) so the
affected steps run again.

### Reproducibility

The scripts download the original upstream tarballs into `sources/` and never
patch them, so a build is a pure function of `scripts/versions.sh`, the Xcode
command line tools and the runner image. Every library - including the build
tools - is compiled from those tarballs, which keeps Homebrew out of the picture
entirely. GitHub Actions caches `sources/` between runs; delete that cache to
force fresh downloads.

## Continuous integration

`.github/workflows/build.yml` builds both architectures on every push and pull
request and uploads the archives as workflow artifacts for 14 days.

### Publishing a release

```sh
git tag v7.1
git push origin v7.1
```

Pushing a `v*` tag triggers the same build, and the `release` job then creates
the GitHub release (if it does not exist yet), attaches both architecture
archives and their `.sha256` files, and fills the release notes from the commit
log. Re-running the workflow replaces existing assets (`--clobber`), so a
release can be fixed by re-running the job.

## Repository layout

```
build.sh                    entry point, runs the steps and the checks
scripts/functions.sh        shared shell helpers (logging, download, stamps)
scripts/versions.sh         pinned versions and source URLs
scripts/build-*.sh          one script per dependency, all statically linked
scripts/verify-static.sh    post build assertions (linking, arch, codecs)
scripts/package.sh          builds dist/ffmpeg-<version>-macos-<arch>.tar.xz
scripts/clean.sh            removes the build workspace
.github/workflows/build.yml CI matrix and release publishing
```

Each `scripts/build-<name>.sh` is standalone and can be run directly:

```sh
./scripts/build-x264.sh
```

## Notes on static linking on macOS

macOS cannot produce a fully static executable: there is no static `libSystem`,
and `ld -static` is not supported. This project therefore means "static" in the
sense that every dependency is linked in from a `.a` archive, which
`otool -L` confirms:

```console
$ otool -L install/bin/ffmpeg
install/bin/ffmpeg:
	/usr/lib/libSystem.B.dylib (compatibility version 1.0.0, current version 1345.120.2)
```

Only `/usr/lib/*` and `/System/Library/*` entries are accepted by
`scripts/verify-static.sh`.

## License

The build scripts in this repository are MIT licensed, see [LICENSE](LICENSE).

The produced binaries are **GPLv3** because they combine FFmpeg with the GPL
licensed x264 and x265 encoders (`--enable-gpl --enable-version3`, which is also
what makes the Apache 2.0 licensed OpenSSL compatible). If you redistribute the
binaries you have to follow the GPL: ship the license text and make the
corresponding source available. The source is the unmodified upstream tarballs
listed in `scripts/versions.sh`, reproducible with `./build.sh`; see
`licenses/` inside every archive.
