# Instruction music with a continuous border clock

The instruction theme retains its 30-note E-minor melody, pitches, sounding
cycle counts and approximately 3.5-second duration. The border now uses one
timer and incremental renderer during notes, musical rests and silent idle.
It no longer advances only once per note.

Previously the music produced 30 border updates in 3.5 seconds, usually one
every 109 ms, while normal idle updates arrived about every 50–54 ms. The
new phrase produces **69 updates**, with measured mean intervals of
**51.288 ms during music** and **51.360 ms afterward** in the real instruction
page. The target is 104,000 T, or 51.294 ms on Model III. Note sampling and
occasional ticker refreshes introduce small timing variation; they do not
change the animation to the note rhythm.

The first border work starts after the music has begun. Completion leaves
the current phase, partial drawing job and deadlines intact. The same renderer
continues silently, so there is no phase reset or speed jump when the song ends.

## Counted audio and drawing work

The original shared oscillator intervals remain:

```text
level 1 -> 2: 16*C + 17 T
level 2 -> 1: 16*C + 104 T
full wave:   32*C + 121 T
```

A **1,018-T drawing/keyboard CALL** replaces the original 74-T keyboard CALL.
During the theme, the high-half `LD E,C` is temporarily changed to `LD E,D`,
with D **59 counts shorter** than C. This removes exactly `59*16 = 944 T`,
matching `1018-74`. Both half waves, including their duty cycle, therefore
retain their original timing while graphics run. The lowest high-half count
is one, for B5; the generator rejects pitches that cannot accommodate the slot.

All renderer paths take 1,018 T, including CALL/RET. BC, DE, HL, IX, IY and
alternate registers are preserved; AF is scratch, as with the original
keyboard hook. The generator contains instruction-path sums and emits bounded
DJNZ/residue padding. The checker executes every path and verifies both its
cost and every cassette interval.

The rest hook writes neutral output and prepares D from the next note's
pitch. It costs **162 T**, including CALL. Each note spans:

```text
N * (32*C + 121) + 26*G + 232 T
```

The original sounding cycle counts N are retained. The rest count G absorbs
the changed bookkeeping; note lengths remain on the same sixteenth grid.
The full function takes **7,097,102 T = 3.500386 seconds** in Model III mode.

## Servicing rests without changing note lengths

During instruction playback only, the first three bytes of the ordinary
rest loop temporarily jump to a counted quiet worker. It services drawing
in **1,144-T quanta**, each replacing 44 original 26-T delay iterations.
A positive tail of 1–44 original iterations remains. Setup, bookkeeping and
restoration consume fifteen iterations. The complete rest remains exactly
**26*G+5 T**, including its jump to the next note, as in the original player.

The visual clock is debited during sounding waves, quiet quanta and the
remaining tail/metadata. It counts eight-T units; rounding affects graphics
scheduling, never audio pitch. CLEAR is polled in both sounding and quiet
work, including during silent idle.

## Native border images and constant job pacing

The renderer reproduces all four `ext_FRAME` phases. It uses short repeating
patterns for the left/right columns and top/bottom rows, including the native
special top-corner values. Each completed frame is compared with the original
`ext_FRAME` routine, whose costs remain:

| Resulting phase | Native full-frame cost |
| --- | ---: |
| 0 | 10,008 T |
| 1 | 10,066 T |
| 2 | 10,084 T |
| 3 | 10,002 T |

Work is split into four-byte vertical and sixteen-byte horizontal chunks.
A second deadline spaces jobs at about two milliseconds in both musical and
silent operation; sampling is quantized by the current wave/tick. This avoids
fast bursts of drawing during rests and a different drawing style afterward.
The independent full-frame deadline advances the phase about 19.5 times per
second, irrespective of note duration.

After music, `snd_instructions_idle` continues the same worker and then calls
the existing ticker logic. The ordinary idle delay is reduced from 59 to 30
iterations to allow for the new fixed work slot. The idle clock includes the
common loop cost and amortized ticker refresh work. Individual refreshes still
cause a few milliseconds of variation, as in the original idle loop. The
checked music/idle boundary interval is 54.760 ms, within that normal range.
The instruction text is never redrawn by the border worker.

## Controls, reentry and memory

The reveal arms the jingle once per visit. Playback switches subsequent
`int_S2` calls to the silent worker. Reopening instructions rearms the song
and initializes its frame clock. ENTER remains ignored; CLEAR restores all
shared music hooks/opcodes, writes neutral output and enters game setup.
Skip checks cover tones, rests and silent idle, with latency below 20 ms.
The splash sequence and its fanfare remain cycle-identical after sharing the
oscillator with this theme.

The controller and geometry tables fit in `5100h`–`51F3h`, below sprite data
at `5200h`. Additional menu helpers/patterns sit below `ED20h`, and the score
and keyboard handler share the existing intro region ending below `EE80h`.
The immutable border renderer uses previously free **`FE00h`–`FFFFh`**, above
scroll records ending at `FDFFh`, outside all gameplay/death buffers and the
stack. Sparse CMD loading now has four regions. Pasmo's wrapped end label
`0000h` for the final full page is treated as exclusive `10000h` by the packer.
Build/runtime checks enforce those bounds and verify the loaded bytes.

Twelve scratch bytes at `D7F1h`–`D7FCh` hold the clocks and drawing cursor.
They are reused by the splash on a different screen and remain below the
death cache at `D800h`.

```sh
make
python3 tools/check-instructions-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-intro-sound.py --z80-lib .tmp/libz80.so
python3 tools/check-gameplay-build.py
python3 tools/check-transitions.py --z80-lib .tmp/libz80.so
python3 tools/check-persistent-sound.py --z80-lib .tmp/libz80.so
python3 tools/check-barrier-hit.py --z80-lib .tmp/libz80.so
python3 tools/check-sound.py --z80-lib .tmp/libz80.so
```

The instruction checker covers every work path, exact rest budgets, every
note/half wave, native phase images, uninterrupted music-to-idle phase order,
75 further silent phases, instruction-text preservation, one-shot/rearm,
ENTER/CLEAR and shared-player restoration. Full death checks also verify that
the new high renderer remains untouched. CPU timing excludes hardware WAIT
states and speaker coloration.

Audition: `.tmp/sounds/instructions-jingle.wav`, rendered at Model III speed.
