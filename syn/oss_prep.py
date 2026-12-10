#!/usr/bin/env python3
"""Prepare SNESTang sources for the open-source (yosys-slang + nextpnr + apicula) build.

Copies src/ into a build directory and patches, in the copy only, the
constructs that the Gowin compiler accepts but yosys-slang does not, plus two
microcode ROM rewrites (same behaviour) that let yosys use block RAM for them.
Prints the source file list for the given build.tcl device.

usage: oss_prep.py <repo dir> <build src dir> <device> [--no-dspn]
"""
import os, re, shutil, sys
repo, dst, dev = sys.argv[1], sys.argv[2], sys.argv[3]
src = os.path.join(repo, 'src')
shutil.rmtree(dst, ignore_errors=True)
shutil.copytree(src, dst, symlinks=True)
os.symlink('SNES.v', f'{dst}/snes.v')          # build.tcl paths are written for Windows
os.symlink('DSP', f'{dst}/chip/dsp')

def patch(path, pairs, count=None):
    p = f'{dst}/{path}'; s = open(p).read()
    for a, b in pairs:
        n = s.count(a) if not hasattr(a, 'pattern') else len(a.findall(s))
        if n == 0: sys.exit(f'prep: pattern not found in {path}: {a!r}')
        s = a.sub(b, s) if hasattr(a, 'pattern') else s.replace(a, b)
    open(p, 'w').write(s)

# apicula only allows true LVDS buffers on the HDMI pins
patch('snes2hdmi_nano.v', [('ELVDS_OBUF', 'TLVDS_OBUF')])
# old-style sensitivity lists that include arrays -> @*
patch('chip/DSP/DSPn.v', [('always @(OP_ALU, P, Q, ALU_R, FLAGS, OP_A)', 'always @*'),
                          ('always @(K, L)', 'always @*')])
# mixed blocking / non-blocking assignments to the same variable
patch('hdmi2/hdmi.sv', [(re.compile(r'(?m)^(\s+)control_data = 6\'d0;'), r"\1control_data <= 6'd0;")])
patch('hdmi2/packet_picker.sv', [(
'''        frame_counter = frame_counter + 8'd4;
        if (frame_counter >= 8'd192)
            frame_counter = frame_counter - 8'd192;''',
'''        if (frame_counter + 8'd4 >= 8'd192)
            frame_counter <= frame_counter + 8'd4 - 8'd192;
        else
            frame_counter <= frame_counter + 8'd4;''')])
patch('iosys/iosys_picorv32.v', [(re.compile(r'(?m)^(\s+)flash_addr = \{21\{1\'b1\}\};'), r"\1flash_addr <= {21{1'b1}};")])

# Functions without `automatic` have static locals in SystemVerilog; slang
# turns those into registers when a function is called from clocked blocks
# (PPU FlipPlane, DSP CLAMP16). The Gowin compiler treats them as plain
# combinational functions, so make them automatic.
for root, _, files in os.walk(dst):
    for f in files:
        if f.endswith(('.v', '.sv', '.vh')):
            p = os.path.join(root, f); s = open(p).read()
            t = re.sub(r'(?m)^(\s*)function\s+(?!automatic\b)', r'\1function automatic ', s)
            if t != s: open(p, 'w').write(t)

# Unconnected inputs: the Gowin compiler ties them to 0, yosys leaves them
# undefined (and may optimise them to 1). Tie the ones that matter to 0.
patch('SNES.v', [('.SYSCLK(), .TURBO()', ".SYSCLK(), .TURBO(1'b0)")])               # CPU turbo mode off
patch('snestang_top.v', [('.DIS_SHORTLINE()', ".DIS_SHORTLINE(1'b0)")])             # PPU short line on

# simulation-only $fdisplay calls -> empty statements
for root, _, files in os.walk(dst):
    for f in files:
        if f.endswith(('.v', '.sv')):
            p = os.path.join(root, f); s = open(p).read()
            t = re.sub(r'\$fdisplay\s*\(.*?\)\s*;', ';', s)
            if t != s: open(p, 'w').write(t)

# `reg x = expr;` inside an always block: Gowin evaluates it every time (as
# intended); in SystemVerilog it is a one-time static initialiser. Split it
# into a declaration and an assignment.
def split_block_inits(path):
    p = f'{dst}/{path}'; lines = open(p).read().split('\n'); out = []; i = 0
    while i < len(lines):
        m = re.match(r'^(\s+)reg\s+(\[[^\]]+\]\s*)?(\w+)\s*=\s*(.+);\s*(//.*)?$', lines[i])
        if not m:
            out.append(lines[i]); i += 1; continue
        decls, assigns = [], []
        while i < len(lines):
            m = re.match(r'^(\s+)reg\s+(\[[^\]]+\]\s*)?(\w+)\s*=\s*(.+);\s*(//.*)?$', lines[i])
            if not m: break
            ind, rng, name, expr = m.group(1), m.group(2) or '', m.group(3), m.group(4)
            decls.append(f'{ind}reg {rng}{name};'); assigns.append(f'{ind}{name} = {expr};'); i += 1
        out += decls + assigns
    open(p, 'w').write('\n'.join(out))
for f in ['iosys/iosys_picorv32.v', 'iosys/simplespimaster.v', 'iosys/spiflash.v', 'snestang_top.v']:
    split_block_inits(f)

# --- Microcode ROMs: same behaviour, written so yosys can put them in block RAM.
# 65C816: the output register has an async reset, which BSRAM can't absorb, so
# yosys built the 2048x52 ROM from LUTs. Use a plain registered read plus an
# async-reset flag that selects the reset value until the first enabled cycle.
patch('65C816/mcode.sv', [(
'''    always @(posedge CLK or negedge RST_N)
    begin
        reg [3:0] STATE2;
        if (~RST_N)
            // MI <= M_TAB[2047];
            MI <= {3'b000, 3'b000, 2'b00, 3'b000, 2'b00, 2'b00, 8'b00000000, 3'b001, 3'b000, 3'b000, 2'b00, 6'b000000, 5'b00000, 2'b00, 3'b000, 2'b11};
        else begin
            STATE2 = STATE - 4'd1;
            if (EN == 1'b1) begin
                // NOTE: the previous code causes LUT to explode
                // When STATE==0, returns M_TAB[2047] = {3'b000, 3'b000, 2'b00, 3'b000, 2'b00, 2'b00, 8'b00000000, 3'b001, 3'b000, 3'b000, 2'b00, 6'b000000, 5'b00000, 2'b00, 3'b000, 2'b11}
                MI <= M_TAB[STATE == 4'b0 ? 11'd2047 : {IR, STATE2[2:0]}];
            end
        end
   end''',
'''    wire [3:0] STATE2 = STATE - 4'd1;
    wire [10:0] mi_addr = STATE == 4'b0 ? 11'd2047 : {IR, STATE2[2:0]};
    logic [51:0] mi_rd;
    reg mi_rst = 1'b1;
    always @(posedge CLK)
        if (EN == 1'b1) mi_rd <= M_TAB[mi_addr];
    always @(posedge CLK or negedge RST_N)
        if (~RST_N) mi_rst <= 1'b1;
        else if (EN == 1'b1) mi_rst <= 1'b0;
    assign MI = mi_rst ? {3'b000, 3'b000, 2'b00, 3'b000, 2'b00, 2'b00, 8'b00000000, 3'b001, 3'b000, 3'b000, 2'b00, 6'b000000, 5'b00000, 2'b00, 3'b000, 2'b11} : mi_rd;''')])
# SPC700: three alternative read addresses became four async read ports.
patch('spc700/mcode.v', [(
'''always @(posedge CLK) begin
    if (~RST_N)
        MI <= MCODE0[0]; // {2'b0, 2'b0, 6'b0, 5'b1, 2'b0, 5'b0, 6'b0, 3'b0};
    else if (EN) begin
		MI <= MCODE0[{IR, STATE[2:0]}];
		if (IR == 8'h9E && STATE[3])		// DIV
			MI <= MCODE0[{9'h1,STATE[1:0]}];
		else if (IR == 8'hCF && STATE[3])	// MUL
			MI <= MCODE0[3];
	end
end''',
'''wire [10:0] mi_addr = ~RST_N ? 11'd0 :
                     (IR == 8'h9E && STATE[3]) ? {9'h1,STATE[1:0]} :   // DIV
                     (IR == 8'hCF && STATE[3]) ? 11'd3 :                // MUL
                     {IR, STATE[2:0]};
always @(posedge CLK)
    if (~RST_N || EN) MI <= MCODE0[mi_addr];''')])

# The full design (with the DSP-1 chip) needs ~97% of the GW2AR-18's LUTs under
# yosys, too many for nextpnr to place. --no-dspn leaves the DSP-1 chip out.
if '--no-dspn' in sys.argv:
    patch(f'boards/{dev}.v', [('\n`define CHIP_DSPn', '\n// `define CHIP_DSPn')])

# File list from build.tcl (Gowin order; packages moved first for slang)
tcl = open(os.path.join(repo, 'build.tcl')).read()
branch = [b for b in re.split(r'\n(?=\} elseif)', tcl.split('error "Unknown device $dev"')[0]) if f'$dev eq "{dev}"' in b][0]
common = tcl.split('error "Unknown device $dev"\n}')[1]
iosys = 'picorv32' if 'set iosys "picorv32"' in branch else 'bl616'
common = re.sub(r'if \{\$iosys eq "picorv32"\} \{(.*?)\} else \{(.*?)\n\}',
                lambda m: m.group(1) if iosys == 'picorv32' else m.group(2), common, flags=re.S)
files = []
for part in (branch, common):
    for m in re.finditer(r'add_file (?:-type (\w+) )?(?:-disable )?"?([^"\s]+)"?', part):
        t, f = m.groups()
        if t in ('cst', 'sdc', 'gao'): continue
        files.append(f.replace('src/', dst.rstrip('/') + '/', 1))
pk = [f for f in files if f.endswith(('common.sv', '_spc700_package.v'))]
files = [files[0]] + pk + [f for f in files[1:] if f not in pk]
print(' '.join(files))
