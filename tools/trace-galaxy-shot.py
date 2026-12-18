#!/usr/bin/env python3
"""Trace an unmodified GALAXY gameplay shot and compile its cassette timings.

Uses the same libz80 C core as check-sound.py. The only inputs changed during
execution are keyboard bytes; no GALAXY instructions or sound state are patched.
"""
import argparse
import csv
import ctypes as C
import hashlib
import json
from pathlib import Path
import runpy


def trace_shot(machine, max_steps=5_000_000):
    m = machine
    m.cpu.pc = 0x7FD4
    # Let the original loader run. Use the existing keyboard exits from the
    # intro and select one player at the NUMBER OF PLAYERS prompt.
    for _ in range(max_steps):
        pc = m.cpu.pc
        if pc == 0x55E3 and m.mem[0x55E2] == 0:
            m.mem[0x3840] = 1
        if pc == 0x5612:
            m.mem[0x3840] = 2
        if pc == 0x5859:
            m.mem[0x3840] = 0
            m.mem[0x3810] = 2
        if pc == 0x5AF9:
            break
        m.lib.Z80Execute(C.byref(m.cpu))
    else:
        raise AssertionError(f"GALAXY did not enter gameplay: {m.cpu.pc:04X}")

    m.mem[0x3810] = 0
    m.mem[0x3840] = 0x80  # Hold fire until the player ship can fire.
    m.edges.clear()
    instructions, ticks = [], []
    active = False
    decode = C.create_string_buffer(128)
    dump = C.create_string_buffer(128)
    m.lib.Z80Debug.argtypes = [C.POINTER(type(m.cpu)), C.c_char_p, C.c_char_p]
    for _ in range(max_steps):
        pc, start = m.cpu.pc, m.cpu.tstates
        if pc == 0x57A3:
            table = m.cpu.main.words[3]
            if active:
                raise AssertionError(f"Another sound interrupted the shot: {table:04X}")
            if table == 0x6F50:
                active = True
                m.edges.clear()
                m.mem[0x3840] = 0  # One shot; release the key.
                initial_phase = m.mem[0x57B1]
                start_t = start
        if active:
            if pc == 0x572E:
                sp = m.cpu.main.words[6]
                ticks.append({
                    "instruction": len(instructions), "t": start,
                    "caller": int.from_bytes(m.mem[sp:sp + 2], "little") - 3,
                    "phase": m.mem[0x57B1],
                    "table": int.from_bytes(m.mem[0x57B5:0x57B7], "little"),
                })
            # libz80's decoder charges memory-read cycles to its context.
            # Decode a copy so instrumentation cannot stretch the waveform.
            snapshot = type(m.cpu).from_buffer_copy(m.cpu)
            m.lib.Z80Debug(C.byref(snapshot), dump, decode)
            assert m.cpu.tstates == start
            opcode = dump.value.decode()
            mnemonic = decode.value.decode()
        m.lib.Z80Execute(C.byref(m.cpu))
        if active:
            instructions.append({"pc": pc, "t": start, "cycles": m.cpu.tstates - start,
                                 "opcode": opcode, "mnemonic": mnemonic})
            # Do not stop on DEC (duration) reaching zero between segments.
            # Finish only after the actual terminating pair has been loaded
            # and the sequencer has returned to its real gameplay caller.
            pointer = int.from_bytes(m.mem[0x57B5:0x57B7], "little")
            if pointer == 0x6F60 and m.mem[0x57B4] == 0 and not 0x572E <= m.cpu.pc < 0x57B1:
                break
    else:
        raise AssertionError(f"GALAXY shot did not finish: {m.cpu.pc:04X}")
    assert len(ticks) == 323 and len(m.edges) == 212
    assert all(port & 255 == 255 and value in (1, 2) for _, port, value in m.edges)
    origin = m.edges[0][0]
    for row in instructions:
        row["t"] -= origin
    for row in ticks:
        row["t"] -= origin
    writes = [(t - origin, value) for t, _, value in m.edges]
    edges = [writes[0]]
    for row in writes[1:]:
        if row[1] != edges[-1][1]:
            edges.append(row)
    assert edges[0] == (0, 1) and len(edges) == 211
    return {"start_to_output_t": origin - start_t, "initial_phase": initial_phase,
            "end_t": m.cpu.tstates - origin, "writes": writes, "edges": edges,
            "ticks": ticks, "instructions": instructions}


def padding(cycles):
    # These instructions neither touch A/HL/DE nor require a particular flag
    # state. BC is dead after the counted loop and reloaded by the next record.
    choices = [(4, "nop", 1), (6, "inc bc", 1), (7, "ld b,0", 2)]
    best = {0: (0, [])}
    for n in range(1, cycles + 1):
        candidates = [(best[n - t][0] + size, best[n - t][1] + [op])
                      for t, op, size in choices if n - t in best]
        if candidates:
            best[n] = min(candidates, key=lambda x: (x[0], len(x[1])))
    return best.get(cycles)


def compile_include(trace, source_hash, effect="shot"):
    intervals = [b[0] - a[0] for a, b in zip(trace["edges"], trace["edges"][1:])]
    records = []
    for interval in intervals:
        n, residue = divmod(interval - 128, 26)
        if padding(residue) is None:
            n -= 1
            residue += 26
        assert 0 < n <= 65535 and padding(residue) is not None
        records.append((n, residue, interval))
    pads = sorted({r for _, r, _ in records})
    assert sum(padding(r)[0] + 3 for r in pads) <= 256
    if effect not in ("shot", "hit"):
        raise ValueError(f"Unknown effect: {effect}")
    stem = f"snd_{effect}"
    description = ("First one-player shot; includes movement, sprites and screen copies."
                   if effect == "shot" else
                   "Ordinary alien hit at 697Bh; includes collision, score and sprite work.")
    out = [f"; Generated by tools/trace-galaxy-{effect}.py from unmodified gameplay.",
           f"; GALAXY.CMD SHA-256: {source_hash}",
           f"; {description}",
           "; Each record: 16-bit delay count, low byte of a padding routine.",
           "; Exact interval between cassette edges = 26*count + 128 + padding."]
    if effect == "shot":
        out.append("; The duplicate level-1 OUT at +196 T is omitted (no voltage change).")
    out += [f"; {len(intervals)} intervals; final edge at {trace['edges'][-1][0]} T.",
            f"{stem}_steps:"]
    for n, r, interval in records:
        out += [f"\tdefw {n}", f"\tdefb {stem}_pad_{r} & 255\t; {interval} T"]
    out += ["\tdefw 0\t; End of waveform", f"{stem}_steps_end:",
            "\tdefs (256 - ($ & 255)) & 255,0", f"{stem}_pad_page:"]
    for r in pads:
        out.append(f"{stem}_pad_{r}:")
        out += ["\t" + op for op in padding(r)[1]]
        out.append(f"\tjp {stem}_out")
    out += [f"{stem}_pad_end:", ""]
    return "\n".join(out)


def write_trace(trace, directory):
    directory.mkdir(parents=True, exist_ok=True)
    with (directory / "instructions.csv").open("w") as f:
        writer = csv.DictWriter(f, fieldnames=["t", "pc", "opcode", "mnemonic", "cycles"])
        writer.writeheader()
        writer.writerows({**row, "pc": f"{row['pc']:04X}"} for row in trace["instructions"])
    with (directory / "service-calls.csv").open("w") as f:
        writer = csv.writer(f)
        writer.writerow(["from_call", "to_call", "from_t", "cycles", "instruction_count", "table"])
        for a, b in zip(trace["ticks"], trace["ticks"][1:]):
            path = trace["instructions"][a["instruction"]:b["instruction"]]
            cycles = sum(row["cycles"] for row in path)
            assert cycles == b["t"] - a["t"]
            writer.writerow([f"{a['caller']:04X}", f"{b['caller']:04X}", a["t"],
                             cycles, len(path), f"{a['table']:04X}"])
    (directory / "waveform.json").write_text(json.dumps(
        {k: v for k, v in trace.items() if k != "instructions"}, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--z80-lib", required=True, type=Path)
    parser.add_argument("--out", type=Path, default=Path("galaxy-shot.inc"))
    parser.add_argument("--trace-dir", type=Path, default=Path(".tmp/galaxy-shot"))
    args = parser.parse_args()
    support = runpy.run_path(str(Path(__file__).with_name("check-sound.py")))
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(support["Context"])]
    memory, _ = support["load_cmd"](Path("GALAXY.CMD"))
    trace = trace_shot(support["Machine"](lib, memory))
    digest = hashlib.sha256(Path("GALAXY.CMD").read_bytes()).hexdigest()
    args.out.write_text(compile_include(trace, digest))
    write_trace(trace, args.trace_dir)
    print(f"Traced {len(trace['instructions'])} instructions, {len(trace['ticks'])} sound calls, "
          f"{len(trace['edges'])} level changes; {trace['end_t']} T through return")
    print(f"Wrote {args.out} and instruction/service-call ledgers in {args.trace_dir}")


if __name__ == "__main__":
    main()
