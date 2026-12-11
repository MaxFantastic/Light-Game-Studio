"""Render the AIMFORGE application icon from the same geometry as icon.svg."""

from pathlib import Path

from PIL import Image, ImageDraw

SCALE = 8
SIZE = 128 * SCALE
ORANGE = (255, 106, 26, 255)
CYAN = (56, 232, 255, 255)
WHITE = (233, 240, 247, 255)
DARK = (7, 13, 20, 255)


def s(value: float) -> int:
    return round(value * SCALE)


image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)

# Rounded dark tile.
draw.rounded_rectangle((0, 0, SIZE - 1, SIZE - 1), radius=s(20), fill=DARK)

# Orange corner brackets.
stroke = s(4)
bracket = [
    ((12, 34), (12, 12), (34, 12)),
    ((94, 12), (116, 12), (116, 34)),
    ((116, 94), (116, 116), (94, 116)),
    ((34, 116), (12, 116), (12, 94)),
]
for points in bracket:
    draw.line([(s(x), s(y)) for x, y in points], fill=ORANGE, width=stroke, joint="curve")

# Outer reticle ring.
ring_box = (s(34), s(34), s(94), s(94))
draw.ellipse(ring_box, outline=(233, 240, 247, 217), width=s(2))

# Reticle arms.
draw.line((s(64), s(30), s(64), s(48)), fill=WHITE, width=s(3))
draw.line((s(64), s(80), s(64), s(98)), fill=WHITE, width=s(3))
draw.line((s(30), s(64), s(48), s(64)), fill=WHITE, width=s(3))
draw.line((s(80), s(64), s(98), s(64)), fill=WHITE, width=s(3))

# Focus dot.
draw.ellipse((s(59.5), s(59.5), s(68.5), s(68.5)), fill=ORANGE)

# Cyan telemetry ticks.
draw.line((s(24), s(100), s(42), s(100)), fill=(56, 232, 255, 179), width=s(2))
draw.line((s(86), s(100), s(104), s(100)), fill=(56, 232, 255, 179), width=s(2))

out = Path(__file__).resolve().parents[1] / "icon.ico"
image.save(
    out,
    format="ICO",
    sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    bitmap_format="bmp",
)
print(out)
