# Persistent shooting and enemy-hit sound

All three MISSILE stages now use one persistent voice for shooting and enemy
destruction. An accepted event initializes the voice and returns; movement,
rendering, collision handling and input code continue while short service
calls advance the sound. There is no full-effect shooting/hit drain loop.

`snd_shoot` starts a shot only when the voice is idle. Missiles still launch
while another cue is sounding. `snd_hit` replaces the current voice, including
an unfinished shot. Stage completion, cancellation and player destruction
stop the persistent voice. The existing COSMIC lost-life player retains its
exact waveform and all 25 flashing frames.

## Build and static analysis

Edit `missile.asm` normally and run **`make`**. The build always regenerates
the timing analysis after any assembly, sound-include or generator change.
Directly assembling `missile.asm` is rejected, because that would omit the
generated service calls.

`tools/gen-gameplay-timing.py` performs these steps:

1. Assemble source with zero-byte instruction markers to resolve real labels
   and opcodes.
2. Follow the three game loops, their subroutines, explicit stack-return entry
   and declared self-modifying call/jump alternatives.
3. Normalize conditional transfers so their costs are explicit. Conditional
   jumps use fixed 10-T `JP`s. Conditional calls/returns become a conditional
   jump plus a separately accounted call/return. A conservatively bounded
   short `DJNZ` retains its native **13 T taken / 8 T final**; larger loops
   use an absolute trampoline at **23/18 T**. The stub selects the fee from B.
   When the preceding slice leaves B unchanged, both share one service call.
   Growth of a short loop automatically selects the safe trampoline.
4. Split execution into bounded slices and insert calls in
   `.tmp/missile-timed.asm`. Calls, returns, taken branches and both EXX banks
   are covered; it is not a once-per-frame service.
5. Derive the sequencer's own path costs and the fixed opaque-helper costs
   from their assembled instructions. Generate `persistent-costs.inc` and
   `persistent-stubs.inc`.
6. Assemble the instrumented image and independently recount **every emitted
   parameter** from the final opcodes before writing `missile.cmd`.

The current image has **867 service sites**, with at most **289 T of game
work** in a slice. `.tmp/gameplay-timing.json` records each site's instructions,
opcode labels, fee, entry mapping, dynamic targets, service-path costs and
source hashes. Unknown code pointers, unmodeled opcode/control-transfer
patches, unsupported paths and use of the reserved IY register fail the build.
`--verify` also rejects stale source hashes instead of accepting old timing.

## Service ABI and accounting

A service call precedes its statically known slice. To keep the fast path
short, the ABI passes a **forward cycle budget**, rather than recomputing a
variable predecessor path at every join. It charges the upcoming slice before
yielding to it. This is lookahead accounting of real instruction costs, not
an assumed fixed tick rate.

For an ordinary site, the active stub preserves AF and DE and passes:

```text
DE = -(slice_T + SND_FAST_TOTAL)

CALL stub 17 + PUSH AF 11 + PUSH DE 11 + LD DE,n 10 + JP service 10 = 59 T
normal fast service body, through RET = 77 T
SND_FAST_TOTAL = 59 + 77 = 136 T
```

IY holds the signed remaining phase budget. The common path subtracts the
budget, tests whether an edge is due, and returns. If it emits an edge, it
loads the next target interval and charges the extra work on that path.
HL, BC, DE, AF, IX and alternate registers retain their caller values. IY is
reserved during a stage and saved/restored at stage entry/exit. The generator
checks that ordinary game code and opaque helpers do not use it.

`DJNZ` stubs have an 80-T prefix rather than 59 T. They pass the corresponding
extra 21 T plus the preceding fused work and selected 8/13-T or 18/23-T
branch cost. They preserve the caller's flags and leave the actual decrement
to the game instruction. In the current build, 50 loops retain native DJNZ
and 36 branches share their preceding slice. A possible write to B prevents
fusion; the build test checks that case.

Current service body costs, excluding the entry stub, are:

| Path | T-states |
| --- | ---: |
| Normal fast return | 77 |
| Normal edge | 348 |
| Fast return while maintaining a delay clock | 77 |
| Edge while maintaining a delay clock | 391 |
| Delay clock after the cue has finished | 77 |
| Final edge while a delay budget is still active | 348 |

These are generated values, not constants that must be manually maintained
after a code edit. For example, an ordinary 146-T copy slice takes
`59 + 77 + 146 = 282 T` between call sites on the fast path, or
`59 + 348 + 146 = 553 T` on an edge path.

The runtime regression checks every pair of executed service entries against:

```text
actual entry-to-entry elapsed T
  = previous service body T + previous supplied slice T + current stub prefix T
```

It also verifies the software delay clock against the actual executed path,
including edge handling and branch-dependent stub prefixes. Both static
recounting and executed-instruction verification are needed: the former
covers the generated graph, and the latter checks its relationship to the
running code and self-modified alternatives.

When sound is inactive, the first opcode of each stub is `RET`: its cost is
only CALL/RET, 27 T. Starting a voice restores `PUSH AF`. A final cue or an
explicit stop disables all ordinary and `DJNZ` stubs again.

## Copies, delays and self-modification

Gameplay `LDIR`s use native LDIR while silent. While sounding, the helper
handles its short prefix in 1/2/4/8-byte pieces, copies eight-byte groups,
and reserves the final byte so its final `LDI` produces the native LDIR flags
and BC=0. Overlap behavior is preserved. Eight-byte service spacing avoids
excessive lag in the fast initial shooting chirp.

Level one's screen shift also has a native quiet path. Levels two and three
share a four-byte buffer merger: one sounding checkpoint handles four pixels;
the quiet path has no per-pixel hooks. The analyzer checks that quiet paths
cannot call event handlers, write sound state, use IY or output to the port.
The final binary verifier checks each entry's actual voice-inactive guard.
The runtime checks ensure none is entered with a voice or delay clock active.

Gameplay delays preserve their 26-T-per-count time budget instead of adding
sound work to every old delay-loop iteration. Quiet calls use the native
delay routine. Sounding calls use the service-accounted delay clock, split
into at most 500-count chunks so signed clock comparisons remain valid across
16-bit wrap. HL=0 retains its original 65536-count meaning. A cue may finish
inside a delay without stopping the delay clock prematurely.

The delay clock no longer updates a RAM counter on every service. Instead:

```text
elapsed clock = cumulative interval offset - IY   (modulo 65536)
```

Beginning a delay captures IY as the offset. Each subsequent edge adds its
new waveform interval to both the offset and phase, preserving their difference;
normal services only debit IY. A 70-T helper reads the difference when the
delay needs it. Once the cue ends, an equal-cost idle service keeps debiting
IY without emitting edges. This reduces the clocked fast body from 205 T to
77 T, including correct accounting through wraparound and cue completion.

The three pixel-map alternatives now have equal 60-T bodies; their mutable
CALL instruction is always 17 T. The sprite set/erase opcode alternatives
both take 7 T, and the level-three shield dispatch always uses a 10-T JP.
The analyzer declares all dynamic control destinations. Legacy absolute
code-patch addresses were replaced with symbols so relocation is safe.

## Waveform and timing limits

`persistent-waveforms.inc` stores the measured GALAXY edge intervals as raw
16-bit T-state values. `check-sound.py` independently reruns unmodified GALAXY
and verifies every target interval. The service carries timing debt forward
instead of restarting a note or draining the remainder of a cue in a wait
loop. It emits at most one edge per invocation.

Elapsed-cycle accounting is exact; cassette-edge placement is quantized by
the available service sites. A generated phase bias prevents early edges
under the declared slice budget. This is **bounded scheduling jitter**, not
zero-error replay of a frozen waveform. The observed full-game checks have:

| Event | Output levels | Largest measured edge lateness |
| --- | ---: | ---: |
| Shooting | 211 | 3,585 T, about 1.77 ms on Model III |
| Enemy hit | 55 | 444 T, about 0.22 ms on Model III |

The larger shooting error occurs in the rapid initial chirp. Later intervals
allow the phase debt to recover. All levels remain in order. The longest
observed service gap in the current fixtures is **696 T**, approximately
**0.34 ms at 2.02752 MHz**. The context-independent bound from the largest
service path, slice and entry prefix is 760 T. Sound initialization and final
hook disabling are separate finite operations; they do not wait for an entire
100-ms shot or 232-ms hit to finish.

The checks demonstrate game work during every cue. In the native hit fixtures,
all three stages scan input and update the visible screen while the voice
remains active. Shooting fixtures execute thousands of game instructions and
update rendering buffers during the shorter cue. This does not impose a new
frame rate on the original game: a cue shorter than a frame need not contain
a complete frame or a second input scan.

## RAM layout

The original main region was almost full. To fit instrumentation without
overwriting game data:

| Region | Purpose |
| --- | --- |
| `5100h` through main CMD load end | Main code, graphics and instrumented game routines; guarded below `D7EBh` |
| `D7EBh`–`D7F0h` | Dummy off-screen death-row destination |
| `D7F1h`–`D7FCh` | Splash/instruction melody and animation state |
| `D800h`–`DF07h` | 25 × 72 death-frame values |
| From `DF20h`, ending before `ED20h` | Persistent voice, timing stubs, relocated unchanged landscape and shared routines |
| `ED20h`, ending below `EE80h` | Shared oscillator, scores and keyboard handlers |
| Below `F000h`, growing downward | Stack |
| `F000h`–`F77Fh` | Relocated stage-three buffers |
| `F400h`–`F7FFh` during death | Preparation canvas after the stage has exited |
| `F900h`–`FDFFh` | Existing scroll records |
| `FE00h`–`FFFFh` | Instruction border renderer |

Death caching now stores 24 header values, 24 sprite values and 24 message
values per frame, rather than address/value triples. Fixed destinations keep
each playback graphics slot at exactly **1,747 T**. This frees immutable high
RAM and reduces preparation latency while preserving every tested frame and
every COSMIC output interval. Stage three initializes its buffers on each
turn, so death can reuse that scratch memory after gameplay exits.

## Reproduction

```sh
make
python3 tools/gen-gameplay-timing.py --verify
python3 tools/check-gameplay-build.py
python3 tools/check-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-persistent-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-barrier-hit.py --z80-lib .tmp/libz80.so
python3 tools/check-level3-timing.py --z80-lib .tmp/libz80.so
python3 tools/check-level3-robots.py --z80-lib .tmp/libz80.so
python3 tools/check-transitions.py --z80-lib .tmp/libz80.so
python3 tools/check-intro-sound.py --z80-lib .tmp/libz80.so
python3 tools/check-instructions-sound.py --z80-lib .tmp/libz80.so
```

The build regression uses an isolated project copy: it inserts a NOP into
level two, checks stale-analysis rejection, rebuilds and checks that its fee
changes. It also checks deterministic rebuilding, reserved-register rejection,
the direct-assembly guard, native DJNZ growth/fusion rules, and rejection of
sound instructions added to a quiet path.

The CPU checks execute all three real stage initializations and loops, using
real graphics/collision routines. They check normal/final branch fees, register
preservation, short and long overlapping copies, clock wrap, preemption and
cue completion. Model III SDLTRS debugger checks separately run the voice to
completion in all three stages and then reach the next normal game-loop
entry. The CPU-level checks do not model hardware-specific WAIT states.

## Performance comparison

These CPU fixtures compare the sequencer optimization build, before the
level-three scrolling compensation below, with the saved persistent-sequencer
build before optimization. Quiet results are the median of three initialized
loops with no input. Shooting/hit results measure the first loop with one
cue initialized just before it; initialization itself is excluded. No game
opcodes are stubbed. Times use Model III speed and do not claim a general
frame rate or a fixed improvement in every live scene.

| Level | Quiet loop, before → after | Shooting loop, before → after | Hit loop, before → after |
| --- | ---: | ---: | ---: |
| 1 | 127.6 → 92.0 ms | 199.1 → 173.7 ms | 264.1 → 223.5 ms |
| 2 | 129.8 → 87.8 ms | 197.2 → 156.3 ms | 267.7 → 207.8 ms |
| 3 | 137.0 → 114.8 ms | 187.8 → 164.6 ms | 249.9 → 211.7 ms |

This is 16–32% less quiet-loop CPU time and 12–22% less time with a cue pending.
Quiet entry-call counts fell from roughly 2,100–3,150 per loop to 500–950.
The static site count changes only from 881 to 857: most savings come from
executing hot checkpoints less often, rather than deleting cold code sites.

For context, the earlier pre-sequencer quiet fixtures took 85.1, 83.9 and
113.4 ms respectively. The optimized quiet paths recover most of that gap;
active sound generation still has a measurable CPU cost.

A reusable profiler writes per-loop cycles and service overhead to
`.tmp/gameplay-performance.json`. A baseline snapshot directory contains
`missile.cmd`, `missile.sym` and `gameplay-timing.json` from that build:

```sh
python3 tools/profile-gameplay-sound.py --z80-lib .tmp/libz80.so
python3 tools/profile-gameplay-sound.py --z80-lib .tmp/libz80.so \
  --baseline-dir .tmp/perf-before --require-faster
```

## Level-three scrolling delay compensation

The legacy `game3.asm` already does substantially more work during scrolling.
`MOVLND` shifts 1,920 bytes and imports two 15-byte columns once per frame.
The shift alone costs `1919*21 + 16 = 40,315 T`; each column loop costs
`14*88 + 83 = 1,315 T`. After scrolling stops, this path instead executes a
120-count delay. Including setup and branches, but excluding the shared
register restoration, the original paths cost **43,240 T scrolling** and
**3,288 T stationary**: a **39,952 T / 19.705 ms** difference at Model III
speed. The original source has the same six bomb-dependent delays at the
top of the loop throughout both phases.

With the quiet sequencer guards and hooks, that scrolling difference becomes
**41,636 T / 20.535 ms**. Thus most of the quiet slowdown predates sound.
Active sound adds more copy-service work; the shorter shot can also finish
at different points in the frame depending on the initial delay.

`g3_LOOP` now sums the original allowances: **500 counts per empty player
missile slot**, **380 per empty alien missile slot**. While `g3_COUNT` is
nonzero, it deducts **1,600 counts = 41,600 T** for the landscape work, then
waits once for the remaining allowance. The budget saturates at zero; a zero
budget skips the delay rather than accidentally taking the original 65,536
count path. After scrolling, the original slot-dependent allowance applies.
This also removes the entry/exit overhead of up to six separate waits.
Landscape steps, missile movement distances, collision order and the sound
target intervals are unchanged; the static analysis accounts for every new
branch and helper.

Measurements at the time of this scrolling adjustment, before the robot
spawn increase below, keep the same valid boss and empty bomb
slots in both scenes. A shot/hit cue is initialized immediately before the
loop. These are CPU workloads, not average live frame rates:

| Cue | Scrolling before → after | Stationary before → after |
| --- | ---: | ---: |
| Quiet | 118.194 → 96.971 ms | 97.691 → 96.956 ms |
| Shot | 168.730 → 158.178 ms | 148.273 → 147.113 ms |
| Hit | 221.666 → 195.175 ms | 182.542 → 178.030 ms |

Quiet scrolling and stationary times are within 31 T in this workload.
Sounding frames retain extra copy-service cost, and busy scenes can exhaust
the idle allowance entirely. The adjustment cannot remove necessary drawing
work when there is no remaining deliberate wait.

`tools/check-level3-timing.py` checks all 64 bomb-slot combinations, both
scroll states, the smallest positive scrolling allowance and zero saturation
with live cues. It compares all 64 landscape steps, boss initialization and
the stopped state against the original copy algorithm, byte for byte, and
checks registers. It also executes real shooting/hit loops at the final
scrolling step and after scrolling, checking every executed sequencer budget,
service gap, delay clock and waveform edge using the persistent regression.
SDLTRS in Model III mode also reaches normal game-loop entries with correct
scroll counters in all nine combinations of quiet/shot/hit and initial/final/
completed scrolling.
An optional snapshot comparison records timings in `.tmp/level3-timing.json`:

```sh
python3 tools/check-level3-timing.py --z80-lib .tmp/libz80.so \
  --baseline-dir .tmp/scroll-speed-before
```

## Level-three robot frequency and position randomness

Each loop calls `g3_spawn_tick`, which attempts a spawn every four loops.
The interval resets on each new turn and continues after scrolling stops.
The attempt draws one of the twenty existing field cells and spawns there
only if its SCB is empty. A live robot or unfinished explosion survives an
occupied-cell draw. The native test checks exactly **256 births in 1,024
otherwise-empty frames**, with three skipped loops before each attempt.
The field still has a maximum of twenty robots, with the original spacing
and matching sprite and bomb coordinates.

Position selection uses a dedicated 16-bit LFSR with polynomial `002Dh`,
seeded once per turn with refresh-register entropy and a nonzero high byte.
Advancing eight bits per sample retains its **65,535-state period** and
avoids the visible correlation of adjacent single-bit samples. XORing the
high/low bytes and rejecting five-bit samples 20–31 produces balanced cell
choices; the same seed produces the same choices with quiet, shooting or hit
sound. Gameplay instruction timing and ROM contents no longer affect each
individual draw. Both LFSR branches and its eight-iteration loop are fully
included in the generated sound timing analysis.

The original range accepted 0–19, while SCB lookup and `g3_GETPOS` expect
1–20. Zero underflowed the search counter and could access outside the robot
table; cell twenty was never chosen. Selection now adds one after rejection,
so all draws address valid robot slots.

`check-level3-robots.py` executes the assembled generator through its full
period: every cell receives 2,047–2,048 samples, and all 400 consecutive cell
pairs occur 98–107 times. It checks slot bounds, sprite/bomb coordinates,
occupied cells, sound-independent choices and exactly one attempt every
four frames. Skipped loops leave the position RNG unchanged. The sound
collision fixture now injects a single pixel on the chosen
robot, avoiding accidental hits on neighbors in the denser field.

With two attempts, the controlled quiet-frame fixture took **104.490 ms
scrolling / 104.475 ms stationary**. Reducing the attempt rate reduces spawning
and rendering work while retaining the scrolling delay compensation.

## Level-three barrier cleanup regression

A shield hit awards points using B=1, then clears the impact pixel. The
legacy game-three source resumes shared cleanup at `SBC A,B`, with A=10,
so nine trailing missile pixels are erased before the slot is released.
The earlier reconstructed source instead jumped directly to `g2_SETB6`,
skipping the length calculation and clearing only one pixel. Those remaining
pixels became permanent barrier-layer graphics after the missile slot cleared.

The corrected jump targets the explicit `g2_hit_length` label. The timing
build follows and charges that entry normally. `check-barrier-hit.py` checks
180 shield collisions across both players, all three missile slots and all
ten impact offsets, with no sound, shooting sound or hit sound active. It
also checks terrain collisions at the first/middle/last missile pixels,
neighboring barrier pixels, scoring and two subsequent visible frames.
The saved pre-fix CMD fails the same test with leftover projectile bits.
