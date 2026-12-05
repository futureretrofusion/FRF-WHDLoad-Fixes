# FRF WHDLoad Fixes

**Future Retro Fusion** — community development and testing of WHDLoad compatibility patches for Amiga systems, particularly PiStorm/EMU68AGA bare-metal builds and other accelerated 68k machines.

We investigate and fix games that run too fast, exit intro screens early, misread controller input, or show chipset/audio/timing regressions. **This repository is independent of WHDLoad and the original game/slave authors.**

## Fix catalogue

| Game | Patch | Scope | Status |
| --- | --- | --- | --- |
| **Striker (1992)** | [v0.4 experimental](patches/striker-1992/v0.4/README.md) | PAL-frame-paced gameplay and title intro timeout; title fire-button guard | **Experimental** — Pi4 test underway; Pi3/Pi5 unverified |

### Striker background
Striker's original bootloader uses a **10,000,000-iteration CPU countdown** to limit the title screen; on fast EMU68 JIT machines the intro can disappear in around a second, stopping its music. The embedded `striker3` tracker is approximately **49.92 seconds** long when decoded on a desktop. An earlier gameplay-loop patch fixed play speed but not this separate intro timer. v0.4 replaces the opening CPU countdown with a PAL raster/frame timer while retaining the gameplay patch.

## Download the ready-to-use experimental slave

[**Striker v0.4 ready-to-use slave ZIP**](https://github.com/futureretrofusion/FRF-WHDLoad-Fixes/releases/download/striker-v0.4-experimental/Striker_FRF_v0.4_READY_TO_USE_SLAVE.zip) — contains the assembled 68000 `Striker.slave` and install instructions. Unzip the slave over a **backup test copy** of the installed Striker WHDLoad game; no compilation is required. Only the slave is included, not commercial game data. Original slave: Galahad/FAiRLiGHT; compatibility patch: FRF. **Pi4 testing ongoing, Pi3/Pi5 not yet verified.**

## Building the experimental Striker patch

Only our assembly patch, original tooling and documentation are provided. **Bring your own legally obtained Striker WHDLoad installation** (including its unmodified `Striker.slave`, `AMIGA` and `AMIG1AB` files). The build script verifies their fingerprints and generates private local binary fragments needed by the assembler; it does **not** upload or commit any game files.

Requires Python 3 and a Motorola 68000-compatible `vasmm68k_mot` assembler (VASM).

```sh
python3 tools/prepare_striker.py \
  --original-slave /path/to/Striker.slave \
  --game-dir /path/to/Striker \
  --outdir build/striker

(cd build/striker && vasmm68k_mot -m68000 -Fhunkexe -nosym \
  -o Striker_FRF_Timing_TEST_v0_4.slave Striker_FRF_Timing_TEST_v0_4.s)

python3 tools/verify_striker.py \
  --original-slave /path/to/Striker.slave \
  --game-dir /path/to/Striker \
  --patched-slave build/striker/Striker_FRF_Timing_TEST_v0_4.slave
```

Copy the resulting slave **only into a separate test installation**, naming it `Striker.slave`. See [Striker's test instructions](patches/striker-1992/v0.4/README.md). Do **not** overwrite an original slave on a production boot image.

## How to contribute and report failures

- [Open a bug report](https://github.com/futureretrofusion/FRF-WHDLoad-Fixes/issues/new/choose) with your game version, hardware, observed behaviour, expected behaviour and full WHDLoad wrapper ToolTypes/database parameters.
- Keep fixes in `patches/<game-slug>/<version>/` with source, explanation, exact original file fingerprints, test matrix and rollback instructions.
- Changes must be reviewable and reproducible, with the original loading/exit/audio semantics preserved wherever possible.
- Mark fixes *experimental* until checked in real gameplay on the targeted machine(s).

See [contributing and tests](CONTRIBUTING.md) and [compatibility testing](docs/TESTING.md).

## Rights and redistribution

This repository deliberately does **not** contain commercial game files, music modules, original third-party WHDLoad slaves or extracted proprietary code segments. The preparation utilities need your locally owned originals to build; generated artifacts are ignored by Git. Third-party ownership and distribution permissions must be respected. See [LEGAL.md](LEGAL.md).

**No Striker v0.4 hardware result is claimed yet.** Report test results via Issues so we can promote verified fixes to a release.
