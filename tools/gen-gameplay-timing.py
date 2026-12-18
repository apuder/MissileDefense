#!/usr/bin/env python3
"""Static Z80 control-flow and cycle accounting for cooperative game audio."""
import argparse
from collections import deque
import hashlib
import json
from pathlib import Path
import re
import subprocess

OPS = set(('adc add and bit call ccf cp cpd cpdr cpi cpir cpl daa dec di djnz ei ex exx '
           'halt im in inc ind indr ini inir jp jr ld ldd lddr ldi ldir neg nop or otdr '
           'otir out outd outi pop push res ret reti retn rl rla rlc rlca rld rr rra rrc '
           'rrca rrd rst sbc scf set sla sll sra srl sub xor').split())
ROOTS = ('g1_LOOP', 'g2_LOOP', 'g3_LOOP', 'g1_MOV', 'mvs_timed_ldir', 'mvs_timed_delay')
EXITS = {'int_MOVE1', 'g1_ABRSC1', 'ext_KEY1'}
QUIET_EXITS = {'mvs_copy_quiet', 'mvs_merge_quiet', 'g1_down_quiet'}
OPAQUE = {'snd_shoot', 'snd_hit', 'snd_mark_shot', 'snd_g2_hit',
          'snd_g2_finish_frame', 'snd_g2_clear_hits', 'snd_stop', 'snd_delay_begin', 'snd_delay_end',
          'mvs_direct_pixel', 'g1_BUFSET', 'g2_BUFSET', 'mvs_RANDOM'}
OPAQUE.add('snd_read_clock')
DYNAMIC = {'mvs_ERSAS2': ('mvs_SETSSP', 'mvs_ERSSP'),
           'l6257h': ('g1_BUFSET', 'g2_BUFSET', 'mvs_direct_pixel'),
           'g2_SETB5': ('g2_dirt_hit', 'g3_SETB')}
OPAQUE_COST = {'snd_shoot': 60, 'snd_hit': 0, 'snd_mark_shot': 51,
               'snd_stop': 0, 'snd_delay_begin': 78, 'snd_delay_end': 75}


def symbols(path):
    return {name: int(value, 16) for name, value in re.findall(
        r'^(\w+)\s+EQU\s+0?([0-9A-F]+)H$', path.read_text(), re.M)}


def instruction(line):
    code = line.split(';', 1)[0].strip()
    if ':' in code:
        code = code.split(':', 1)[1].strip()
    words = code.split(None, 1)
    return (words[0].lower(), words[1] if len(words) > 1 else '') if words and words[0].lower() in OPS else None


def source_lines():
    result = []
    for line in Path('missile.asm').read_text().splitlines():
        if (match := re.fullmatch(r'\s*include "(persistent-(?:core|events)\.inc)"\s*', line)):
            result += Path(match[1]).read_text().splitlines()
        else:
            result.append(line)
    return result


def marked(lines):
    result = ['SND_TIMING_GENERATED: equ 1']
    repeat = 0
    for index, line in enumerate(lines):
        op = line.split(';', 1)[0].strip().lower()
        if op.startswith('rept '):
            repeat += 1
        if instruction(line) and not repeat:
            # Keep source labels pointing to the actual opcode, not a marker.
            if ':' in line.split(';', 1)[0]:
                label, rest = line.split(':', 1)
                result.append(label + ':')
                line = rest
            result.append(f'__timing_line_{index}:')
        result.append(line)
        if op == 'endm':
            repeat -= 1
    return '\n'.join(result) + '\n'


def assemble(lines, stem, pasmo):
    path = Path('.tmp') / (stem + '.asm')
    path.write_text(marked(lines))
    with path.with_suffix('.dbg').open('w') as log:
        subprocess.run([pasmo, '-d', '--bin', str(path), str(path.with_suffix('.bin')),
                        str(path.with_suffix('.sym'))], stdout=log, check=True)
    return symbols(path.with_suffix('.sym')), path.with_suffix('.bin').read_bytes()


def value(expr, sy):
    expr = expr.strip()
    if expr in sy:
        return sy[expr]
    if re.fullmatch(r'0?[0-9a-fA-F]+[hH]', expr):
        return int(expr[:-1], 16)
    if expr.isdecimal():
        return int(expr)
    raise ValueError(f'Unresolved control-flow target: {expr}')


def graph(lines, sy, raw):
    nodes = {}
    for name, address in sy.items():
        if name.startswith('__timing_line_'):
            index = int(name.removeprefix('__timing_line_'))
            nodes[address] = (index, *instruction(lines[index]))
            if (pair := re.search(r'@snd_djnz (\w+),(\w+)', lines[index])):
                nodes[address] = (index, 'djnz_pair', pair[1])
            if (pair := re.search(r'@snd_djnz_native (\w+),(\w+)', lines[index])):
                nodes[address] = (index, 'djnz_native', pair[1])
    addresses = sorted(nodes)
    next_address = {a: b for a, b in zip(addresses, addresses[1:])}
    for pc, (index, op, _) in nodes.items():
        if op in ('djnz_pair', 'djnz_native'):
            next_address[pc] = sy[re.search(r'@snd_djnz(?:_native)? (\w+),(\w+)', lines[index])[2]]
    # Quiet loops are intentionally uninstrumented. Refuse changes that could
    # start sound, alter its state or escape into ordinary instrumented code.
    quiet_seen, quiet_work = set(), deque(sy[name] for name in QUIET_EXITS)
    while quiet_work:
        pc = quiet_work.popleft()
        if pc in quiet_seen:
            continue
        quiet_seen.add(pc)
        if pc not in nodes:
            raise ValueError(f'Quiet path leaves declared code at {pc:04X}')
        idx, op, args = nodes[pc]
        if op in ('call', 'out', 'rst', 'halt', 'ei') or re.search(r'\biy[hl]?\b', args, re.I):
            raise ValueError(f'Quiet path may affect sound at line {idx+1}')
        if op == 'ld' and args.startswith('(') and args.split(',')[0] not in ('(hl)', '(de)', '(bc)'):
            raise ValueError(f'Quiet path writes sound/code state at line {idx+1}')
        if op == 'ret':
            assert not args
            continue
        if op in ('jp', 'jr', 'djnz'):
            parts = args.split(',')
            quiet_work.append(value(parts[-1], sy))
            if op != 'djnz' and len(parts) == 1:
                continue
        quiet_work.append(next_address[pc])
    reachable, work = set(), deque(sy[name] for name in ROOTS)
    exits = {sy[name] for name in EXITS if name in sy}
    opaque = {sy[name] for name in OPAQUE if name in sy}
    dynamic = {sy[name]: [sy[target] for target in targets]
               for name, targets in DYNAMIC.items() if name in sy}
    unresolved = set()
    while work:
        address = work.popleft()
        if address in reachable or address in exits or address in opaque:
            continue
        if address not in nodes:
            unresolved.add(address)
            continue
        reachable.add(address)
        index, op, args = nodes[address]
        if op in ('halt', 'rst', 'ei'):
            raise ValueError(f'{op.upper()} needs an explicit timing model at line {index + 1}')
        following = next_address.get(address)
        if op in ('ret', 'reti', 'retn'):
            if args:
                work.append(following)
        elif op in ('jp', 'jr', 'djnz', 'djnz_pair', 'djnz_native', 'call'):
            parts = args.split(',')
            target = parts[-1].strip()
            if target.startswith('('):
                raise ValueError(f'Indirect transfer at line {index + 1}: {lines[index]}')
            destination = value(target, sy)
            if '@snd_quiet:' in lines[index]:
                assert op == 'jp' and parts[0].strip() == 'z' and target in QUIET_EXITS
                work.append(following)
                continue
            if '@snd_native_delay' in lines[index]:
                assert op == 'jp' and target == 'mvs_DELAY'
                continue
            if destination == sy['mvs_DELAY']:
                destination = sy['mvs_timed_delay']
            work.append(destination)
            work.extend(dynamic.get(address, ()))
            if op in ('djnz', 'djnz_pair', 'djnz_native', 'call') or len(parts) > 1:
                work.append(following)
        else:
            work.append(following)
    if unresolved:
        raise ValueError('Reachable code without source instruction: ' + ', '.join(f'{a:04X}' for a in sorted(unresolved)))
    for pc in reachable:
        index, op, args = nodes[pc]
        if op != 'ld':
            continue
        if (pointer := re.fullmatch(r'(?:hl|de|bc|ix|iy),(\w+)', args)):
            target = sy.get(pointer[1])
            if target in nodes and target not in reachable | opaque | exits:
                raise ValueError(f'Unmodeled code pointer {pointer[1]} at line {index + 1}; update the call graph')
        if (patch := re.fullmatch(r'\((\w+)(?:\+(\d+))?\),(?:a|bc|de|hl)', args)):
            target = sy.get(patch[1])
            if target in reachable:
                opcode = raw[target - sy['cmd_load_0_start']]
                if not patch[2] and patch[1] not in ('mvs_ERSSP1', 'g2_SETB5'):
                    raise ValueError(f'Unmodeled opcode patch at {patch[1]}')
                if patch[2] and opcode in (0xC3, 0xCD) and patch[1] not in DYNAMIC:
                    raise ValueError(f'Unmodeled dynamic transfer at {patch[1]}')
    return nodes, reachable


def normalize(lines, nodes, reachable, sy):
    selected = {nodes[address][0] for address in reachable}
    result = []
    inverse = {'z': 'nz', 'nz': 'z', 'c': 'nc', 'nc': 'c',
               'm': 'p', 'p': 'm', 'pe': 'po', 'po': 'pe'}
    # Preserve short native DJNZ loops. Bound the final displacement assuming
    # a three-byte hook before every instruction plus normalization expansion.
    # Large loops retain an absolute trampoline and cannot overflow silently.
    short_loops = set()
    for pc in reachable:
        idx, op, args = nodes[pc]
        if op != 'djnz':
            continue
        target = value(args, sy)
        if target >= pc:
            continue
        between = [node for address, node in nodes.items() if target <= address <= pc]
        expansion = sum(12 if op == 'djnz' else 6 if op == 'ret' and arg or op == 'call' and ',' in arg
                        else 1 if op == 'jr' else 0 for _, op, arg in between)
        if pc + 2 - target + 3 * len(between) + expansion < 120:
            short_loops.add(idx)
    for index, line in enumerate(lines):
        if index not in selected:
            result.append(line)
            continue
        op, args = instruction(line)
        if (op in ('call', 'jp') and args.split(',')[-1].strip() == 'mvs_DELAY'
                and '@snd_native_delay' not in line):
            args = args.replace('mvs_DELAY', 'mvs_timed_delay')
            line = '\t' + op + ' ' + args
        if op == 'jr':
            result.append('\tjp ' + args)
        elif op == 'djnz':
            if index in short_loops:
                result += [f'\tdjnz {args} ; @snd_djnz_native {args},__timing_djnz_done_{index}',
                           f'__timing_djnz_done_{index}:']
            else:
                result += [f'\tdjnz __timing_djnz_taken_{index} ; @snd_djnz {args},__timing_djnz_done_{index}',
                           f'\tjp __timing_djnz_done_{index}',
                           f'__timing_djnz_taken_{index}:', '\tjp ' + args,
                           f'__timing_djnz_done_{index}:']
        elif op == 'call' and ',' in args:
            condition, target = args.split(',', 1)
            result += [f'\tjp {inverse[condition.strip().lower()]},__timing_skip_{index}',
                       '\tcall ' + target, f'__timing_skip_{index}:']
        elif op == 'ret' and args:
            result += [f'\tjp {inverse[args.strip().lower()]},__timing_skip_{index}',
                       '\tret', f'__timing_skip_{index}:']
        elif op == 'ldir':
            result.append('\tcall mvs_timed_ldir')
        else:
            result.append(line)
    return result


def sequencer_costs(nodes, sy, raw, max_span=160):
    """Statically walk each finite fast/edge/clock path through its RET."""
    ordered = sorted(nodes)
    following = {a: b for a, b in zip(ordered, ordered[1:])}
    base, result = sy['cmd_load_0_start'], {}
    kinds = ('FAST', 'EDGE', 'FORCE_FAST', 'FORCE_EDGE', 'IDLE', 'FORCE_FINISH')
    for kind in kinds:
        pc, total = sy['snd_tick'], 0
        for _ in range(200):
            _, op, args = nodes[pc]
            total += cycles(raw[pc - base:])
            if pc == sy['snd_tick_out'] and kind == 'EDGE':
                result['SND_EDGE_OUTPUT_T'] = total
            if op == 'ret':
                result[f'SND_{kind}_T'] = total
                break
            if op == 'jp':
                parts = args.split(',')
                if pc == sy['snd_tick_mode']:
                    pc = sy['snd_tick_clock_idle' if kind == 'IDLE' else
                            'snd_tick_clock' if kind.startswith('FORCE') else 'snd_tick_regular']
                elif pc == sy['snd_edge_clock_mode']:
                    pc = sy['snd_edge_add_clock' if kind.startswith('FORCE') else 'snd_edge_no_clock']
                elif pc == sy['snd_edge_charge_mode']:
                    pc = sy['snd_edge_charge_clock' if kind.startswith('FORCE') else 'snd_edge_charge_normal']
                elif len(parts) == 1:
                    pc = value(parts[0], sy)
                else:
                    take = {sy['snd_tick_due']: kind in ('EDGE', 'FORCE_EDGE', 'FORCE_FINISH'),
                            sy['snd_tick_terminator']: kind == 'FORCE_FINISH',
                            sy['snd_tick_force']: True}[pc]
                    pc = value(parts[-1], sy) if take else following[pc]
            else:
                pc = following[pc]
        else:
            raise ValueError(f'Unbounded sequencer path {kind}')
    result.update(SND_FAST_TOTAL=result['SND_FAST_T'] + 59,
                  SND_EDGE_EXTRA=result['SND_EDGE_T'] - result['SND_FAST_T'],
                  SND_FORCE_EXTRA=result['SND_FORCE_FAST_T'] - result['SND_FAST_T'],
                  SND_IDLE_EXTRA=result['SND_IDLE_T'] - result['SND_FAST_T'],
                  SND_FORCE_EDGE_EXTRA=result['SND_FORCE_EDGE_T'] - result['SND_FORCE_FAST_T'],
                  SND_FORCE_FINISH_EXTRA=result['SND_FORCE_FINISH_T'] - result['SND_FORCE_FAST_T'])
    result['SND_PHASE_BIAS'] = result['SND_FAST_TOTAL'] + max_span - (result['SND_EDGE_OUTPUT_T'] + 59)
    Path('persistent-costs.inc').write_text(
        '; Generated from the assembled sequencer; includes instruction-path costs.\n' +
        '\n'.join(f'{name}: equ {cost}' for name, cost in result.items()) + '\n')
    for name in ('snd_shoot', 'snd_mark_shot', 'snd_delay_begin', 'snd_delay_end',
                 'mvs_direct_pixel', 'g1_BUFSET', 'g2_BUFSET', 'mvs_RANDOM', 'snd_read_clock'):
        pc, total = sy[name], 0
        for _ in range(100):
            _, op, args = nodes[pc]
            if re.search(r'\biy[hl]?\b', args, re.I) and not (name in ('snd_read_clock', 'snd_delay_begin') and op == 'push' and args == 'iy'):
                raise ValueError(f'{name} uses the sequencer\'s reserved IY register')
            if op == 'jr':
                total += 12
                pc = value(args.split(',')[-1], sy)
                continue
            total += cycles(raw[pc - base:])
            if op == 'call':
                assert args == 'mvs_pixel_pad'
                total += 10
            if op == 'ret':
                OPAQUE_COST[name] = total
                break
            pc = value(args.split(',')[-1], sy) if op == 'jp' else following[pc]
        else:
            raise ValueError(f'Unbounded opaque path {name}')
    return result


def cycles(code):
    """Standard Z80 cycles; the DJNZ pair's alternative fee is handled explicitly."""
    b = code[0]
    if b in (0xDD, 0xFD):
        op = code[1]
        if op == 0xCB:
            return 20 if code[3] >> 6 == 1 else 23
        if op in (0x21,):
            return 14
        if op in (0x22, 0x2A):
            return 20
        if op in (0x23, 0x2B, 0xF9):
            return 10
        if op in (0x09, 0x19, 0x29, 0x39):
            return 15
        if op == 0xE5:
            return 15
        if op == 0xE1:
            return 14
        if op == 0xE3:
            return 23
        if op == 0xE9:
            return 8
        if op in (0x34, 0x35):
            return 23
        if op == 0x36 or 0x40 <= op <= 0xBF and (op & 7 == 6 or op >> 3 & 7 == 6):
            return 19
        return cycles(code[1:]) + 4
    if b == 0xCB:
        return (12 if code[1] >> 6 == 1 else 15) if code[1] & 7 == 6 else 8
    if b == 0xED:
        op = code[1]
        if op in (0xA0, 0xA8):
            return 16
        if op in (0xB0, 0xB8):
            raise ValueError('Unsplit block transfer in gameplay')
        if op & 0xC7 in (0x40, 0x41):
            return 12
        if op & 0xCF in (0x42, 0x4A):
            return 15
        if op & 0xCF in (0x43, 0x4B):
            return 20
        if op in (0x45, 0x4D):
            return 14
        if op in (0x67, 0x6F):
            return 18
        if op in (0x47, 0x4F, 0x57, 0x5F):
            return 9
        if op & 0xC7 in (0x44, 0x46):
            return 8
        raise ValueError(f'Unsupported ED opcode {op:02X}')
    x, y, z = b >> 6, b >> 3 & 7, b & 7
    if x == 0:
        if z == 0:
            if y == 2:
                return 13
            if y >= 2:
                raise ValueError(f'Unnormalized branch {b:02X}')
            return 4
        if z == 1:
            return 11 if y & 1 else 10
        if z == 2:
            return (7, 7, 16, 13)[y >> 1]
        if z == 3:
            return 6
        if z in (4, 5):
            return 11 if y == 6 else 4
        if z == 6:
            return 10 if y == 6 else 7
        return 4
    if x == 1:
        return 7 if b != 0x76 and (y == 6 or z == 6) else 4
    if x == 2:
        return 7 if z == 6 else 4
    if z == 0 or z == 4:
        raise ValueError(f'Unnormalized conditional transfer {b:02X}')
    if z == 1:
        return 10 if not y & 1 or y == 1 else (4 if y == 3 else 4 if y == 5 else 6)
    if z == 2:
        return 10
    if z == 3:
        return {0: 10, 2: 11, 3: 11, 4: 19, 5: 4, 6: 4, 7: 4}[y]
    if z == 5:
        return 11 if not y & 1 else 17
    if z == 6:
        return 7
    return 11


def blocks(lines, sy, raw, nodes, reachable, limit):
    addresses = sorted(nodes)
    following = {a: b for a, b in zip(addresses, addresses[1:])}
    for pc in reachable:
        index, op, _ = nodes[pc]
        if op in ('djnz_pair', 'djnz_native'):
            following[pc] = sy[re.search(r'@snd_djnz(?:_native)? (\w+),(\w+)', lines[index])[2]]
    leaders = {sy[name] for name in ROOTS}
    for pc in reachable:
        _, op, args = nodes[pc]
        if op in ('jp', 'call', 'ret', 'djnz_pair', 'djnz_native'):
            if op in ('djnz_pair', 'djnz_native'):
                leaders.add(pc)
            if op != 'ret':
                target = value(args.split(',')[-1], sy)
                if target in reachable:
                    leaders.add(target)
            if following.get(pc) in reachable:
                leaders.add(following[pc])
    costs = {}
    opaque = {sy[name]: cost for name, cost in OPAQUE_COST.items() if name in sy}
    for pc in reachable:
        cost = cycles(raw[pc - sy['cmd_load_0_start']:])
        if nodes[pc][1] == 'djnz_pair':
            cost += 10
        if nodes[pc][1] == 'call':
            cost += opaque.get(value(nodes[pc][2], sy), 0)
        costs[pc] = cost
    spans = []
    current = []
    for pc in sorted(reachable):
        if current and (pc in leaders or sum(costs[a] for a in current) + costs[pc] > limit
                        or following[current[-1]] != pc):
            spans.append(current)
            current = []
        current.append(pc)
        if nodes[pc][1] in ('jp', 'call', 'ret', 'djnz_pair', 'djnz_native'):
            spans.append(current)
            current = []
    if current:
        spans.append(current)
    # A DJNZ may share its preceding straight-line slice when that work leaves
    # B untouched. Its stub can then select the exact branch fee before work.
    merged = []
    branch_targets = {sy[name] for name in ROOTS}
    branch_targets.update(value(args.split(',')[-1], sy) for pc in reachable
                          for _, op, args in [nodes[pc]]
                          if op in ('jp', 'call', 'djnz_pair', 'djnz_native'))
    def preserves_b(pc):
        _, op, args = nodes[pc]
        if op in ('call', 'ret', 'jp', 'exx', 'ldi', 'ldd', 'djnz_pair', 'djnz_native'):
            return False
        if op in ('ld', 'in', 'pop', 'inc', 'dec', 'rl', 'rr', 'rlc', 'rrc', 'sla', 'sra', 'srl'):
            return args.split(',')[0].strip().lower() not in ('b', 'bc')
        if op in ('set', 'res', 'sll'):
            return args.split(',')[-1].strip().lower() != 'b'
        return True
    for span in spans:
        if (len(span) == 1 and nodes[span[0]][1] in ('djnz_pair', 'djnz_native') and merged
                and span[0] not in branch_targets
                and following[merged[-1][-1]] == span[0]
                and sum(costs[a] for a in merged[-1] + span) <= limit
                and all(preserves_b(a) for a in merged[-1])):
            merged[-1] += span
        else:
            merged.append(span)
    return [(span, sum(costs[a] for a in span)) for span in merged]


def djnz_work(span, cost, nodes):
    return cost - djnz_taken(span, nodes) if nodes[span[-1]][1] in ('djnz_pair', 'djnz_native') else None


def djnz_taken(span, nodes):
    return 13 if nodes[span[-1]][1] == 'djnz_native' else 23


def stub_name(cost, work, taken=23):
    if work is None:
        return f'snd_span_{cost}'
    if taken == 13:
        return f'snd_span_loop_{work}'
    return 'snd_span_djnz' if work == 0 else f'snd_span_djnz_{work}'


def weave(lines, sy, nodes, spans):
    entry = {span[0]: f'__snd_block_{index}' for index, (span, _) in enumerate(spans)}
    before = {nodes[span[0]][0]: (entry[span[0]], cost, djnz_work(span, cost, nodes), djnz_taken(span, nodes)) for span, cost in spans}
    targets = {name: entry[address] for name, address in sy.items()
               if address in entry and not name.startswith('__timing_line_')}
    opcode_lines = {nodes[pc][0] for span, _ in spans for pc in span}
    result = []
    # Labels remain attached to opcodes so self-modifying operands stay valid.
    pending = []
    for index, line in enumerate(lines):
        code = line.split(';', 1)[0].strip()
        if code.endswith(':'):
            pending.append(line)
            continue
        if index in before:
            label, cost, work, taken = before[index]
            stub = stub_name(cost, work, taken)
            result += [label + ':', f'\tcall {stub}']
        result += pending
        pending = []
        if index in opcode_lines:
            result.append(f'__snd_op_{index}:')
        ins = instruction(line)
        if ins:
            op, args = ins
            if op in ('call', 'jp') or op == 'djnz' and '@snd_djnz_native ' in line:
                parts = args.split(',')
                target = parts[-1].strip()
                if target in targets:
                    parts[-1] = targets[target]
                    line = '\t' + op + ' ' + ','.join(parts)
            elif op == 'ld' and ',' in args:
                reg, operand = args.split(',', 1)
                if reg.strip() in ('hl', 'de', 'bc', 'ix', 'iy') and operand.strip() in targets:
                    line = '\tld ' + reg + ',' + targets[operand.strip()]
        result.append(line)
    result += pending
    return result, targets


def verify():
    manifest = json.loads(Path('.tmp/gameplay-timing.json').read_text())
    sy = symbols(Path('.tmp/missile.sym'))
    raw = Path('.tmp/missile.bin').read_bytes()
    base = sy['cmd_load_0_start']
    for name, digest in manifest['source_hashes'].items():
        if hashlib.sha256(Path(name).read_bytes()).hexdigest() != digest:
            raise ValueError(f'{name} changed: rebuild to regenerate the timing analysis')
    opaque = {sy[name]: cost for name, cost in manifest['opaque_costs'].items()}
    opcode_addresses = {sy[label] for site in manifest['sites'] for label in site['opcodes']}
    for guard in manifest['quiet_guards']:
        pc = sy[guard['opcode']]
        voice = sy['snd_voice_active']
        assert raw[pc-base-4:pc-base] == bytes((0x3A, voice & 255, voice >> 8, 0xB7))
        assert raw[pc-base:pc-base+3] == bytes((0xCA, sy[guard['target']] & 255, sy[guard['target']] >> 8))
    for site in manifest['sites']:
        total = 0
        for label in site['opcodes']:
            pc = sy[label]
            code = raw[pc - base:]
            total += cycles(code)
            if code[0] == 0x10:
                assert site.get('djnz') and label == site['opcodes'][-1]
                if site['branch_taken_T'] == 23:
                    assert code[1] == 3 and code[2] == code[5] == 0xC3
                    for offset in (3, 6):
                        assert int.from_bytes(code[offset:offset + 2], 'little') not in opcode_addresses
                    total += 10
                else:
                    target = pc + 2 + int.from_bytes(code[1:2], 'little', signed=True)
                    assert target not in opcode_addresses
            if code[0] == 0xCD:
                total += opaque.get(int.from_bytes(code[1:3], 'little'), 0)
            if code[0] == 0xCD or code[0] == 0xC3 or code[0] & 0xC7 == 0xC2:
                target = int.from_bytes(code[1:3], 'little')
                if target in opcode_addresses:
                    raise ValueError(f'Control transfer at {pc:04X} bypasses a timing site')
        if total != site['cycles']:
            raise ValueError(f'{site["label"]}: assembled {total} T, parameter {site["cycles"]} T')
        pc = sy[site['label']]
        assert raw[pc - base] == 0xCD
        stub = stub_name(total, site.get('djnz_work'), site['branch_taken_T'])
        assert int.from_bytes(raw[pc - base + 1:pc - base + 3], 'little') == sy[stub]
    assert sy['snd_end'] < sy['snd_cache_dummy'] - 5
    assert sy['snd_cache_base'] + 25 * 72 <= sy['snd_persistent_image_start']
    assert sy['snd_persistent_image_end'] < sy['snd_intro_image_start']
    assert sy['g3_BUFF4'] == sy['int_STACK'] == 0xF000
    assert sy['cmd_load_3_start'] == 0xFE00 and sy['cmd_load_3_end'] == 0
    assert 0xFE00 < sy['snd_border_image_end'] <= 0xFFFF
    print(f'Verified {len(manifest["sites"])} assembled timing parameters, transfer targets and RAM bounds')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--pasmo', default='pasmo')
    p.add_argument('--analyze-only', action='store_true')
    p.add_argument('--max-span', type=int, default=320)
    p.add_argument('--verify', action='store_true')
    a = p.parse_args()
    if a.verify:
        verify()
        return
    stubs_path = Path('persistent-stubs.inc')
    if 'snd_span_djnz:' not in stubs_path.read_text():
        stubs_path.write_text(stubs_path.read_text() + '\nsnd_span_djnz:\n\tret\n')
    if 'snd_patch_branch_hooks:' not in stubs_path.read_text():
        stubs_path.write_text(stubs_path.read_text() + '\nsnd_patch_branch_hooks:\n\tret\n')
    lines = source_lines()
    sy, raw = assemble(lines, 'timing-base', a.pasmo)
    nodes, reachable = graph(lines, sy, raw)
    counts = {}
    for address in reachable:
        op = nodes[address][1]
        counts[op] = counts.get(op, 0) + 1
    Path('.tmp/gameplay-reachable.json').write_text(json.dumps({
        'instructions': len(reachable), 'counts': counts,
        'lines': sorted(nodes[address][0] + 1 for address in reachable)}, indent=2))
    print(f'{len(reachable)} reachable gameplay instructions: {counts}')
    if a.analyze_only:
        return
    prepared = normalize(lines, nodes, reachable, sy)
    sy, raw = assemble(prepared, 'timing-normalized', a.pasmo)
    nodes, reachable = graph(prepared, sy, raw)
    sequencer_costs(nodes, sy, raw, a.max_span)
    spans = blocks(prepared, sy, raw, nodes, reachable, a.max_span)
    if max(cost for _, cost in spans) > a.max_span:
        raise ValueError('An opaque helper exceeds the service budget; split or reanalyze it')
    for pc in reachable:
        if re.search(r'\biy[hl]?\b', nodes[pc][2], re.I):
            raise ValueError('Gameplay uses the reserved IY register; revise sound integration')
    print(f'{len(spans)} service sites; {len(set(cost for _, cost in spans))} distinct spans; '
          f'maximum {max(cost for _, cost in spans)} T of game work')
    stub = ['; Generated by tools/gen-gameplay-timing.py; do not edit.', 'snd_span_table:']
    plain_costs = sorted({cost for span, cost in spans if djnz_work(span, cost, nodes) is None})
    if len(plain_costs) > 255:
        raise ValueError('Too many distinct timing stubs for the 8-bit hook activation loop')
    for cost in plain_costs:
        stub += [f'snd_span_{cost}:', '\tret', '\tpush de', f'\tld de,-({cost}+SND_FAST_TOTAL)', '\tjp snd_tick']
    stub += ['snd_span_table_end:', f'snd_span_count: equ {len(plain_costs)}']
    branch_work = sorted({(0, 23)} | {(w, djnz_taken(span, nodes)) for span, cost in spans if (w := djnz_work(span, cost, nodes)) is not None})
    for work, taken in branch_work:
        name = stub_name(work + taken, work, taken)
        stub += [name + ':', '\tret', '\tld a,b', '\tcp 001h', f'\tjp z,{name}_last',
                 '\tpush de', f'\tld de,-({work}+{taken}+SND_FAST_TOTAL+21)', '\tjp snd_tick',
                 name + '_last:', '\tpush de', f'\tld de,-({work}+{taken-5}+SND_FAST_TOTAL+21)', '\tjp snd_tick']
    stub += ['snd_patch_branch_hooks:']
    stub += [f'\tld ({stub_name(w+t, w, t)}),a' for w, t in branch_work]
    stub += ['\tret']
    # Ordinary stubs have an eight-byte stride. Branch stubs are patched by
    # the explicit list above; enabling restores each entry's PUSH AF opcode.
    Path('persistent-stubs.inc').write_text('\n'.join(stub) + '\n')
    service_costs = sequencer_costs(nodes, sy, raw, max(cost for _, cost in spans))
    print('Sequencer path costs:', service_costs)
    generated, entries = weave(prepared, sy, nodes, spans)
    Path('.tmp/missile-timed.asm').write_text('SND_TIMING_GENERATED: equ 1\n' + '\n'.join(generated) + '\n')
    Path('.tmp/gameplay-timing.json').write_text(json.dumps({
        'sites': [dict(label=f'__snd_block_{index}', cycles=cost,
                       djnz=djnz_work(span, cost, nodes) is not None,
                       djnz_work=djnz_work(span, cost, nodes),
                       branch_taken_T=djnz_taken(span, nodes),
                       opcodes=[f'__snd_op_{nodes[pc][0]}' for pc in span],
                       normalized_source_lines=[nodes[pc][0] + 1 for pc in span],
                       instructions=[prepared[nodes[pc][0]].strip() for pc in span])
                  for index, (span, cost) in enumerate(spans)],
        'max_span_T': max(cost for _, cost in spans),
        'stubs': [stub_name(cost, None) for cost in plain_costs] + [stub_name(w+t, w, t) for w, t in branch_work],
        'quiet_exits': sorted(QUIET_EXITS),
        'quiet_guards': [dict(opcode=f'__snd_op_{nodes[pc][0]}',
                              target=nodes[pc][2].split(',')[-1])
                         for pc in sorted(reachable) if '@snd_quiet:' in prepared[nodes[pc][0]]],
        'entries': entries, 'opaque_costs': OPAQUE_COST,
        'service_costs': service_costs, 'dynamic_targets': DYNAMIC,
        'reserved_register': 'IY (saved/restored at stage entry/exit)',
        'source_hashes': {str(path): hashlib.sha256(path.read_bytes()).hexdigest()
                          for path in [Path('missile.asm'), Path(__file__).relative_to(Path.cwd()),
                                       *sorted(Path('.').glob('*.inc'))]}}, indent=2))


if __name__ == '__main__':
    main()
