#!/bin/bash
# Rebuilds the Windows files in this folder, the way tool/mac/build.sh does the
# Mac ones, and zips them for a release:
#
#   openshuttercount.exe      the tool, for 64-bit Windows (x64), with
#                             app/version.py's version
#   libusb-1.0.dll            libusb 1.0.30's MinGW64 build, from libusb's own
#                             Windows binaries release, checked against a pinned
#                             SHA-256. It needs nothing beyond what Windows ships
#                             (KERNEL32, USER32 and msvcrt), unlike the Visual
#                             Studio builds, which need the VC++ runtime.
#   libusb-1.0.30.tar.bz2     libusb's source (LGPL-2.1), the same pinned tarball
#                             tool/mac/build.sh fetches
#
# Read Shutter Count.bat and README.md are kept in this folder by hand. All of
# them go into dist/OpenShutterCount-windows-x64-<version>.zip, which git
# ignores, for a GitHub release.
#
# Runs on macOS or Linux (or WSL) with Go, curl, zip and something that unpacks
# 7z: 7z, 7za, bsdtar or cmake (whose `cmake -E tar` reads 7z through
# libarchive). Nothing here needs cgo, so no Windows machine is needed to build
# it. Any Go 1.21 or later fetches the pinned version below itself.
set -euo pipefail

go_version="go1.27.0"

here="$(cd "$(dirname "$0")" && pwd)"
tool="$(dirname "$here")"
root="$(dirname "$tool")"

version="${VERSION:-$(sed -n 's/^VERSION = "\(.*\)"$/\1/p' "$root/app/version.py")}"
if [ -z "$version" ]; then
    echo "couldn't read VERSION from app/version.py" >&2
    exit 1
fi

libusb_binaries_url="https://github.com/libusb/libusb/releases/download/v1.0.30/libusb-1.0.30.7z"
libusb_binaries_sha256="7fb1dfec805b97983763d7d0ae244320da12add1003d4249c96cc4d586398c79"
libusb_dll_sha256="5bd409849825009b6fe25861a6147f76d256aab248f07049d78387e3bff12d94"

libusb_source_name="libusb-1.0.30.tar.bz2"
libusb_source_url="https://github.com/libusb/libusb/releases/download/v1.0.30/$libusb_source_name"
libusb_source_sha256="fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf"

sha256() {
    if command -v sha256sum >/dev/null; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

check() {
    local actual
    actual="$(sha256 "$1")"
    if [ "$actual" != "$2" ]; then
        echo "$(basename "$1") checksum mismatch: got $actual, expected $2" >&2
        exit 1
    fi
}

unpack_7z() {
    if command -v 7z >/dev/null; then 7z x -y -o"$2" "$1" >/dev/null
    elif command -v 7za >/dev/null; then 7za x -y -o"$2" "$1" >/dev/null
    elif command -v bsdtar >/dev/null; then bsdtar -xf "$1" -C "$2"
    elif command -v cmake >/dev/null; then (cd "$2" && cmake -E tar xf "$1")
    else
        echo "need 7z, 7za, bsdtar or cmake to unpack libusb's Windows binaries" >&2
        exit 1
    fi
}

dist="$here/dist"
stage="$dist/OpenShutterCount-windows-x64"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "==> building openshuttercount $version for windows/amd64"
(
    cd "$tool"
    GOTOOLCHAIN="${GOTOOLCHAIN:-$go_version}" CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build \
        -trimpath -buildvcs=false \
        -ldflags "-s -w -X github.com/DigitalN/Open-Shutter-Count/tool/internal/app.Version=$version" \
        -o "$here/openshuttercount.exe" ./cmd/openshuttercount
)

echo "==> fetching libusb's Windows binaries"
curl -fsSL -o "$tmp/libusb.7z" "$libusb_binaries_url"
check "$tmp/libusb.7z" "$libusb_binaries_sha256"
mkdir -p "$tmp/libusb"
unpack_7z "$tmp/libusb.7z" "$tmp/libusb"
cp "$tmp/libusb/MinGW64/dll/libusb-1.0.dll" "$here/libusb-1.0.dll"
check "$here/libusb-1.0.dll" "$libusb_dll_sha256"

echo "==> fetching libusb's source"
curl -fsSL -o "$tmp/$libusb_source_name" "$libusb_source_url"
check "$tmp/$libusb_source_name" "$libusb_source_sha256"
cp "$tmp/$libusb_source_name" "$here/$libusb_source_name"
chmod 644 "$here/libusb-1.0.dll" "$here/$libusb_source_name"

echo "==> zipping a release"
rm -rf "$stage"
mkdir -p "$stage"
for f in openshuttercount.exe libusb-1.0.dll "$libusb_source_name" "Read Shutter Count.bat" README.md; do
    cp "$here/$f" "$stage/"
done

# Windows wants CRLF in batch files, and older Notepad shows README.md better
# with it. Only the copies in the zip are changed.
for f in "$stage/Read Shutter Count.bat" "$stage/README.md"; do
    sed -i.bak 's/\r\{0,1\}$/\r/' "$f" && rm -f "$f.bak"
done

zip_name="OpenShutterCount-windows-x64-$version.zip"
rm -f "$dist/$zip_name"
(cd "$dist" && zip -qr "$zip_name" "$(basename "$stage")")
rm -rf "$stage"

echo "==> done"
(cd "$here" && for f in openshuttercount.exe libusb-1.0.dll "$libusb_source_name"; do echo "$(sha256 "$f")  $f"; done)
echo "$(sha256 "$dist/$zip_name")  dist/$zip_name"
