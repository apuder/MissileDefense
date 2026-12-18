# Sound extraction and Missile Defense integration

The unified `missile.asm` uses GALAXY's firing and alien-hit sounds, and
COSMIC's complete player-destruction sound. `missile.cmd` is rebuilt from
that source. The historical separate `game1.asm`–`game3.asm` files are
reference sources. Use `make`: it analyzes `missile.asm`, inserts counted gameplay service calls and assembles the generated image.

## GALAXY findings

The supplied `GALAXY.CMD` loads 37 pages at `5B00h`–`7FFFh` and enters at
`7FD4h`. Its loader disables interrupts and copies `24B0h` bytes from `5B00h`
to `4B00h`, then another `24h` bytes to `4ADCh`. Addresses below are runtime
addresses, `1000h` below their original load addresses.

| Event | Table | Evidence |
| --- | --- | --- |
| Player fires | `6F50h` | Keyboard handler `6640h`; accepted missile launch selects the table at `6675h`. |
| Alien is hit | `6F3Ch` | Overlap handler `6957h`; ordinary alien branch selects the table at `6978h`. |
| Player is destroyed | `6F90h` | Player collision at `6969h` decrements `6E6Eh`; `6970h` selects the table. This sound has been superseded by COSMIC in Missile Defense. |

The sequencer is at `572Eh`–`57A2h`, initialized at `57A3h`. Six state bytes
beginning at `57B1h` hold phase, half-period counters, remaining waves and
table pointer. It alternates cassette port `FFh` values `2` and `1`.

Tables contain `(pitch, duration)` pairs. Pitch bits 0–5 count sequencer calls
per half wave; zero underflows to 256. Duration counts complete waves; zero
terminates. Pitch bit 7 replaces the OUT instructions with NOPs for rests.
Extracted hexadecimal pairs:

```text
fire:    01 50, 02 04, 03 02, 04 02, 05 02, 06 02, 07 02, 02 0C, 00 00
hit:     09 03, 08 03, 0A 03, 18 03, 22 03, 0F 03, 0B 03, 0A 03,
         0C 03, 00 00
destroy: 01 0A, 07 0A, 01 0A, 06 0A, 01 0A, 05 0A, 01 0A, 04 0A,
         03 0A, 02 0A, 01 37, 81 20, 01 37, 00 00
```

## Timing and playback

Shooting and alien hits now use a [persistent sequencer](persistent-gameplay-sound.md)
in every stage. Event handlers return promptly, and generated service calls
advance the voice alongside game work. `make` repeats the static analysis and
verifies every timing parameter after a game-loop change. The target intervals
come from the original GALAXY traces; real scheduling has bounded edge jitter.

- [Shooting reference](galaxy-shot-timing.md): 211 voltage levels, 114.1 ms at
  Model I speed / approximately 100 ms at Model III speed.
- [Alien-hit reference](galaxy-hit-timing.md): 55 levels, 264.9 ms Model I /
  approximately 232 ms Model III.
- [COSMIC destruction](cosmic-death-timing.md): 2,754 levels over 4.868 seconds
  Model I / 4.259 seconds Model III, with exact cassette intervals while all
  25 MISSILE flashing frames run.

The [earlier integration analysis](gameplay-sound-integration.md) explains why
accurate whole-effect playback still stalled the game and motivated this change.

Screen transitions also have sound: the random reveal uses the original
GALAXY/COSMIC noise loop. The left scroll reproduces GALAXY's complete initial
row-reveal waveform; the downward scroll reproduces COSMIC's initial curtain
waveform, with exact T-state intervals while both eight-step scrolls run. The slow line-pattern
preparations remain disabled. See [transition timing](transition-sound-timing.md)
for native instruction paths, scroll adaptation and verification.

The splash line and curtain use an accelerating E4/B4 sequence that locks
to the following E-minor action fanfare's pitch and tempo (3.5-second fanfare
in Model III mode). ENTER/CLEAR
can skip either phase. See [splash timing and score](splash-sound-timing.md).

The instruction screen has a second original 3.5-second theme. Music starts
before the first animated frame. The border keeps its own timer during notes,
rests and silent idle.
It plays once per visit and CLEAR skips to game setup. See
[instruction jingle timing](instructions-sound-timing.md).

## Game integration

- All stages start a persistent shooting cue for an accepted launch when the
  voice is idle. Full slots and held-key latches do not create new launch cues.
- A live-enemy collision starts the hit cue immediately and replaces an
  unfinished shot. Existing explosions do not retrigger it.
- Input, rendering and movement keep executing while the voice runs. AF, BC,
  DE, HL, IX and alternate registers are preserved by service calls. IY is
  reserved during a stage and restored when that stage exits.
- Shared player-loss handling stops the persistent voice before the existing
  COSMIC sound/animation sequence. Normal completion holds COSMIC's final
  level 2; cancellation writes neutral level 0.

The [persistent integration document](persistent-gameplay-sound.md) covers
static control-flow analysis, cycle accounting, scheduling jitter, timing
regeneration, self-modifying alternatives and the current RAM layout.

## Verification

```sh
make
cc -O2 -shared -fPIC /path/to/libz80/z80.c -o .tmp/libz80.so
python3 tools/check-gameplay-build.py
python3 tools/check-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-persistent-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-transitions.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-intro-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
python3 tools/check-instructions-sound.py --z80-lib .tmp/libz80.so --wav-dir .tmp/sounds
```

The checker executes assembled code using Gabriel Gambetta's libz80 2.1.
It reruns the original games using keyboard input, regenerates each include
for comparison, and verifies the persistent target intervals, bounded gameplay scheduling jitter, and exact COSMIC/transition voltage changes.
It exercises all three stages' launch and collision handlers, including
blocked launches, occupied slots, held keys and existing explosions.

Full death-animation fixtures use real sprites and buffers for both players
in all three stages. They check all output timings with graphics active,
25 completed frames, life/message changes, game-over text, registers, cache
bounds and final screen contents. Separate checks cover fixed graphics-slot
costs and keyboard cancellation. The optional `cosmic-death.wav` and
`death-animation.wav` files are byte-identical reference/playback recordings.

These are CPU-level checks. Hardware playback and interactive full-game
listening have not been performed. See the individual timing documents for
reproduction commands, measured paths and limitations.
