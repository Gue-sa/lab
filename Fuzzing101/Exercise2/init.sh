#!/bin/sh

# Dir creation
mkdir fuzzing_libexif
cd fuzzing_libexif

# Target downloading
wget https://sourceforge.net/projects/libexif/files/libexif/0.6.14/libexif-0.6.14.tar.gz
tar -xvzf libexif-0.6.14.tar.gz

# App downloading
wget https://github.com/libexif/exif/archive/refs/tags/exif-0_6_15-release.tar.gz
tar -xvzf exif-0_6_15-release.tar.gz
mv ./exif-exif-0_6_15-release ./exif

# Raw seed corpus downloading
mkdir images_raw_corpus
cd images_raw_corpus
git clone --no-checkout https://github.com/ianare/exif-py.git
cd exif-py
git switch --detach a69bf74770caf6b333221658f5092ed69f99faac
cd ..
cp -r ./exif-py/tests/resources/avif/. .
cp -r ./exif-py/tests/resources/raw/. .
cp -r ./exif-py/tests/resources/tiff/. .
cp -r ./exif-py/tests/resources/heic/*/. .
find ./exif-py/tests/resources/jpg -type f -iname '*.jpg' -exec cp -t . -- {} +
rm -rf exif-py
