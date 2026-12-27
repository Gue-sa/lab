#!/bin/sh

# Modify this
ROOT_DIR="$PWD"
TARGET="libexif"
EXECUTABLE_NAME="exif"

FUZZING_DIR="$ROOT_DIR/fuzzing_$TARGET"
OUT_DIR="$FUZZING_DIR/out"
RAW_CORPUS_DIR="$FUZZING_DIR/raw_corpus"
MIN_CORPUS_DIR="$FUZZING_DIR/min_corpus"
EXECUTABLE="$FUZZING_DIR/install/bin/$EXECUTABLE_NAME"

if [ ! -d "$MIN_CORPUS_DIR" ]; then
    mkdir $MIN_CORPUS_DIR
    cd $MIN_CORPUS_DIR
    afl-cmin -i $RAW_CORPUS_DIR -o $MIN_CORPUS_DIR -- $EXECUTABLE @@
fi

echo core | sudo tee /proc/sys/kernel/core_pattern
afl-fuzz -i $MIN_CORPUS_DIR -o $OUT_DIR -s 123 -- $EXECUTABLE @@
