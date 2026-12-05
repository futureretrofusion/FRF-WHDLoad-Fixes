#!/usr/bin/env python3
"""Reconstruct local build inputs for FRF's Striker patch from an owned installation.

No original WHDLoad slave or game data is distributed by this repository.
Everything named code_part*.bin stays in the caller's gitignored build directory.
"""
from __future__ import annotations

import argparse
import hashlib
import shutil
from pathlib import Path

ORIGINAL_HASHES = {
    "Striker.slave": "94ca53553908fc8ce1569e71e9e2c453c093ac0aebef37e4222966e0b21cae0c",
    "AMIGA": "ce330cb3fc57001ef9957efbe76f0c79895e48be7fcb79ba5179100540aa81c6",
    "AMIG1AB": "dc9038b0fad12ad52068d772a1231acf4509aad495e040d44b034158edc7eb54",
}


def require_hash(path: Path, expected: str) -> bytes:
    data = path.read_bytes()
    actual = hashlib.sha256(data).hexdigest()
    if actual != expected:
        raise SystemExit(
            f"REFUSED: {path} SHA-256 mismatch\n"
            f" expected {expected}\n      got {actual}\n"
            "This experiment supports only the verified original Striker edition."
        )
    return data


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--original-slave", type=Path, required=True, help="Galahad original Striker.slave v1.0, 384 bytes")
    parser.add_argument("--game-dir", type=Path, required=True, help="Directory containing original AMIGA and AMIG1AB")
    parser.add_argument("--outdir", type=Path, default=Path("build/striker"), help="Gitignored generated build directory")
    args = parser.parse_args()

    slave = require_hash(args.original_slave, ORIGINAL_HASHES["Striker.slave"])
    amiga = require_hash(args.game_dir / "AMIGA", ORIGINAL_HASHES["AMIGA"])
    game = require_hash(args.game_dir / "AMIG1AB", ORIGINAL_HASHES["AMIG1AB"])

    assert len(slave) == 384 and slave[:4] == bytes.fromhex("000003f3")
    assert slave[0x24:0x2C] == b"WHDLOADS"
    assert slave[-4:] == bytes.fromhex("000003f2")
    assert amiga[0xD2:0xD8] == amiga[0x1F6:0x1FC] == bytes.fromhex("203c000f4240")
    assert game[0x266:0x26C] == bytes.fromhex("527900015dae")
    assert game[0x27C:0x284] == bytes.fromhex("3038401080784012")

    # The WHDLoad code section of the *user's* Galahad slave. The FRF assembly
    # imports these fragments at their original offsets so original loader
    # behaviour is retained. Do not commit or redistribute generated .bin files.
    code = slave[0x20:0x17C]
    assert len(code) == 0x15C
    assert code[0xD6:0xDA] == bytes.fromhex("615e257c")
    assert code[0x106:0x108] == bytes.fromhex("612e")

    slices = {
        "code_part0a.bin": code[0x000:0x0D6],
        "code_part0b.bin": code[0x0DA:0x0F2],
        # Locally redirect the original callback to FRF postload.
        # Only these two bytes differ from the caller's original code.
        "code_part0c.bin": code[0x0F2:0x106] + bytes.fromhex("6154") + code[0x108:0x118],
        "code_part1.bin": code[0x118:0x136],
        "code_part2.bin": code[0x136:0x15C],
    }
    out = args.outdir
    out.mkdir(parents=True, exist_ok=True)
    for filename, data in slices.items():
        (out / filename).write_bytes(data)
    source = Path(__file__).resolve().parents[1] / "patches/striker-1992/v0.4/Striker_FRF_Timing_TEST_v0_4.s"
    shutil.copyfile(source, out / source.name)
    print(f"Prepared FRF Striker patch source in {out}")
    print("Private original loader fragments generated; DO NOT add them to Git.")
    print("Compile from build directory using:")
    print(f"  cd '{out}'")
    print("  vasmm68k_mot -m68000 -Fhunkexe -nosym -o Striker_FRF_Timing_TEST_v0_4.slave Striker_FRF_Timing_TEST_v0_4.s")


if __name__ == "__main__":
    main()
