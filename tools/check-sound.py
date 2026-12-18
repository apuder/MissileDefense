#!/usr/bin/env python3
"""Execute sound regression checks using Gabriel Gambetta's libz80 2.1 core.

Build missile.cmd with make first. No emulator GUI, audio device or ROM needed.
Pass --z80-lib /path/to/libz80.so (built from libz80/z80.c with -shared -fPIC).
"""
import argparse
import ctypes as C
import hashlib
import re
import runpy
import struct
import wave
from pathlib import Path


class Registers(C.Union):
    _fields_ = [("words", C.c_ushort * 7), ("bytes", C.c_ubyte * 14)]


Read = C.CFUNCTYPE(C.c_ubyte, C.c_size_t, C.c_ushort)
Write = C.CFUNCTYPE(None, C.c_size_t, C.c_ushort, C.c_ubyte)


class Context(C.Structure):
    _fields_ = [
        ("main", Registers), ("alt", Registers), ("pc", C.c_ushort),
        ("r", C.c_ubyte), ("i", C.c_ubyte),
        ("iff1", C.c_ubyte), ("iff2", C.c_ubyte), ("im", C.c_ubyte),
        ("read", Read), ("write", Write), ("mem_param", C.c_size_t),
        ("io_read", Read), ("io_write", Write), ("io_param", C.c_size_t),
        ("halted", C.c_ubyte), ("tstates", C.c_uint),
        ("nmi_req", C.c_ubyte), ("int_req", C.c_ubyte),
        ("defer_int", C.c_ubyte), ("int_vector", C.c_ubyte),
        ("exec_int_vector", C.c_ubyte),
    ]


def load_cmd(path):
    data = path.read_bytes()
    memory = bytearray(65536)
    pos = 0
    while pos < len(data):
        kind, size = data[pos:pos + 2]
        pos += 2
        if kind == 1:
            count = (size - 2) % 256 or 256
            address = int.from_bytes(data[pos:pos + 2], "little")
            pos += 2
            memory[address:address + count] = data[pos:pos + count]
            pos += count
        elif kind == 2:
            return memory, int.from_bytes(data[pos:pos + size], "little")
        else:
            pos += size or 256
    raise ValueError(f"No entry record in {path}")


def symbols(path):
    return {name: int(value, 16) for name, value in re.findall(
        r"^(\w+)\s+EQU\s+0?([0-9A-F]+)H$", path.read_text(), re.M)}


class Machine:
    def __init__(self, library, memory):
        self.lib = library
        self.mem = bytearray(memory)
        self.cpu = Context()
        self.edges = []
        self.visited = set()
        self.trace_points = set()
        self.trace = []
        self.callbacks = (
            Read(lambda _, a: self.mem[a]),
            Write(lambda _, a, v: self.mem.__setitem__(a, v)),
            Read(lambda *_: 0),
            Write(lambda _, a, v: self.edges.append((self.cpu.tstates, a, v))),
        )
        self.cpu.read, self.cpu.write, self.cpu.io_read, self.cpu.io_write = self.callbacks
        self.cpu.main.words[:] = (0x1235, 0x2345, 0x3456, 0x4567, 0x5678, 0x6789, 0xEF00)
        self.cpu.alt.words[:] = (0xA235, 0xA345, 0xA456, 0xA567, 0, 0, 0)

    def run(self, address, stop=0x0100, max_steps=2_000_000):
        sp = self.cpu.main.words[6] - 2
        self.cpu.main.words[6] = sp
        self.mem[sp:sp + 2] = struct.pack("<H", stop)
        self.cpu.pc = address
        for _ in range(max_steps):
            if self.cpu.pc == stop:
                return
            self.visited.add(self.cpu.pc)
            if self.cpu.pc in self.trace_points:
                self.trace.append((self.cpu.pc, self.cpu.tstates, len(self.edges)))
            self.lib.Z80Execute(C.byref(self.cpu))
        raise AssertionError(f"Runaway execution at {self.cpu.pc:04X}")

    def state(self):
        return bytes(self.cpu.main), bytes(self.cpu.alt), self.cpu.iff1, self.cpu.iff2


def write_wav(path, edges, end, clock=1_774_080, rate=44100):
    """Render the captured cassette latch transitions at Model I speed."""
    samples = bytearray()
    pos = 0
    value = 0
    for n in range(int(end / clock * rate) + rate // 20):
        while pos < len(edges) and edges[pos][0] <= n * clock / rate:
            value = edges[pos][2]
            pos += 1
        samples.append({0: 128, 1: 224, 2: 32}[value])
    with wave.open(str(path), "wb") as out:
        out.setparams((1, 1, rate, 0, "NONE", "not compressed"))
        out.writeframes(samples)


def without_iy(state):
    main, *rest = state
    return main[:10] + main[12:], *rest


def play_persistent(library, memory, syms, effect):
    """Drive the real service ABI while verifying the supplied work cycles."""
    m = Machine(library, memory)
    call = lambda address: bytes((0xCD, address & 255, address >> 8))
    m.mem[0x4100:0x4109] = (call(syms['snd_shoot' if effect == 'shot' else 'snd_hit'])
                              + call(syms['snd_span_10']) + bytes((0xC3, 3, 0x41)))
    m.cpu.pc = 0x4100
    origin, last, before, previous_body = None, None, None, None
    references = 0
    for _ in range(1_000_000):
        pc, t = m.cpu.pc, m.cpu.tstates
        if pc == syms['snd_tick']:
            if last is None:
                assert t - origin == 109
            else:
                assert t - last == previous_body + 10 + 59
            last = t
            references += 1
        if pc == 0x4103:
            before = without_iy(m.state())
        if pc == 0x4106:
            assert without_iy(m.state()) == before, 'sequencer changed caller registers/flags'
            previous_body = t - last
            if not m.mem[syms['snd_voice_active']]:
                break
        library.Z80Execute(C.byref(m.cpu))
        if pc == syms['snd_voice_out']:
            origin = m.edges[-1][0]
    else:
        raise AssertionError('Persistent voice did not finish')
    assert references > 100
    return m


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--z80-lib", required=True, type=Path)
    parser.add_argument("--wav-dir", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    syms = symbols(root / ".tmp/missile.sym")
    missile, entry = load_cmd(root / "missile.cmd")
    galaxy_raw, _ = load_cmd(root / "GALAXY.CMD")
    galaxy = bytearray(galaxy_raw)
    galaxy[0x4B00:0x6FB0] = galaxy[0x5B00:0x7FB0]
    lib = C.CDLL(str(args.z80_lib.resolve()))
    lib.Z80Execute.argtypes = [C.POINTER(Context)]
    lib.Z80Execute.restype = None
    assert entry == syms["entry_point"]
    assert syms["snd_end"] < syms["g3_BUFF4"]

    def new():
        return Machine(lib, missile)

    def put_word(m, name, value):
        a = syms[name]
        m.mem[a:a + 2] = struct.pack("<H", value)

    # Firing must match a real unmodified gameplay path. Do not construct
    # an artificial reference loop with the same delay as the implementation.
    tracer = runpy.run_path(str(root / "tools/trace-galaxy-shot.py"))
    shot_trace = tracer["trace_shot"](Machine(lib, galaxy_raw))
    digest = hashlib.sha256((root / "GALAXY.CMD").read_bytes()).hexdigest()
    assert (root / "galaxy-shot.inc").read_text() == tracer["compile_include"](shot_trace, digest)
    expected = [tuple(row) for row in shot_trace["edges"]]
    shot = play_persistent(lib, missile, syms, 'shot')
    actual = [(t - shot.edges[0][0], v) for t, _, v in shot.edges]
    assert [v for _, v in actual] == [v for _, v in expected]
    errors = [a[0] - b[0] for a, b in zip(actual, expected)]
    assert min(errors) >= 0 and max(errors) < 5000
    assert shot.edges[-1][2] == 1
    print(f"persistent shot: {len(expected)} levels, exact cycle accounting; max edge lateness {max(errors)} T")
    hit_tool = runpy.run_path(str(root / "tools/trace-galaxy-hit.py"))
    hit_trace = hit_tool["trace_hit"](Machine(lib, galaxy_raw))
    assert (root / "galaxy-hit.inc").read_text() == tracer["compile_include"](hit_trace, digest, effect="hit")
    expected_hit = [tuple(row) for row in hit_trace["edges"]]
    hit = play_persistent(lib, missile, syms, 'hit')
    actual_hit = [(t - hit.edges[0][0], v) for t, _, v in hit.edges]
    assert [v for _, v in actual_hit] == [v for _, v in expected_hit]
    errors = [a[0] - b[0] for a, b in zip(actual_hit, expected_hit)]
    assert min(errors) >= 0 and max(errors) < 1000
    print(f"persistent hit: {len(expected_hit)} levels, exact cycle accounting; max edge lateness {max(errors)} T")
    for effect, reference, played in (('shot', expected, actual), ('hit', expected_hit, actual_hit)):
        start = syms[f'snd_async_{effect}_intervals']
        expected_periods = [b[0] - a[0] for a, b in zip(reference, reference[1:])]
        actual_periods = [int.from_bytes(missile[start + 2*i:start + 2*i + 2], 'little')
                          for i in range(len(expected_periods))]
        assert actual_periods == expected_periods, 'cooperative source intervals differ from GALAXY'
        if args.wav_dir:
            args.wav_dir.mkdir(parents=True, exist_ok=True)
            write_wav(args.wav_dir / f'{effect}.wav', [(t, 255, v) for t, v in played], played[-1][0])
            write_wav(args.wav_dir / f'galaxy-{effect}.wav', [(t, 255, v) for t, v in reference], reference[-1][0])

    # Keep the extracted GALAXY tables as provenance for the two waveform
    # players. COSMIC now supplies the complete player-destruction episode.
    for name, table, size in (("shot", 0x6F50, 18), ("hit", 0x6F3C, 20)):
        a = syms[f"snd_{name}_data"]
        assert missile[a:a + size] == galaxy[table:table + size]

    cosmic_tool = runpy.run_path(str(root / "tools/trace-cosmic-death.py"))
    cosmic_raw, _ = load_cmd(root / "COSMIC.CMD")
    death_trace = cosmic_tool["trace_death"](Machine(lib, cosmic_raw))
    cosmic_hash = hashlib.sha256((root / "COSMIC.CMD").read_bytes()).hexdigest()
    assert (root / "cosmic-death.inc").read_text() == cosmic_tool["compile_include"](death_trace, cosmic_hash)
    expected_death = [tuple(row) for row in death_trace["edges"]]
    death = new()
    before = death.state()
    death.run(syms["snd_destroy"])
    assert death.state() == before
    normalized = lambda xs: [(t - xs[0][0], v) for t, _, v in xs]
    assert normalized(death.edges) == expected_death
    assert death.cpu.tstates - death.edges[0][0] == death_trace["end_t"]
    assert death.edges[-1][2] == expected_death[-1][1]
    assert syms["snd_cosmic_pad_end"] - syms["snd_cosmic_pad_page"] <= 256
    print(f"COSMIC destruction: {len(expected_death)} level changes with zero T-state error; "
          f"{death_trace['end_t']/1774080:.3f} s")
    if args.wav_dir:
        ref_edges = [(t, 255, v) for t, v in expected_death]
        write_wav(args.wav_dir / "cosmic-death.wav", ref_edges, death_trace["end_t"])
        write_wav(args.wav_dir / "destroy.wav", death.edges, death.cpu.tstates)

    # The bounded dirty rectangle must cover every explosion sub-sprite,
    # rather than depending only on the particular phase in our fixtures.
    for kind in range(0x11, 0x15):
        a = syms["lvl_data_start"]
        while missile[a] != kind:
            a += 1 + missile[a + 1]
        sub = a + 5
        for _ in range(6):
            offset = 0
            for value in missile[sub + 1:sub + missile[sub]]:
                if value == 0:
                    break
                if value < 0x80:
                    offset += value
                else:
                    assert offset // 64 < 4 and offset % 64 < 6, (kind, offset)
                    offset += 1
            sub += missile[sub]
    print("all 24 explosion sub-sprites fit the cached 6-by-4 rectangle")

    # Every graphical work branch must have exactly the slot cost used by
    # the waveform compiler, independent of graphics/text and phase changes.
    for mode, boundary in (("patch", "snd_after_patch"), ("invert", "snd_after_invert"),
                           ("invert", "snd_frame_end")):
        for chunks in ((1, 2, 3) if mode == "patch" else (1, 2)):
            m = new()
            m.mem[syms["snd_render_chunks"]] = chunks
            put_word(m, "snd_render_ptr", 0xD800 if mode == "patch" else 0x3C40)
            put_word(m, "snd_cache_pos", 0xD800)
            pixels = bytes((0x20, 0x80, 0xBF, 0x41)) * 240
            m.mem[0x3C40:0x4000] = pixels
            m.mem[0xD800:0xD818] = bytes(range(24))
            put_word(m, 'snd_death_header_dst', 0x3C00)
            for i in range(4):
                put_word(m, f'snd_death_row{i}', 0x3C40 + i*64)
            m.mem[syms["snd_render_kind"] + 1:syms["snd_render_kind"] + 3] = struct.pack("<H", syms[f"snd_cosmic_{mode}"])
            m.mem[syms["snd_render_boundary"] + 1:syms["snd_render_boundary"] + 3] = struct.pack("<H", syms[boundary])
            m.run(syms["snd_cosmic_real_work"])
            assert m.cpu.tstates == 1747, (mode, boundary, chunks, m.cpu.tstates)
            if mode == "invert":
                assert m.mem[0x3C40:0x3C60] == bytes(v ^ 0x3F if v >= 0x80 else v for v in pixels[:32])
                assert m.mem[0x3C60:0x4000] == pixels[32:]
            elif chunks == 1:
                assert m.mem[0x3DD4:0x3DEC] == bytes(range(24))
            elif chunks == 2:
                for i in range(4):
                    assert m.mem[0x3C40+i*64:0x3C46+i*64] == bytes(range(i*6, i*6+6))
            else:
                assert m.mem[0x3C00:0x3C10] == bytes(range(16))
                assert m.mem[0x3C1D:0x3C24] == bytes(range(16, 23))
    print("all graphical work paths: exactly 1747 T")

    for name in ("snd_destroy", "snd_shoot", "snd_hit", "snd_shoot"):
        m = new()
        before = m.state()
        m.run(syms[name])
        assert without_iy(m.state()) == without_iy(before)

    # Stage-one forward and dual side launches; repeated held keys with
    # occupied missiles, and forward fire blocked by the top boundary.
    for keys, y, launches in ((0x80, 20, 1), (0x60, 20, 2), (0x80, 4, 0), (0, 20, 0)):
        m = new()
        m.mem[0x3840] = keys
        m.mem[syms["ext_BUFCOM"]] = keys
        m.mem[syms["mvs_SCB"] + 7:syms["mvs_SCB"] + 9] = bytes((40, y))
        for name in ("g1_BMBUP", "g1_BMBLEF", "g1_BMBRIG"):
            put_word(m, name, 0)
        before = m.state()
        # The existing KEYMOV prologue/epilogue exchange AF and DE. Keep that
        # historical behavior when adding the outer sound wrapper.
        original_main = bytearray(before[0])
        original_main[0:2], original_main[4:6] = original_main[4:6], original_main[0:2]
        expected_state = (bytes(original_main), *before[1:])
        m.run(syms["g1_KEYMOV"])
        assert without_iy(m.state()) == without_iy(expected_state), "stage one: keyboard wrapper changed register behavior"
        active = sum(any(m.mem[syms[n]:syms[n] + 2])
                     for n in ("g1_BMBUP", "g1_BMBLEF", "g1_BMBRIG"))
        assert active == launches, (keys, active)
        assert bool(m.edges) == bool(launches)
        if launches:
            # Dual launches must emit just one effect.
            assert m.mem[syms["snd_voice_active"]] == 1
        m.run(syms['snd_async_stop'])
        m.edges.clear()
        m.run(syms["g1_KEYMOV"])
        assert not m.edges, "stage one: occupied/blocked missile sounded"
    print("stage 1: forward/dual side shots, occupied slots and boundary checks passed")

    for stage in (2, 3):
        for occupied in range(4):
            m = new()
            m.mem[0x3840] = 0x80
            m.mem[syms[f"g{stage}_KEYBUF"]] = 0
            m.mem[syms["mvs_SCB"] + 7:syms["mvs_SCB"] + 9] = bytes((40, 20))
            for i in range(1, 4):
                put_word(m, f"g2_BMB{i}", 0x2020 if i <= occupied else 0)
            m.run(syms[f"g{stage}_KEYMOV"])
            assert bool(m.edges) == (occupied < 3), (stage, occupied)
            m.run(syms['snd_async_stop'])
            m.edges.clear()
            m.run(syms[f"g{stage}_KEYMOV"])
            assert not m.edges, f"stage {stage}: held key sounded"
            if occupied < 2:
                m.mem[0x3840] = 0
                m.run(syms[f"g{stage}_KEYMOV"])
                assert not m.edges
                m.mem[0x3840] = 0x80
                m.run(syms[f"g{stage}_KEYMOV"])
                assert m.edges, f"stage {stage}: fresh key did not sound"
        print(f"stage {stage}: all missile slots, held/released key and full slots passed")

    # Collision handlers must reach the hit effect only for a live enemy
    # overlapping a player missile. Stub graphics primitives to isolate the
    # already-computed collision result; execute each real event path.
    for stage, handler in ((1, "g1_SETAS1"), (2, "g2_SETSPR"), (3, "g3_SETSPR")):
        for kind, collision, expected in ((2, 1, True), (7, 1, False), (2, 0, False)):
            m = new()
            for name in ("mvs_FNDSPR", "mvs_SETSSP", "mvs_ERSSP", "mvs_SET",
                         "g1_RESBMB", "g2_RESBB1", "g2_RESBB2", "g2_SETBB1",
                         "g2_SETBB2", "g1_ADDSCR"):
                m.mem[syms[name]] = 0xC9
            # POINT returns NZ to mark the missile pixel; preserve HL/DE.
            m.mem[syms["mvs_POINT"]:syms["mvs_POINT"] + 3] = bytes((0x3E, 1, 0xB7))
            m.mem[syms["mvs_POINT"] + 3] = 0xC9
            m.mem[syms["mvs_SETBUF"]] = collision
            control = syms["mvs_SCB"] + 9
            m.mem[control:control + 9] = bytes((kind, 1, 0, 0x3D, 1, 0, 0, 40, 20))
            m.cpu.main.words[3] = control
            if stage == 1:
                # Process one enemy then stop at the continuation after its
                # sprite loop; this caller normally lives inside g1_DIME0.
                m.cpu.main.bytes[1] = 1  # A = one sprite
                a = syms["g1_SETAS3"]
                # Locate the fallthrough of the final JP NZ instruction.
                while m.mem[a] != 0xC2:
                    a += 1
                stop = a + 3
                m.run(syms[handler], stop=stop)
                m.cpu.main.words[6] += 2  # sentinel wasn't consumed
            else:
                m.run(syms[handler])
            assert bool(m.edges) == expected, (stage, kind, collision)
            if expected:
                assert m.mem[syms["snd_voice_active"]] == 1, "enemy hit did not start a persistent voice"
        print(f"stage {stage}: live enemy hit, existing explosion and no collision passed")

    # Exercise the complete shared animation with real sprite, flash, copy
    # and delay code, initialized as each of the three stages initializes it.
    for stage in (1, 2, 3):
        for player in (1, 2):
            m = new()
            scb = syms["mvs_SCB"]
            m.mem[scb:scb + 270] = bytes(270)
            m.mem[syms["mvs_AST"]:syms["mvs_AST"] + 60] = bytes(60)
            fixture = {1: ("g1_CARSCB", "g1_ASTFIX", 42, "g1_SMTFIX", 96),
                       2: ("g2_PLNSCB", "g2_ASTFIX", 42, "g2_SMTFIX", 96),
                       3: ("g3_MANSCB", "g3_ASTFIX", 24, "g3_SMTFIX", 43)}[stage]
            ship, ast, ast_size, smt, smt_size = fixture
            m.mem[scb:scb + 9] = m.mem[syms[ship]:syms[ship] + 9]
            m.mem[syms["mvs_AST"]:syms["mvs_AST"] + ast_size] = m.mem[syms[ast]:syms[ast] + ast_size]
            m.mem[syms["mvs_SMT"]:syms["mvs_SMT"] + smt_size] = m.mem[syms[smt]:syms[smt] + smt_size]
            if stage == 3:
                a = syms["g3_ASTFX1"]
                m.mem[syms["mvs_AST"] + 36:syms["mvs_AST"] + 41] = m.mem[a:a + 5]
            # Mix text and graphics to test both inversion branches.
            pixels = bytes((0x20, 0x80, 0xBF, 0x41)) * 240
            m.mem[syms["g2_BUFF1"]:syms["g2_BUFF1"] + 960] = pixels
            m.mem[0x3C40:0x4000] = pixels
            m.mem[syms["g1_SCORE"]:syms["g1_SCORE"] + 64] = bytes((0x20,)) * 64
            m.mem[0x3C00:0x3C40] = m.mem[syms["g1_SCORE"]:syms["g1_SCORE"] + 64]
            m.mem[syms["g1_CRNPLY"]] = player
            lives = 1 if stage == 3 and player == 2 else 3
            m.mem[syms[f"g1_NUMSH{player}"]] = lives
            m.mem[syms["ext_ATMFLG"]] = 0
            if player == 2:
                m.mem[syms["g1_FLSBF1"]] = 2
                m.mem[syms["g1_FLSBF2"]] = 1
                m.mem[syms["g1_FLSHS"]] = 1
            # Compare the optimized single-ship preparation with the native
            # sprite/score routines, including every phase and last-life text.
            reference = Machine(lib, m.mem)
            reference.run(syms["mvs_ERSASP"])
            reference.run(syms["g1_BFSCR"])
            reference.mem[scb] = 7
            reference.mem[scb + 6] = 0
            reference.mem[syms[f"g1_NUMSH{player}"]] = lives - 1
            reference.mem[syms["g1_DSTMES"] + 20] = ord(str(player))
            table = reference.mem[syms["mvs_AST"] + 36:syms["mvs_AST"] + 41]
            assert all(table[:4]) and table[4] == 0
            expected_frames = []
            for _ in range(25):
                reference.run(syms["mvs_SETASP"])
                if lives == 1:
                    a = syms["g1_DSTMES"]
                    reference.mem[0x3DD4:0x3DEC] = reference.mem[a:a + 24]
                expected_frames.append(bytes(reference.mem[0x3C00:0x4000]))
                reference.run(syms["g1_FLSHSC"])
                reference.run(syms["mvs_ALTSP"])
                reference.run(syms["g1_BFSCR"])
            preview, played_frames = [], []

            def read_frame(_, address):
                if address == m.cpu.pc:
                    if address == syms["snd_death_visible"] and not preview:
                        preview.append((m.cpu.tstates, bytes(m.mem[0x3C00:0x4000])))
                    if address == syms["snd_after_patch"]:
                        played_frames.append(bytes(m.mem[0x3C00:0x4000]))
                return m.mem[address]

            m.read_frame = Read(read_frame)
            m.cpu.read = m.read_frame
            m.trace_points = {syms[n] for n in ("snd_after_patch", "snd_frame_end", "snd_cosmic_play", "snd_death_finish")}
            before = m.state()
            m.run(syms["g1_DSTRSH"], max_steps=10_000_000)
            assert m.state() == before
            for start, end in (('snd_instructions_image_start', 'snd_instructions_image_end'),
                           ('snd_intro_image_start', 'snd_intro_image_end'),
                               ('snd_persistent_image_start', 'snd_persistent_image_end'),
                               ('cmd_load_2_start', 'cmd_load_2_end'),
                               ('cmd_load_3_start', 'cmd_load_3_end')):
                high = syms[end] or 0x10000
                assert m.mem[syms[start]:high] == missile[syms[start]:high], 'death rendering overwrote intro/scroll code or tables'
            assert m.mem[syms["g1_DSTMES"] + 20] == ord(str(player))
            assert m.mem[syms[f"g1_NUMSH{player}"]] == lives - 1
            frames = [(t, edge) for pc, t, edge in m.trace if pc == syms["snd_after_patch"]]
            frame_ends = [(t, edge) for pc, t, edge in m.trace if pc == syms["snd_frame_end"]]
            assert len(frame_ends) == 25
            assert normalized(m.edges) == expected_death, "graphics stretched a COSMIC interval"
            assert m.mem[syms["snd_cache_overflow"]] == 0
            assert m.mem[syms["snd_patch_max"]] <= 72
            assert int.from_bytes(m.mem[syms["snd_cache_write"]:syms["snd_cache_write"] + 2], "little") == 0xD800 + 25*72
            stop_time, stop_edge = next((t, e) for pc, t, e in m.trace if pc == syms["snd_death_finish"])
            assert len(frames) == 25
            bounds = [edge for _, edge in frames] + [stop_edge]
            assert all(b > a for a, b in zip(bounds, bounds[1:])), "a death frame had no sound"
            assert all(v in (1, 2) for _, _, v in m.edges)
            assert m.edges[-1][2] == 2
            assert stop_time - m.edges[-1][0] == 115, "wrong final return timing"
            assert m.mem[0x3C40:0x4000] == m.mem[syms["g2_BUFF1"]:syms["g2_BUFF1"] + 960]
            audio_start = m.edges[0][0]
            assert len(preview) == 1
            visible_at, first_image = preview[0]
            assert visible_at < 2_027_520 * .065, "first explosion frame was delayed"
            assert visible_at < audio_start < 2_027_520 * .36
            assert first_image == expected_frames[0]
            assert played_frames == expected_frames, [(i, [(hex(0x3c00+j),a,b) for j,(a,b) in enumerate(zip(actual,expected)) if a!=b][:10]) for i,(actual,expected) in enumerate(zip(played_frames,expected_frames)) if actual!=expected][:3]
            print(f"stage {stage}, player {player}: exact COSMIC sound through 25 frames; "
                  "72 cached bytes/frame; "
                  f"Model III: explosion {visible_at/2027.52:.1f} ms, sound {audio_start/2027.52:.1f} ms; "
                  f"native frame images, lives, screen and registers intact")
            if args.wav_dir and stage == 1 and player == 1:
                render_edges = [(t, 255, v) for t, v in normalized(m.edges)]
                write_wav(args.wav_dir / "death-animation.wav", render_edges, death_trace["end_t"])

    # Stop on the title-screen path too, including a keyboard-aborted death.
    m = new()
    m.mem[syms["g1_CRNPLY"]] = 1
    m.mem[syms["g1_NUMPLY"]] = 1
    m.mem[syms["g1_NUMSH1"]] = 3
    # A live stage supplies the ship position and explosion tables; a zero
    # SCB would prepare sprites at invalid addresses instead of testing abort.
    m.mem[0x3840] = 1
    m.run(syms['g1_DIMEN1'], stop=syms['g1_LOOP'], max_steps=5_000_000)
    m.mem[0x3840] = 0
    m.run(syms["g1_DSTRSH"], stop=syms["snd_cosmic_next"])
    m.mem[0x3840] = 6  # BREAK + CLEAR exits even inside a counted work slot
    m.run(syms["snd_cosmic_next"], stop=syms["int_MOVE1"])
    assert m.edges[-1][2] == 0
    print("title/abort path: sound stopped")


if __name__ == "__main__":
    main()
