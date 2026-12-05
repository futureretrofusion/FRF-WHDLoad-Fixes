# Striker (1992): experimental FRF timing fix v0.4

**Status: experimental, built and statically verified. User testing on Pi4 Bare Metal is in progress; Pi3 and Pi5 have not yet been hardware-tested with v0.4.**

## Background and diagnosis

- Installed original: Galahad/FAiRLiGHT `Striker.slave` v1.0 (2001), **384 bytes**.
- Original Striker game files: `AMIGA`, `AMIG1AB`, `AMIG9`, etc., **not distributed here**.
- `AMIGA` has two CPU-based 10,000,000-count loops at offsets `$D2` and `$1F6`, including active-low CIA joystick checks. The fast JIT finishes the opening sequence far too quickly.
- `AMIG9` contains a `striker3` ProTracker module with an independently decoded duration of approximately **49.92 s**. Its data were not found corrupted by offline decoding.
- `AMIG8` establishes an interrupt callback to tick the title music player. The title shutdown problem is therefore likely in **intro timeout**, not module length.
- A separate gameplay-loop tick at `AMIG1AB+$266` was previously rate-limited using the game's IRQ/VBlank counter. The counter **resets each game loop**: the fix respects that.
- The later title-stage fire-button check at `AMIG1AB+$27C` was guarded against phantom fire events.

## v0.4 behaviour

The boot-time patch replaces both original CPU countdown instructions with a PAL beam-based wait, with a release-and-press gate on fire input. It retains all v0.3 gameplay changes.

| ToolType | Value | Intended behaviour |
| --- | --- | --- |
| `CUSTOM1` | `0` (default) | PAL 50Hz gameplay update cap |
| `CUSTOM1` | `1` / `2` / `3` | Intended 75% / 125% / 150% relative update pacing |
| `CUSTOM1` | `4` | Original unrestricted gameplay |
| `CUSTOM2` | `0` (default) | Later title button release-and-press guard |
| `CUSTOM2` | `1` / `2` | Original immediate input / suppress later title fire for diagnosis |
| `CUSTOM3` | `0` (default) | Approx. 60 seconds opening intro |
| `CUSTOM3` | `1` / `2` | Approx. 10 / 100 seconds opening intro |
| `CUSTOM3` | `3` | Old CPU-dependent countdown (diagnostic comparison) |

These are **unverified targets**, not claimed measured timing.

## Ready-to-use binary slave

Download [**Striker_FRF_v0.4_READY_TO_USE_SLAVE.zip**](https://github.com/futureretrofusion/FRF-WHDLoad-Fixes/releases/download/striker-v0.4-experimental/Striker_FRF_v0.4_READY_TO_USE_SLAVE.zip). The ZIP contains only the experimental 1,232-byte `Striker.slave` plus installation instructions and a SHA-256 checksum; original game files are not included. Make a test copy of your Striker game folder and replace the slave in that copy. The binary is a modified derivative of the Galahad/FAiRLiGHT slave; original author credited.

## Build

From repository root, with a legally obtained **matching** original installation and VASM:

```sh
python3 tools/prepare_striker.py --original-slave /path/to/Striker.slave \
  --game-dir /path/to/Striker --outdir build/striker
(cd build/striker && vasmm68k_mot -m68000 -Fhunkexe -nosym \
  -o Striker_FRF_Timing_TEST_v0_4.slave Striker_FRF_Timing_TEST_v0_4.s)
python3 tools/verify_striker.py --original-slave /path/to/Striker.slave \
  --game-dir /path/to/Striker \
  --patched-slave build/striker/Striker_FRF_Timing_TEST_v0_4.slave
```

Neither source nor build tooling includes or downloads Striker itself.

## Pi3 test procedure

1. Copy **your own complete installed Striker game** to a separate test directory, preserving all its data and icon.
2. Replace the slave **in that test directory only** with the locally compiled `Striker_FRF_Timing_TEST_v0_4.slave`, renamed `Striker.slave`. Keep the original for rollback.
3. Remove incorrect/duplicate Striker settings from your WHDLoad-Wrapper database. No special settings are needed for default mode.
4. Run: `WHDLoad.ori Striker.slave PRELOAD PAL`.
5. Leave buttons untouched at the intro; listen for significantly more than one second and ideally the complete ~50-second title theme. Then release and deliberately press fire to start.
6. Verify normal match pacing, animations, timer, SFX, keyboard/controller, and WHDLoad exit.
7. Compare: `WHDLoad.ori Striker.slave PRELOAD PAL CUSTOM3=3`, then restore `CUSTOM3=0`.

**If the opening screen stays but music cuts off, the player, VBlank IRQ and Paula DMA need another investigation.**

## Original file fingerprints (SHA-256)

These protect users from accidentally applying offsets to incompatible editions.

| File | SHA-256 |
| --- | --- |
| `Striker.slave` | `94ca53553908fc8ce1569e71e9e2c453c093ac0aebef37e4222966e0b21cae0c` |
| `AMIGA` | `ce330cb3fc57001ef9957efbe76f0c79895e48be7fcb79ba5179100540aa81c6` |
| `AMIG1AB` | `dc9038b0fad12ad52068d772a1231acf4509aad495e040d44b034158edc7eb54` |
| `AMIG9` | `4df203d7c5a7e1212920cff5a9c7c30c89178222dbd772c6ae7abd0e5fc41ec4` |

**Do not upload game assets or prebuilt derivative slave binaries without the necessary permissions.**
