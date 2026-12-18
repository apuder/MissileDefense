#!/usr/bin/env python3
"""Exercise level-three missile/barrier cleanup with native graphics and sound.

Checks partial missiles, slots, both players, semigraphics bit positions,
neighboring barrier pixels, scoring and the subsequent visible buffer copy.
No Z80 instructions or graphics routines are stubbed.
"""
import argparse
import ctypes as C
from pathlib import Path
import runpy


def pixel(memory, base, x, y, on=True):
    address = base + (y // 3) * 64 + x // 2
    mask = 1 << (2 * (y % 3) + x % 2)
    memory[address] = memory[address] | mask if on else memory[address] & ~mask


def check_case(s, lib, initialized, sy, player, slot, offset, voice, layer='shield', render=False):
    m = s['Machine'](lib, initialized)
    x, y = 20 + offset % 2, 18 + offset % 3
    m.mem[sy['mvs_SCB']+7:sy['mvs_SCB']+9] = bytes((x, y+1))
    m.mem[sy['g3_KEYBUF']] = 0
    m.mem[sy['g3_BUFF4']:sy['g3_BUFF4']+1920] = bytes((0x80,)) * 1920
    for number in (1, 2, 3):
        value = (8 << 8) | (y + 3*number) if number < slot else 0
        address = sy[f'g2_BMB{number}']
        m.mem[address:address+2] = value.to_bytes(2, 'little')
    m.mem[0x3840] = 0x80
    m.run(sy['g3_KEYMOV'])
    m.mem[0x3840] = 0
    address = sy[f'g2_BMB{slot}']
    assert int.from_bytes(m.mem[address:address+2], 'little') == (x << 8) | y
    if voice == 'quiet':
        m.run(sy['snd_async_stop'])
    elif voice == 'hit':
        m.run(sy['snd_hit'])
    edges = len(m.edges)
    base = sy['g3_BUFF5' if layer == 'shield' else 'g3_BUFF4']
    impact = x + offset
    # Neighboring semigraphics bits and a pixel beyond impact must survive.
    for px, py in ((impact, y), (impact, y-1), (impact, y+1), (impact+1, y)):
        pixel(m.mem, base, px, py)
    expected = bytearray(m.mem[base:base+960])
    if layer == 'shield':
        pixel(expected, 0, impact, y, on=False)
    score = sy[f'g1_SCRE{player}']
    old_score = int(m.mem[score:score+7].decode('ascii'))
    before = s['without_iy'](m.state())
    for routine in ('g3_SETBB4', 'g3_RESBB4', 'g3_SETBB5', 'g3_RESBB5'):
        m.run(sy[routine])
    assert s['without_iy'](m.state()) == before, (player, slot, offset, voice, 'caller registers')
    assert m.mem[address:address+2] == bytes(2), 'Collision did not release its missile slot'
    actual = m.mem[base:base+960]
    different = [(i, a, b) for i, (a, b) in enumerate(zip(actual, expected)) if a != b]
    assert not different, (player, slot, offset, voice, layer, 'missile debris / damaged neighbors', different[:8])
    other = sy['g3_BUFF4' if layer == 'shield' else 'g3_BUFF5']
    assert m.mem[other:other+960] == bytes((0x80,))*960, 'Temporary missile leaked into the other layer'
    assert int(m.mem[score:score+7].decode('ascii')) == old_score + (20 if layer == 'shield' else 0)
    if voice == 'quiet':
        assert len(m.edges) == edges
    else:
        assert len(m.edges) > edges, 'Sound did not continue through collision cleanup'
    if render:
        m.run(sy['g3_COPYBF'])
        m.run(sy['g1_BFSCR'])
        assert m.mem[0x3C40:0x4000] == expected, 'Next frame displays projectile debris'
        # A subsequent frame must not resurrect the consumed missile.
        for routine in ('g2_MOVBMB', 'g3_SETBB4', 'g3_RESBB4', 'g3_SETBB5', 'g3_RESBB5', 'g3_COPYBF', 'g1_BFSCR'):
            m.run(sy[routine])
        assert m.mem[0x3C40:0x4000] == expected


def main():
    root = Path(__file__).resolve().parents[1]
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    p.add_argument('--cmd', type=Path, default=root / 'missile.cmd')
    p.add_argument('--sym', type=Path, default=root / '.tmp/missile.sym')
    args = p.parse_args()
    s = runpy.run_path(str(root / 'tools/check-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    memory, _ = s['load_cmd'](args.cmd)
    sy = s['symbols'](args.sym)
    cases = 0
    for player in (1, 2):
        m = s['Machine'](lib, memory)
        m.mem[sy['g1_CRNPLY']] = player
        m.mem[sy['g1_NUMPLY']] = 2
        for number in (1, 2):
            m.mem[sy[f'g1_NUMSH{number}']] = 4
            score = sy[f'g1_SCRE{number}']
            m.mem[score:score+7] = b'0000000'
        m.mem[sy['ext_ATMFLG']] = 0
        m.mem[0x3840] = 1
        m.run(sy['g3_DIMEN3'], stop=sy['g3_LOOP'], max_steps=5_000_000)
        m.mem[0x3840] = 0
        for slot in (1, 2, 3):
            for offset in range(10):
                for voice in ('quiet', 'shot', 'hit'):
                    check_case(s, lib, m.mem, sy, player, slot, offset, voice,
                               render=offset in (0, 5, 9))
                    cases += 1
            for offset in (0, 5, 9):
                for voice in ('quiet', 'shot', 'hit'):
                    check_case(s, lib, m.mem, sy, player, slot, offset, voice, layer='terrain', render=True)
    print(f'level-three shield: {cases} real launch/collision cases; all slots and both players; '
          'offsets 0–9, sound idle/shot/hit, intact neighbors and one score award')
    print('terrain collision unchanged; subsequent merged and visible frames contain no projectile debris')


if __name__ == '__main__':
    main()
