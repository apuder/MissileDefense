#!/usr/bin/env python3
"""Check constant instruction-border cadence during music, rests and silent idle."""
import argparse
from collections import Counter, defaultdict
import ctypes as C
from pathlib import Path
import runpy
import statistics


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', type=Path, required=True)
    p.add_argument('--wav-dir', type=Path)
    args = p.parse_args()
    root = Path(__file__).resolve().parents[1]
    s = runpy.run_path(str(root/'tools/check-sound.py'))
    gen = runpy.run_path(str(root/'tools/gen-instructions-music.py'))
    score, notes = gen['compile_music']()
    assert (root/'instructions-music.inc').read_text() == score
    assert (root/'instructions-border-data.inc').read_text() == gen['compile_layout']()
    assert (root/'instructions-border-pads.inc').read_text() == gen['compile_border']()
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    mem, _ = s['load_cmd'](root/'missile.cmd')
    sy = s['symbols'](root/'.tmp/missile.sym')
    clock = 2_027_520
    if args.wav_dir:
        args.wav_dir.mkdir(parents=True, exist_ok=True)

    def new():
        return s['Machine'](lib, mem)

    def restored(m):
        for start, end in (('snd_instructions_image_start', 'snd_instructions_image_end'),
                           ('snd_intro_image_start', 'snd_intro_image_end'),
                           ('cmd_load_3_start', 'cmd_load_3_end')):
            high = sy[end] or 0x10000
            assert m.mem[sy[start]:high] == mem[sy[start]:high], start

    def word(m, address):
        return int.from_bytes(m.mem[address:address+2], 'little')

    def enter(m, address, stop=0x100):
        sp = m.cpu.main.words[6]-2
        m.cpu.main.words[6] = sp
        m.mem[sp:sp+2] = stop.to_bytes(2, 'little')
        m.cpu.pc = address

    def drive(m, stop, monitor=None, limit=6_000_000):
        for _ in range(limit):
            if m.cpu.pc == stop:
                return
            if monitor:
                monitor.step()
            lib.Z80Execute(C.byref(m.cpu))
        raise AssertionError(f'Runaway instruction screen at {m.cpu.pc:04X}')

    class Monitor:
        def __init__(self, m):
            self.m = m
            self.current = None
            self.pads = {value: name.removeprefix('snd_border_pad_') for name, value in sy.items()
                         if name.startswith('snd_border_pad_')}
            self.counts = Counter()
            self.costs = defaultdict(set)
            self.entries, self.frames = [], []
            self.completed = 0
            self.expected = None
            self.music = True
            self.starts = 0

        def step(self):
            m = self.m
            pc, t = m.cpu.pc, m.cpu.tstates
            if self.current and pc == self.current['return']:
                c = self.current
                elapsed = t-c['t']+17
                assert elapsed == (gen['GAP_T'] if c['gap'] else gen['WORK_T']), (c, elapsed)
                state = m.state()
                if not c['gap']:
                    state = (state[0][2:], *state[1:])  # AF is dead at the oscillator key hook.
                assert state == c['state'], (c.get('pad'), 'register corruption')
                if not c['gap']:
                    self.costs[c['pad']].add(elapsed)
                self.current = None
            if pc in (sy['snd_instructions_wave'], sy['snd_instructions_quiet_work'], sy['snd_instructions_gap']):
                main = bytearray(bytes(m.cpu.main))
                sp = m.cpu.main.words[6]
                main[12:14] = (sp+2).to_bytes(2, 'little')
                gap = pc == sy['snd_instructions_gap']
                if gap:
                    main[5] = (m.mem[m.cpu.main.words[3]+2]-sy['SND_INSTRUCTIONS_HIGH_SUB']) & 255
                state = (bytes(main) if gap else bytes(main[2:]), *m.state()[1:])
                self.current = dict(t=t, return_=word(m, sp), state=state, gap=gap)
                self.current['return'] = self.current.pop('return_')
            if pc == sy['snd_instructions_play']:
                self.starts += 1
            if pc == sy['snd_instructions_reset']:
                self.music = False
            if pc == sy['snd_intro_note']:
                self.entries.append((t, len(m.edges)))
            if pc in self.pads:
                name = self.pads[pc]
                self.current['pad'] = name
                self.counts[name] += 1
                if name == 'frame':
                    phase = m.mem[sy['ext_ABL']]
                    if self.frames:
                        assert phase == (self.frames[-1][2]+1) & 3, 'Phase jumped at music/idle handoff'
                    self.frames.append((t, self.music, phase))
                    ref = s['Machine'](lib, m.mem)
                    ref.mem[sy['ext_ABL']] = (phase-1) & 3
                    ref.run(sy['ext_FRAME'])
                    self.expected = ref.mem[0x3C00:0x3FC0]
                if name == 'bottom_done':
                    assert m.mem[0x3C00:0x3FC0] == self.expected, 'Border differs from native phase or overwrites text'
                    self.completed += 1

    assert sy['g2_BUFF3']+1024 <= sy['snd_instructions_image_start']
    assert sy['snd_instructions_image_end'] <= sy['lvl_data_start'] == 0x5200
    assert sy['snd_persistent_image_end'] < sy['snd_intro_image_start']
    assert sy['snd_intro_image_end'] <= 0xEE80
    assert 0xFE00 < sy['snd_border_image_end'] <= 0xFFFF and sy['cmd_load_3_end'] == 0
    for phase in range(4):
        m = new()
        m.mem[sy['ext_ABL']] = (phase-1) & 3
        m.run(sy['ext_FRAME'])
        assert m.cpu.tstates == gen['FRAME_T'][phase]

    for count in (16, 44, 59, 60, 61, 100, 1000, 2000):
        m = new()
        m.run(sy['snd_instructions_init'])
        m.cpu.main.words[1] = count
        before = m.cpu.tstates
        m.run(sy['snd_instructions_rest'], stop=sy['snd_intro_note'])
        assert m.cpu.tstates-before+10 == 26*count+5, count
    print('quiet rests: exact native 26*G+5 T budget through short tails and repeated 1144-T drawing ticks')

    m = new()
    m.mem[0x3C00:0x4000] = bytes((0x20, 0x41, 0x80, 0xBF))*256
    before = m.state()
    monitor = Monitor(m)
    enter(m, sy['snd_instructions_jingle'])
    drive(m, 0x100, monitor)
    assert m.state() == before
    assert len(monitor.entries) == len(notes)+1
    assert [b[0]-a[0] for a, b in zip(monitor.entries, monitor.entries[1:])] == [r['tstates'] for r in notes]
    assert m.cpu.tstates == sum(r['tstates'] for r in notes)+688
    assert 3.49 < m.cpu.tstates/clock < 3.51
    assert set(monitor.costs) == set(gen['PATHS'])
    assert all(value == {gen['WORK_T']} for value in monitor.costs.values())
    assert 67 <= len(monitor.frames) <= 71 and monitor.completed >= 67
    assert word(m, sy['int_S2']+1) == sy['snd_instructions_idle']
    for (t, start), note in zip(monitor.entries, notes):
        sounded = m.edges[start:start+2*note['cycles']]
        assert [v for _, _, v in sounded] == [1, 2]*note['cycles']
        assert m.edges[start+len(sounded)][2] == 0
        for k, (a, b) in enumerate(zip(sounded, sounded[1:])):
            assert b[0]-a[0] == 16*note['count']+(17 if k % 2 == 0 else 104)
    assert m.edges[-1][2] == 0
    restored(m)
    original_edges, original_T = list(m.edges), m.cpu.tstates
    if args.wav_dir:
        s['write_wav'](args.wav_dir/'instructions-jingle.wav', m.edges, m.cpu.tstates, clock=clock)
    print(f'music: 30 original sounding notes, exact half waves and duration {original_T/clock:.6f}s; '
          f'{len(monitor.frames)} independently timed border phases')

    # The real page keeps the same renderer, phase and deadlines after playback.
    page = new()
    page.run(sy['int_SCR2'], stop=sy['int_S2'])
    assert b'Mission: Top Secret !' in page.mem[0x3C00:0x4000]
    page.cpu.pc = sy['int_S2']
    flow = Monitor(page)
    for _ in range(6_000_000):
        flow.step()
        if sum(not item[1] for item in flow.frames) >= 75:
            break
        lib.Z80Execute(C.byref(page.cpu))
    else:
        raise AssertionError('No silent instruction-screen animation')
    means = []
    for music in (True, False):
        intervals = [b[0]-a[0] for a, b in zip(flow.frames, flow.frames[1:]) if a[1] == b[1] == music]
        assert intervals and min(intervals) > clock*.045 and max(intervals) < clock*.060
        means.append(statistics.mean(intervals)/clock)
    assert abs(means[0]-means[1]) < .002
    boundary = next(b[0]-a[0] for a, b in zip(flow.frames, flow.frames[1:]) if a[1] != b[1])
    assert clock*.045 < boundary < clock*.060
    assert flow.starts == 1 and flow.completed > 140
    assert b'Mission: Top Secret !' in page.mem[0x3C00:0x4000]
    restored(page)
    print(f'cadence: {means[0]*1000:.3f} ms while playing / {means[1]*1000:.3f} ms silent; '
          f'handoff {boundary/clock*1000:.3f} ms; continuous native phases and intact instruction text')

    # Held ENTER is still ignored and CLEAR works in a tone, rest and idle job.
    held = new()
    held.mem[0x3840] = 1
    held.run(sy['snd_instructions_jingle'])
    assert held.cpu.tstates == original_T and held.edges == original_edges
    restored(held)
    for where in ('tone', 'rest', 'idle'):
        q = new()
        stop = sy['snd_intro_tone'] if where == 'tone' else sy['snd_instructions_rest']
        q.run(sy['snd_instructions_jingle'], stop=stop if where != 'idle' else 0x100)
        if where == 'idle':
            enter(q, sy['snd_instructions_idle'])
        q.mem[0x3840] = 2
        started = q.cpu.tstates
        drive(q, sy['g1_GME1'], limit=100000)
        assert q.cpu.tstates-started < clock*.02 and q.edges[-1][2] == 0
        restored(q)
    print('ENTER ignored; CLEAR is neutral, restores every shared hook and exits tones/rests/silent idle within 20 ms')

    held.mem[0x3840] = 0
    held.edges.clear()
    started = held.cpu.tstates
    held.run(sy['snd_intro_jingle'])
    fresh = new()
    fresh.run(sy['snd_intro_jingle'])
    assert held.cpu.tstates-started == fresh.cpu.tstates
    assert [(t-started, port, value) for t, port, value in held.edges] == fresh.edges
    restored(held)
    page.mem[0x4500:0x4900] = bytes((0x80,))*1024
    page.run(sy['snd_instructions_reveal'])
    assert word(page, sy['int_S2']+1) == sy['snd_instructions_jingle']
    print('one-shot/rearm and splash-player replay preserve the original fanfare')


if __name__ == '__main__':
    main()
