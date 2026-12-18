#!/usr/bin/env python3
"""Check transition graphics and cassette timing against GALAXY and COSMIC.

Build missile.cmd first; pass the libz80 2.1 library used by check-sound.py.
"""
import argparse
import ctypes as C
import hashlib
from pathlib import Path
import runpy


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    p.add_argument('--wav-dir', type=Path)
    args = p.parse_args()
    root = Path(__file__).resolve().parents[1]
    support = runpy.run_path(str(root / 'tools/check-sound.py'))
    load_cmd, Machine, symbols, write_wav = (support[k] for k in
                                            ('load_cmd', 'Machine', 'symbols', 'write_wav'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(support['Context'])]
    lib.Z80Execute.restype = None
    missile, entry = load_cmd(root / 'missile.cmd')
    syms = symbols(root / '.tmp/missile.sym')
    assert entry == syms['entry_point']
    assert syms['snd_end'] < 0xD7E8
    assert syms['cmd_load_0_end'] <= 0xD800
    assert syms['snd_persistent_image_start'] >= 0xDF08
    assert syms['snd_persistent_image_end'] < syms['snd_intro_image_start']
    assert syms['snd_intro_image_end'] <= 0xEE80
    assert syms['cmd_load_2_start'] == 0xF900
    assert syms['cmd_load_2_end'] <= 0xFE00
    assert syms['cmd_load_3_start'] == 0xFE00
    assert syms['cmd_load_3_end'] == 0
    assert 0xFE00 < syms['snd_border_image_end'] <= 0xFFFF
    assert syms['snd_scroll_pad_end'] - syms['snd_scroll_pad_page'] <= 256
    # Inspect the actual CMD records: ORG's zero-filled gap must not be loaded
    # over stage buffers, the frame cache, or the running loader's stack.
    raw, pos, pages = (root / 'missile.cmd').read_bytes(), 0, []
    binary = (root / '.tmp/missile.bin').read_bytes()
    while raw[pos] == 1:
        assert raw[pos+1] == 2  # 256-byte load record
        address = int.from_bytes(raw[pos+2:pos+4], 'little')
        assert raw[pos+4:pos+260] == binary[address-syms['cmd_load_0_start']:address-syms['cmd_load_0_start']+256]
        pages.append(address)
        pos += 260
    assert pages == [address for index in range(4)
                     for address in range(syms[f'cmd_load_{index}_start'],
                                          syms[f'cmd_load_{index}_end'] or 0x10000, 256)]
    assert raw[pos:pos+2] == bytes((2, 2))
    print('CMD: exact main/high load regions; buffers, canvas and stack gap skipped')
    if args.wav_dir:
        args.wav_dir.mkdir(parents=True, exist_ok=True)

    def level_changes(m):
        edges = []
        for t, port, value in m.edges:
            assert port & 255 == 255 and value in (1, 2)
            if not edges or edges[-1][1] != value:
                edges.append((t, value))
        return [(t - edges[0][0], v) for t, v in edges]

    def seed(m, buffer, pattern, refresh):
        # The ROM influences the native RNG. Test both a blank emulator ROM
        # and a deterministic nonzero ROM, without substituting the RNG.
        m.mem[:512] = (bytes(512) if refresh == 0 else
                       bytes((i * refresh + i // 7) & 255 for i in range(512)))
        m.mem[buffer:buffer + 1024] = pattern
        m.mem[0x3C00:0x4000] = bytes((0xBF,)) * 1024
        m.cpu.r = refresh

    # The two original games use instruction-identical reveal/noise paths,
    # apart from addresses. Compare every edge while the real RNG and the
    # occupied-cell retry path run, with several ROM/R and image fixtures.
    for refresh in (0, 7, 91):
        pattern = bytes((i * 37 + refresh) % 255 + 1 for i in range(1024))
        m = Machine(lib, missile)
        seed(m, 0x4500, pattern, refresh)
        m.run(syms['mvs_COPY1'])
        actual = level_changes(m)
        assert len(actual) == 2048
        widths = [b[0] - a[0] for a, b in zip(m.edges[::2], m.edges[1::2])]
        assert all(w >= 78 and (w - 78) % 96 == 0 for w in widths)
        assert any(w > 78 for w in widths), 'occupied-byte retry path was not exercised'
        assert m.mem[0x3C00:0x4000] == pattern
        assert m.mem[0x4500:0x4900] == bytes(1024)
        for game, address, buffer in (('GALAXY', 0x519E, 0x7000),
                                       ('COSMIC', 0x60D6, 0x4B00)):
            mem, _ = load_cmd(root / (game + '.CMD'))
            if game == 'GALAXY':
                mem[0x4B00:0x6FB0] = mem[0x5B00:0x7FB0]
            ref = Machine(lib, mem)
            seed(ref, buffer, pattern, refresh)
            ref.run(address)
            assert actual == level_changes(ref), (game, refresh)
            assert ref.cpu.tstates - ref.edges[0][0] == m.cpu.tstates - m.edges[0][0]
            assert ref.mem[0x3C00:0x4000] == pattern
            if args.wav_dir and refresh == 7:
                edges = [(t, 255, v) for t, v in actual]
                write_wav(args.wav_dir / f'{game.lower()}-transition-random.wav',
                          edges, m.cpu.tstates - m.edges[0][0])
        if args.wav_dir and refresh == 7:
            write_wav(args.wav_dir / 'transition-random.wav',
                      [(t, 255, v) for t, v in actual], m.cpu.tstates - m.edges[0][0])
    print('random reveal: all 2048 voltage levels match both GALAXY and COSMIC at zero T-state error, across 3 ROM/R fixtures')

    scroll = runpy.run_path(str(root / 'tools/trace-scroll-sound.py'))
    traces, hashes = {}, {}
    for name, game, number in (('left', 'GALAXY', 2), ('down', 'COSMIC', 3)):
        source = root / (game + '.CMD')
        raw, _ = load_cmd(source)
        tr = traces[name] = scroll['trace_transition'](Machine(lib, raw), game)
        hashes[name] = hashlib.sha256(source.read_bytes()).hexdigest()
        m = Machine(lib, missile)
        pattern = bytes((i*29) % 255 + 1 for i in range(1024))
        m.mem[0x4500:0x4900] = pattern
        m.trace_points = {syms['snd_scroll_work'], syms['snd_scroll_jobs'] + 3}
        m.run(syms[f'mvs_COPY{number}'])
        expected = [tuple(row) for row in tr['edges']]
        assert level_changes(m) == expected, 'scroll drawing stretched a native interval'
        assert m.cpu.tstates - m.edges[0][0] == tr['end_t']
        jobs = scroll['LEFT_JOBS' if name == 'left' else 'DOWN_JOBS']
        costs = [b[1]-a[1] for a, b in zip(m.trace[::2], m.trace[1::2])]
        assert costs == jobs, 'renderer instruction costs differ from the schedule'
        assert m.mem[0x3C00:0x4000] == pattern
        print(f'{name}: all {len(expected)} voltage levels and final return match {game} '
              f'with zero T-state error; {len(costs)} counted graphics calls')
        if args.wav_dir:
            write_wav(args.wav_dir / f'{game.lower()}-scroll.wav',
                      [(t, 255, v) for t, v in expected], tr['end_t'])
    pads, data = scroll['compile_includes'](traces, hashes)
    assert (root / 'scroll-pads.inc').read_text() == pads
    assert (root / 'scroll-data.inc').read_text() == data

    for kind, frames in ((0, None), (1, 8), (2, 8), (3, None)):
        m = Machine(lib, missile)
        pattern = bytes((i * 29) % 255 + 1 for i in range(1024))
        seed(m, 0x4500, pattern, 7)
        m.cpu.main.bytes[1] = kind  # A, accepted by the existing dispatcher
        old_screen = bytes((i * 13) % 255 + 1 for i in range(1024))
        m.mem[0x3C00:0x4000] = old_screen
        m.mem[0x3BFF], m.mem[0x4000] = 0x5A, 0xA5
        before = m.state()
        m.trace_points = {syms['snd_scroll_left_after_insert'], syms['snd_scroll_down_after_insert']}
        snapshots = []
        if frames:
            def read(_, address):
                if address in m.trace_points and m.cpu.pc == address:
                    snapshots.append(bytes(m.mem[0x3C00:0x4000]))
                return m.mem[address]
            m.transition_read = type(m.cpu.read)(read)
            m.cpu.read = m.transition_read
        m.run(syms['mvs_BUFSCR'])
        assert m.state() == before
        assert m.mem[0x3C00:0x4000] == pattern
        level_changes(m)
        assert (m.mem[0x3BFF], m.mem[0x4000]) == (0x5A, 0xA5)
        if frames:
            assert len(m.trace) == frames
            assert len(snapshots) == frames
            previous = old_screen
            for step, image in enumerate(snapshots):
                if kind == 1:
                    expected = b''.join(previous[row*64 + 8:(row + 1)*64]
                                        + pattern[row*64 + step*8:row*64 + (step + 1)*8]
                                        for row in range(16))
                else:
                    expected = pattern[1024 - (step + 1)*128:1024 - step*128] + previous[:896]
                assert image == expected, (kind, step)
                previous = image
            bounds = [0] + [edge for _, _, edge in m.trace]
            assert all(b > a for a, b in zip(bounds, bounds[1:]))
            assert m.mem[0x4500:0x4900] == pattern
            print(f'scroll {kind}: {frames} frames with audio, exact final image, registers preserved; '
                  f'{m.cpu.tstates / 1774080:.3f}s')
            tr = traces['left' if kind == 1 else 'down']
            assert level_changes(m) == [tuple(row) for row in tr['edges']]
            assert m.mem[0xF900:syms['cmd_load_2_end']] == missile[0xF900:syms['cmd_load_2_end']]
            if args.wav_dir:
                write_wav(args.wav_dir / f'transition-{("left" if kind == 1 else "down")}.wav',
                          [(t, 255, v) for t, v in level_changes(m)], tr['end_t'])
    print('all 4 dispatcher choices: correct final image, preserved registers, and audio throughout')

    # Exercise the actual splash setup and keyboard path to instructions,
    # including preparation, text layout and the selected reveal routines.
    m = Machine(lib, missile)
    m.run(syms['int_SCR1'], stop=syms['int_DRAW'])
    assert m.mem[0x3C00 + 85:0x3C00 + 85 + len(b'YOU ARE about to play:')] == b'YOU ARE about to play:'
    assert len(m.edges) > 10
    before_edges = len(m.edges)
    m.mem[0x3840] = 1  # ENTER requests instructions
    m.run(syms['int_KEYSCN'], stop=syms['int_S2'])
    assert m.mem[0x3C00 + 269:0x3C00 + 269 + len(b'Mission: Top Secret !')] == b'Mission: Top Secret !'
    assert len(m.edges) > before_edges + 10
    print('splash setup and ENTER-to-instructions: real menu code, correct text and audible transitions')

    # Regression for the reported Model 3 freeze: C=0, E=7Bh and a
    # ROM-dependent RNG that never supplies an accepted old choice. Exercise
    # selection both from entry and from the exact captured PC after CALL.
    for value in (0x00, 0xFF):
        for entry_offset in (0, 3):
            m = Machine(lib, missile)
            m.mem[:512] = bytes((value,)) * 512
            m.cpu.main.words[:] = (0x0500, 0, 0x3D7B, 0x68AD, 0, 0, 0xEFFC)
            m.cpu.r = 0x14
            m.trace_points = {syms['mvs_RANDOM']}
            m.run(syms['mvs_PRS0'] + entry_offset, stop=syms['mvs_PRS01'], max_steps=128)
            assert m.cpu.main.bytes[1] < 3
            assert len(m.trace) == (0 if entry_offset else 1)
            assert tuple(m.cpu.main.words[1:4]) == (0, 0x3D7B, 0x68AD)
    print('reported Model 3 freeze: captured registers and blank/FF ROMs always reach a valid choice')

    # A constant RNG must also finish: range reduction maps every nibble to
    # one of the three allowed preparations without drawing another number.
    for choice in range(16):
        m = Machine(lib, missile)
        a = syms['mvs_RANDOM']
        m.mem[a:a + 3] = bytes((0x3E, choice, 0xC9))
        m.trace_points = {a, syms['mvs_PRS_REDUCE']}
        m.mem[syms['mvs_COPBUF']] = 0xC9
        m.mem[syms['mvs_DELAY']] = 0xC9
        m.mem[0x4500:0x4900] = bytes((0xA5,)) * 1024
        before_af, before_sp = m.cpu.main.words[0], m.cpu.main.words[6]
        m.run(syms['mvs_PRSCR'], max_steps=10000)
        assert sum(pc == a for pc, _, _ in m.trace) == 1
        assert sum(pc == syms['mvs_PRS_REDUCE'] for pc, _, _ in m.trace) <= 6
        assert (m.cpu.main.words[0], m.cpu.main.words[6]) == (before_af, before_sp)
        assert syms['mvs_SETLIN'] not in m.visited
        expected = {1: 0xBF, 2: 0x80}.get(choice % 3, 0xA5)
        assert m.mem[0x4500:0x4900] == bytes((expected,)) * 1024
    print('preparation selector: all 16 constant RNG results finish with one draw and at most five reductions; slow effects remain disabled')


if __name__ == '__main__':
    main()
