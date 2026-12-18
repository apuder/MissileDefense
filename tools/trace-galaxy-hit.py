#!/usr/bin/env python3
"""Trace an ordinary alien hit in unmodified GALAXY gameplay.

Uses keyboard input only, following the first-shot setup in trace-galaxy-shot.
The target is the ordinary alien collision caller at 697Bh, not a title sound,
a player collision or a fabricated loop around the sound sequencer.
"""
import argparse
import ctypes as C
import hashlib
from pathlib import Path
import runpy


def trace_hit(machine, max_steps=5_000_000):
    shot_tool = runpy.run_path(str(Path(__file__).with_name("trace-galaxy-shot.py")))
    m = machine
    # Unconnected active-low joystick lines must read released, so releasing
    # the keyboard below can actually stop new shots. Keep the callback alive.
    m.hit_io_read = type(m.cpu.io_read)(lambda *_: 0xFF)
    m.cpu.io_read = m.hit_io_read
    shot_tool["trace_shot"](machine)
    m.mem[0x3840] = 0x80
    m.edges.clear()
    instructions, ticks = [], []
    active = False
    replaced_hits = []
    last_collision = None
    decode = C.create_string_buffer(128)
    dump = C.create_string_buffer(128)
    m.lib.Z80Debug.argtypes = [C.POINTER(type(m.cpu)), C.c_char_p, C.c_char_p]
    for _ in range(max_steps):
        pc, start = m.cpu.pc, m.cpu.tstates
        if pc == 0x695D:
            scb = m.cpu.main.words[3]
            last_collision = {"scb": scb, "kind": m.mem[scb], "t": start}
        if pc == 0x57A3:
            table = m.cpu.main.words[3]
            sp = m.cpu.main.words[6]
            caller = int.from_bytes(m.mem[sp:sp + 2], "little") - 3
            ordinary_hit = table == 0x6F3C and caller == 0x697B
            if active and not ordinary_hit:
                raise AssertionError(f"Another sound interrupted the alien hit: {table:04X} at {caller:04X}")
            if ordinary_hit:
                if active:
                    replaced_hits.append({**collision, "start_t": start_t,
                                          "retrigger_t": start, "partial_writes": len(m.edges)})
                    instructions.clear()
                    ticks.clear()
                assert last_collision is not None and 4 <= last_collision["kind"] < 9
                active = True
                m.edges.clear()
                m.mem[0x3840] = 0  # Let this hit finish without another shot.
                initial_phase = m.mem[0x57B1]
                start_t = start
                collision = dict(last_collision)
        if active:
            if pc == 0x572E:
                sp = m.cpu.main.words[6]
                ticks.append({
                    "instruction": len(instructions), "t": start,
                    "caller": int.from_bytes(m.mem[sp:sp + 2], "little") - 3,
                    "phase": m.mem[0x57B1],
                    "table": int.from_bytes(m.mem[0x57B5:0x57B7], "little"),
                })
            snapshot = type(m.cpu).from_buffer_copy(m.cpu)
            m.lib.Z80Debug(C.byref(snapshot), dump, decode)
            assert m.cpu.tstates == start
            opcode = dump.value.decode()
            mnemonic = decode.value.decode()
        m.lib.Z80Execute(C.byref(m.cpu))
        if active:
            instructions.append({"pc": pc, "t": start, "cycles": m.cpu.tstates - start,
                                 "opcode": opcode, "mnemonic": mnemonic})
            pointer = int.from_bytes(m.mem[0x57B5:0x57B7], "little")
            if pointer == 0x6F4E and m.mem[0x57B4] == 0 and not 0x572E <= m.cpu.pc < 0x57B1:
                break
    else:
        raise AssertionError(f"GALAXY alien hit did not finish: {m.cpu.pc:04X}")
    assert all(port & 255 == 255 and value in (1, 2) for _, port, value in m.edges)
    origin = m.edges[0][0]
    for row in instructions:
        row["t"] -= origin
    for row in ticks:
        row["t"] -= origin
    collision["t"] -= origin
    writes = [(t - origin, value) for t, _, value in m.edges]
    edges = [writes[0]]
    for row in writes[1:]:
        if row[1] != edges[-1][1]:
            edges.append(row)
    assert edges[0] == (0, 1) and edges[-1][1] == 1
    return {"start_to_output_t": origin - start_t, "initial_phase": initial_phase,
            "collision": collision, "replaced_hits": replaced_hits, "end_t": m.cpu.tstates - origin,
            "writes": writes, "edges": edges, "ticks": ticks,
            "instructions": instructions}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--z80-lib", required=True, type=Path)
    parser.add_argument("--out", type=Path, default=Path("galaxy-hit.inc"))
    parser.add_argument("--trace-dir", type=Path, default=Path(".tmp/galaxy-hit"))
    args = parser.parse_args()
    support = runpy.run_path(str(Path(__file__).with_name("check-sound.py")))
    shot_tool = runpy.run_path(str(Path(__file__).with_name("trace-galaxy-shot.py")))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(support["Context"])]
    memory, _ = support["load_cmd"](Path("GALAXY.CMD"))
    trace = trace_hit(support["Machine"](lib, memory))
    digest = hashlib.sha256(Path("GALAXY.CMD").read_bytes()).hexdigest()
    args.out.write_text(shot_tool["compile_include"](trace, digest, effect="hit"))
    shot_tool["write_trace"](trace, args.trace_dir)
    print(f"Traced {len(trace['instructions'])} instructions, {len(trace['ticks'])} sound calls, "
          f"{len(trace['edges'])} level changes; {trace['end_t']} T through return; "
          f"alien kind {trace['collision']['kind']}, phase {trace['initial_phase']}")
    print(f"Wrote {args.out} and instruction/service-call ledgers in {args.trace_dir}")


if __name__ == "__main__":
    main()
