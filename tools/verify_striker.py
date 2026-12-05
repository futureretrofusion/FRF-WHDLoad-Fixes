#!/usr/bin/env python3
"""Validate experimental FRF Striker v0.4 slave against a locally owned original.

Static signatures do not establish actual Pi3 gameplay, sound or input correctness.
"""
from __future__ import annotations

import argparse
import hashlib
import struct
from pathlib import Path

from prepare_striker import ORIGINAL_HASHES, require_hash


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--original-slave", type=Path, required=True)
    p.add_argument("--game-dir", type=Path, required=True)
    p.add_argument("--patched-slave", type=Path, required=True)
    args = p.parse_args()

    original = require_hash(args.original_slave, ORIGINAL_HASHES["Striker.slave"])
    boot = require_hash(args.game_dir / "AMIGA", ORIGINAL_HASHES["AMIGA"])
    game = require_hash(args.game_dir / "AMIG1AB", ORIGINAL_HASHES["AMIG1AB"])
    patched = args.patched_slave.read_bytes()

    assert len(original) == 384
    assert patched[:4] == bytes.fromhex("000003f3")
    assert patched[0x24:0x2C] == b"WHDLOADS"
    assert patched[-4:] == bytes.fromhex("000003f2")
    code = patched[0x20:-4]
    oldcode = original[0x20:-4]
    assert struct.unpack_from(">I", patched, 0x1C)[0] * 4 == len(code), "unexpected hunk size"
    assert code[:0x0D6] == oldcode[:0x0D6], "original loader prologue changed"
    assert code[0x0D6:0x0D8] == bytes.fromhex("6000"), "boot patch not reachable"
    disp = struct.unpack_from(">h", code, 0x0D8)[0]
    hook = 0x0D8 + disp
    assert code[hook:hook+2] == bytes.fromhex("6100"), "boot redirect target incorrect"
    assert code[0x0DA:0x106] == oldcode[0x0DA:0x106], "original loader differs"
    assert code[0x106:0x108] == bytes.fromhex("6154"), "post-load hook absent"
    assert code[0x108:0x15C] == oldcode[0x108:0x15C], "original slave loader changed"
    for tag in ("88000007", "88000008", "88000009"):
        assert bytes.fromhex(tag) in code, f"missing CUSTOM option {tag}"
    for marker in ("357c4eb900d2", "357c4eb901f6", "0ca930384010027c",
                   "0ca9807840120280", "30384088", "527900015dae"):
        assert bytes.fromhex(marker) in code, f"missing marker {marker}"
    assert code.count(bytes.fromhex("223900dff004")) == 2, "intro PAL beam timing not present"
    assert boot[0xD2:0xD8] == boot[0x1F6:0x1FC] == bytes.fromhex("203c000f4240")
    assert game[0x266:0x26C] == bytes.fromhex("527900015dae")
    assert game[0x27C:0x284] == bytes.fromhex("3038401080784012")

    print("PASS: verified game version, original slave preservation, boot/title/game timing patchpoints")
    print("Candidate SHA-256:", hashlib.sha256(patched).hexdigest())
    print("Candidate size:", len(patched), "bytes")
    print("NOT VERIFIED: gameplay and audio on real Pi3/Pi4/Pi5 hardware.")


if __name__ == "__main__":
    main()
