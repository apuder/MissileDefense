# Alien hit: gameplay trace and exact T-state playback

> Historical analysis of the earlier waveform replay implementation. Shooting and enemy hits now use the [persistent gameplay sequencer](persistent-gameplay-sound.md); the original-program timing ledgers remain reference material.

The previous hit player used GALAXY's original pitch/duration table in a
short foreground drain loop. As with firing, that loop omitted the time
spent in the original game between sound updates. The revised player uses
cassette edge intervals counted from a real ordinary-alien collision.

## Reference event and reproducible input

`tools/trace-galaxy-hit.py` runs the actual GALAXY.CMD loader, introduction,
one-player menu and gameplay, using the existing shooting trace setup. It
then holds fire until the first ordinary alien collision and releases fire
when its sound begins. Port `13h`, the active-low joystick input, reads `FFh`
throughout this scenario so a released keyboard actually stops new shots.
No instructions, collision results, sprite tables or sound state are patched.

The collision is a kind-4 alien at control-block address `7508h`. The actual
collision path at `695Dh` checks the object kind; the ordinary-alien branch
at `6978h` selects the `6F3Ch` hit table and calls initialization at `697Bh`.
The player-ship branch selects a different table, `6F90h`, at `6970h`, and
is not used for this reference.

The tracer records from the real `57A3h` initializer through the final return
of the sequencer to gameplay. It stops only after the actual terminating
pair at `6F4Eh` has been loaded. A duration byte also temporarily reaches
zero between table segments; that is not the end of the effect. The collision
handler itself clears `6F4Eh`, which can otherwise hold a queued firing cue.
Releasing fire prevents a new shot being appended to the hit sequence.

The captured event runs without another hit interrupting it. The tracer can
discard a naturally retriggered partial hit and capture the subsequent
complete ordinary hit, but this input scenario requires no such retrigger.
The result is:

| Measurement | Result |
| --- | ---: |
| Executed instructions | 46,543 |
| Sound-service calls to `572Eh` | 798 |
| Cassette writes/level changes, including initial level 1 | 55 |
| Initial phase at `57B1h` | 0 |
| Final sounding edge | 469,725 T |
| Return from the final sound service | 469,978 T |
| Duration from initial output, at 1,774,080 Hz | 264.9 ms |

These are standard Z80 instruction T-states, including conditional branches
and every LDIR iteration. See the
[Zilog Z80 CPU User Manual](https://www.zilog.com/docs/z80/um0080.pdf).
Hardware-specific WAIT states and display-memory contention are not modeled.
As in the shooting tracer, disassembly uses a copied CPU context so the
decoder's own memory-read cycles do not affect the traced program.

## Counted execution path

The original hit table contains nine pitch/duration pairs, each lasting
three complete waves:

```text
09 03, 08 03, 0A 03, 18 03, 22 03, 0F 03, 0B 03, 0A 03, 0C 03, 00 00
```

Pitch is a count of sound-service calls per half-wave. Thus this phase-0
hit requires:

```text
2 * 3 * (9 + 8 + 10 + 24 + 34 + 15 + 11 + 10 + 12) = 798 calls
```

Each ordinary phase-0 countdown costs 133 T from entry at `572Eh` through
RET, or 150 including CALL. Phase 2 costs 144/161 T. A phase-0 call that
writes level 2 costs 171/188 T; a phase-2 call that writes level 1 and reloads
the current pitch costs 263/280 T. The instruction-by-instruction sequencer
count is also shown in [the shooting analysis](galaxy-shot-timing.md).

After the initializer writes level 1, the collision and scoring path takes
303 T before entering the first sound service. The actual instruction ledger
begins as follows:

```text
57B0  RET                 10
697E  LD HL,0             10
6981  LD (6F4E),HL        16
6984  POP BC              10
6985  POP HL              10
6986  LD A,1               7
6988  LD (6E06),A         13
698B  LD A,(HL)            7
698C  PUSH BC             11
698D  PUSH HL             11
698E  PUSH HL             11
698F  POP IX              14
6991  CALL 6B63           17
6B63  SUB 4                7
6B65  ADD A,A              4
6B66  LD C,A               4
6B67  LD B,0               7
6B69  LD HL,6B9B          10
6B6C  ADD HL,BC           11
6B6D  LD D,(HL)            7
6B6E  INC HL               6
6B6F  LD C,(HL)            7
6B70  LD B,0               7
6B72  CALL 6BAB           17
6BAB  LD A,(6E01)         13
6BAE  CP 1                 7
6BB0  JR Z,6BB6           12
6BB6  LD HL,6DF2          10
6BB9  RET                 10
6B75  CALL 572E           17
---------------------------
Total                   303
```

The next nine service-to-service paths include score updates, missile erasure
and sprite rendering. Each row sums the current service through RET, all
intervening game instructions, and the next CALL:

| From call | Next call | Service | Game work | Next CALL | Total |
| --- | --- | ---: | ---: | ---: | ---: |
| `6B75` | `6B97` | 133 | 48 | 17 | 198 |
| `6B97` | `65D1` | 133 | 37 | 17 | 187 |
| `65D1` | `65DF` | 133 | 193 | 17 | 343 |
| `65DF` | `6A10` | 133 | 318 | 17 | 468 |
| `6A10` | `690F` | 133 | 238 | 17 | 388 |
| `690F` | `6952` | 133 | 1,006 | 17 | 1,156 |
| `6952` | `6A10` | 133 | 103 | 17 | 253 |
| `6A10` | `690F` | 133 | 238 | 17 | 388 |
| `690F` | `6952` | 171 | 1,006 | 17 | 1,194 |

The first 48-T score-update entry can be checked directly:

```text
6B78  ADD HL,BC           11
6B79  LD A,(HL)           7
6B7A  ADD A,D             4
6B7B  CP 3A               7
6B7D  JR C,6B96          12
6B96  LD (HL),A           7
--------------------------
Game work               48
6B97  CALL 572E          17  (counted separately above)
```

The first half-wave requires nine service calls. The ninth entry occurs at
3,684 T; its phase-0 output is 129 T after entry. Therefore the first level-2
write occurs at exactly:

```text
303 + 198 + 187 + 343 + 468 + 388 + 1156 + 253 + 388 + 129 = 3813 T
```

Subsequent calls continue through gameplay. The largest contributions are
sprite drawing at `690Fh`/`6952h`, sprite movement at `64E5h`/`6551h`, and
screen copies at `4FA3h`/`4FD2h`. Each 64-byte LDIR copy alone costs
`63*21 + 16 = 1339 T`. Because pitch values range from 8 to 34, several of
these variable paths accumulate inside each half-wave.

## Difference from the old player

The old player advanced the sequencer immediately after 29 T of loop
bookkeeping, regardless of the actual game paths above. For pitch 9, ordinary
repeating full waves therefore cost:

```text
188 + 280 + 2*29 + 8*(150+29) + 8*(161+29) = 3478 T
```

That produces regular 1,729/1,749-T halves after the initial half-wave. The
actual GALAXY hit is much less regular:

| First six output intervals | Previous Missile Defense | Traced GALAXY |
| --- | ---: | ---: |
| 1 | 1,588 T | 3,813 T |
| 2 | 1,749 T | 4,931 T |
| 3 | 1,729 T | 3,818 T |
| 4 | 1,749 T | 11,689 T |
| 5 | 1,729 T | 13,915 T |
| 6 | 1,749 T | 3,021 T |

Across the complete GALAXY hit, half-wave intervals range from 2,662 to
31,586 T. The previous assembled hit function took 153,082 T including its
entry/return work, about 86.3 ms. GALAXY takes about 264.9 ms from first output
through its last sound-service return. Simply lowering a constant frequency
would not preserve the changing widths, pitch progression or duration.

## Adaptation in Missile Defense

`galaxy-hit.inc` is generated from this gameplay trace. The new `snd_hit`
uses the same counted edge-playback method as the corrected firing effect,
with separate data and padding routines. For each recorded interval:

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

For example, the first interval uses N=141 and P=19:
`26*141 + 128 + 19 = 3813 T`. No interval is rounded. The larger intervals
use the full 16-bit delay count. The termination path returns 253 T after
the final edge, exactly matching GALAXY. Output remains at level 1, as in the
original game; no artificial final edge is added.

Stages one and three call `snd_hit` after awarding points for a live enemy
collision. Stage two queues the cue until its visible frame is complete,
as described below. The waveform player preserves AF, BC, DE and HL, leaves
IX/IY and alternate registers untouched, and uses no interrupts. Firing and
player-destruction playback are unchanged.

This is one reproducible kind-4 hit. GALAXY's exact waveform varies with
sprite activity and other game state; the implementation reproduces this
captured gameplay event rather than all possible execution paths. Playback
remains a foreground call lasting about 265 ms. The existing game delays
outside `snd_hit` do not affect its edge timings and have been left alone.

### Level-two visual response

Previously, `g2_SETSPR` called `snd_hit` while constructing the off-screen
halves. This blocked rendering for 469,978 T-states (232 ms at Model III
speed) per collision, before the screen copy. It also left the newly assigned
kind-7 explosion undrawn until a later pass. Several rocks hit in one frame
could trigger several consecutive full sounds.

The collision now calls `snd_g2_hit`. It marks one pending cue and redraws
the updated SCB immediately using the native renderer. That redraw cannot
re-enter the hit branch because kind 7 is already an explosion. The new
explosion therefore goes into the current frame. The normal screen copy
and player drawing finish before `snd_g2_finish_frame` plays the cue.
Multiple collisions within the frame share one sound; each still awards its
own score and starts its own visual explosion. A simultaneous player loss
discards the rock cue so it does not delay the destruction handler. Stage
initialization clears any stale pending cue left by cancellation.

In the real single-rock regression fixture, collision processing and frame
completion take about **60 ms at Model III speed**, versus about **291 ms**
before the change; the old completed frame did not yet contain the explosion.
The new two- and three-rock fixtures complete in 106 and 174 ms, with one
sound after all explosion pixels and the player ship are visible. These are
fixture timings measured from collision-handler entry, not universal frame
times. The exact GALAXY waveform starts later but all its edge intervals
remain unchanged. Playback still pauses gameplay for its duration after the
completed frame; this change improves visual response rather than providing
continuous background sound.

## Reproduction and verification

```sh
python3 tools/trace-galaxy-hit.py --z80-lib .tmp/libz80.so
make
python3 tools/check-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-rock-hit.py --z80-lib .tmp/libz80.so
```

The tracer writes `galaxy-hit.inc` plus complete instruction, service-call
and waveform ledgers under `.tmp/galaxy-hit/`. The regression checker reruns
that original gameplay path, verifies the include is reproducible, executes
the assembled `snd_hit`, and compares all 55 level changes: **zero T-state
error at every edge**, with return at the same time relative to the waveform.

The checks also cover register preservation, live-enemy hit selection in all
three stages, no hit cue for an existing explosion or a miss, the unchanged
firing waveform, and both players' complete destruction animation. The rock
checker executes native collision, sprite, missile, screen-copy and player
drawing code without stubbing graphics. It checks the complete visible image
at the first output, exact deferred waveform, coalescing for up to three
collisions, simultaneous player loss, queue reset and absence of repeated cues.
The normalized recordings `.tmp/sounds/galaxy-hit.wav` and
`.tmp/sounds/hit.wav` use the same clock, voltage levels and sample rate for
direct audition. Hardware playback has not been tested.
