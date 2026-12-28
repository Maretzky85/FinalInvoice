#!/usr/bin/env python3
"""Makes fonts/InvoiceTitle.ttf: tools/Bangers-Regular.ttf with a foot under the 1, because its 1 and 7 look the same. Needs fonttools.
The licence (fonts/OFL-Bangers.txt) allows changes; the result keeps the licence and gets its own name."""
import os
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "fonts"))
f = TTFont("../tools/Bangers-Regular.ttf")
name = f.getBestCmap()[ord("1")]
g = f["glyf"][name]
assert g.numberOfContours == 1
stem = [p for p in g.coordinates]
SHIFT = 62                                   # room for the foot on the left
top = [(x + SHIFT, y) for x, y in stem if y > 180]          # flag and stem, without the old lower end
left, right = top[0], top[-1]                # where the stem meets the foot
lean = 0.19                                  # the letters lean to the right and are cut a little crooked
def at(p, y): return (round(p[0] + (y - p[1]) * lean), y)
foot = [at(right, 122), (right[0] + 74, 140), (right[0] + 50, 22), (left[0] - 112, 2), (left[0] - 88, 106), at(left, 112)]
pts = top + foot
g.coordinates = GlyphCoordinates(pts)
g.flags = bytearray([1] * len(pts))
g.endPtsOfContours = [len(pts) - 1]
g.program.fromBytecode(b"")                  # hints were made for the old shape
g.recalcBounds(f["glyf"])
f["hmtx"][name] = (f["hmtx"][name][0] + 112, g.xMin)
for n in f["name"].names:
    if n.nameID in (1, 3, 4, 6, 16): n.string = {6: "InvoiceTitle-Regular", 3: "InvoiceTitle-Regular;from Bangers 2.100"}.get(n.nameID, "Invoice Title")
f.save("InvoiceTitle.ttf")
