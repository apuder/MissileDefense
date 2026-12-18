# Accelerating two-note splash and fanfare

The splash now plays **E4, B4, E4, B4…** while the horizontal line and curtain
are drawn. It starts at about **328.125 ms per note** and accelerates to
**109.375 ms per note**, the following fanfare's sixteenth-note tempo. The
first 24 notes gradually shorten from three sixteenths to one; the final four
hold that tempo. The 28-note pickup ends on B4 and leads directly into the
fanfare's opening E4/B4 figure.

The original 29-note E-minor fanfare remains unchanged: **3.500137 seconds at
Model III speed**, or **4.000157 seconds at Model I speed**. The pickup and
animation take approximately **5.688 seconds**, keeping the complete sequence
close to its previous duration. At Model I speed, the entire sequence slows
and transposes with the CPU clock, retaining its rhythmic/pitch relationships.

ENTER opens instructions and CLEAR starts game setup throughout the line,
closing curtain, pause, opening curtain, final release and fanfare. Each exit
restores all temporary music hooks and writes neutral cassette output.

## Exact pitch while drawing

`splash-player.inc` uses the existing counted melody oscillator. Its low-half
count C is unchanged: **188 for E4** and **125 for B4**, giving approximately
**330.38 Hz** and **492.00 Hz**. The ordinary oscillator has these intervals:

```text
level 1 -> level 2: 16*C + 17 T
level 2 -> level 1: 16*C + 104 T
full period:       32*C + 121 T
```

The pickup replaces the normal 74-T keyboard CALL with a **970-T drawing and
keyboard CALL**. It temporarily changes the high-half `LD E,C` to `LD E,D`,
with D **56 counts shorter** than C. Those 56 iterations remove exactly
`56*16 = 896 T`, matching the drawing slot's extra `970-74 = 896 T`.
Consequently **both half-wave durations and the duty cycle match the fanfare
exactly**, including during drawing work; there are no graphics gaps between
oscillator waves. D alternates between 132 and 69 at note boundaries.

All renderer branches take the same 970 T, including CALL/RET. The generator
contains their unpadded instruction-path sums and emits bounded DJNZ/residue
padding in `intro-pickup.inc`. Representative sums are:

| Work path | Unpadded T | Padded T |
| --- | ---: | ---: |
| No drawing due | 307 | 970 |
| One line pixel | 525 / 547 | 970 |
| Closing-curtain chunk | 580 | 970 |
| Opening-curtain chunk | 712 | 970 |
| Advance an opening row | 762 | 970 |
| Wait for final release | 386 | 970 |

The automated checker executes every path and verifies the complete
CALL-through-RET cost, registers and every output interval. Changes to the
renderer must update its instruction-path ledger and pass that check.

## Animation clock and image

The image is the original splash bitmap. The renderer draws the same 105
horizontal-line pixels, closes eight rows in three mask steps (`83h`, `8Fh`,
`BFh`), pauses, and opens from bottom to top in three mask steps (`0Fh`, `03h`,
`00h`). Each curtain strip is processed in four-character chunks, followed by
one final character, so every job fits inside one oscillator slot.

An independent visual countdown is debited once per wave using the current
period in eight-T units. It controls drawing cadence, not audio pitch. Strip
spacing is generated from the pickup's sounding duration; note rests pause
the visual clock. The resulting line/curtain sequence stays close to the
original animation speed. The final curtain character waits for the last
B4 release, so the complete title is shown as the pickup hands off to the
fanfare.

## Tempo and handoff

One sixteenth targets **221,760 T**, or 109.375 ms at 2.02752 MHz. The pickup
uses approximately 88% sounding time, like the opening fanfare notes. Its
324-T gap hook writes neutral output and toggles the high-half count for the
next note. On the final note it also reveals the last curtain character; both
gap paths are padded to the same cost.

Pickup note-entry spans are:

```text
N * (32*C + 121) + 26*G + 394 T
```

The final rest additionally compensates for the **349 T** spent returning
through the pickup terminator, restoring hooks and entering the fanfare.
The last five pickup note onsets and first fanfare onsets stay within **13 T
(6.4 microseconds on Model III)** of the same sixteenth grid. This prevents
an extra rest, pitch change or tempo hitch at the handoff.

Normal completion and skips restore the ordinary keyboard/gap hooks and the
high-half `LD E,C` opcode. The instruction-screen theme uses the same oscillator with its own
counted border worker; its sequential replay test confirms
that it can follow or precede the splash without changing the fanfare.

## Generation, memory and verification

`make` regenerates `intro-music.inc` and `intro-pickup.inc` together when
`tools/gen-intro-music.py` changes. GNU make 4.3 grouped targets keep parallel
builds from running two writers. The pickup renderer, score and padding sit in
the main segment below `D7EBh`. Eleven scratch bytes use `D7F1h`–`D7FBh`,
between the death renderer's dummy destination and its `D800h` frame cache.
The shared oscillator, scores and keyboard handlers occupy `ED20h` through
the guarded region below `EE80h`; the complete current RAM
layout is described in [persistent gameplay sound](persistent-gameplay-sound.md).

```sh
make
python3 tools/check-intro-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-instructions-sound.py --z80-lib .tmp/libz80.so
python3 tools/check-gameplay-build.py
python3 tools/check-transitions.py --z80-lib .tmp/libz80.so
python3 tools/check-persistent-sound.py --z80-lib .tmp/libz80.so
python3 tools/check-barrier-hit.py --z80-lib .tmp/libz80.so
python3 tools/check-sound.py --z80-lib .tmp/libz80.so
```

The splash check covers every fixed-cost drawing/gap path, both pitches and
duty cycles, all 28 alternating notes, accelerating note lengths, exact final
bitmap, the final-pixel release, beat alignment into the unchanged fanfare,
register preservation, neutral completion and ENTER/CLEAR in all six phases.
The shared-player check verifies the unchanged instruction theme and replay.
CPU timing excludes hardware-specific WAIT states and speaker coloration.

Auditions at Model III speed:

- `.tmp/sounds/splash-pickup.wav`: the two-note introduction.
- `.tmp/sounds/splash-jingle.wav`: the unchanged fanfare.
- `.tmp/sounds/splash-complete.wav`: the complete introduction and fanfare.
