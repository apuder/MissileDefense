# Screen-transition sound: complete T-state traces

Missile Defense's left scroll now reproduces GALAXY's complete initial
row-reveal sound. Its downward scroll reproduces COSMIC's complete initial
curtain sound. Both retain eight visual steps: eight columns left or two rows
down per step. The previous synthetic ascending/descending tones are removed.
The random reveal retains its already matching native sound.

## Reference paths and complete comparison

The tracer executes each original CMD from its cold-start entry, including
GALAXY's relocation, without changing code, input, sound state or graphics.
It captures the real call to the first reveal and stops when that call returns.
Instruction disassembly uses a copied CPU context so instrumentation cannot
add cycles to the execution being measured.

| Sound | Native path | Instructions | Sound services | Voltage levels | First output through return |
| --- | --- | ---: | ---: | ---: | ---: |
| GALAXY row reveal | `582Dh` calls `54D7h`, table `57F9h` | 52,996 | 1,376 | 302 | **433,412 T** |
| COSMIC curtain | `65E4h` calls `5F2Fh`, table `65BDh` | 50,848 | 608 | 102 | **382,359 T** |

Both native initializers produce the first output 294 T after reveal entry.
All interval comparisons use that first output as zero. GALAXY returns 63 T
after its final edge; COSMIC returns 629 T after its final edge. Both end at
cassette level `2`. Playback reproduces those tails too.

The preceding eight-step Missile Defense implementation was still a synthetic
sequence. Its counted half-waves were correct for its own loop, but that loop
was not the native execution path:

| Path | Previous Missile sound | Native sound now reproduced |
| --- | --- | --- |
| Left | 542 levels; first widths 2,211 / 1,695 T; linear eight-note sweep | 302 levels; first widths 190 / 226 / 307 / 239 T; native table and drawing-dependent variation |
| Down | 1,084 levels; first widths 307 / 239 T; reversed sweep | 102 levels; first widths 5,363 / 3,585 / 6,239 / 4,989 T; native curtain variation |

The old left routine took 615,028 T including drawing and spent 25,612 T
drawing before its first output. The old downward routine took 994,778 T,
with 21,825 T before its first output. Long screen copies between bursts added
gaps absent from the source effects. Changing step size shortened those
sequences but did not make their waveform match either original game.

## GALAXY: why 307/239 T alone was insufficient

The native initializer writes `1`. Its first transition to `2` is:

```text
initializer RET 10 + LD C,16 7 + LD HL,buffer 10 + LD DE,screen 10
+ LD B,64 7 + CALL service 17 + service entry through OUT 129 = 190 T
```

The next edge takes 226 T: 42 T to return from the preceding service, 26 T
to copy/advance the first pixel, a 17-T CALL, and 141 T to reach its OUT.

During the first sustained segment, the per-pixel game path between service
calls costs 56 T: `DJNZ` 13, `LD A,(HL)` 7, `LD (DE),A` 7, two `INC rr`
instructions 12, and CALL 17. The low-phase service costs 171 T with its OUT
at offset 129; the high-phase service costs 263 T with its OUT at offset 141.
Consequently:

```text
1 -> 2: 263 + 56 + 129 - 141 = 307 T
2 -> 1: 171 + 56 + 141 - 129 = 239 T
```

Those widths do not describe the rest of the reveal. The native trace visits
these `(pitch, full-wave count)` pairs, in decimal:

```text
(1,23), (2,8), (4,6), (7,7), (6,22), (8,20), (1,28), (5,26), (12,18)
```

Row boundaries run additional waits and service calls. Table changes also
alter the instruction path. Across the complete reveal, edge spacing ranges
from **190 to 7,755 T**. `service-calls.csv` records the changing call-to-call
sums, including the initial 214-T path and sustained alternating 319/227-T
paths; these differ from edge spacing because the OUT offsets differ.

## COSMIC: drawing determines the sound

The curtain selects `(6,135), (5,183), (0,0)` at `65BDh`. During this reveal
it stays within the first pair: six service calls per half-wave. Its drawing
work varies substantially between those calls. A constant six-call cadence
would therefore produce a different pitch and texture.

The first audible transition is counted from these actual service entries:

| Caller | Entry time relative to first output | Time to next entry |
| --- | ---: | ---: |
| `5F35h` | 27 | 1,669 |
| `5F57h` | 1,696 | 241 |
| `5F78h` | 1,937 | 2,137 |
| `5FDCh` | 4,074 | 580 |
| `5FDCh` | 4,654 | 580 |
| `5FDCh` | 5,234 | OUT after another 129 T |

Thus the first half-wave is
`27 + 1669 + 241 + 2137 + 580 + 580 + 129 = 5363 T`.
Subsequent entries include 591-T countdown paths, 1,971-T curtain-boundary
paths and changing drawing lengths. Complete edge spacing ranges from
**1,497 to 12,014 T**. Those varying widths are retained, including the native
cutoff when drawing returns, rather than draining or repeating the table.

## Interleaving the fast Missile scrolls

Screen work is divided into small deterministic calls between native output
edges. A call swaps to the alternate BC/DE/HL set, performs a fixed number of
LDI/LDD operations, updates its phase, swaps back and returns. Pixel values
do not influence the paths. The caller saves/restores alternate registers;
the existing BUFSCR wrapper preserves all caller registers.

Each left-scroll step copies 1,016 shifted bytes, then inserts eight new
columns in all 16 rows. There are 63 sixteen-byte calls, one eight-byte tail,
and eight calls inserting two rows each: **72 calls per step, 576 total**.
Each downward step copies 896 bytes backward, then inserts two new rows:
**64 calls per step, 512 total**. Every intermediate frame and screen-edge
guard is checked, in addition to the complete final image.

The renderer paths have these measured and instruction-counted costs,
including RET:

| Path | T-states |
| --- | ---: |
| Left, regular sixteen-byte shift | 348 |
| Left, eight-byte tail plus switch to insertion | 338 |
| Left, insert two rows | 418 |
| Left, last insertion plus next-step setup | 583 |
| Down, regular sixteen-byte shift or insertion | 338 |
| Down, last shift plus switch to insertion | 501 |
| Down, last insertion plus next-step setup | 450 |

For example, the 348-T path is EXX 4 + dispatch JP 10 + load/decrement/test
27 + sixteen LDI instructions 256 + JP 10 + store/test/branch 27 + EXX/RET 14.
Tail and phase-change paths are counted separately, without padding them to
the longest case. The checker verifies every actual call cost against this
ordered job list.

Each generated interval record contains delay count N, graphics-call count K
and padding entry P. Its exact duration is:

```text
K = 0: delta = 16*N + 140 + P
K > 0: delta = 16*N + 140 + P + sum(each renderer cost + 33) - 10
```

The `DEC B / JR NZ` delay costs `16*N - 5` T. Decode, dispatch and output
supply the remaining fixed cost. Each graphics call adds CALL 17, DEC D 4 and
JR NZ 12; the final untaken JR saves 5 T, and the initial untaken skip branch
saves another 5 T. Padding is exact, with no interval rounding.

The scheduler allocates ordered graphics calls across measured gaps, keeping
progress spread across the sound and ensuring all eight steps finish. A
memoized feasibility search handles the short gaps and the eight-bit delay
limit. The final padding target switches to a counted native return tail.
There are no extra bursts or pauses at step boundaries and no extra output
of neutral `0` at normal completion.

At 1.77408 MHz the sounds last 0.2443 s and 0.2155 s; in Model 3 mode at
2.02752 MHz they last about **0.2138 s and 0.1886 s**. Drawing is included in
those intervals. The complete Missile wrapper takes about 0.245/0.216 s at
1.77408 MHz, compared with the previous 0.347/0.561 s eight-step effects.

## Bounded preparation selection

The preparation selector takes one random nibble and reduces it modulo three:
0 skips preparation, 1 selects a solid fill of `BFh`, and 2 selects `80h`.
Reduction takes at most five subtractions. The line-pattern effects remain
unreachable, regardless of RNG output or ROM contents.

Previously the selector repeatedly drew numbers until one was below three.
That could freeze the splash-to-instructions transition in Model 3 mode:
with C=`00h`, E=`7Bh` and the ROM-dependent RNG, every result could be rejected.
The reported frozen PC `6587h` was the `AND 0Fh` inside that retry loop.
The captured A=`05h`, BC=`0000h`, DE=`3D7Bh`, HL=`68ADh`, R=`14h` reproduces
the stall with blank ROM bytes or SDLTRS's fallback ROM. A constant RNG can
also demonstrate the failure. Bounded range reduction removes the retry.

Regression checks use the captured registers, blank/FF ROM contents and all
16 constant nibble results. They require a valid selection after exactly one
RNG call. A native SDLTRS Model 3 debugger run also verifies the ENTER path
with the reported C/E values reaches the instruction screen.

## Random reveal

The existing native random-reveal algorithm is unchanged. GALAXY uses
`519Eh` / RNG `51D5h`; COSMIC uses `60D6h` / RNG `610Dh`. Their outputs of
`1` and `2` bracket each byte's search and reveal. Successful `1`-to-`2`
spacing is 78 T; each occupied-byte retry adds 96 T. The checker still compares
all 2,048 voltage levels against both originals for three ROM/R fixtures.

## Memory and CMD loading

Code and the existing gameplay sound data now end at `CFE3h`, padded
through `CFFFh`. The new padding suffixes use spare space in the shooting
player's aligned page, staying within that page. Unreachable bytes from the
disabled disk driver provide space for the rendering routines. The historical
intro base remains `6BDDh`, preserving legacy absolute self-modification targets.

The new immutable interval records occupy **`F900h`–`FDB5h`**, padded through
`FDFFh`. They are above the death animation's `F400h`–`F7FFh` canvas and its
possible final-row sprite overflow through `F8FFh`; `FE00h`–`FFFFh` now hold the independent instruction-border renderer. The game stack still starts at `F000h` and grows downward.

`tools/gen-cmd.py` honors explicit assembler load-region labels. The CMD has
records for `5100h`–`CFFFh` (the first page holds the instruction jingle), the new splash code/score segment at
`ED00h`–`EEFFh` (code begins at `ED20h`, above the death cache), and
`F900h`–`FDFFh`. Stage buffers, the canvas and the normal stack page are skipped. The checker parses the actual CMD
records, compares each loaded page with the assembled image and verifies the
gap is never loaded. Without this split, a flat ORG gap would overwrite RAM
that should remain untouched during loading.

## Reproduction and verification

```sh
python3 tools/trace-scroll-sound.py --z80-lib .tmp/libz80.so
make
python3 tools/check-transitions.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
```

Build libz80 as described in [the sound overview](galaxy-sound.md). The tracer
regenerates `scroll-pads.inc` and `scroll-data.inc`. It writes complete
instruction, service-call and waveform ledgers under `.tmp/scroll-sound/left`
and `.tmp/scroll-sound/down`. The generated data includes source CMD hashes.

The checker reruns both original cold starts, regenerates the include sources
for comparison, and requires zero T-state difference for every output edge
and the final native return. It verifies all renderer call costs, every scroll
frame, register preservation, final image, buffer contents and memory guards.
Native SDLTRS Model 3 also reaches the instruction screen through the ENTER
path with the reported freeze-register C/E values. Constant-RNG regressions
continue to protect the bounded selector fix.

The gameplay checks retain exact shooting, alien-hit and full destruction
comparisons across all stages and both players, and verify death rendering
does not overwrite the high-RAM scroll records.

Normalized 44.1-kHz comparison recordings are byte-identical:

- `galaxy-scroll.wav` and `transition-left.wav`: SHA-256
  `413c246302f4f92b82e39ebee993c917e84bff2dda6e844aa9a85c01872587e6`.
- `cosmic-scroll.wav` and `transition-down.wav`: SHA-256
  `333c7ad73fc092292c6877b55bbf5927866c547910369412fd99905a36870e5f`.

The integer edge comparison establishes timing; the WAVs are audition copies.
The reference is each game's first cold-start reveal, not every possible
sequencer phase when later screens appear. Standard Z80 T-states are used;
hardware WAIT states and CPU clock changes can alter wall-clock playback.
Interactive listening and physical TRS-80 hardware playback remain untested.
