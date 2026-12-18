#!/usr/bin/env python3
"""Check real level-two rock hits while the persistent voice and game overlap."""
import argparse
import ctypes as C
import json
from pathlib import Path
import runpy


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    p.add_argument('--wav-dir', type=Path)
    args = p.parse_args()
    root = Path(__file__).resolve().parents[1]
    support = runpy.run_path(str(root / 'tools/check-sound.py'))
    checker = runpy.run_path(str(root / 'tools/check-persistent-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(support['Context'])]
    lib.Z80Execute.restype = None
    memory, _ = support['load_cmd'](root / 'missile.cmd')
    syms = support['symbols'](root / '.tmp/missile.sym')
    manifest = json.loads((root / '.tmp/gameplay-timing.json').read_text())
    checker['run_stage'](support, lib, memory, syms, manifest, 2, 'hit', args.wav_dir)


if __name__ == '__main__':
    main()
