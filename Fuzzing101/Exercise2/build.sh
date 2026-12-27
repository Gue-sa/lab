#!/bin/sh

set -eu

mode="${1:-}"
ROOT_DIR="$PWD"
INSTALL_DIR="$ROOT_DIR/fuzzing_libexif/install"

case "$mode" in
  fuzz)
    CC_BIN="afl-clang-lto"
    CXX_BIN="afl-clang-lto++"
    OPT_CFLAGS="-O2"
    ;;
  debug)
    CC_BIN="gcc"
    CXX_BIN="g++"
    OPT_CFLAGS="-g -O0"
    ;;
  *)
    echo "Usage: $0 {fuzz|debug}" >&2
    exit 1
    ;;
esac

rm -rf "$INSTALL_DIR"

cd "$ROOT_DIR/fuzzing_libexif/libexif-0.6.14"
if [ -f Makefile ]; then make clean; fi
CC="$CC_BIN" CXX="$CXX_BIN" CFLAGS="$OPT_CFLAGS" CXXFLAGS="$OPT_CFLAGS" \
  ./configure --prefix="$INSTALL_DIR" --enable-shared=no
make
make -C libexif install

cd "$ROOT_DIR/fuzzing_libexif/exif"
if [ -f Makefile ]; then make clean; fi
[ -f configure ] || autoreconf -i
CC="$CC_BIN" CXX="$CXX_BIN" CFLAGS="$OPT_CFLAGS" CXXFLAGS="$OPT_CFLAGS" \
  PKG_CONFIG_PATH="$INSTALL_DIR/lib/pkgconfig" \
  ./configure --prefix="$INSTALL_DIR" --enable-shared=no
make
make install
