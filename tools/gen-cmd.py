#!/usr/bin/env python3
import argparse
import re
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate a TRS-80 CMD image from pasmo output files.",
    )
    parser.add_argument("--bin", dest="bin_path", required=True, help="Input binary file")
    parser.add_argument("--sym", dest="sym_path", required=True, help="Pasmo symbol file")
    parser.add_argument("--dbg", dest="dbg_path", required=True, help="Pasmo debug listing")
    parser.add_argument("--out", dest="out_path", required=True, help="Output CMD file")
    return parser.parse_args()


def parse_entry_point(sym_lines: list[str]) -> int:
    entry_token = next(
        (
            line.split()[-1]
            for line in sym_lines
            if line.split() and line.split()[0] == "entry_point"
        ),
        None,
    )
    if entry_token is None:
        raise ValueError("entry_point symbol not found in symbol table")

    return int(re.sub(r"[Hh]$", "", entry_token), 16)


def parse_base_address(dbg_lines: list[str]) -> int:
    base_matches = [re.match(r"^([0-9A-Fa-f]+):", line) for line in dbg_lines]
    base_token = next((match.group(1) for match in base_matches if match), None)
    if base_token is None:
        raise ValueError("unable to determine binary start address from pasmo debug output")

    return int(base_token, 16)


def main() -> None:
    args = parse_args()
    data = Path(args.bin_path).read_bytes()
    sym_lines = Path(args.sym_path).read_text().splitlines()
    dbg_lines = Path(args.dbg_path).read_text().splitlines()

    entry = parse_entry_point(sym_lines)
    base = parse_base_address(dbg_lines)

    if len(data) % 256 != 0:
        raise ValueError(f"binary size must be multiple of 256, got {len(data)}")

    # Explicit assembler regions let constant high-RAM tables coexist with
    # stage buffers and the stack without loading the zero-filled ORG gap.
    symbol_map = {
        parts[0]: int(parts[-1].rstrip("Hh"), 16)
        for line in sym_lines if len(parts := line.split()) == 3 and parts[1] == "EQU"
    }
    regions = []
    index = 0
    while f"cmd_load_{index}_start" in symbol_map:
        start = symbol_map[f"cmd_load_{index}_start"]
        end = symbol_map[f"cmd_load_{index}_end"]
        # Pasmo wraps a label immediately after FFFFh to zero. A final full
        # RAM page still ends at the exclusive binary boundary 10000h.
        if end == 0 and base + len(data) == 0x10000:
            end = 0x10000
        if start % 256 or end % 256 or not base <= start < end <= base + len(data):
            raise ValueError(f"invalid CMD load region {start:04X}..{end:04X}")
        if regions and start < regions[-1][1]:
            raise ValueError("CMD load regions overlap")
        regions.append((start, end))
        index += 1
    if not regions:
        regions = [(base, base + len(data))]
    if not any(start <= entry < end for start, end in regions):
        raise ValueError("CMD entry point is outside load regions")
    out = b"".join(
        bytes((0x01, 0x02, address & 0xFF, address >> 8))
        + data[address-base:address-base+256]
        for start, end in regions for address in range(start, end, 256)
    ) + bytes((0x02, 0x02, entry & 0xFF, (entry >> 8) & 0xFF))

    Path(args.out_path).write_bytes(out)


if __name__ == "__main__":
    main()
