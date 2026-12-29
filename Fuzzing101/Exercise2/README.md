*Template v1.1*

# Fuzzing101 - Exercise 2 - Libexif 0.6.14

## Overview

Fuzzing exercise consisting in re-discovering and fixing CVE-2012-2836 and CVE-2009-3895 (Libexif 0.6.14).

## How to reproduce

### 1. Setup, fuzzing, and triaging

```shell
./init.sh
./build.sh fuzz
./fuzz.sh start
...
./fuzz.sh stop
casr-afl -i ./fuzzing_libexif/out_saved/ -o ./fuzzing_libexif/out-triaged
```

### 2. Reproducing crashes

```shell
./fuzzing_libexif/install/bin/exif ./poc/cve-2012-2836
./fuzzing_libexif/install/bin/exif ./poc/cve-2009-3895
./fuzzing_libexif/install/bin/exif ./poc/vuln3
./fuzzing_libexif/install/bin/exif ./poc/vuln4
```

### 3. Debugging

```shell
./build.sh debug
gdb --args ./fuzzing_libexif/install/bin/exif ./poc/cve-2012-2836
gdb --args ./fuzzing_libexif/install/bin/exif ./poc/cve-2009-3895
gdb --args ./fuzzing_libexif/install/bin/exif ./poc/vuln3
gdb --args ./fuzzing_libexif/install/bin/exif ./poc/vuln4
```

### 4. Applying and verifying the fixes

```shell
# CVE-2012-2836
patch -p1 ./fuzzing_libexif/libexif-0.6.14/libexif/exif-data.c < ./exif-data.c.patch
./fuzzing_libexif/install/bin/exif ./poc/cve-2012-2836
# CVE-2009-3895
patch -p1 ./fuzzing_libexif/libexif-0.6.14/libexif/exif-entry.c < ./exif-entry.c.patch
./fuzzing_libexif/install/bin/exif ./poc/cve-2009-3895
```

## Strategy

- **Mode:** AFL++ CLI (8 instances), see `fuzz.sh` and below
- **Instrumentation:** `afl-clang-lto` / `afl-clang-lto++`, see `build.sh`
- **Extras:** /
- **Seed corpus:** [exif-py test resources](https://github.com/ianare/exif-py) (109 images raw, 41 when minimized)

| Instance    | Role / Focus                              | Env                      | Flags                  | Corpus | Build |
|:------------|:------------------------------------------|:-------------------------|:-----------------------|:-------|:------|
| `main`      | Final sync + deterministic exploration    | `AFL_FINAL_SYNC=1`       | `-p fast -D`           | min    | fuzz  |
| `s_explore` | New paths discovery                       | /                        | `-p explore -L 0`      | min    | fuzz  |
| `s_binary`  | Promising paths                           | /                        | `-p exploit -a binary` | min    | fuzz  |
| `s_rare`    | Rarest edges                              | /                        | `-p rare -Z`           | min    | fuzz  |
| `s_notrim`  | Keeps inputs intact, less visited edges   | `AFL_DISABLE_TRIM=1`     | `-p lin`               | min    | fuzz  |
| `s_havoc`   | Aggressive mutations, less explored edges | `AFL_EXPAND_HAVOC_NOW=1` | `-p quad`              | min    | fuzz  |
| `s_raw`     | Latest finds                              | /                        | `-p mmopt -L 0`        | raw    | fuzz  |
| `s_raw_coe` | Skips heavily visited paths               | /                        | `-p coe`               | raw    | fuzz  |

## Results

- **Environment:** Linux 7.4.0-1-cachyos | AMD Ryzen 7 260 | 30.6 GiB DDR5
- **Fuzzer:** AFL++ 5.03c
- **Runtime:** **3h 58m 57s** (cumulated: **31h 51m 29s**)
- **Throughput:** **8,439** exec/s (**120,985,330** total execs)
- **Coverage:** **3846/3369** edges (**25.11 %**) (afl-showmap -C)
- **Corpus:** **109** raw entries, **41** minimized
- **Stability:** min: **100 %**, max: **100 %**
- **Crashes:** **326** saved (**4** unique after triage)
- **Hangs:** **112** saved

| Instance  | Execs/s | Total execs | Own finds | Imported | Saved crashes | Saved Hangs | Stability |
|:----------|:--------|:------------|:----------|:---------|:--------------|:------------|:----------|
| main      | 1,036   | 14,858,210  | 456       | 494      | 33            | 12          | 100 %     |
| s_binary  | 1,049   | 15,037,686  | 444       | 502      | 44            | 14          | 100 %     |
| s_explore | 1,075   | 15,408,240  | 601       | 343      | 40            | 14          | 100 %     |
| s_havoc   | 1,199   | 17,184,331  | 640       | 305      | 41            | 15          | 100 %     |
| s_notrim  | 912     | 13,079,559  | 648       | 287      | 38            | 11          | 100 %     |
| s_rare    | 990     | 14,194,148  | 472       | 461      | 41            | 13          | 100 %     |
| s_raw     | 1,084   | 15,546,911  | 594       | 376      | 43            | 16          | 100 %     |
| s_raw_coe | 1,093   | 15,676,245  | 522       | 428      | 46            | 17          | 100 %     |

## Findings

### CVE-2012-2836

A crafted image with invalid thumbnail offset/size values makes libexif read outside the EXIF buffer.


- **Type / Signal:** CWE-119, `SIGSEGV`
- **Location:** `libexif/exif-data.c`, `exif_data_load_data()`
- **Root cause:** Insufficient bounds checking of the file-controlled thumbnail offset and size. Their sum can overflow and bypass the check, leading to an invalid `memcpy`.
- **Fix:** Validate both values without overflow before copying (see `exif-data.c.patch`).
- **Note:** Reached through several paths through the function.

### CVE-2009-3895

- **Type / Signal:** CWE-119, `SIGSEGV`
- **Location:** `libexif/exif-entry.c`, `exif_entry_fix()`
- **Root cause:** Insufficient bounds checking of the file-controlled EXIF entry buffer. A too large `components` field value can lead to an overflow in following calculations and to an invalid buffer read in `exif_get_slong()`.
- **Fix:** Reject the entry if `e->components > (~0U) / fmt_size` or `e->size < e->components * fmt_size`.

### Vuln n°3

- **Type / Signal:** `SIGSEGV`
- **Location:** Suspects:
  - `libexif/exif-data.c`, `exif_data_load_data()`
  - `libexif/exif-loader.c`, `exif_loader_get_data()` 

### Vuln n°4

- **Type / Signal:** `SIGSEGV`
- **Location:** Suspects:
  - `exif-mnote-data-olympus.c`, `exif_mnote_data_olympus_load()`
  - `libexif/exif-mnote-data.c`, `exif_mnote_data_load()`
  - `libexif/exif-data.c`, `exif_data_load_data()`
  - `libexif/exif-loader.c`, `exif_loader_get_data()`

## Personal notes

- I should use ASan starting from the next exercise.
- Should come back later and investigate vulns n°3 and 4.
