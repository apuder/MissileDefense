#!/usr/bin/env python3
"""Measure three initialized loops per stage with quiet/shot/hit sound.

Effects are initialized immediately before the first loop; no opcode is
stubbed. This is a repeatable CPU workload, not a general frame-rate claim.
An optional snapshot directory contains missile.cmd, missile.sym and
timing manifest gameplay-timing.json from the comparison build.
"""
import argparse
from collections import Counter
import ctypes as C
import hashlib
import json
from pathlib import Path
import runpy
import statistics


def profile(s, lib, directory, snapshot=False):
    memory, _ = s['load_cmd'](directory / 'missile.cmd')
    build = directory if snapshot else directory / '.tmp'
    sy = s['symbols'](build / 'missile.sym')
    manifest = json.loads((build / 'gameplay-timing.json').read_text())
    sites = {sy[site['label']]: site for site in manifest['sites']}
    result = []
    for stage in (1, 2, 3):
        for effect in ('quiet', 'shot', 'hit'):
            m = s['Machine'](lib, memory)
            m.mem[sy['g1_CRNPLY']] = m.mem[sy['g1_NUMPLY']] = 1
            m.mem[sy['g1_NUMSH1']] = 4
            m.mem[sy['ext_ATMFLG']] = 0
            m.mem[0x3840] = 1
            m.run(sy[f'g{stage}_DIMEN{stage}'], stop=sy[f'g{stage}_LOOP'], max_steps=5_000_000)
            m.mem[0x3840] = 0
            if effect != 'quiet':
                m.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
            root = sy[manifest['entries'][f'g{stage}_LOOP']]
            m.cpu.pc = root
            start = m.cpu.tstates
            current = None
            counts, costs, frames = Counter(), Counter(), []
            for _ in range(5_000_000):
                pc, t = m.cpu.pc, m.cpu.tstates
                if current and pc == current[0]:
                    counts[current[2]] += 1
                    costs[current[2]] += t - current[1]
                    current = None
                if pc == root and t > start:
                    frames.append(dict(T=t-start, ms=(t-start)/2027.52,
                                       calls=dict(counts), service_T=dict(costs)))
                    counts.clear()
                    costs.clear()
                    start = t
                    if len(frames) == 3:
                        break
                if pc in sites:
                    assert current is None
                    mode = ('active' if m.mem[sy['snd_voice_active']] else
                            'clock_idle' if m.mem[sy['snd_force_clock']] else 'inactive')
                    current = pc+3, t, mode
                lib.Z80Execute(C.byref(m.cpu))
            else:
                raise AssertionError(f'Runaway stage {stage}, {effect}, PC {m.cpu.pc:04X}')
            result.append(dict(stage=stage, effect=effect, frames=frames))
    return dict(cmd_sha256=hashlib.sha256((directory / 'missile.cmd').read_bytes()).hexdigest(),
                cases=result)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    p.add_argument('--baseline-dir', type=Path)
    p.add_argument('--out', type=Path, default=Path('.tmp/gameplay-performance.json'))
    p.add_argument('--require-faster', action='store_true')
    args = p.parse_args()
    root = Path(__file__).resolve().parents[1]
    s = runpy.run_path(str(root / 'tools/check-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    report = dict(clock_hz=2_027_520, current=profile(s, lib, root))
    if args.baseline_dir:
        report['baseline'] = profile(s, lib, args.baseline_dir.resolve(), snapshot=True)
    for index, case in enumerate(report['current']['cases']):
        times = [frame['ms'] for frame in case['frames']]
        # Quiet: median of three loops. Active: first loop, with a cue pending.
        value = statistics.median(times) if case['effect'] == 'quiet' else times[0]
        label = f"level {case['stage']} {case['effect']}: {value:.3f} ms"
        if 'baseline' in report:
            previous = report['baseline']['cases'][index]
            old = [frame['ms'] for frame in previous['frames']]
            old_value = statistics.median(old) if case['effect'] == 'quiet' else old[0]
            label += f' vs {old_value:.3f} ms; {100*(1-value/old_value):.1f}% less CPU time'
            if args.require_faster:
                assert value < old_value, label
        print(label)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(report, indent=2)+'\n')


if __name__ == '__main__':
    main()
