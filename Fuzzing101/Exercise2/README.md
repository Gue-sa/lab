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
```

### 3. Debugging

```shell
./build.sh debug
gdb --args ./fuzzing_libexif/install/bin/exif ./poc/cve-2012-2836
gdb --args ./fuzzing_libexif/install/bin/exif ./poc/cve-2009-3895
```

### 4. Applying and verifying the fix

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
| `main`      | Final sync + deterministinc exploration   | `AFL_FINAL_SYNC=1`       | `-p fast -D`           | min    | fuzz  |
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
- **Runtime:** 3h 58m 57s (cumulated: 31h 51m 29s)
- **Throughput:** 8,439 exec/s (120,985,330 total execs)
- **Coverage:** 3369 edges found, 846 covered (25 %) (afl-showmap -C)
- **Corpus:** 109 raw entries, 41 minimized
- **Stability:** min: 100 %, max: 100 %
- **Crashes:** 326 saved (4 unique after triage)
- **Hangs:** 112 saved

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

[QUICK DESCRIPTION]

- **Type / Signal:** [TYPE, SIGNAL]
- **Location:** [LOCATION IN THE CODE]
- **Root cause:** [DESCRIPTION]
- **Fix:** [QUICK DESCRIPTION]
- **Note:** [QUICK REMARKS IF NEEDED]

### CVE-2009-3895

[QUICK DESCRIPTION]

- **Type / Signal:** [TYPE, SIGNAL]
- **Location:** [LOCATION IN THE CODE]
- **Root cause:** [DESCRIPTION]
- **Fix:** [QUICK DESCRIPTION]
- **Note:** [QUICK REMARKS IF NEEDED]

### Vuln n°3

[QUICK DESCRIPTION]

- **Type / Signal:** [TYPE, SIGNAL]
- **Location:** [LOCATION IN THE CODE]
- **Root cause:** [DESCRIPTION]
- **Fix:** [QUICK DESCRIPTION]
- **Note:** [QUICK REMARKS IF NEEDED]

### Vuln n°4

[QUICK DESCRIPTION]

- **Type / Signal:** [TYPE, SIGNAL]
- **Location:** [LOCATION IN THE CODE]
- **Root cause:** [DESCRIPTION]
- **Fix:** [QUICK DESCRIPTION]
- **Note:** [QUICK REMARKS IF NEEDED]

## Personal notes

- Should try using ASan.
