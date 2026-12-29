"""Draws the Paprika app icon: a green paprika babura (bell pepper) on a dark rounded tile.

Drawn on a 32x32 pixel grid and scaled up without smoothing.
Writes icon.png (256x256, the Godot project icon) and
tools/title/paprika_icon_512.png (the app menu icon).
"""
from PIL import Image, ImageDraw

INK = (17, 17, 29, 255)
TILE = (41, 37, 59, 255)
RIM = (245, 195, 76, 255)
BODY = (86, 172, 58, 255)
BODY_DARK = (40, 112, 40, 255)
BODY_LIGHT = (150, 214, 92, 255)
SHINE = (226, 248, 196, 255)
STEM = (138, 120, 54, 255)
STEM_DARK = (88, 72, 36, 255)

g = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(g)
d.rounded_rectangle((0, 0, 31, 31), radius=6, fill=RIM)
d.rounded_rectangle((1, 1, 30, 30), radius=5, fill=TILE)

# Bell pepper: three lobes side by side, each a rounded column, with a
# green cap and a short stem on top.
lobes = [(6, 13, 9, 25), (12, 19, 8, 26), (18, 25, 9, 25)]
for left, right, top, bottom in lobes:
    d.rounded_rectangle((left - 1, top - 1, right + 1, bottom + 1), radius=3, fill=INK)
for i, (left, right, top, bottom) in enumerate(lobes):
    d.rounded_rectangle((left, top, right, bottom), radius=3, fill=BODY_DARK if i != 1 else BODY)
    if i != 1:
        d.rounded_rectangle((left + 1, top, right - 1, bottom - 1), radius=3, fill=BODY)
# Shadow on the right side of each lobe, light on the left.
for left, right, top, bottom in lobes:
    d.line((right - 1, top + 2, right - 1, bottom - 2), fill=BODY_DARK)
    d.line((left + 1, top + 3, left + 1, bottom - 3), fill=BODY_LIGHT)
# Grooves between the lobes.
d.line((12, 11, 12, 24), fill=BODY_DARK)
d.line((19, 11, 19, 24), fill=BODY_DARK)
# Shine on the middle lobe.
d.line((14, 11, 14, 15), fill=SHINE)
d.point((14, 17), fill=SHINE)
# Green cap and stem.
d.rounded_rectangle((10, 6, 21, 9), radius=1, fill=INK)
d.line((11, 7, 20, 7), fill=STEM)
d.line((11, 8, 20, 8), fill=STEM_DARK)
d.point((10, 9), fill=STEM_DARK)
d.point((21, 9), fill=STEM_DARK)
d.rectangle((14, 2, 17, 6), fill=INK)
d.line((15, 3, 15, 6), fill=STEM)
d.line((16, 3, 16, 6), fill=STEM_DARK)
d.line((16, 2, 18, 2), fill=STEM)

g.resize((256, 256), Image.NEAREST).save("icon.png")
g.resize((512, 512), Image.NEAREST).save("tools/title/paprika_icon_512.png")
