#!/usr/bin/env python3
"""Check level-three scroll compensation, landscape and native frame timings.

Uses the real initialized stage and sequencer; no Z80 opcodes are stubbed.
An optional snapshot has missile.cmd, missile.sym and gameplay-timing.json.
"""
import argparse
import ctypes as C
import json
from pathlib import Path
import runpy


def initialized(s, lib, memory, sy):
    m = s['Machine'](lib, memory)
    m.mem[sy['g1_CRNPLY']] = m.mem[sy['g1_NUMPLY']] = 1
    m.mem[sy['g1_NUMSH1']] = 4
    m.mem[sy['ext_ATMFLG']] = 0
    m.mem[0x3840] = 1
    m.run(sy['g3_DIMEN3'], stop=sy['g3_LOOP'], max_steps=5_000_000)
    m.mem[0x3840] = 0
    return m


def check_delay(s, lib, memory, sy, manifest):
    seed = initialized(s, lib, memory, sy).mem
    slots = [sy[f'g2_BMB{n}'] for n in (1, 2, 3)] + [sy[f'g3_BAL{n}'] for n in (1, 2, 3)]
    cases = 0
    for effect in ('quiet', 'shot', 'hit'):
        for scrolling in (0, 1):
            for mask in range(64):
                # Quiet covers every slot combination. Active covers both
                # saturation and the smallest positive scrolling budget (40).
                if effect != 'quiet' and mask not in (0, 3, 7, 31, 32, 63):
                    continue
                m = s['Machine'](lib, seed)
                for bit, address in enumerate(slots):
                    # Cover high-only as well as low-only nonzero coordinates.
                    value = (0x100 if bit % 2 else 1) if mask & (1 << bit) else 0
                    m.mem[address:address+2] = value.to_bytes(2, 'little')
                m.mem[sy['g3_COUNT']] = scrolling
                if effect != 'quiet':
                    m.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
                expected = max(0, sum((500 if bit < 3 else 380)
                                     for bit in range(6) if not mask & (1 << bit)) - 1600*scrolling)
                before = [bytes(m.mem[a:a+2]) for a in slots]
                m.cpu.pc = sy[manifest['entries']['g3_LOOP']]
                calls = []
                for _ in range(500_000):
                    pc = m.cpu.pc
                    if pc == sy['g3_delay_done']:
                        break
                    if pc == sy['mvs_timed_delay']:
                        calls.append(m.cpu.main.words[3])
                    lib.Z80Execute(C.byref(m.cpu))
                else:
                    raise AssertionError(('delay runaway', effect, scrolling, mask, hex(m.cpu.pc)))
                assert calls == ([expected] if expected else []), (effect, scrolling, mask, calls, expected)
                assert before == [bytes(m.mem[a:a+2]) for a in slots]
                assert m.mem[sy['g3_COUNT']] == scrolling
                cases += 1
    print(f'delay budget: {cases} cases; all 64 slot combinations, quiet/shot/hit, '
          'scrolling/stopped, saturation without a zero-count wait')


def check_landscape(s, lib, memory, sy):
    for effect in ('quiet', 'shot', 'hit'):
        m = initialized(s, lib, memory, sy)
        if effect != 'quiet':
            m.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
        start = m.mem[sy['g3_COUNT']]
        assert start == 64
        for count in range(64, -1, -1):
            if effect != 'quiet' and count == 1:
                # Exercise the boss handoff and stopped delay with a live cue.
                m.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
            expected = bytearray(m.mem)
            if count:
                expected[sy['g3_COUNT']] = count-1
                dest = sy['g3_BUFF4']
                expected[dest:dest+1920] = expected[dest+1:dest+1921]
                for number, offset in ((2, 63), (3, 1023)):
                    address = sy[f'g3_POIBF{number}']
                    pointer = int.from_bytes(expected[address:address+2], 'little') + 1
                    expected[address:address+2] = pointer.to_bytes(2, 'little')
                    for row in range(15):
                        expected[dest+offset+64*row] = expected[pointer+64*row]
                if count == 1:
                    boss = sy['g3_ALNSCB']
                    expected[sy['mvs_SCB']+9:sy['mvs_SCB']+18] = expected[boss:boss+9]
            state = s['without_iy'](m.state())
            m.run(sy['g3_MOVLND'])
            assert s['without_iy'](m.state()) == state, (effect, count, 'registers')
            for address, size in ((sy['g3_BUFF4'], 1920), (sy['g3_COUNT'], 1),
                                  (sy['g3_POIBF2'], 4), (sy['mvs_SCB'], 270)):
                assert m.mem[address:address+size] == expected[address:address+size], (effect, count, hex(address))
    print('landscape: all 64 scrolling steps, boss handoff and stopped state byte-exact; '
          'caller registers preserved with quiet/shot/hit sound')


def frame_times(s, lib, directory, snapshot=False):
    memory, _ = s['load_cmd'](directory / 'missile.cmd')
    build = directory if snapshot else directory / '.tmp'
    sy = s['symbols'](build / 'missile.sym')
    manifest = json.loads((build / 'gameplay-timing.json').read_text())
    result = []
    for effect in ('quiet', 'shot', 'hit'):
        for scrolling in (True, False):
            m = initialized(s, lib, memory, sy)
            # Keep the same valid boss and empty missile slots in both scenes,
            # so only the landscape state differs. This is a controlled CPU
            # workload, not an average frame rate for a complete playthrough.
            boss, control = sy['g3_ALNSCB'], sy['mvs_SCB']+9
            m.mem[control:control+9] = m.mem[boss:boss+9]
            m.mem[sy['g3_COUNT']] = 64 if scrolling else 0
            if effect != 'quiet':
                m.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
            root = sy[manifest['entries']['g3_LOOP']]
            m.cpu.pc = root
            start = m.cpu.tstates
            for _ in range(3_000_000):
                lib.Z80Execute(C.byref(m.cpu))
                if m.cpu.pc == root:
                    break
            else:
                raise AssertionError(('frame runaway', effect, scrolling, hex(m.cpu.pc)))
            elapsed = m.cpu.tstates-start
            result.append(dict(effect=effect, scrolling=scrolling, T=elapsed, ms=elapsed/2027.52))
    return result


def main():
    root = Path(__file__).resolve().parents[1]
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    p.add_argument('--baseline-dir', type=Path)
    p.add_argument('--out', type=Path, default=root / '.tmp/level3-timing.json')
    args = p.parse_args()
    s = runpy.run_path(str(root / 'tools/check-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    memory, _ = s['load_cmd'](root / 'missile.cmd')
    sy = s['symbols'](root / '.tmp/missile.sym')
    manifest = json.loads((root / '.tmp/gameplay-timing.json').read_text())
    check_delay(s, lib, memory, sy, manifest)
    check_landscape(s, lib, memory, sy)
    sequencer = runpy.run_path(str(root / 'tools/check-persistent-sound.py'))
    for count in (1, 0):
        for effect in ('shot', 'hit'):
            print(f'live sequencer at scroll count {count}:', flush=True)
            sequencer['run_stage'](s, lib, memory, sy, manifest, 3, effect, scroll_count=count)
    report = dict(clock_hz=2_027_520, current=frame_times(s, lib, root))
    if args.baseline_dir:
        report['baseline'] = frame_times(s, lib, args.baseline_dir.resolve(), snapshot=True)
    for index, case in enumerate(report['current']):
        line = f"{case['effect']} {'scrolling' if case['scrolling'] else 'stopped'}: {case['T']} T / {case['ms']:.3f} ms"
        if 'baseline' in report:
            old = report['baseline'][index]
            line += f" (previously {old['ms']:.3f} ms)"
            if case['scrolling']:
                assert case['T'] < old['T'], line
        print(line)
    # Quiet scrolling and stopped frames should consume the same CPU budget
    # within 1 ms; sounding frames still incur additional copy service work.
    assert abs(report['current'][0]['T']-report['current'][1]['T']) < 2028
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(report, indent=2)+'\n')


if __name__ == '__main__':
    main()
