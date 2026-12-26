#!/bin/sh

mkdir fuzzing_xpdf
cd fuzzing_xpdf

wget https://dl.xpdfreader.com/old/xpdf-3.02.tar.gz
tar -xvzf xpdf-3.02.tar.gz

mkdir pdf_examples
cd pdf_examples
git clone https://github.com/0ca/corpus_pdfs.git
cp -r ./corpus_pdfs/pdf2swf/pdfs_10k_min/. .
rm -rf corpus_pdfs
