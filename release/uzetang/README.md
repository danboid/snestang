# SNESTang for the UzeTang Board

Ready-to-flash files for the UzeTang Board (v1.1, or v1.0 with the one-wire fix) and for a bare Tang Nano 20K:

| File | What it is | Where it goes in the Tang Nano 20K's flash |
|---|---|---|
| `snestang_uzetang.fs` | FPGA bitstream, built with the Gowin IDE (V1.9.11.03 Education) from this repo with `gw_sh build.tcl uzetang` | the bitstream area (address 0) |
| `firmware.bin` | PicoRV32 menu firmware, unchanged from the [SNESTang 0.9 release](https://github.com/nand2mario/snestang/releases/tag/v0.9) | address `0x500000` |

`SHA256SUMS` has the checksums of both files. The bitstream has been tested on a UzeTang Board v1.1: games run, with sound on the RCA jacks and HDMI, and the USER button returns to the menu.

Both files are written to the Tang's flash, so you only need to do this once. After that, the board starts SNESTang every time it's powered on. Flash both: the bitstream doesn't work without the firmware, which draws the menu and loads ROMs from the SD card.

## Before you start

* Connect the Tang Nano 20K to your computer with a USB-C cable. On a UzeTang Board v1.1 (or a v1.0 board with the one-wire fix) the Tang can stay on the board. On an unmodified v1.0 board, take the Tang off the board first.
* You don't need an SD card or controllers to flash.

## Flashing on Linux (openFPGALoader)

Install openFPGALoader (Debian/Ubuntu: `sudo apt install openfpgaloader`), then run these from this folder:

```
openFPGALoader -b tangnano20k -f snestang_uzetang.fs
openFPGALoader -b tangnano20k --external-flash -o 0x500000 firmware.bin
```

The first command writes the bitstream to flash (`-f`) and the second writes the firmware at address `0x500000`. Each takes a minute or two. If openFPGALoader can't open the board, run it with `sudo`, or install its udev rules.

## Flashing on Windows (Gowin Programmer)

Install the Gowin IDE (Education edition is enough), including the Programmer and the USB drivers; [doc/installation.md](../../doc/installation.md) has screenshots of each step. Then:

1. Start Gowin Programmer with the Tang connected, and choose series **GW2AR**, device **GW2AR-18C**.
2. **Bitstream:** double-click the Operation cell. Set Access Mode to **External Flash Mode**, Operation to **exFlash Erase, Program thru GAO-Bridge**, and File Name to `snestang_uzetang.fs`. Press Save, then press the Program/Configure button.
3. **Firmware:** double-click the Operation cell again. Keep **External Flash Mode** and **exFlash Erase, Program thru GAO-Bridge**, and choose `firmware.bin` (change the file type filter to `*.*` to see it). Set Start Address to **0x500000**, press Save, then press Program/Configure.

## After flashing

1. Put your `.sfc` / `.smc` ROMs on an SD card formatted FAT32 or exFAT. Zipped ROMs aren't supported.
2. Insert it in either the board's full-size SD socket or the Tang's micro SD slot (use one card at a time), and power the board on.
3. Pick a game in the menu. SELECT + RIGHT opens the menu during a game, and the USER button restarts SNESTang.

If you only see the green "SnesTang" text at the bottom of the screen and no file list, the firmware is missing or at the wrong address: flash `firmware.bin` again at `0x500000`.

## Why there's no open-source build

The repo has a script for building with open-source tools (`syn/oss_build.sh`: yosys, nextpnr-himbaechel and apicula), but it can't produce a working SNESTang for the Tang Nano 20K's GW2AR-18 chip. The Gowin IDE is needed to build this bitstream.

* **The design doesn't fit.** Yosys turns this design into a lot more logic than Gowin's own synthesis does. Gowin fits the whole SNES, including the DSP-1 chip, into the GW2AR-18. Under yosys the design needs about 107% of the chip's 20,736 LUTs even with DSP-1 left out, and nextpnr can't place anything much over 90% full. Turning off HDMI audio saves about 5%, which still isn't enough, and the other trims we found save only a few hundred LUTs. Making it fit would mean removing major parts of the SNES.
* **The script's bitstreams only look like they fit.** They use about 89% of the chip, but games show grey bars or a black screen while their sound played. The top level declares a `PAL` signal that is never assigned. Gowin's synthesis ties undriven signals like that to 0. Yosys left it undefined, worked out from that that the SNES picture chip (the PPU) never outputs a pixel, and removed its whole pixel-drawing logic. That missing logic is why those builds seem small enough. With undriven signals tied to 0, as Gowin does, the pixel logic stays in. A gate-level simulation of that netlist (the whole top level apart from the menu CPU, with the SDRAM controller and HDMI output) draws a test ROM's screen correctly, but the design is then too big to place.

The scripts are kept so the build can be tried again as the open-source tools improve, but as they stand they still leave the undriven signals undefined (adding `setundef -undriven -zero` before `synth_gowin` in `syn/oss_build.sh` fixes that).
