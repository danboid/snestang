// Black-box declarations of the Gowin primitives SNESTang instantiates, for
// the open-source build (read_slang --empty-blackboxes). String parameters are
// typed `string` so they reach nextpnr / apicula as strings, not ASCII bits.
(* blackbox *) module rPLL #(
    parameter string FCLKIN = "100.0", parameter string DEVICE = "GW2A-18",
    parameter string DYN_IDIV_SEL = "false", parameter integer IDIV_SEL = 0,
    parameter string DYN_FBDIV_SEL = "false", parameter integer FBDIV_SEL = 0,
    parameter string DYN_ODIV_SEL = "false", parameter integer ODIV_SEL = 8,
    parameter string PSDA_SEL = "0000", parameter string DYN_DA_EN = "false",
    parameter string DUTYDA_SEL = "1000",
    parameter CLKOUT_FT_DIR = 1'b1, parameter CLKOUTP_FT_DIR = 1'b1,
    parameter integer CLKOUT_DLY_STEP = 0, parameter integer CLKOUTP_DLY_STEP = 0,
    parameter string CLKFB_SEL = "internal",
    parameter string CLKOUT_BYPASS = "false", parameter string CLKOUTP_BYPASS = "false",
    parameter string CLKOUTD_BYPASS = "false", parameter integer DYN_SDIV_SEL = 2,
    parameter string CLKOUTD_SRC = "CLKOUT", parameter string CLKOUTD3_SRC = "CLKOUT"
) (output CLKOUT, output LOCK, output CLKOUTP, output CLKOUTD, output CLKOUTD3,
   input RESET, input RESET_P, input CLKIN, input CLKFB,
   input [5:0] FBDSEL, input [5:0] IDSEL, input [5:0] ODSEL, input [3:0] PSDA, input [3:0] DUTYDA, input [3:0] FDLY);
endmodule

// DIV_MODE stays untyped: SNESTang passes the integer 5, which apicula accepts
(* blackbox *) module CLKDIV #(parameter DIV_MODE = "2", parameter string GSREN = "false")
    (output CLKOUT, input HCLKIN, input RESETN, input CALIB);
endmodule

(* blackbox *) module OSER10 #(parameter string GSREN = "false", parameter string LSREN = "true")
    (output Q, input D0, D1, D2, D3, D4, D5, D6, D7, D8, D9, input PCLK, input FCLK, input RESET);
endmodule

(* blackbox *) module TLVDS_OBUF (output O, output OB, input I); endmodule
(* blackbox *) module ELVDS_OBUF (output O, output OB, input I); endmodule

(* blackbox *) module DPB #(
    parameter READ_MODE0 = 1'b0, parameter READ_MODE1 = 1'b0,
    parameter WRITE_MODE0 = 2'b00, parameter WRITE_MODE1 = 2'b00,
    parameter integer BIT_WIDTH_0 = 16, parameter integer BIT_WIDTH_1 = 16,
    parameter BLK_SEL_0 = 3'b000, parameter BLK_SEL_1 = 3'b000,
    parameter string RESET_MODE = "SYNC",
    parameter [255:0] INIT_RAM_00 = 256'h0, INIT_RAM_01 = 256'h0, INIT_RAM_02 = 256'h0, INIT_RAM_03 = 256'h0,
    INIT_RAM_04 = 256'h0, INIT_RAM_05 = 256'h0, INIT_RAM_06 = 256'h0, INIT_RAM_07 = 256'h0,
    INIT_RAM_08 = 256'h0, INIT_RAM_09 = 256'h0, INIT_RAM_0A = 256'h0, INIT_RAM_0B = 256'h0,
    INIT_RAM_0C = 256'h0, INIT_RAM_0D = 256'h0, INIT_RAM_0E = 256'h0, INIT_RAM_0F = 256'h0,
    INIT_RAM_10 = 256'h0, INIT_RAM_11 = 256'h0, INIT_RAM_12 = 256'h0, INIT_RAM_13 = 256'h0,
    INIT_RAM_14 = 256'h0, INIT_RAM_15 = 256'h0, INIT_RAM_16 = 256'h0, INIT_RAM_17 = 256'h0,
    INIT_RAM_18 = 256'h0, INIT_RAM_19 = 256'h0, INIT_RAM_1A = 256'h0, INIT_RAM_1B = 256'h0,
    INIT_RAM_1C = 256'h0, INIT_RAM_1D = 256'h0, INIT_RAM_1E = 256'h0, INIT_RAM_1F = 256'h0,
    INIT_RAM_20 = 256'h0, INIT_RAM_21 = 256'h0, INIT_RAM_22 = 256'h0, INIT_RAM_23 = 256'h0,
    INIT_RAM_24 = 256'h0, INIT_RAM_25 = 256'h0, INIT_RAM_26 = 256'h0, INIT_RAM_27 = 256'h0,
    INIT_RAM_28 = 256'h0, INIT_RAM_29 = 256'h0, INIT_RAM_2A = 256'h0, INIT_RAM_2B = 256'h0,
    INIT_RAM_2C = 256'h0, INIT_RAM_2D = 256'h0, INIT_RAM_2E = 256'h0, INIT_RAM_2F = 256'h0,
    INIT_RAM_30 = 256'h0, INIT_RAM_31 = 256'h0, INIT_RAM_32 = 256'h0, INIT_RAM_33 = 256'h0,
    INIT_RAM_34 = 256'h0, INIT_RAM_35 = 256'h0, INIT_RAM_36 = 256'h0, INIT_RAM_37 = 256'h0,
    INIT_RAM_38 = 256'h0, INIT_RAM_39 = 256'h0, INIT_RAM_3A = 256'h0, INIT_RAM_3B = 256'h0,
    INIT_RAM_3C = 256'h0, INIT_RAM_3D = 256'h0, INIT_RAM_3E = 256'h0, INIT_RAM_3F = 256'h0
) (output [15:0] DOA, output [15:0] DOB, input CLKA, input OCEA, input CEA, input RESETA, input WREA,
   input CLKB, input OCEB, input CEB, input RESETB, input WREB,
   input [13:0] ADA, input [13:0] ADB, input [15:0] DIA, input [15:0] DIB, input [2:0] BLKSELA, input [2:0] BLKSELB);
endmodule
