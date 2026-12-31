# FLASHOVER

**A demo for a stock Commodore 16: eleven scenes, 16 KB of RAM, one tape load.**

*Flashover: the moment when everything in a burning room ignites at once.*

The Commodore 16 has no sprites, no SID and a quarter of a C64's memory. What it
has is the TED, one chip that does picture and sound, with 121 colours. This
demo starts on the ordinary BASIC screen, melts it, and then spends 3 minutes and
46 seconds making the TED do things it was not designed for. The whole program
file is 8 KB.

[![Moments from all eleven scenes](media/preview.gif)](media/flashover.mp4)

*Click the picture for the full demo with sound
([`media/flashover.mp4`](media/flashover.mp4)).*

## The scenes

| | |
|---|---|
| ![Meltdown](media/01-meltdown.png) | ![Eruption](media/02-eruption.png) |
| **1. Meltdown.** The BASIC screen heats up, bends and drips away. | **2. Eruption.** The logo stretches and sways in front of raster bars that run through the border. |
| ![Magma](media/03-magma.png) | ![Sparks](media/04-sparks.png) |
| **3. Magma.** Plasma in 2000 blocks, each with its own colour. | **4. Sparks.** Shapes made of dots spin and turn into each other. |
| ![Obsidian](media/05-obsidian.png) | ![Ember wave](media/06-ember-wave.png) |
| **5. Obsidian.** Solid, shaded 3D objects over a rippling reflection. | **6. Ember wave.** A big scroller riding a wave, with fire inside the letters. |
| ![Twister](media/07-twister.png) | ![The vent](media/08-the-vent.png) |
| **7. Twister.** One twisting column, then three. | **8. The vent.** A flight down a textured tunnel that becomes a whirl. |
| ![Wildfire](media/09-wildfire.png) | ![Curtain](media/10-curtain.png) |
| **9. Wildfire.** The whole screen burns. | **10. Curtain.** Kefrens bars, drawn into a single line of pixels. |
| ![Afterglow](media/11-afterglow.png) | |
| **11. Afterglow.** Wireframes and a mirrored scroller. Then it starts again. | |

## Run it

- **Emulator:** open [`dist/flashover.prg`](dist/flashover.prg) or
  [`dist/flashover.tap`](dist/flashover.tap) in VICE:

  ```sh
  xplus4 -model c16 -autostart dist/flashover.prg
  ```

- **Real C16, C116 or Plus/4 (PAL):** play the `.tap` through a tape adapter, or
  write it to a cassette. Type `LOAD`, press play, and then `RUN`. The tape is
  4 minutes 47 seconds long.

There is nothing to control. Reset the machine to leave.

## What the TED does here

| Trick | Scene |
|---|---|
| Sideways scroll rewritten on every raster line | Meltdown |
| Line counter, character set and colours rewritten on every line, so each line of the screen picks its own source line | Eruption, Twister |
| Colours fetched every four lines instead of every eight, for 40 x 50 freely coloured blocks | Magma, The vent, Wildfire |
| Almost no bad lines: characters are fetched once per frame and the processor gets the rest | Eruption, Twister, Curtain |
| The same line of pixels shown 200 times while the processor keeps drawing into it | Curtain |
| Background colour changed on every line behind letter-shaped holes | Ember wave |
| Line counter forced at the seam of a mirrored scroller | Afterglow |

The [technical notes](docs/TECHNICAL.md) explain them, with the memory map, the
timing and the speed of every scene.

## Build it

You need [64tass](https://tass64.sourceforge.net/), Python 3 and make. On Debian
or Ubuntu:

```sh
sudo apt install 64tass python3 make
make
```

This writes fresh files to `dist/`. `make SCENE=6` builds a version in `build/`
that starts at the seventh scene (they count from 0).

```
src/       the demo, in 6502 assembler
tools/     packer, tape writer, and the scripts used for testing and filming
docs/      technical notes
dist/      the demo as .prg and .tap
media/     one screenshot per scene, a preview and the full video
```

## Tested on

VICE 3.7.1, PAL: from start to loop as a 16 KB C16 and as a Plus/4, and the tape
image on the 16 KB C16. Earlier versions ran on a real C16; this one, which fixes
the torn reflection seen there, has not been tried on real hardware yet.

PAL only. The raster code counts PAL lines, so it will not work on an NTSC
machine.
