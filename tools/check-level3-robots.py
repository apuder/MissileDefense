#!/usr/bin/env python3
"""Exercise native level-three robot spawning, distribution and slot bounds."""
import argparse
from collections import Counter
import ctypes as C
import json
from pathlib import Path
import runpy


def main():
    root = Path(__file__).resolve().parents[1]
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    args = p.parse_args()
    s = runpy.run_path(str(root / 'tools/check-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    memory, _ = s['load_cmd'](root / 'missile.cmd')
    sy = s['symbols'](root / '.tmp/missile.sym')
    timing = json.loads((root / '.tmp/gameplay-timing.json').read_text())
    helpers = runpy.run_path(str(root / 'tools/check-level3-timing.py'))
    previous_turn = bytearray(memory)
    previous_turn[sy['g3_spawn_phase']] = 1
    initialized = helpers['initialized'](s, lib, previous_turn, sy).mem
    rng = sy['g3_robot_rng']
    base = sy['mvs_SCB']+18
    assert initialized[rng+1] == 0xA5, 'Turn initialization must seed a nonzero state'
    assert initialized[sy['g3_spawn_phase']] == 0, 'Each turn must reset the spawn interval'

    # Execute every state of the assembled generator, checking its actual
    # period and the distribution after rejection sampling into 20 cells.
    m = s['Machine'](lib, initialized)
    m.mem[rng:rng+2] = (0xACE1).to_bytes(2, 'little')
    states, cells, pairs = set(), Counter(), Counter()
    previous = None
    rejected = longest_rejection = 0
    for _ in range(65535):
        m.run(sy['g3_robot_random'])
        state = int.from_bytes(m.mem[rng:rng+2], 'little')
        assert state and state not in states
        states.add(state)
        sample = m.cpu.main.bytes[1] & 31
        if sample < 20:
            cells[sample] += 1
            if previous is not None:
                pairs[previous, sample] += 1
            previous = sample
            rejected = 0
        else:
            rejected += 1
            longest_rejection = max(longest_rejection, rejected)
    assert state == 0xACE1 and len(cells) == 20
    assert max(cells.values())-min(cells.values()) <= 1
    assert len(pairs) == 400 and min(pairs.values()) >= 90 and max(pairs.values()) <= 115
    print(f'RNG: 65,535 unique nonzero states; all 20 cells have {min(cells.values())}'
          f'–{max(cells.values())} accepted samples; longest rejection run {longest_rejection}')
    print(f'spatial variety: all 400 consecutive cell pairs occur '
          f'{min(pairs.values())}–{max(pairs.values())} times')

    reference = None
    for effect in ('quiet', 'shot', 'hit'):
        m = s['Machine'](lib, initialized)
        m.mem[rng:rng+2] = (0xACE1).to_bytes(2, 'little')
        if effect != 'quiet':
            m.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
        sequence = []
        for attempt in range(512):
            m.mem[base:base+180] = bytes(180)
            before = bytes(m.mem)
            m.run(sy['g3_spawn_robot'])
            robots = [n for n in range(20) if m.mem[base+9*n+1]]
            assert len(robots) == 1, (effect, attempt, robots)
            cell = robots[0]
            sequence.append(cell)
            row, col = divmod(cell, 4)
            pointer = sy['g2_BUFF1']+148+128*row+4*col
            expected = bytes((4, 4, pointer & 255, pointer >> 8, 1, 0, 0,
                              40+8*col, 8+6*row))
            assert m.mem[base+9*cell:base+9*cell+9] == expected
            # Protect the player, boss, unused SCBs and neighboring game data.
            assert m.mem[base-18:base] == before[base-18:base]
            assert m.mem[base+180:base+270] == before[base+180:base+270]
            assert m.mem[base:base+9*cell] == bytes(9*cell)
            assert m.mem[base+9*(cell+1):base+180] == bytes(9*(19-cell))
        assert len(set(sequence)) == 20
        if reference is None:
            reference = sequence
        else:
            assert sequence == reference, 'Audio workload changed the chosen robot positions'
    print('spawning: all 20 positions and exact sprite/bomb coordinates; player/boss/unused '
          'SCBs intact; identical random sequence with quiet/shot/hit sound')

    # Occupied cells include robots and explosions. Neither may be replaced.
    m = s['Machine'](lib, initialized)
    for cell in range(20):
        m.mem[base+cell*9:base+cell*9+9] = bytes((7 if cell % 2 else 4, 4, 0, 70, 1, 2, 3, 40, 8))
    expected = bytes(m.mem[base-18:base+270])
    for _ in range(256):
        m.run(sy['g3_spawn_robot'])
        assert m.mem[base-18:base+270] == expected
    print('occupied field: live robots and unfinished explosions preserved; no retries for occupied cells')

    # Enter the real frame at its spawn tick and stop just before bomb
    # selection. Retain the interval and RNG state between frames.
    spawn = next(site for site in timing['sites']
                 if 'call g3_spawn_tick' in site['instructions'])
    spawn_calls = {sy[label] for site in timing['sites']
                   for instruction, label in zip(site['instructions'], site['opcodes'])
                   if instruction.split(';', 1)[0].strip() == 'call g3_spawn_tick'}
    assert len(spawn_calls) == 1
    m = s['Machine'](lib, initialized)
    births = 0
    for frame in range(1024):
        m.mem[base:base+180] = bytes(180)
        m.cpu.pc = sy[spawn['label']]
        ticks = attempts = 0
        old_rng = bytes(m.mem[rng:rng+2])
        for _ in range(20000):
            if m.cpu.pc == sy['g3_SETAL4']:
                break
            if m.cpu.pc in spawn_calls:
                ticks += 1
            if m.cpu.pc == sy['g3_SETAL3']:
                attempts += 1
            lib.Z80Execute(C.byref(m.cpu))
        else:
            raise AssertionError('Spawn segment did not finish')
        expected = 1 if frame % 4 == 3 else 0
        assert ticks == 1 and attempts == expected, (frame, ticks, attempts)
        count = sum(bool(m.mem[base+9*n+1]) for n in range(20))
        assert count == expected, (frame, count)
        if not expected:
            assert m.mem[rng:rng+2] == old_rng, 'Skipped loops must leave position RNG unchanged'
        births += count
    assert births == 256
    print('frequency: exactly one attempt every four frames; 256 births in 1,024 empty-field frames')


if __name__ == '__main__':
    main()
