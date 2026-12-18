#!/usr/bin/env python3
"""Run all three real game loops with cooperative shooting and enemy hits."""
import argparse
from collections import Counter
import ctypes as C
import json
from pathlib import Path
import runpy


def run_stage(s, lib, memory, sy, manifest, stage, effect, wav_dir=None, scroll_count=None):
    m = s['Machine'](lib, memory)
    m.mem[sy['g1_CRNPLY']] = m.mem[sy['g1_NUMPLY']] = 1
    m.mem[sy['g1_NUMSH1']] = 4
    m.mem[sy['ext_ATMFLG']] = 0
    m.mem[0x3840] = 1  # Use the normal instruction-screen exit.
    m.run(sy[f'g{stage}_DIMEN{stage}'], stop=sy[f'g{stage}_LOOP'], max_steps=5_000_000)
    if scroll_count is not None:
        assert stage == 3
        m.mem[sy['g3_COUNT']] = scroll_count
        if not scroll_count:
            control, boss = sy['mvs_SCB']+9, sy['g3_ALNSCB']
            m.mem[control:control+9] = m.mem[boss:boss+9]
    m.mem[0x3840] = 0x80 if effect == 'shot' else 0
    m.edges.clear()
    control = sy['mvs_SCB'] + (18 if stage == 3 else 9)
    if effect == 'hit':
        # A real active actor. Inject overlapping projectile pixels only when
        # the native renderer draws it; no collision or graphics code is stubbed.
        m.mem[control:control + 9] = bytes((2, 1, 0x50 if stage == 2 else 0x14,
                                          0x4B if stage == 2 else 0x46, 1, 0, 0,
                                          32 if stage == 2 else 40, 24 if stage == 2 else 8))
    sites = {sy[site['label']] + 3: site for site in manifest['sites']}
    game_opcodes = {sy[label] for site in manifest['sites'] for label in site['opcodes']}
    service = manifest['service_costs']
    current, previous, origin = None, None, None
    references, frames, game_instructions, gap = 0, 0, 0, 0
    progress, writes = Counter(), Counter()
    fill_pending, filled = False, False
    starts = 0
    quiet_entries = {sy[name] for name in manifest['quiet_exits']}

    def clock_value():
        return (int.from_bytes(m.mem[sy['snd_clock16']:sy['snd_clock16'] + 2], 'little')
                - m.cpu.main.words[5]) % 65536

    def write(_, address, value):
        m.mem[address] = value
        if origin is not None and m.mem[sy['snd_voice_active']]:
            if 0x3C40 <= address < 0x4000:
                writes['screen'] += 1
            if 0x4500 <= address < 0x5100 or 0xF000 <= address < 0xF800:
                writes['buffers'] += 1

    m.write_game = s['Write'](write)
    m.cpu.write = m.write_game
    for _ in range(3_000_000):
        pc, t = m.cpu.pc, m.cpu.tstates
        if pc in quiet_entries:
            assert not m.mem[sy['snd_voice_active']] and not m.mem[sy['snd_force_clock']]
        if current and pc == current['return']:
            body = t - current['t']
            # Every body takes its statically computed path cost. Normal final
            # completion disables all hooks and has no subsequent audio deadline.
            if m.mem[sy['snd_voice_active']] or m.mem[sy['snd_force_clock']]:
                assert body in {service[k] for k in ('SND_FAST_T', 'SND_EDGE_T',
                    'SND_FORCE_FAST_T', 'SND_FORCE_EDGE_T', 'SND_IDLE_T', 'SND_FORCE_FINISH_T')}
            if m.mem[sy['snd_force_clock']]:
                clock = clock_value()
                assert (clock - current['clock']) % 65536 == body + current['prefix'] + current['work']
            assert s['without_iy'](m.state()) == current['registers']
            previous, current = dict(current, body=body), None
        if pc == sy['snd_tick']:
            sp = m.cpu.main.words[6]
            ret = int.from_bytes(m.mem[sp + 4:sp + 6], 'little')
            site = sites[ret]
            prefix = 80 if site['djnz'] else 59
            work = (site['cycles'] - (5 if m.cpu.main.bytes[3] == 1 else 0)) if site['djnz'] else site['cycles']
            assert m.cpu.main.words[2] == (-(work + service['SND_FAST_TOTAL'] + prefix - 59)) % 65536
            if previous:
                actual = t - previous['t']
                assert actual == previous['body'] + previous['work'] + prefix, (stage, effect, actual, previous)
                gap = max(gap, actual)
            registers = bytearray(bytes(m.cpu.main))
            registers[0:2] = m.mem[sp + 2:sp + 4]
            registers[4:6] = m.mem[sp:sp + 2]
            registers[12:14] = (sp + 6).to_bytes(2, 'little')
            current = dict(t=t, return_=ret, prefix=prefix, work=work,
                           clock=clock_value(),
                           registers=s['without_iy']((bytes(registers), *m.state()[1:])))
            current['return'] = current.pop('return_')
            references += 1
        if pc == sy[f'g{stage}_LOOP']:
            frames += 1
            if frames >= 3 and starts and not m.mem[sy['snd_voice_active']]:
                break
        if effect == 'hit' and not filled:
            if pc == sy[{1: 'g1_SETAS1', 2: 'g2_SETSPR', 3: 'g3_SETSPR'}[stage]] and m.cpu.main.words[3] == control:
                fill_pending = True
            if pc == sy['mvs_SETSSP'] and fill_pending:
                destination = m.cpu.main.words[2]
                assert 0x3C40 <= destination < 0x4D00
                if stage == 3:
                    # A single projectile pixel on the chosen sprite avoids
                    # hitting neighboring robots as the field gets denser.
                    pointer, pixel = m.cpu.main.words[3], destination
                    for _ in range(256):
                        value = m.mem[pointer]
                        pointer += 1
                        assert value, 'Target sprite has no collision pixel'
                        if value < 0x80:
                            pixel += value
                        elif value & 0x3F:
                            bits = value & 0x3F
                            m.mem[pixel] |= bits & -bits
                            break
                        else:
                            pixel += 1
                    else:
                        raise AssertionError('Unterminated target sprite')
                else:
                    for row in range(4):
                        m.mem[destination + row*64:destination + row*64 + 6] = bytes((0xBF,)) * 6
                filled = True
        if m.mem[sy['snd_voice_active']]:
            game_instructions += pc in game_opcodes
            for name in (f'g{stage}_LOOP', f'g{stage}_KEYMOV', 'mvs_MOVGR',
                         'mvs_MOVASP', 'mvs_SETAS1', 'g1_BFSCR', 'g2_COPSCR', 'mvs_timed_ldir'):
                if pc == sy[name]:
                    progress[name] += 1
        lib.Z80Execute(C.byref(m.cpu))
        if pc in (sy['snd_voice_out'], sy['snd_delay_clock_origin']):
            origin = m.cpu.tstates
            previous = current = None
            if pc == sy['snd_voice_out']:
                starts += 1
                m.mem[0x3840] = 0
    else:
        raise AssertionError(f'Game loop did not finish its cue: stage {stage}, {effect}, PC {m.cpu.pc:04X}')
    assert starts == 1 and references > 100
    assert game_instructions > 100 and writes['buffers'] > 0
    assert gap < 800, f'unserviced game path: {gap} T'
    if effect == 'hit':
        assert filled and progress[f'g{stage}_KEYMOV'] and writes['screen']
    # check-sound.py independently verifies these stored target intervals
    # against unmodified GALAXY. Here the subject is live scheduling error.
    pointer = sy[f'snd_async_{effect}_intervals']
    reference = [(0, 1)]
    while (interval := int.from_bytes(memory[pointer:pointer + 2], 'little')):
        reference.append((reference[-1][0] + interval, reference[-1][1] ^ 3))
        pointer += 2
    actual = [(t - m.edges[0][0], v) for t, _, v in m.edges]
    assert [v for _, v in actual] == [v for _, v in reference]
    errors = [a[0] - b[0] for a, b in zip(actual, reference)]
    assert min(errors) >= 0 and max(errors) < (5000 if effect == 'shot' else 1500), (stage, effect, min(errors), max(errors))
    print(f'stage {stage} {effect}: {references} verified services; max gap {gap} T; '
          f'{game_instructions} game instructions, writes {dict(writes)}, progress {dict(progress)}; '
          f'max edge lateness {max(errors)} T')
    if wav_dir:
        wav_dir.mkdir(parents=True, exist_ok=True)
        s['write_wav'](wav_dir / f'stage-{stage}-{effect}.wav',
                       [(t, 255, v) for t, v in actual], actual[-1][0], clock=2_027_520)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--z80-lib', required=True, type=Path)
    p.add_argument('--stage', type=int, choices=(1, 2, 3))
    p.add_argument('--event', choices=('shot', 'hit'))
    p.add_argument('--wav-dir', type=Path)
    args = p.parse_args()
    root = Path(__file__).resolve().parents[1]
    s = runpy.run_path(str(root / 'tools/check-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(s['Context'])]
    lib.Z80Execute.restype = None
    memory, _ = s['load_cmd'](root / 'missile.cmd')
    sy = s['symbols'](root / '.tmp/missile.sym')
    manifest = json.loads((root / '.tmp/gameplay-timing.json').read_text())
    for stage in (args.stage,) if args.stage else (1, 2, 3):
        for effect in (args.event,) if args.event else ('shot', 'hit'):
            run_stage(s, lib, memory, sy, manifest, stage, effect, args.wav_dir)

    # Preemption selects a new table immediately, and shots never replace hits.
    m = s['Machine'](lib, memory)
    m.run(sy['snd_shoot'])
    m.run(sy['snd_hit'])
    pointer = int.from_bytes(m.mem[sy['snd_tick_pointer'] + 1:sy['snd_tick_pointer'] + 3], 'little')
    assert pointer == sy['snd_async_hit_intervals'] + 2
    edges, state = len(m.edges), m.state()
    m.run(sy['snd_shoot'])
    assert len(m.edges) == edges and m.state() == state
    m.run(sy['snd_async_stop'])
    assert not m.mem[sy['snd_voice_active']]
    for name in manifest['stubs']:
        assert m.mem[sy[name]] == 0xC9
    print('preemption: enemy hit replaces a shot; shots leave active cues running; stop disables every service stub')

    for sounding in (False, True):
        m = s['Machine'](lib, memory)
        m.cpu.main.words[3] = 500
        if sounding:
            m.run(sy['snd_shoot'])
        start, before = m.cpu.tstates, s['without_iy'](m.state())
        m.run(sy['mvs_timed_delay'])
        elapsed = m.cpu.tstates - start
        assert 10_000 < elapsed < 26_000, (sounding, elapsed)
        assert s['without_iy'](m.state()) == before
        print(f'500-count game delay, sounding={sounding}: {elapsed} T; sound service consumes the delay budget')

    # Long counts are split so the 16-bit phase clock can wrap safely; zero
    # retains the original routine's 65536-iteration meaning.
    for count in (1, 1260, 10000, 0):
        m = s['Machine'](lib, memory)
        m.cpu.main.words[3] = count
        m.run(sy['snd_shoot'])
        start = m.cpu.tstates
        m.run(sy['mvs_timed_delay'])
        elapsed = m.cpu.tstates - start
        budget = 26 * (count or 65536)
        assert budget <= elapsed < budget * 1.15 + 6000, (count, elapsed, budget)
    print('delay counter limits: small, long and zero counts; clock wrap and cue completion during delay passed')

    for count in (1, 2, 3, 7, 8, 9, 15, 16, 17, 31, 32, 64, 270, 960):
        for destination in (0xF000, 0x4501):
            for sounding in (False, True):
                reference = s['Machine'](lib, memory)
                reference.mem[0x4100:0x4103] = bytes((0xED, 0xB0, 0xC9))
                reference.mem[0x4500:0x4500 + count] = bytes(i * 37 % 256 for i in range(count))
                reference.cpu.main.words[1:4] = (count, destination, 0x4500)
                copied = s['Machine'](lib, reference.mem)
                copied.cpu.main.words[:] = reference.cpu.main.words[:]
                if sounding:
                    copied.run(sy['snd_shoot'])
                reference.run(0x4100)
                copied.run(sy['mvs_timed_ldir'])
                assert s['without_iy'](copied.state()) == s['without_iy'](reference.state()), (count, destination, sounding, 'LDIR flags/registers')
                assert copied.mem[destination:destination + count] == reference.mem[destination:destination + count]
    print('yielding copy: native LDIR bytes, overlap behavior, registers and flags match across short and long lengths')

    # Compare both new merger paths with the original byte-at-a-time algorithm,
    # including alternate register banks, output guards and full-screen counts.
    native_merge = bytes.fromhex('d9 1a b6 02 23 13 03 d9 0b 78 b1 c2 00 41 c9')
    for sounding in (False, True):
        for count in (4, 8, 64, 960):
            reference = s['Machine'](lib, memory)
            reference.mem[0x4100:0x4100 + len(native_merge)] = native_merge
            reference.mem[0x4500:0x4500+count] = bytes((i*37+3) % 256 for i in range(count))
            reference.mem[0x4900:0x4900+count] = bytes((i*13+7) % 256 for i in range(count))
            reference.cpu.main.words[1] = count
            reference.cpu.alt.words[1:4] = (0x3C40, 0x4900, 0x4500)
            merged = s['Machine'](lib, reference.mem)
            merged.cpu.main.words[:] = reference.cpu.main.words[:]
            merged.cpu.alt.words[:] = reference.cpu.alt.words[:]
            if sounding:
                merged.run(sy['snd_shoot'])
            reference.run(0x4100)
            merged.run(sy['mvs_merge_buffers'])
            assert s['without_iy'](merged.state()) == s['without_iy'](reference.state())
            assert merged.mem[0x3C3F:0x4001] == reference.mem[0x3C3F:0x4001]
    print('four-byte merger: native pixels, guards, flags and both register banks match with/without sound')

    for sounding in (False, True):
        reference = s['Machine'](lib, memory)
        address = sy['ext_BUFFE']
        reference.mem[address:address+1088] = bytes((i*37+3) % 256 for i in range(1088))
        shifted = s['Machine'](lib, reference.mem)
        if sounding:
            shifted.run(sy['snd_shoot'])
        reference.run(sy['g1_down_quiet'])
        shifted.run(sy['g1_DOWN'])
        assert s['without_iy'](shifted.state()) == s['without_iy'](reference.state())
        assert shifted.mem[address:address+1088] == reference.mem[address:address+1088]
    print('level-one shift: quiet and serviced rendering produce identical pixels, flags and registers')


if __name__ == '__main__':
    main()
