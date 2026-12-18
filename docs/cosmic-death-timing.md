# COSMIC player-destruction timing

> The COSMIC waveform analysis remains current. The persistent-sequencer integration compacted the frame cache and relocated scratch RAM; see [the current layout and cache format](persistent-gameplay-sound.md#ram-layout) for those implementation details.

`missile.asm` plays COSMIC's complete player-loss sound while displaying all
25 frames of Missile Defense's shared destruction animation. Every cassette
voltage-change interval matches the reference in integer Z80 T-states.
Firing and alien-hit playback still use GALAXY.

## Identifying the actual player-loss path

The supplied `COSMIC.CMD` has SHA-256
`4999f2d853dddc0ee58198a03b597fd848d5011068037b1ed8f2926d218190e7`.
It loads at `5500h`–`7EFFh` and enters at `65D9h`, without GALAXY's relocation.

The tracer runs the original startup, selects one player through keyboard
input, releases the keys and waits for a natural collision. It captures the
call at `79D5h` to `736Fh`, which starts the player's particle explosion.
The following path through `7A15h` selects the player's life counter at
`53AAh`/`53ABh`; `7A18h` decrements it. The trace verifies player one's
counter changes from three to two. No game instructions or collision results
are patched to obtain the reference.

The sound sequencer is at `6534h`, initialized at `65A9h`. It outputs `2`
at `654Ch` and `1` at `6559h` to port `FFh`. Initialization also writes `1`.
The actual player explosion selects table **`65C3h`**:

```text
pitch, complete waves (decimal):
5,55  6,55  5,55  7,55  6,55  7,55  8,55  7,55  9,55  8,55  0,0
```

This is not table `696Fh`, which belongs to a different object collision,
nor the separate noise routine at `759Ch`.

The particle handler at `72E7h` decrements counter `538Fh` from 53. At
`730Dh` it restarts the table whenever the remaining count is divisible by
four, including zero. Thus the sound contains **14 native sequence starts**,
with the final sequence cut off when the particles end. Playing the table
once, or repeatedly draining it in a tight loop, gives a different sound.

## Counting the original execution

The capture includes 886,265 instructions, 15,148 sequencer calls, 53 particle
frames and 2,768 port writes. Removing repeated writes of the same voltage
leaves 2,754 voltage levels, including the initial level. Their 2,753 intervals
range from 612 to 9,770 T-states, with 276 distinct interval lengths.

From the first output through the final native return, the episode takes
**8,636,173 T-states**, or **4.868 seconds at 1.77408 MHz**. The first output
occurs 1,950 T-states after entry to the explosion initializer. The last
voltage change is at 8,636,058 T-states; return follows 115 T-states later.
The native final output is `2`.

The first audible transition illustrates why the surrounding game code
matters. Times below are relative to the initializer's first output. The
caller column identifies the CALL instruction; the measured time is entry
to the service routine, after that CALL.

| From caller | To caller | Service entry | Service cost | Other game work | Next CALL | Next entry |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| `7316h` | `734Ah` | 55 | 144 | 590 | 17 | 806 |
| `734Ah` | `6042h` | 806 | 144 | 37 | 17 | 1,004 |
| `6042h` | `7350h` | 1,004 | 144 | 655 | 17 | 1,820 |
| `7350h` | `7316h` | 1,820 | 144 | 44 | 17 | 2,025 |
| `7316h` | `734Ah` | 2,025 | 263 | 596 | 17 | 2,901 |
| `734Ah` | `6042h` | 2,901 | 133 | 37 | 17 | 3,088 |
| `6042h` | `7350h` | 3,088 | 133 | 655 | 17 | 3,893 |
| `7350h` | `7316h` | 3,893 | 133 | 44 | 17 | 4,087 |
| `7316h` | `734Ah` | 4,087 | 133 | 596 | 17 | 4,833 |

The call at 2,025 writes another `1`, so it causes no voltage change. The
call at 4,833 reaches the first `OUT` of `2` after this instruction path:

```text
PUSH HL 11 + PUSH AF 11 + LD A,(nn) 13 + OR A 4 + JR Z (untaken) 7
+ LD HL,nn 10 + LD A,(HL) 7 + OR A 4 + INC HL 6
+ JR NZ (untaken) 7 + DEC (HL) 11 + JR NZ (untaken) 7
+ LD A,2 7 + LD (nn),A 13 + OUT (FFh),A 11 = 129 T
```

Therefore the first voltage transition is at **4,833 + 129 = 4,962 T**.
The following levels occur at 7,175, 10,030 and 12,250 T. The generated
instruction ledger and call-to-call ledger account for every later interval,
including particle drawing, movement, loop branches and table restarts.

## Counted playback in Missile Defense

`cosmic-death.inc` encodes each measured interval as a loop count, padding
entry and optional fixed-duration graphics slot. The decoder uses:

```text
interval = 89*N + 141 + P + (graphics slot ? 1764 : 0)
```

`N` is 1–127; the high bit requests graphics work. `P` selects an exact
padding suffix. There is no interval rounding.

Each delay iteration is four `EX (SP),HL` instructions (4 × 19 T) and
`DJNZ` (13 T taken, 8 T final), giving `89*N - 5` T. Four exchanges restore
the stack word and HL. Including the output-to-decoder jump, record decode,
untaken conditional CALL, stack dispatch, padding jump and next output gives
the remaining constant 141 T. A graphics record adds 7 T for the taken
conditional CALL, 10 T for its dispatch JP and 1,747 T for the work routine:
**1,764 T total**.

Padding suffixes share the unused end of the hit player's aligned page.
NOP suffixes plus 6-, 7- and 13-T bases cover all four residues modulo four.
The compiler reduces N when necessary to make a residual representable.
The zero terminator is counted separately to return exactly 115 T-states
after the final output, matching COSMIC.

### Keeping the complete animation in time

Running the original sprite routines between outputs would introduce
variable delays. Before starting sound, `snd_death_start` renders the
original 25 explosion frames into a hidden image and records 72 values per
frame: 24 header, 24 sprite and 24 message bytes. It uses the existing sprite lookup/drawing and score routines
and game-over message. Since only the player's SCB remains active, preparation
draws that ship directly and advances its four-entry alteration table without
scanning all 30 SCBs twice per frame. Stage three repeats its two pictures in
four entries; stages one and two have four different pictures. Temporary
screen destinations are restored afterwards.

The first completed hidden frame is copied to the visible screen immediately,
including the last-life message. It stays visible while the remaining frames
are prepared. The first playback patches still describe that same image;
sound-time rendering and flashing retain their original schedule and costs.

During sound, fixed-cost work writes those values to fixed destinations and
flashes the visible screen. Each frame has three slots applying 24 values, 30 slots inverting
32 bytes and another 30 slots restoring those bytes: **63 slots per frame**,
**1,575 slots total**. Text bytes remain unchanged during inversion. Slots
are distributed across eligible measured intervals, including the last
eligible interval, so sound continues through the complete animation.

Every normal work path costs exactly 1,747 T-states including RET:

| Work | T-states |
| --- | ---: |
| Save BC, DE, HL | 33 |
| Keyboard-abort checks | 60 |
| Load pointer and dispatch | 26 |
| Patch or invert payload, including matching padding | 1,398 |
| Store pointer | 16 |
| Chunk counter and conditional dispatch | 40 |
| Matched continuation/frame-boundary path | 134 |
| Restore registers and RET | 40 |
| **Total** | **1,747** |

The checker exercises continuation and boundary paths for patches and both
inversion phases, including mixed text and graphics. Keyboard cancellation
leaves playback immediately and writes neutral output `0` on the title path.
Normal completion holds COSMIC's final level `2`; writing `0` there would
introduce an extra voltage transition absent from the source effect.

Scratch memory is bounded:

| Range | Purpose |
| --- | --- |
| `D7EBh`–`D7F0h` | Dummy destination for clipped sprite rows |
| `D800h`–`DF07h` | 25 × 72 frame values |
| From `DF20h`, below `ED20h` | Persistent gameplay sound and relocated immutable code/data |
| `ED20h`, ending below `EE80h` | Immutable music code and scores |
| Below `F000h`, growing downward | Original game stack; checked not to overwrite intro code |
| `F000h`–`F77Fh` during gameplay | Relocated stage-three buffers |
| `F400h`–`F7FFh` | Hidden rendering image |

Main code and gameplay data, including CMD page padding, remain below
`D7EBh`. Separate immutable scroll records use
`F900h`–`FDFFh`, above the canvas and possible bottom-row sprite overflow;
CMD loading skips the intervening RAM. The checker verifies all 24 explosion
sub-sprites fit the six-column, four-row dirty rectangle and checks for cache
overflow during every full-animation fixture.

The old 10,000-iteration pre-animation delay is reduced to one iteration
(26 loop T-states rather than 260,000). In the tested loss paths, the first
explosion image now appears after **40.9–42.2 ms at Model III speed**
(2.02752 MHz), versus over half a second previously. Sound starts after
**167.2–197.1 ms**, including fixtures with flashing scores and last-life text.
The compact value-only cache reduces preparation work while retaining the
same sound-time graphics costs. The first frame remains visible during
this preparation interval. These setup times are separate from the
exact 4.868-second Model I / 4.259-second Model III sound/animation timeline.
The visual frames are scheduled to fit that timeline rather than retaining
their old delay-loop spacing.

## Reproduction and limits

Build libz80 2.1, then run from the repository root:

```sh
cc -O2 -shared -fPIC /path/to/libz80/z80.c -o .tmp/libz80.so
python3 tools/trace-cosmic-death.py --z80-lib .tmp/libz80.so
make
python3 tools/check-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
```

The tracer regenerates `cosmic-death.inc` and these inspection artifacts:

- `.tmp/cosmic-death/instructions.csv`: PC, bytes, decoded instruction and
  measured instruction cost, with times relative to the first output.
- `.tmp/cosmic-death/service-calls.csv`: every service-to-service path sum.
- `.tmp/cosmic-death/waveform.json`: full trace, frames, restarts and outputs.

The regression checker independently reruns COSMIC, checks generated-source
equality, and compares every output time and value against assembled Missile
Defense playback. It then executes the complete destruction handler for both
players in all three stages, checking every edge again with graphics active,
25 completed frames, lives, message, registers, bounded cache and final screen.
It also compares every frame image against the native general-purpose sprite
and alteration routines, verifies the immediate preview matches the first
frame, and bounds preview latency to 65 ms at Model III speed. Player-two
fixtures exercise score and high-score flashing. A last-life fixture covers
the game-over text; a separate case covers abort.
GALAXY firing and alien-hit regressions also remain in the same check.

`cosmic-death.wav` is the reference; `death-animation.wav` is output from the
complete Missile Defense animation. The normalized 44.1-kHz comparison files
are byte-identical (SHA-256
`9cab8bbc42197767f44a3c10bf6605f79c8bf7d32a03440e3f50b9ad14549b87`).
The integer T-state comparison, rather than WAV sampling, establishes timing.

The reference is one actual, idle-input, one-player collision. It reproduces
that complete episode, including its native retriggering, rather than all
possible input-dependent COSMIC paths. Timing uses standard Z80 instruction
costs without hardware WAIT states. CPU clock changes scale both sound and
animation duration. Hardware and interactive listening tests have not been
performed.
