# Gameplay and sound scheduling: GALAXY, COSMIC and MISSILE

> Historical analysis of the earlier waveform replay implementation. Shooting and enemy hits now use the [persistent gameplay sequencer](persistent-gameplay-sound.md); the original-program timing ledgers remain reference material.

The user's impression is correct. The current MISSILE integration reproduces
selected cassette waveforms accurately, but does not reproduce the original
games' scheduling. Shooting and ordinary hits block gameplay for the complete
sound. Player loss has graphics interleaved with sound, but uses prepared
animation frames rather than the live game loop. Moving level-two hit audio
after a completed frame improves the first visual response without removing
the playback stall.

This analysis changes no game code or binaries. Addresses for GALAXY are
runtime addresses after its loader relocates the program down by `1000h`.
Times below use the user's Model III clock, **2,027,520 Hz**, without hardware
WAIT states. At Model I speed, the same instruction paths take longer.

## The original games use a persistent sound sequencer

| Function/event | GALAXY | COSMIC |
| --- | --- | --- |
| Advance sound once | `572Eh` | `6534h` |
| Initialize/select an effect | `57A3h` | `65A9h` |
| First sound-state byte | `57B1h` | `65B7h` |
| Remaining waves / inactive flag | `57B4h` | `65BAh` |
| Current table pointer | `57B5h` | `65BBh` |
| Firing table and normal launch caller | `6F50h`, `6678h` | `695Dh`, `76CEh` |
| Ordinary enemy-hit table and collision caller | `6F3Ch`, `697Bh` | `6949h`, `70FEh` |
| Player loss | `6F90h`, caller `6973h` | Particle initializer `736Fh`, caller `79D5h`; particle sound restarts at `730Dh` |

The sequencers use the same instruction structure. A small state block holds
the current phase, two half-wave countdowns, remaining full waves and table
pointer. Selecting a sound sets up this state, establishes the initial output
level and **returns immediately**. Later service calls decrement a counter,
occasionally toggle port `FFh`, or advance to the next pitch/duration pair.
There is no need to wait inside an event handler for the effect to finish.

With a normal CALL included, the common service paths take:

| One service call | T-states | Model III time |
| --- | ---: | ---: |
| Phase-zero countdown, no output | 150 | 74 microseconds |
| Opposite-phase countdown, no output | 161 | 79 microseconds |
| Write level 2 | 188 | 93 microseconds |
| Write level 1, reload current pitch | 280 | 138 microseconds |
| Advance to the next table pair, in the measured traces | 411 | 203 microseconds |
| No effect active | 199 | 98 microseconds |

The no-effect branch deliberately executes a six-iteration `DJNZ` padding
loop. Therefore the game already spends time servicing sound while silent;
an active effect does not simply add its entire duration to a frame. The
paths are not all identical in cost, but they are short and bounded.

Conceptually, their execution is:

```text
collision or accepted shot -> initialize sound state -> return

game work -> sound service -> more game work -> sound service -> ...
```

Service calls occur inside the work, including loops over objects, sprite
rendering, screen clearing/copying, score updates and keyboard checks. A
once-per-frame call would be much too infrequent.

For example, GALAXY's visible copy at `4FC4h` copies one 64-byte row and calls
sound at `4FD2h`, repeating for 16 rows. Its buffer-clear loop similarly calls
at `4FA3h`. COSMIC's corresponding visible copy starts at `5F1Ah` and calls
at `5F28h` after every row. Each 64-byte `LDIR` is 1,339 T; they do not postpone
sound until after an entire 1,024-byte copy. GALAXY also services sound on both
sides of a small sprite-rendering section, at `690Fh` and `6952h`.

Pitch counts **service calls**, not elapsed milliseconds. The game
instructions between calls supply much of each pulse's duration. In the
captured GALAXY cases, service-entry gaps range from 186/187 to 1,843 T;
in the captured COSMIC death, they range from 187 to 2,107 T. These are service
gaps, not necessarily output-edge gaps: a pitch counter can require many
service calls before the port changes.

## Evidence from complete gameplay traces

The analysis script reruns the original startup and keyboard-driven gameplay
captures. It profiles from the initial output through the final sound return.
It does not replace instructions, inject a sound-drain loop, or force a
collision.

| Captured native episode | Duration, Model III | Sound services | Time outside sequencer code and service dispatch | Observed progress during sound |
| --- | ---: | ---: | ---: | --- |
| GALAXY shot | 99.833 ms | 323 | 66.46% | 3 movement-input scans, 1 visible-copy entry |
| GALAXY ordinary enemy hit | 231.799 ms | 798 | 72.44% | 8 movement-input scans, 3 visible-copy entries |
| COSMIC player loss | 4,259.476 ms | 15,148 | 70.17% | 52 main-loop entries, 52 sprite-renderer entries, 52 cancellation checks, 13 visible-copy entries |

The percentages mean execution outside the sequencer; they are not a claim
that every other instruction advances physics. The progress counts show
directly that game execution and presentation continue. Entry counts describe
these trace windows and should not be read as universal frame rates.

COSMIC's complete episode contains **53 particle passes** and **14 sound
restarts**. The first particle pass has already begun before the first sound
output, hence only 52 particle-routine entries occur inside the output-to-return
window. The particle counter at `538Fh` starts at 53. `72E7h` advances it once
per main-loop pass, and sound calls are distributed through the loop over 20
particles. On every fourth count, including zero, `730Dh` starts another
sequence. The native code can select `65C3h` or `6949h`; the captured reference
used for MISSILE selected `65C3h` on all 14 starts.

The main loop at `6A95h` keeps calling its normal routines while this is
happening. Player control and some actions are intentionally gated by the
dead-player flag at `5394h`; the fact that a lost ship cannot move is a game
rule, not evidence that the whole program is waiting for sound. The particle
update returns to that loop each time. It does not own the CPU until all 53
passes or all sound segments have finished.

GALAXY's player collision likewise selects `6F90h` and returns to scoring and
object conversion. The object becomes an explosion (`kind 3` at `69B4h`),
which the normal renderer processes on later passes. It does not call a
whole-effect sound player. This conclusion and COSMIC's firing/enemy-hit
initialization paths come from disassembly; the three quantitative rows above
are the episodes rerun by the profiling script.

Both games also have one shared voice rather than a stack of complete sound
calls. Starting another effect can replace the current sequencer state.
GALAXY's firing code at `666Fh` checks whether a sound is already active;
its ordinary-hit branch selects the hit table directly and clears the
continuation at `6F4Eh`. This permits event-specific arbitration without
making game logic wait for an earlier complete effect. Menu/transition
paths sometimes do deliberately drain sound; those are not the ordinary
shooting/enemy-hit gameplay integration.

## How MISSILE differs

### Shooting

`snd_shoot` loads recorded output-edge intervals, counts down delay loops,
and returns after the entire waveform. It is called by the launch handlers
in all three stages. Stage one's pending flag combines simultaneous side
launches, but does not make playback asynchronous.

During each accepted shot, MISSILE spends **202,414 T = 99.833 ms at Model III
speed** playing the effect, with no ordinary gameplay, movement or input
routine called. The launch has been accepted, but further motion and keyboard
handling wait for playback to return. GALAXY uses that same time to do live
game work around 323 short sound-service calls.

The original waveform's movement, sprite and copy times were converted to
explicit waiting. That is why a correct audible trace can still make MISSILE
feel less responsive. Reducing a separate frame delay might improve average
speed, but cannot eliminate this approximately 100-ms interval with no input
or movement work.

### Enemy destroyed

`snd_hit` has the same blocking structure, for **469,978 T = 231.799 ms**.
Stages one and three still call it directly inside collision processing.

Level two now draws the explosion immediately and queues one cue until the
frame and player ship are complete. Several hits in that frame share one
sound. This fixes when the first hit image appears and prevents multiple
consecutive cues for that frame, but once `snd_g2_finish_frame` calls
`snd_hit`, the next game update still waits for the full 232 ms. It is a
visual-response improvement, not the original games' cooperative scheduling.

### Player lost a life

This case is better integrated visually: playback has 1,575 fixed-cost work
slots, and all 25 flashing frames appear while the sound runs. The visual
animation is not simply frozen for the 4.259-second sound.

However, `snd_death_start` first prepares all 25 frames, using a hidden image
and a patch cache. It advances the explosion phase and score flashing during
preparation. Other SCBs are disabled by the death handler. At runtime,
`snd_cosmic_real_work` applies cached patches and inverts/restores graphics;
it does not run ordinary movement, collisions, player-input routines or the
native sprite renderer. It does poll emergency cancellation during playback.

The measured stage-two loss fixture shows the first image at about 57 ms,
sound at about 340 ms, and then 25 cached frames over the exact 4.259-second
waveform. COSMIC generates its particles incrementally through live main-loop
passes instead. It needs no full-episode frame preparation. MISSILE reproduces
one captured sequence of COSMIC's changing/restarted sound rather than
letting current game state drive it.

## What should change in a subsequent implementation

The missing work is scheduling, not another frequency correction. Firing and
enemy hits need short initialization routines and a persistent single-voice
sequencer. MISSILE's three main loops, input handlers, object loops and
render/copy loops then need frequent, cycle-budgeted service points.

Useful game work must replace time currently spent in playback waits.
Sound initialization must return promptly, and later events must be able to
replace, defer or ignore a cue according to explicit priorities. Deferred
whole-effect calls and shorter unrelated delays cannot provide that behavior.

Simply copying GALAXY's pitch table and calling it once per MISSILE frame
would repeat the original timing mistake. Call placement, branch costs and
long copies must be analyzed, with large operations split into bounded pieces.
The existing waveform traces remain valuable references for pitch/envelope
and for checking particular execution paths. But the originals' pulse timing
varies with live game work; reproducing their integration is not the same
goal as replaying one fixed trace unchanged in every scene.

For player loss, the existing counted graphics slots are a useful foundation.
They should advance the live explosion incrementally, avoiding preparation of
the whole animation. Ordinary play may still be suspended deliberately during
a lost life; sound generation itself should not require suspending the scene
or creating a multi-frame preparation delay.

## Reproduce the measurements

With the current assembled CMD and symbols available:

```sh
python3 tools/analyze-sound-integration.py --z80-lib .tmp/libz80.so
```

The script reads all game files, reruns the native reference captures,
executes MISSILE's players and a full loss fixture, checks the inactive
sequencer costs, and writes `.tmp/sound-integration.json`. The JSON includes
source hashes, instruction-cycle totals, service-cost distributions, caller
counts and observed gameplay progress. It does not assemble MISSILE or
regenerate the sound includes. The underlying instruction ledgers can also
be regenerated using `trace-galaxy-shot.py`, `trace-galaxy-hit.py` and
`trace-cosmic-death.py`.
