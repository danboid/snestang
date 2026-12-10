#!/bin/sh
# Open-source build of SNESTang for the UzeTang Board / Tang Nano 20K:
# yosys (with the slang SystemVerilog frontend) + nextpnr-himbaechel + apicula.
#
#   pip install yowasp-yosys yowasp-nextpnr-himbaechel-gowin apycula
#   sh syn/oss_build.sh            # -> syn/out/snestang_uzetang_oss.fs
#
# The Gowin IDE build (gw_sh build.tcl uzetang) remains the reference build.
# Under yosys the full design needs ~97% of the GW2AR-18's LUTs, which nextpnr
# cannot place, so this build leaves out the DSP-1 chip (DSP-1 games such as
# Super Mario Kart and Pilotwings won't run). Everything else is the same.
#
# Tools default to the YoWASP packages; override with YOSYS=, NEXTPNR=, GOWIN_PACK=.
# SEED=n passes a placement seed to nextpnr.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$HERE/..
OUT=$HERE/out
DEV=uzetang
YOSYS=${YOSYS:-yowasp-yosys}
NEXTPNR=${NEXTPNR:-yowasp-nextpnr-himbaechel-gowin}
GOWIN_PACK=${GOWIN_PACK:-python3 $HERE/gowin_pack_pads.py}
mkdir -p "$OUT"
cd "$OUT"

# 1. sources: patched copy (see oss_prep.py) and file list from build.tcl
FILES=$(python3 "$HERE/oss_prep.py" "$REPO" src $DEV --no-dspn)
INC="-I src -I src/spc700 -I src/65C816 -I src/iosys -I src/hdmi2 -I src/chip/DSP"

# 2. synthesis
$YOSYS -q -l yosys.log -p "
  read_slang --single-unit --empty-blackboxes --no-synthesis-define --allow-use-before-declare -j 1 \
    $INC --top snestang_top $HERE/gowin_stubs.v $FILES;
  hierarchy -top snestang_top;
  delete rPLL CLKDIV OSER10 TLVDS_OBUF ELVDS_OBUF DPB;
  synth_gowin -top snestang_top -family gw2a -nowidelut -json snestang_$DEV.json"
grep -A40 "Printing statistics" yosys.log | grep -E "LUT[1-4]$|ALU$|RAM16SDP4$" || true

# 3. constraints: nextpnr wants both pins of a differential pair, and the HDMI
#    pins' BANK_VCCIO=3.3 conflicts with apicula's LVDS25 standard for them
#    (the bank still ends up at 3.3 V from its other outputs)
sed -E 's/IO_LOC "([a-z_]+)_p(\[[0-9]\])?" ([0-9]+),([0-9]+);/IO_LOC "\1_p\2" \3;\nIO_LOC "\1_n\2" \4;/' \
    "$REPO/src/boards/$DEV.cst" | sed -E '/IO_PORT "tmds_/s/ BANK_VCCIO=3.3//' > ${DEV}_oss.cst

# 4. place and route (takes 20-30 minutes under YoWASP)
$NEXTPNR --json snestang_$DEV.json --write snestang_${DEV}_pnr.json \
    --device GW2AR-LV18QN88C8/I7 --vopt family=GW2A-18C --vopt cst=${DEV}_oss.cst \
    --freq 27 ${SEED:+--seed $SEED} --report report.json > nextpnr.log 2>&1 || true
grep -E "LUT4:|Max frequency|ERROR" nextpnr.log || true
if ! grep -q "Program finished normally" nextpnr.log; then echo "nextpnr failed, see $OUT/nextpnr.log"; exit 1; fi

# 5. bitstream (gowin_pack_pads.py: gowin_pack with the SNES pad inputs set as the Gowin IDE sets them)
$GOWIN_PACK -d GW2A-18C -o snestang_${DEV}_oss.fs snestang_${DEV}_pnr.json
echo "bitstream: $OUT/snestang_${DEV}_oss.fs"
