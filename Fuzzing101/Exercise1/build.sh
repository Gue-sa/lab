#!/bin/sh

cd fuzzing_xpdf/xpdf-3.02
./configure --prefix="$PWD/../install"
make
make install
