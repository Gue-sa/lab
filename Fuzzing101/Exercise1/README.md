# Fuzzing101 - Exercise 1 - XPDF 3.02 (`pdftotext`)

## Overview

Fuzzing exercise against XPDF 3.02 using AFL++ to get familiar with the approach.

## How to reproduce

### 1. Setup and fuzzing

```shell
./init.sh
./build.sh fuzz
./fuzz.sh
```

### 2. Reproducing crashes

```shell
./build.sh debug
./fuzzing_xpdf/install/bin/pdftotext ./poc/id:000000,sig:11,src:000002,time:1928,execs:3704,op:quick,pos:27 ./fuzzing_xpdf/output
```

### 3. Debugging

```shell
gdb --args ./fuzzing_xpdf/install/bin/pdftotext ./poc/id:000000,sig:11,src:000002,time:1928,execs:3704,op:quick,pos:27 ./fuzzing_xpdf/output
```

## Strategy

- **Mode:** AFL++ CLI (`-s 123` to match the base exercise)
- **Instrumentation:** `afl-clang-fast`, `afl-clang-fast++`
- **Seed corpus:** [corpus_pdfs/pdf2swf/pdfs_10k_min](https://github.com/0ca/corpus_pdfs/tree/master/pdf2swf/pdfs_10k_min) (290 PDFs with size <=10kB), used because 2 of the 3 seed files from the base exercise were no longer available.

## Results

- **OS:** Linux 7.4.0-1-cachyos
- **CPU:** AMD Ryzen 7 260 (16) @ 5.10 GHz (1 core used)
- **Memory:** 32GB DDR5
- **AFL++ version:** 5.03c
- **Runtime:** 20 min 5 sec
- **Throughput:** 1092 execs/sec (1.29M total execs)
- **Coverage:** 32.25% total map density, 4.12 bits/tuple count coverage
- **Corpus:** 4427 entries (4137 own finds, 0 imported, 789 favored, depth 4)
- **Stability:** 100.00%
- **Crashes:** 3362 total (153 saved)
- **Hangs:** 8 saved

## Findings

As it was my first fuzzing exercise I didn't do any automated triaging of the crashes. I preferred focusing on one particular crash file (see `poc` folder) and patching the associated vulnerability.

- **Location:** `ObjectStream::getObject` (`XRef.cc:183`) — `SIGSEGV`
- **Root cause:** `NULL Pointer Dereference`. Here, the constructor of `ObjectStream` is at fault. `nObjects` is assigned a value before determining if `objNums` will be a valid pointer, thus passing the `objIdx < nObjects` test and causing a `SIGSEGV` when accessing the invalid `objNums`. It happens following an `err1`, which does not reset `nObjects` to `0`.
- **Fix:** Ensuring `objs`, `objNums`, `offsets` and `nObjects` are properly destroyed / nulled in `err1` (see `XRef.cc.patch`).
- **Note:** Distinct from `CVE-2019-13288`; because of (thanks to ?) my seed corpus, I got a lot more crashes than the base exercise and preferred getting familiar with the fuzzing approach rather than finding a precise CVE.

## Personal notes

- The seed corpus can be minimized to 215 seed files using `afl-cmin`. Didn't do it here. Should do it for future exercises.
- Should investigate using multiple instances with `-M` and `-S`.
- Should investigate more advanced triaging methods than GDB only (ASan, CASR, custom script...).
