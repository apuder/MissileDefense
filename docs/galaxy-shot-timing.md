# Shooting: gameplay trace and exact T-state playback

> Historical analysis of the earlier waveform replay implementation. Shooting and enemy hits now use the [persistent gameplay sequencer](persistent-gameplay-sound.md); the original-program timing ledgers remain reference material.

The earlier firing port copied GALAXY's pitch/duration table but used a
foreground service loop plus a constant 179-T delay. That was the wrong
reference for firing during gameplay: the work between GALAXY's sound calls
is part of its waveform. Matching its drain loop did not match its shooting
sound. The revised firing player uses cassette edge intervals counted from
an actual, unmodified gameplay execution.

## Reproducible reference path

`tools/trace-galaxy-shot.py` runs the supplied GALAXY.CMD through its actual
entry at `7FD4h`, relocation loader, introduction, one-player menu and game
initialization. It changes only keyboard memory to take the program's normal
intro exits, select one player, hold fire until the player ship can fire,
and release fire after the first shot is accepted. No instructions, sound
state, caller routines or delays are patched. An external ROM is unnecessary
for this path. The CMD's SHA-256 is recorded in `galaxy-shot.inc`.

The shot is traced from initialization at runtime address `57A3h`, called
by `6678h`, through the final return of the sound sequencer to gameplay.
The trace contains 21,052 executed instructions and 323 calls to `572Eh`.
There are 212 cassette writes: the first two both write level 1, so only 211
writes change or establish the output level. The sound lasts 202,414 T from
its initial output to the sequencer's final return, about 114.1 ms at
1,774,080 Hz. Its final sounding edge occurs at 202,161 T.

All reported costs are standard Z80 instruction T-states, including taken
versus untaken branches and each individual LDIR iteration. See the
[Zilog Z80 CPU User Manual](https://www.zilog.com/docs/z80/um0080.pdf).
They do not model hardware-specific memory contention or added WAIT states.
The tracer disassembles a copy of the CPU context: libz80's decoder itself
charges memory-read cycles, which must not enter the execution timing.

## Instruction counts around the first pulses

GALAXY's initializer does not reset its phase byte at `57B1h`. It enters this
shot in phase 2, left by the preceding effects. The earlier port reset phase
to zero, introducing another difference at the start of the sound.

Counted service costs, including CALL and RET:

| Sequencer path | T-states |
| --- | ---: |
| Phase 0 countdown, no output | 150 |
| Phase 2 countdown, no output | 161 |
| Phase 0, write level 2 | 188 |
| Phase 2, write level 1 and reload the current pitch | 280 |

For example, the phase-0 output path consists of the following instructions.
The `JR NZ` entries are untaken on this path:

```text
CALL 572E         17
PUSH HL           11
PUSH AF           11
LD A,(57B4)       13
OR A               4
JR Z               7
LD HL,57B1        10
LD A,(HL)          7
OR A               4
INC HL             6
JR NZ              7
DEC (HL)          11
JR NZ              7
LD A,2             7
LD (57B1),A       13
OUT (FF),A        11
JR 576D           12
POP AF            10
POP HL            10
RET               10
--------------------
Total            188
```

The phase-2 output path costs 280 T. Subtract the caller's CALL (17) to get
171 and 263 T from entry at `572Eh` through RET. The next table sums those
service instructions, actual intervening game instructions, and the next
CALL instruction. It shows the first six gaps between service entries:

| From call | Next call | Current service | Game work | Next CALL | Total |
| --- | --- | ---: | ---: | ---: | ---: |
| `6686` | `6551` | 263 | 62 | 17 | 342 |
| `6551` | `6594` | 171 | 85 | 17 | 273 |
| `6594` | `673A` | 263 | 141 | 17 | 421 |
| `673A` | `66B6` | 171 | 203 | 17 | 391 |
| `66B6` | `65FF` | 263 | 95 | 17 | 375 |
| `65FF` | `6686` | 171 | 261 | 17 | 449 |

The first 62-T game-work entry can be checked directly:

```text
6689  LD A,(6E09)  13
668C  LD B,A        4
668D  LD D,0        7
668F  LD A,(6E0A)  13
6692  LD E,A        4
6693  CALL 6550    17
6550  LD A,D        4
--------------------
Game work         62
6551  CALL 572E    17  (counted separately in the table)
```

From the initial output, RET (10), JR at `667Bh` (12), LD HL,(nn) (16), and
CALL (17) put the first service entry at +55 T. The phase-2 path writes
level 1 at +141 T within that service, producing a redundant level-1 write
at +196 T. The next phase-0 service writes level 2 at:

```text
55 + 263 + 62 + 17 + 129 = 526 T
```

Here 129 T is the phase-0 service-entry-to-OUT cost. The next half-periods
are 285, 409, 403, 363, 461, 330, 285, 409, 335, ... T. The new player
preserves these intervals exactly. It omits the redundant write at +196 T,
which does not change cassette voltage.

## Why averaging the delays fails

Most of the first pitch segment is generated while GALAXY draws sprites.
The call at `690Fh` precedes two rows of four sprite bytes; the next sound
call is at `6952h`. On the first such path, the instruction costs add up to:

| Work | T-states |
| --- | ---: |
| Current phase-0 service, entry through RET | 171 |
| Sprite address/register setup | 182 |
| Two four-byte rows: `2 * (3*85 + 80)` | 670 |
| First row's DJNZ and row-switch code | 117 |
| Reload second row's byte count | 7 |
| Final DJNZ, JR, POP HL and next CALL | 47 |
| **Total between service entries** | **1,194** |

Each ordinary pixel iteration is 85 T: `LD A,(DE)` 7, EXX 4,
`AND (HL)` 7, `OR E` 4, `LD E,A` 4, INC HL 6, EXX 4,
`LD A,(DE)` 7, `OR (HL)` 7, `LD (HL),A` 7, INC DE 6, INC HL 6,
DEC C 4, taken JR NZ 12. The last iteration is 80 T because JR is untaken.

The output instructions occur at different offsets inside the two service
paths. This 1,194-T service gap therefore becomes a **1,206-T cassette
half-period**. The opposite phase produces 1,274 T. Shorter paths between
sprites supply the other halves, frequently giving:

```text
438 + 1274 = 1712 T per complete wave
506 + 1206 = 1712 T per complete wave
```

Thus that recurring tone is about 1,036 Hz at Model I speed, with markedly
unequal pulse widths. Other paths produce shorter waves and brief changes
in duty cycle; the full trace's half-periods range from 258 to 6,381 T.
Screen-copy calls at `4FA3h` and `4FD2h` include all 64 LDIR bytes:
`63*21 + 16 = 1339 T` for the copy alone. Several service calls can fall
inside a single half-period when the pitch table's counter exceeds one.

The previous Missile Defense loop used 29 T of loop bookkeeping plus
179 T of padding after every service. For pitch 1 this produced:

```text
188 + 280 + 2*(29 + 179) = 884 T per complete wave
```

Execution of the previous assembled code confirms repeating 408/476-T
half-periods, about 2,007 Hz. Its entire shot took 135,897 T (76.6 ms).
It missed GALAXY's varying pulse widths and slower recurring tone. Neither
the 29-T drain loop nor its arbitrary added padding represented gameplay.

## Revised Missile Defense playback

`galaxy-shot.inc` is compiled from the real trace. Its records describe the
intervals between cassette voltage changes. This keeps the timing contributed
by GALAXY's movement, rendering and conditional branches without running
GALAXY's game logic inside Missile Defense.

`snd_shoot` preserves AF, BC, DE and HL, establishes output level 1, and
uses a counted playback loop. Each record contains a 16-bit delay count N
and a byte selecting padding P. The padding routines share one page.
Between output edges the instruction costs are:

```text
JP to record decoder                10
Record load, test and dispatch      65
DEC BC / LD A,B / OR C / JR NZ    26*N - 5
RET into padding stub               10
Selected padding                     P
JP to output                        10
LD A,n / XOR 3 / LD (nn),A / OUT    38
--------------------------------------
Exact edge interval             26*N + 128 + P
```

The compiler chooses N and P so this sum equals every traced interval,
without rounding. After the last edge the termination path takes 253 T,
including register restoration and RET, matching GALAXY's final sequencer
return time. It holds level 1 on return, just as GALAXY does, without adding
an artificial final voltage change. The reference's initial effect-call
latency is not part of the waveform.
All three Missile Defense stages use this same firing player.

This selects one reproducible GALAXY shot. GALAXY's original waveform varies
with the live game state, player position and other events; it is not one
universal fixed-frequency sound. The new player reproduces the selected
shot's actual waveform exactly under standard instruction timings. It is
still foreground playback, about 114 ms per accepted launch.

Missile Defense's existing `g1_STDEL` delay and the occupancy-dependent
`g3_LOOP` waits run outside `snd_shoot`. They do not contribute to any interval
between its cassette writes, so shortening them cannot repair the waveform.
They have been left at their existing values. Destruction playback retains
its separate animation implementation; alien-hit timing is covered by the
[subsequent hit analysis](galaxy-hit-timing.md).

## Reproduction and checks

```sh
make
python3 tools/trace-galaxy-shot.py --z80-lib .tmp/libz80.so
python3 tools/check-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
```

The tracer regenerates `galaxy-shot.inc` and writes:

- `.tmp/galaxy-shot/instructions.csv`: every executed opcode, mnemonic and
  T-state cost, including repeated loop instructions.
- `.tmp/galaxy-shot/service-calls.csv`: every service-to-service path and
  the sum of its instruction costs.
- `.tmp/galaxy-shot/waveform.json`: cassette writes and actual level changes.

The regression checker reruns the original gameplay trace and verifies the
compiled include is reproducible. It then executes Missile Defense's assembled
firing code and compares all 211 level changes: **zero T-state difference at
every edge**, with return at the same time relative to the final edge. It also
checks register preservation, accepted/blocked launches and simultaneous
side launches, along with the existing hit and complete-death-animation
regressions. Optional `galaxy-shot.wav` and `shot.wav` use the same clock,
voltage scale and sample rate for audition.
