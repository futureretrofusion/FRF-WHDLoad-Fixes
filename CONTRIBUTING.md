# Contributing

Thank you for helping test and improve Amiga WHDLoad compatibility.

## Workflow

1. Create an Issue describing the game, its installed version and hardware.
2. Supply **checksums and disassembly offsets**, not commercial game assets or original third-party slave binaries.
3. Make each patch independent and optional. Preserve the original behaviour when a diagnostic bypass mode is enabled, if practicable.
4. Include a reproducible build from a locally supplied original slave and patch source.
5. Test launch, sound, intro, actual gameplay, match/game clocks, joystick/keyboard/mouse, WHDLoad quit, and whether the wrapper duplicates settings.
6. Report Pi3, Pi4, Pi5, original A500 (if available), PAL/NTSC, CPU clock and WHDLoad version; don't promote a fix based on assembly alone.

See [test template](docs/TESTING.md).

## Repository layout

```text
patches/
  striker-1992/
    v0.4/
      README.md
      Striker_FRF_Timing_TEST_v0_4.s
tools/
  prepare_striker.py
  verify_striker.py
docs/
  TESTING.md
.github/ISSUE_TEMPLATE/
```

## Pull requests

Keep one game/version per PR. Include the exact original-file hash, purpose of each code patchpoint, safety/rollback strategy, and separate verified results from hypotheses. Avoid changing global WHDLoad-Wrapper settings for a problem local to one game.

Do **not** commit Amiga commercial data, MOD samples, original .slave binaries, ROMs, private SSH credentials or working-disk images.

## Licensing

Before redistributing binaries or accepting substantial external code, coordinate rights with the code's respective author. Repository tooling and experimental source currently carry no express open-source license; see [LEGAL.md](LEGAL.md). This can be updated explicitly by the project owner.
