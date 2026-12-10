#!/usr/bin/env python3
"""gowin_pack wrapper for the open-source build (apicula 0.32).

The SNES pad data inputs (pins 25 and 30) share I/O bank 5 with the HDMI pins.
apicula leaves their CLAMP=PCI fuse off where the Gowin IDE turns it on for an
LVCMOS33 input; this sets it as the Gowin IDE does (same fuses as UzeTang's
tools/gowin_pack_bank33.py). The input-standard fuses already match.

Usage: gowin_pack_pads.py <normal gowin_pack args>
"""
import sys
import apycula.gowin_pack as gp

PAD_INPUT_FUSES = {
    (54, 5):  {(25, 27): 1, (26, 28): 0},     # IOBA, pin 25 (joy1_data)
    (54, 13): {(25, 31): 1, (26, 30): 0},     # IOBB, pin 30 (joy2_data)
}

_orig = gp.chipdb.fuse_bitmap
def fuse_bitmap(db, tilemap, *a, **k):
    for tile, fuses in PAD_INPUT_FUSES.items():
        for (fr, fc), v in fuses.items():
            tilemap[tile][fr][fc] = v
    return _orig(db, tilemap, *a, **k)
gp.chipdb.fuse_bitmap = fuse_bitmap

sys.argv = ["gowin_pack"] + sys.argv[1:]
gp.main()
