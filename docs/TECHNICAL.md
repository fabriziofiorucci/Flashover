# FLASHOVER: technical notes

## The machine

| | |
|---|---|
| Computer | Commodore 16, PAL, 16 KB RAM |
| Processor | 7501/8501 (6502 instructions) |
| Picture and sound | TED: 121 colours, two voices, no sprites |
| ROM used | only the character set, for the text |

The demo switches the ROMs out (`$ff3f`) and owns the whole machine. It never
returns to BASIC.

## Files and memory

`flashover.prg` is a one-line BASIC program (`SYS4109`), an unpacker of about 200
bytes and the packed demo. The unpacker runs in the tape buffer. It first moves
the packed data to the top of memory, then unpacks upwards from `$1b00`, over the
data it has already read. The format is a byte-aligned LZ with an optimal parse,
written by `tools/pack.py`: 9462 bytes become 8157.

| Address | Use |
|---|---|
| `$0002-$00ff` | variables, and small tables of some scenes at the top |
| `$0100-$01ff` | the two texts at the bottom, the stack at the top |
| `$0200-$02ff` | tables of the current scene |
| `$0300-$03ff` | sine, 256 steps, 63 high |
| `$0400-$05ff` | squares, for multiplication (two copies) |
| `$0600-$07ff` | tables and generated code of the current scene |
| `$0800-$1dff` | colours, screen, character sets, tables of the current scene |
| `$1b00-$1dff` | at the start only: the texts and the set-up code |
| `$1e00-$3fff` | all eleven scenes and the music, where they stay |

Nothing is loaded or unpacked between scenes. Each scene builds its tables in
under a second while the music plays on.

## The frame

A PAL frame has 312 lines. Two interrupts share it:

1. **Line 207, below the picture:** counts frames, plays the music, and arms the
   kernel of the current scene.
2. **The kernel:** the part that must run beside the beam. It ends by arming the
   first interrupt again.

The main loop draws with whatever time is left. A scene ends when the music
reaches the end of its section, so pictures and music cannot drift apart.

## The tricks

### Getting rid of bad lines

The TED normally stops the processor on two lines out of every eight to fetch
characters and colours. Whether a line is such a "bad line" depends on the
vertical scroll value in `$ff06`. The Eruption, Twister and Curtain kernels let
the TED fetch one row at the very top, and then keep `$ff06` out of step with
the beam. From there on every line has the same 65 cycles for the processor.

### A steady start

An interrupt arrives a few cycles early or late, depending on the instruction it
interrupts. `ksync` in `core.asm` reads the TED's own horizontal position from
`$ff1e` and jumps into a slide of short instructions, which takes out exactly
that difference. After that, the kernels only have to count cycles.

### Choosing the source line

`$ff1f` holds the line inside the current character row (0-7), and it can be
written. Combined with the character set address in `$ff13`, a kernel can show any
line of a picture on any line of the screen:

- **Eruption** has the logo once, 32 lines tall. A table says which line of it to
  show, so stretching and swaying the logo means writing a new table.
- **Twister** has 32 pictures of one quarter turn, each of them one line high.
  Every raster line shows the picture for its own angle.
- **Afterglow** pushes the line counter at the seam between the scrolling text
  and its reflection, and moves the reflection sideways line by line.

### Curtain: drawing into the beam

The TED shows the same line of one character row for the whole height of the
screen. Every two lines, the processor draws one more eight-pixel ribbon into it.
What was drawn earlier stays below, so the ribbons seem to hang in front of each
other. The picture needs hardly more memory than a single line.

### Waiting for a line

Every wait compares with "has this line gone by", never with "is this the line".
On two lines out of eight the TED takes most of the cycles, so a loop can miss a
line. A wait for the exact number then lasts until the next frame comes round, and
the picture and the music both stand still for that long. Earlier versions did this
in Meltdown and Obsidian: on a real C16 the reflection stuttered and the music
slowed down.

Obsidian's reflection needs more than that. It sets the TED's line counter
(`$ff1f`) on every line, and a store that comes a few cycles early or late shows
the wrong line or moves the whole reflection by eight. So `k_obsi` waits only once,
reads the TED's horizontal counter (`$ff1e`) to take out the last few cycles of
difference, and then counts cycles. Every store falls on the same cycle of its
line: after the TED's own step to the next line, and before it fetches characters.

### 40 x 50 colours

A colour fetch can be forced by moving the vertical scroll. An interrupt every
eight lines does this in the middle of each character row and switches between
two colour maps, at `$0800` and `$1000`. Every character is then two blocks
high, each with its own colour.

The delicate part is the way back. After a colour fetch the TED also wants to
fetch characters on the next line. The first version put the scroll value back in
between, which has to happen within about two cycles. When it came too late, the
TED took its characters from `$1400`, where the tables are. A real C16 showed
black pieces in the plasma, and this is the likely reason. Now the interrupt
points `$ff14` back at the screen as soon as the colours are in, and lets the TED
fetch the same characters once more. That costs 43 cycles per row, and no write
has to hit a narrow window any more. As a second safety, `fliset` makes
characters 0-127 solid blocks, so in Magma even a wrong one would look right.

- **Magma** is 50 pairs of `lda palette+n,y / sta block,x` per column, with `n`
  rewritten for every picture.
- **Wildfire** gives each block the colour of one below it, a step cooler or not.
  Four copies of that code hold different random choices, and each column of each
  picture uses one of them.
- **The vent** has a map that says which piece of the wall each block shows. Moving
  forward and turning are additions. The lower half mirrors the upper one.

### 3D

- Multiplication uses `a*b = ((a+b)^2 - (a-b)^2) / 4` and the table of squares.
- The picture is 128 x 96 pixels in 192 characters, arranged column by column, so
  the next line down is the next byte. There are two of them, drawn in turn.
- **Sparks** builds its shapes from rings. A dot and the one opposite it differ
  only in sign, so ten angles give twenty dots.
- **Obsidian** drops the faces that point away, shades the others by the angle of
  their normal, and fills them with dither patterns. The reflection uses the same
  characters in opposite order, from a character set flipped line by line, and
  fades out in three steps.
- To keep Obsidian fast, faces are filled two lines at a time. The code that fills
  whole characters is a row of `sta column,y`, written anew for every picture. It is
  entered at the left end of the line, and an `rts` is put in at the right end.
- The gem and the cube in **Afterglow** are the same models as wireframes.

### Ember wave

The screen is black characters with letter-shaped holes. A kernel changes the
background colour on every line, and it shows through the holes. The letters
come from the ROM character set, enlarged four times with the Scale2x rule, which
rounds the corners. Each of the 32 columns is drawn at its own height. Waiting for
the beam costs most of the time, so the kernel covers only the 74 lines that can
hold letters. The source columns fill four pages, one of them the second copy of
the squares, which is restored before the next scene.

## Music

125 beats a minute: 6 frames a step, 96 frames a bar, 118 bars.

- **Voice 1** plays arpeggios and tunes, written as degrees of the bar's chord.
- **Voice 2** takes turns: kick, snare, hi-hat and bass share it.

The drums are the TED's own tone and noise with fast pitch and volume changes.
There are no samples. The kick and snare also drive the pictures: the logo in
Eruption, for example, stretches on every kick.

## Speed

New pictures per second, measured in VICE on an emulated C16. Raster effects, and
the interrupts behind them, always run at 50.

| Scene | Bars | Pictures/s |
|---|---|---|
| Meltdown | 8 | 50 |
| Eruption | 12 | 50 |
| Magma | 12 | 35 |
| Sparks | 10 | 25 |
| Obsidian | 16 | 23 |
| Ember wave | 12 | 22 |
| Twister | 8 | 50 |
| The vent | 12 | 37 |
| Wildfire | 8 | 25 |
| Curtain | 8 | 50 |
| Afterglow | 12 | 25 |

## Source files

| File | Contents |
|---|---|
| `src/main.asm` | includes everything, tables of scenes |
| `src/core.asm` | variables, texts, set-up, main loop, interrupts, `ksync` |
| `src/music.asm` | player and music |
| `src/bigchr.asm` | enlarges ROM letters |
| `src/scenes1.asm` | Meltdown, Eruption, Twister, Curtain |
| `src/scenes2.asm` | Magma, The vent, Wildfire |
| `src/scenes3.asm` | 3D, Sparks, Obsidian, Ember wave, Afterglow |
| `src/boot.asm` | BASIC line and unpacker |
| `src/tables/` | note pitches, models, dot shapes |

## Tools

`pack.py` and `mktap.py` are part of the build and need only Python. The others
were used for testing. They need VICE with its ROMs, `numpy`, an X display
(`:9` unless `DISPLAY` is set) and, for `film.py`, `ffmpeg`. Run `make` first.
On a virtual display, start it with `Xvfb :9 -noreset`: without that option it
restarts whenever VICE closes, and the next start can fail.

| Script | Purpose |
|---|---|
| `film.py OUT PORT FIRST COUNT` | records every frame and the sound registers |
| `tedsound.py IN.reg OUT.wav` | turns those registers into sound |
| `fps.py` | measures the speed of every scene |
| `cyc.py LABEL OFFSET N` | shows line (in VICE's numbering) and cycle each time an address is reached |
| `lab.py`, `vmon.py` | start VICE and talk to its binary monitor |

The sound in `media/flashover.mp4` was made with `tedsound.py`, so it is a close
model of the TED and not a recording of one.
