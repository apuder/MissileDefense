#!/usr/bin/env python3
"""Compare native gameplay/sound overlap with MISSILE's waveform playback.

Reads the supplied CMDs and runs unmodified native gameplay traces. Does not
regenerate includes, assemble the game, or change any game files.
"""
import argparse
from collections import Counter
import ctypes as C
import hashlib
import json
from pathlib import Path
import runpy


CLOCK = 2_027_520


def native_profile(trace, start, end, progress):
    rows = trace['instructions']
    positive = [row for row in rows if row['t'] >= 0]
    total = sum(row['cycles'] for row in positive)
    assert total == trace['end_t']
    body = sum(row['cycles'] for row in positive if start <= row['pc'] < end)
    dispatch = sum(a['cycles'] for a, b in zip(rows, rows[1:])
                   if a['t'] >= 0 and b['pc'] == start and not start <= a['pc'] < end)
    counts = Counter(row['pc'] for row in positive)
    service_costs = Counter()
    for tick in trace['ticks']:
        index = tick['instruction']
        cost = 0
        while index < len(rows) and start <= rows[index]['pc'] < end:
            cost += rows[index]['cycles']
            index += 1
        service_costs[cost] += 1
    gaps = [b['t'] - a['t'] for a, b in zip(trace['ticks'], trace['ticks'][1:])]
    return dict(duration_T=total, duration_ms_model3=total / CLOCK * 1000,
                sequencer_body_T=body, sequencer_dispatch_T=dispatch,
                outside_sequencer_T=total - body - dispatch,
                outside_sequencer_percent=(total - body - dispatch) / total * 100,
                service_calls=len(trace['ticks']),
                service_body_cost_distribution=dict(sorted(service_costs.items())),
                service_entry_gap_T=[min(gaps), max(gaps)],
                progress={name: counts[pc] for name, pc in progress.items()},
                callers={f'{pc:04X}': count for pc, count in
                         Counter(tick['caller'] for tick in trace['ticks']).most_common()})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--z80-lib', required=True, type=Path)
    parser.add_argument('--out', type=Path, default=Path('.tmp/sound-integration.json'))
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    support = runpy.run_path(str(root / 'tools/check-sound.py'))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(support['Context'])]
    lib.Z80Execute.restype = None
    originals = {}
    report = {'clock_hz': CLOCK, 'sources': {}}
    for name in ('GALAXY.CMD', 'COSMIC.CMD', 'missile.cmd', 'missile.asm'):
        report['sources'][name] = hashlib.sha256((root / name).read_bytes()).hexdigest()
    for name in ('GALAXY', 'COSMIC'):
        originals[name], _ = support['load_cmd'](root / (name + '.CMD'))

    for game, effect, tool, function, start, end, progress in (
            ('GALAXY', 'shot', 'trace-galaxy-shot.py', 'trace_shot', 0x572E, 0x57B1,
             {'main_loop_entries': 0x5B00, 'movement_input_scans': 0x66BA,
              'visible_copy_entries': 0x4FC4}),
            ('GALAXY', 'hit', 'trace-galaxy-hit.py', 'trace_hit', 0x572E, 0x57B1,
             {'main_loop_entries': 0x5B00, 'movement_input_scans': 0x66BA,
              'visible_copy_entries': 0x4FC4}),
            ('COSMIC', 'death', 'trace-cosmic-death.py', 'trace_death', 0x6534, 0x65B7,
             {'main_loop_entries': 0x6A95, 'abort_input_scans': 0x7BC9,
              'visible_copy_entries': 0x5F1A, 'sprite_renderer_entries': 0x792C,
              'particle_updates': 0x72E7})):
        tracer = runpy.run_path(str(root / 'tools' / tool))
        trace = tracer[function](support['Machine'](lib, originals[game]))
        result = native_profile(trace, start, end, progress)
        if effect == 'death':
            result['particle_frames'] = len(trace['frames'])
            result['sound_restarts'] = len(trace['starts'])
            result['lives'] = [trace['lives_before'], trace['lives_after']]
        report[f'{game.lower()}_{effect}'] = result
        print(f'{game} {effect}: {result["duration_ms_model3"]:.3f} ms, '
              f'{result["service_calls"]} sound services, '
              f'{result["outside_sequencer_percent"]:.2f}% outside sound; '
              f'{result["progress"]}', flush=True)

    missile, _ = support['load_cmd'](root / 'missile.cmd')
    sy = support['symbols'](root / '.tmp/missile.sym')
    progress = ('g1_LOOP', 'g2_LOOP', 'g3_LOOP', 'g1_KEYMOV', 'g2_KEYMOV',
                'g3_KEYMOV', 'mvs_MOVASP', 'g1_ABRSCN')
    for effect in ('shot', 'hit'):
        initial = support['Machine'](lib, missile)
        before = support['without_iy'](initial.state())
        initial.run(sy['snd_shoot' if effect == 'shot' else 'snd_hit'])
        assert support['without_iy'](initial.state()) == before
        m = support['play_persistent'](lib, missile, sy, effect)
        report[f'missile_{effect}'] = dict(
            persistent=True, initialization_T=initial.cpu.tstates,
            isolated_last_edge_ms_model3=(m.edges[-1][0] - m.edges[0][0]) / CLOCK * 1000,
            integration_check='tools/check-persistent-sound.py')
        print(f'MISSILE {effect}: persistent voice; event initialization '
              f'{initial.cpu.tstates / CLOCK * 1000:.3f} ms; '
              'use check-persistent-sound.py for real game-loop overlap', flush=True)

    # One real stage-two loss fixture, with the same renderer as every stage.
    m = support['Machine'](lib, missile)
    m.mem[sy['mvs_SCB']:sy['mvs_SCB'] + 270] = bytes(270)
    for dst, src, count in (('mvs_SCB', 'g2_PLNSCB', 9),
                            ('mvs_AST', 'g2_ASTFIX', 42),
                            ('mvs_SMT', 'g2_SMTFIX', 96)):
        m.mem[sy[dst]:sy[dst] + count] = m.mem[sy[src]:sy[src] + count]
    pixels = bytes((0x20, 0x80, 0xBF, 0x41)) * 240
    m.mem[sy['g2_BUFF1']:sy['g2_BUFF1'] + 960] = pixels
    m.mem[0x3C40:0x4000] = pixels
    m.mem[0x3C00:0x3C40] = m.mem[sy['g1_SCORE']:sy['g1_SCORE'] + 64]
    m.mem[sy['g1_CRNPLY']] = 1
    m.mem[sy['g1_NUMSH1']] = 3
    m.mem[sy['ext_ATMFLG']] = 0
    names = progress + ('snd_death_visible', 'snd_prepare_frame', 'mvs_SETSSP',
                        'snd_cosmic_real_work', 'snd_frame_end', 'snd_death_finish')
    m.trace_points = {sy[name] for name in names}
    m.run(sy['g1_DSTRSH'], max_steps=10_000_000)
    origin = m.edges[0][0]
    stop = next(t for pc, t, _ in m.trace if pc == sy['snd_death_finish'])
    during = Counter(pc for pc, t, _ in m.trace if origin <= t < stop)
    before = Counter(pc for pc, t, _ in m.trace if t < origin)
    report['missile_death'] = dict(
        first_frame_ms_model3=next(t for pc, t, _ in m.trace if pc == sy['snd_death_visible']) / CLOCK * 1000,
        first_sound_ms_model3=origin / CLOCK * 1000,
        waveform_duration_T=stop - origin,
        prepared_frames=before[sy['snd_prepare_frame']],
        frames_during_sound=during[sy['snd_frame_end']],
        counted_work_slots=during[sy['snd_cosmic_real_work']],
        gameplay_entries_during_sound={name: during[sy[name]] for name in progress},
        native_sprite_draws_during_sound=during[sy['mvs_SETSSP']])
    assert report['missile_death']['prepared_frames'] == 25
    assert report['missile_death']['frames_during_sound'] == 25
    assert report['missile_death']['counted_work_slots'] == 1575
    assert stop - origin == report['cosmic_death']['duration_T']
    print('MISSILE death: 25 prepared frames, 1575 playback graphics slots; '
          'no ordinary gameplay or native sprite drawing during sound', flush=True)

    # Demonstrate the deliberate no-sound padding path in both native engines.
    report['inactive_native_service'] = {}
    for game, seq, active in (('GALAXY', 0x572E, 0x57B4), ('COSMIC', 0x6534, 0x65BA)):
        raw = bytearray(originals[game])
        if game == 'GALAXY':
            raw[0x4B00:0x6FB0] = raw[0x5B00:0x7FB0]
        m = support['Machine'](lib, raw)
        m.mem[active] = 0
        before = m.state()
        m.run(seq)
        assert m.state() == before and not m.edges
        assert m.cpu.tstates == 182
        report['inactive_native_service'][game] = {'routine_T': m.cpu.tstates,
                                                  'including_CALL_T': m.cpu.tstates + 17}
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(report, indent=2) + '\n')
    print(f'Wrote {args.out}; game files were read only')


if __name__ == '__main__':
    main()
