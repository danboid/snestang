# SNESTang - SNES for Sipeed Tang FPGA Boards

<p align="right">
  <a title="Releases" href="https://github.com/nand2mario/snestang/releases"><img src="https://img.shields.io/github/commits-since/nand2mario/snestang/latest.svg?longCache=true&style=flat-square&logo=git&logoColor=fff"></a>
</p>

<img src="doc/images/snestang-0.7.jpg" width=300>

SNESTang is an open source project to recreate the Super Nintendo Entertainment System (SNES) with the affordable Sipeed Tang FPGA boards. Currently [Tang Console 60K/138K](https://wiki.sipeed.com/hardware/en/tang/tang-console/mega-console.html), [Tang Primer 25K](https://wiki.sipeed.com/hardware/en/tang/tang-primer-25k/primer-25k.html), [Tang Mega 60K](https://wiki.sipeed.com/hardware/en/tang/tang-mega-60k/mega-60k.html), [Tang Nano 20K](https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html) and [Tang Mega 138K Pro](https://wiki.sipeed.com/hardware/en/tang/tang-mega-138k/mega-138k-pro.html) are supported.

* 720p HDMI output.
* Cycle accurate gameplay.
* Supports LoROM, HiROM and ExHiROM.
* ROM loading from MicroSD with an easy-to-use menu system, powered by a RISC-V softcore.
* Extension chips: DSP-1/2/3/4, S-RTC, OBC-1.
* Automatic BSRAM backup and restore.
* SNES or DS2 controllers.

SNESTang is part of [TangCore](https://github.com/nand2mario/tangcore), along with [NESTang](https://github.com/nand2mario/nestang), [GBATang](https://github.com/nand2mario/gbatang), [MDTang](https://github.com/nand2mario/mdtang) and [SMSTang](https://github.com/nand2mario/smstang). 

🌟🌟 Try the new [486Tang](https://github.com/nand2mario/486tang).

[m1nl/snestang](https://github.com/m1nl/snestang) is a port of SNESTang to the [MiSTle](https://github.com/MiSTle-Dev) framework, with an IcePi-Zero (Lattice ECP5) build, USB HID controller support and a SERV-based I/O softcore.

## Setup Instructions

For Tang Console (60K and 138K), follow the [TangCore](https://github.com/nand2mario/tangcore) installation instructions. For Tang Mega, Primer and Nano, please download a standalone [SNESTang release](https://github.com/nand2mario/snestang/releases) and follow instructions inside.

### UzeTang Board

The `uzetang` build is for the [UzeTang Board](https://github.com/danboid/UzeTang/tree/main/PCB) v1.1, a Tang Nano 20K carrier in the Uzebox case. The same bitstream also runs on a bare Tang Nano 20K.

* ROMs are loaded from an SD card by the PicoRV32 menu system (as in SNESTang 0.9), not by the BL616. Both the Tang's micro SD slot and the board's full-size SD socket work. Use one card at a time.
* Stereo analog audio goes to the board's RCA jacks (pins 52 left and 53 right, 1-bit sigma-delta DACs). HDMI audio still works.
* The board's USER button (and the Tang's S1) restarts SNESTang and returns to the menu.
* LED0 lights while the SD card is being read or written, and LED1 lights once a ROM is loaded.
* Controllers: two SNES pads, plus DualShock2 port 1 (pins 17-20). DualShock2 port 2 isn't available because its pins are used by the audio and the USER button.
* The board's SD socket is read on pin 54 (also EXT header pin 12), as v1.1 wires it. Pins 71, 75 and 86 are not used: they are also wired to the Tang's BL616.
* **v1.0 boards:** without the one-wire fix in the [UzeTang Board README](https://github.com/danboid/UzeTang/tree/main/PCB#v10-boards), the board's SD socket doesn't work with this build (use the Tang's micro SD slot), and the Tang has to come off the board to be flashed. With the fix, a v1.0 board works like v1.1.

To set it up, flash the ready-made bitstream and the menu firmware in [release/uzetang](release/uzetang): its README has step-by-step instructions for openFPGALoader (Linux) and Gowin Programmer (Windows). In short:

1. Program `release/uzetang/snestang_uzetang.fs` to the Tang Nano 20K's flash: `openFPGALoader -b tangnano20k -f release/uzetang/snestang_uzetang.fs`.
2. Program `release/uzetang/firmware.bin` (the SNESTang 0.9 menu firmware) to address `0x500000` of the flash: `openFPGALoader -b tangnano20k --external-flash -o 0x500000 release/uzetang/firmware.bin`.
3. Put your .sfc / .smc ROMs on an SD card (FAT32 or exFAT) and insert it in either slot.

To build the bitstream yourself, use the Gowin IDE: `gw_sh build.tcl uzetang` gives `impl/pnr/snestang_uzetang.fs`.

#### Open-source build (doesn't work)

`syn/oss_build.sh` builds the `uzetang` target with open-source tools only (yosys with the slang SystemVerilog frontend, nextpnr-himbaechel and apicula), but **the bitstream it makes doesn't work: games show grey bars or a black screen while their sound plays.** The undriven `PAL` input lets yosys remove the PPU's whole pixel pipeline (the Gowin IDE ties undriven nets to 0), which is the only reason the design seems to fit. With the pixel pipeline kept, the design needs about 107% of the GW2AR-18's LUTs under yosys even without the DSP-1 chip, so nextpnr can't place it. The Gowin IDE fits the whole design, DSP-1 included. [release/uzetang/README.md](release/uzetang/README.md#why-theres-no-open-source-build) explains this in more detail.

## Usage

Basic operations
* .SFC and .SMC roms should be automatically recognized.
* SELECT-RIGHT BUTTON to open OSD.

Backup SRAM support
* Many SNES gamepaks include battery-backed SRAM chips to store game saves, for example Super Mario World. Since 0.5, SNESTang supports fully-automatic backup and restore of BSRAM content, with no interruption to the game play.
* The function is by default turned off. To use it, first enable it in options. Then launch a game with BSRAM support. Every 10 seconds, SNESTang will check if there's new BSRAM content, and if yes saves it into `/saves/<rom_name>.srm`. BSRAM is also automatically restored at game launch if the corresponding .srm file exists, and BSRAM function is on.
* [List of games](https://www.dkoldies.com/blog/complete-list-of-snes-games-with-save-batteries/) with save batteries.

Core Switching
* If you create a /cores directory in your SD card and put the relevant .bin files of SNESTang and [NESTang](https://github.com/nand2mario/nestang) there, you will be able to switch between the two cores without connecting the board to your PC. Just choose "Select core" in the main menu and follow the instructions.

## Development

[Building TangCore from the source](https://nand2mario.github.io/tangcore/dev-guide/building/)

Read the updated [design notes](doc/design.md) to understand the code or to add features.

You can also simulate the code with [our verilator harness](verilator). `src/test_loader.v` specifies which rom is used by the simulation. Then `make sim` will start a SDL-based graphical simulation.

Upcoming feature that I may work on,

* [SNAC](https://boogermann.github.io/Bible_MiSTer/hardware/io-board/#serial-io) native controller adapter support.


## Special Thanks

* [SNES_FPGA](https://github.com/gyurco/SNES_FPGA) by Sergiy Dvodnenko (srg320) and gyurco. SNESTang is a port of this core for MiSTer and MIST.
* [hdl-util/hdmi](https://github.com/hdl-util/hdmi) by Sameer Puri.

nand2mario (`nand2mario at outlook.com`)

Since 2024.1
