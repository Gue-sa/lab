#!/bin/sh

mode="${1:-default}"

case "$mode" in
  fuzz)
    cd fuzzing_xpdf/xpdf-3.02
    rm -r ../install
    make clean
    export LLVM_CONFIG="llvm-config-11"
    CC=afl-clang-fast CXX=afl-clang-fast++ ./configure --prefix="$PWD/../install/"
    ;;
  debug)
    cd fuzzing_xpdf/xpdf-3.02
    rm -r ../install
    make clean
    CFLAGS="-g -O0" CXXFLAGS="-g -O0" ./configure --prefix="$PWD/../install/"
    ;;
  *)
    echo "Usage: $0 {fuzz|debug}" >&2
    exit 1
    ;;
esac

make
make install
