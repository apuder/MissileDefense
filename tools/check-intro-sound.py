#!/usr/bin/env python3
"""Check the accelerating two-note splash, counted animation and fanfare handoff."""
import argparse
from collections import Counter, defaultdict
import ctypes as C
from pathlib import Path
import runpy


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', type=Path, required=True)
    p.add_argument('--wav-dir', type=Path)
    args = p.parse_args()
    root = Path(__file__).resolve().parents[1]
    s = runpy.run_path(str(root / 'tools/check-sound.py'))
    music = runpy.run_path(str(root / 'tools/gen-intro-music.py'))
    text, notes = music['compile_music']()
    pickup_text, pickup = music['compile_pickup']()
    assert (root / 'intro-music.inc').read_text() == text
    assert (root / 'intro-pickup.inc').read_text() == pickup_text
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    mem, _ = s['load_cmd'](root / 'missile.cmd')
    sy = s['symbols'](root / '.tmp/missile.sym')
    clock = music['CLOCK']
    if args.wav_dir:
        args.wav_dir.mkdir(parents=True, exist_ok=True)

    def new():
        return s['Machine'](lib, mem)

    def restored(m):
        for start, end in (('snd_instructions_image_start', 'snd_instructions_image_end'),
                           ('snd_intro_image_start', 'snd_intro_image_end'),
                           ('snd_splash_play', 'snd_end'),
                           ('cmd_load_2_start', 'cmd_load_2_end')):
            assert m.mem[sy[start]:sy[end]] == mem[sy[start]:sy[end]], (start, 'modified code')

    def check_notes(m, entries, rows):
        assert len(entries) == len(rows)+1
        assert [b[1]-a[1] for a, b in zip(entries, entries[1:])] == [r['tstates'] for r in rows]
        for entry, note in zip(entries, rows):
            start = entry[2]
            sounded = m.edges[start:start + 2*note['cycles']]
            assert [v for _, _, v in sounded] == [1, 2]*note['cycles']
            assert m.edges[start + len(sounded)][2] == 0
            # Both half-wave timings must match the unmodified fanfare even
            # during drawing. The shorter high counter cancels the work slot.
            for k, (a, b) in enumerate(zip(sounded, sounded[1:])):
                assert b[0]-a[0] == 16*note['count'] + (17 if k % 2 == 0 else 104)
        return [m.edges[entry[2]][0] for entry in entries[:-1]]

    assert sy['snd_splash_timer'] == 0xD7F1
    assert sy['snd_splash_mask'] < 0xD800
    assert sy['snd_end'] < sy['snd_cache_dummy']-5
    assert sy['snd_intro_image_end'] < 0xEE80
    m = new()
    before = m.state()
    m.trace_points = {sy['snd_intro_note']}
    m.run(sy['snd_intro_jingle'])
    assert m.state() == before
    check_notes(m, m.trace, notes)
    jingle_T = sum(r['tstates'] for r in notes)+198
    assert m.cpu.tstates == jingle_T
    assert 3.49 < jingle_T/clock < 3.51
    assert max(abs(r['cents']) for r in notes) < 10
    restored(m)
    print(f'fanfare: unchanged {len(notes)} notes; exact half waves and durations; {jingle_T/clock:.6f}s')
    if args.wav_dir:
        s['write_wav'](args.wav_dir/'splash-jingle.wav', m.edges, m.cpu.tstates, clock=clock)

    m = new()
    m.mem[0x3C00:0x4000] = bytes((0x80,))*1024
    before = m.state()
    sp = m.cpu.main.words[6]-2
    m.cpu.main.words[6] = sp
    m.mem[sp:sp+2] = bytes((0, 1))
    m.cpu.pc = sy['int_DRAW']
    pads = {value: name.removeprefix('snd_splash_pad_') for name, value in sy.items()
            if name.startswith('snd_splash_pad_')}
    counts, costs = Counter(), defaultdict(set)
    entries, jingle_entry = [], None
    current = None
    expected = bytearray((0x80,))*1024
    for row in range(8):
        expected[3*64+6+row*64:3*64+59+row*64] = mem[sy['int_SCRPIC']+row*53:sy['int_SCRPIC']+(row+1)*53]
    line = bytearray((0x80,))*1024
    for x in range(13, 118):
        line[3*64+x//2] |= 1 << (x % 2)
    for _ in range(6_000_000):
        pc, t = m.cpu.pc, m.cpu.tstates
        if pc == 0x100:
            break
        if current and pc == current['return']:
            elapsed = t-current['t']+17
            costs[current['pad']].add(elapsed)
            target = music['PICKUP_GAP_T'] if current['gap'] else music['PICKUP_WORK_T']
            assert elapsed == target, (current['pad'], elapsed, target)
            assert m.state() == current['state'], (current['pad'], 'register preservation')
            current = None
        if pc in (sy['snd_splash_wave'], sy['snd_splash_gap']):
            sp = m.cpu.main.words[6]
            main = bytearray(bytes(m.cpu.main))
            main[12:14] = (sp+2).to_bytes(2, 'little')
            if pc == sy['snd_splash_gap']:
                main[5] ^= sy['SND_SPLASH_HIGH_XOR']  # Next note's compensated high count.
            state = (bytes(main), *m.state()[1:])
            current = dict(t=t, return_=int.from_bytes(m.mem[sp:sp+2], 'little'),
                           state=state, gap=pc == sy['snd_splash_gap'])
            current['return'] = current.pop('return_')
        if pc in pads:
            name = pads[pc]
            counts[name] += 1
            current['pad'] = name
            if name == 'line_done':
                assert m.mem[0x3C00:0x4000] == line, 'Line no longer draws right to left'
            if name == 'close_done':
                for row in range(8):
                    assert m.mem[0x3CC6+64*row:0x3CC6+64*row+53] == bytes((0xBF,))*53
        if pc == sy['snd_splash_gap_last']:
            assert m.mem[sy['snd_splash_mode']] == 4, 'Curtain has not reached its final pixel'
            assert m.mem[sy['snd_splash_rows']] == m.mem[sy['snd_splash_columns']] == 1
            assert m.mem[sy['snd_splash_mask']] == 0
        if pc == sy['snd_intro_note']:
            entries.append((pc, t, len(m.edges), m.cpu.main.words[3]))
        if pc == sy['snd_intro_jingle']:
            jingle_entry = t, len(m.edges)
            assert m.mem[0x3C00:0x4000] == expected
            assert m.mem[sy['snd_splash_mode']] == 5
            restored(m)
        lib.Z80Execute(C.byref(m.cpu))
    else:
        raise AssertionError(f'Splash stalled at {m.cpu.pc:04X}')
    assert m.state() == before
    assert m.mem[0x3C00:0x4000] == expected
    assert m.edges[-1][2] == 0
    assert set(costs) == set(music['PICKUP_PATH_T'])
    assert counts['line_even']+counts['line_odd']+counts['line_done'] == 105
    assert counts['close_chunk'] == counts['open_chunk'] == 24*13
    assert counts['close_strip'] == counts['open_strip'] == 16
    assert counts['close_row'] == counts['open_row'] == 7
    assert counts['pause'] == counts['open_hold'] == counts['gap_last'] == 1
    assert counts['gap_plain'] == 27 and counts['hold'] > 0
    pickup_entries = entries[:len(pickup)+1]
    melody_entries = entries[len(pickup)+1:]
    pickup_onsets = check_notes(m, pickup_entries, pickup)
    melody_onsets = check_notes(m, melody_entries, notes)
    assert [r['note'] for r in pickup] == ['E4', 'B4']*14
    intervals = [b-a for a, b in zip(pickup_onsets, pickup_onsets[1:])]
    assert all(b <= a+26 for a, b in zip(intervals, intervals[1:]))
    assert abs(intervals[0]-3*music['UNIT_T']) <= 13
    last = pickup_onsets[-5:]+melody_onsets[:3]
    assert all(abs((b-a)-music['UNIT_T']) <= 13 for a, b in zip(last, last[1:])), 'Tempo hiccup entering fanfare'
    assert melody_entries[0][1]-pickup_entries[-1][1] == music['PICKUP_HANDOFF_T']
    assert m.cpu.tstates-jingle_entry[0] == jingle_T
    restored(m)
    print(f'pickup: {len(pickup)} alternating E4/B4 notes; {intervals[0]/clock:.6f}s -> '
          f'{intervals[-1]/clock:.6f}s per note; both pitches/duty cycles match the fanfare exactly')
    print('animation: all drawing paths 970 T, note gaps 324 T; original line/curtain/title picture; '
          'final release reveals the last pixel')
    print('handoff: final five pickup beats and opening fanfare beats stay within 13 T of the same sixteenth grid')
    if args.wav_dir:
        s['write_wav'](args.wav_dir/'splash-complete.wav', m.edges, m.cpu.tstates, clock=clock)
        s['write_wav'](args.wav_dir/'splash-pickup.wav', m.edges[:jingle_entry[1]], jingle_entry[0], clock=clock)

    previous_edges, duration = list(m.edges), m.cpu.tstates
    m.edges.clear()
    m.run(sy['int_DRAW'], max_steps=6_000_000)
    assert m.cpu.tstates-duration == duration
    assert [(t-duration, port, value) for t, port, value in m.edges] == previous_edges
    assert m.mem[0x3C00:0x4000] == expected
    restored(m)
    print('replay: identical waveform, duration and title after reinitializing the animation state')

    for phase in ('line', 'closing', 'pause', 'opening', 'hold', 'jingle'):
        for key, target in ((1, 'int_SCR2'), (2, 'g1_GME1')):
            q = new()
            sp = q.cpu.main.words[6]-2
            q.cpu.main.words[6] = sp
            q.mem[sp:sp+2] = bytes((0, 1))
            q.cpu.pc = sy['int_DRAW']
            mode = dict(line=0, closing=1, pause=2, opening=3, hold=4).get(phase)
            for _ in range(4_000_000):
                if (phase == 'jingle' and q.cpu.pc == sy['snd_intro_jingle'] or
                        phase != 'jingle' and q.cpu.pc == sy['snd_splash_wave']
                        and q.mem[sy['snd_splash_mode']] == mode):
                    break
                lib.Z80Execute(C.byref(q.cpu))
            else:
                raise AssertionError(f'Never reached {phase}')
            q.mem[0x3840] = key
            started = q.cpu.tstates
            for _ in range(100000):
                if q.cpu.pc == sy[target]:
                    break
                lib.Z80Execute(C.byref(q.cpu))
            else:
                raise AssertionError(f'Key skip stalled in {phase}')
            assert q.cpu.tstates-started < clock*.02
            assert q.edges[-1][2] == 0
            restored(q)
    print('ENTER/CLEAR: correct destination, neutral output and restored hooks in all six phases; below 20 ms')


if __name__ == '__main__':
    main()
