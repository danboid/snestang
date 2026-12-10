// SNESTang build for the UzeTang Board (Tang Nano 20K carrier, https://github.com/danboid/UzeTang)
// The same bitstream also runs on a bare Tang Nano 20K.
//
// - ROMs are loaded from SD by the PicoRV32 iosys (as SNESTang 0.9), not the BL616.
//   It reads the Tang's micro SD slot and the board's full-size SD socket.
// - Stereo analog audio on pins 52 (L) / 53 (R) for the board's RCA jacks.
// - The board's RESET (pin 71) and USER (pin 72) buttons, or the Tang's S1, restart to the menu.
// - DualShock2 port 2 is left out: its pins (52, 53, 71, 72) are used by the
//   audio outputs and the board's buttons. DS2 port 1 (pins 17-20) is kept.

`define CONFIG_V

`define PLL_R
`define SDRAM_3CH
`define CHIP_DSPn
// `define CHIP_GSU

`define CONTROLLER_DS2
`define CONTROLLER_SNES
`define DS2_ONE_PORT        // only DS2 port 1

`define SD_BOARD_SLOT       // second SD socket on the UzeTang Board
`define AUDIO_DAC           // 1-bit sigma-delta DACs for the RCA jacks
`define RESET_BUTTON        // btn_reset, btn_user (and s0) restart the core
`define LED_WIDTH 2         // only LED0 / LED1: LED2-5 share pins with DS2 port 1

// `define DISABLE_SNES
// `define DISABLE_SMP

package configPackage;

localparam SDRAM_DATA_WIDTH = 32;
localparam SDRAM_ROW_WIDTH = 11;

endpackage
