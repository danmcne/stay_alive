"""Draw the clothing: what the character looks like in each garment, and the garments' icons.

Writes mods/sa_clothing/textures. The body is Minetest Game's character
(mods/mtg/player_api/models/character.png, by Jordach, CC BY-SA 3.0) with its clothes
painted out; each garment is a layer over it, on the same map (64 by 32: the head at
0,0; its outer layer at 32,0; a leg at 0,16; the trunk at 16,16; an arm at 40,16).
All of it is CC BY-SA 3.0, as the character is.

Run (needs Pillow):  python3 tools/draw_clothing.py
"""

import pathlib
import random

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "mods" / "sa_clothing" / "textures"
SKIN = (226, 188, 158)


def shade(colour, by):
    return tuple(max(0, min(255, round(c * by))) for c in colour) + (255,)


def paint(im, box, colour, rng, weave=None):
    """Fill x0, y0, x1, y1 (ends left out) with a colour, uneven as cloth is."""
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        for x in range(x0, x1):
            by = rng.uniform(0.93, 1.05)
            if weave:
                by *= weave(x, y)
            im.putpixel((x, y), shade(colour, by))


# The map's boxes. Arms and legs: the sides are 16 wide, 12 high from y = 20.
def trunk(top=20, end=32):
    return ([(20, 16, 28, 20)] if top == 20 else []) + [(16, top, 40, end)]


def arms(end):
    return [(44, 16, 48, 20), (40, 20, 56, end)]


def legs(top, end):
    return ([(4, 16, 8, 20)] if top == 20 else []) + [(0, top, 16, end)]


HANDS = [(48, 16, 52, 20), (40, 30, 56, 32)]
FEET = [(8, 16, 12, 20), (0, 30, 16, 32)]
HIPS = [(28, 16, 36, 20), (16, 30, 40, 32)]
COLLAR = [(0, 15, 9, 16), (15, 15, 32, 16)]


def knit(x, y):
    return 0.86 if (x + y) % 2 else 1.06


def quilt(x, y):
    return 0.72 if y % 3 == 1 else 1.05


def denim(x, y):
    return 0.85 if x % 4 == 0 else 1.02


GARMENTS = {
    "tshirt": ((214, 214, 206), trunk(20, 31) + arms(24), None),
    "turtleneck": ((62, 66, 74), trunk(20, 31) + arms(30) + COLLAR, None),
    "long_shirt": ((120, 142, 98), trunk(20, 31) + arms(30), None),
    "jeans": ((52, 74, 118), legs(20, 30) + HIPS, denim),
    "ski_trousers": ((40, 44, 52), legs(20, 31) + HIPS + [(16, 29, 40, 30)], None),
    "trainers": ((205, 205, 210), FEET, None),
    "sports_shoes": ((70, 74, 84), FEET + [(0, 29, 16, 30)], None),
    "jumper": ((140, 58, 48), trunk() + arms(30), knit),
    "down_jacket": ((196, 98, 32), trunk() + arms(30) + [(40, 0, 48, 8), (32, 8, 40, 16), (48, 8, 64, 16),
                    (40, 8, 48, 9), (40, 9, 41, 16), (47, 9, 48, 16)], quilt),
    "gloves": ((34, 34, 38), HANDS, None),
    "poncho": ((88, 104, 62), trunk() + arms(28) + legs(20, 23), None),
}


def body():
    im = Image.open(ROOT / "mods/mtg/player_api/models/character.png").convert("RGBA")
    rng = random.Random(1)
    for box in trunk() + arms(32) + legs(20, 32) + HANDS + FEET + HIPS:
        paint(im, box, SKIN, rng)
    for box in trunk(20, 30):            # a plain vest
        paint(im, box, (196, 198, 200), rng)
    for box in HIPS + legs(20, 24):      # and shorts
        paint(im, box, (84, 88, 98), rng)
    return im


# Icons, 16 by 16: # cloth, . a darker edge or fold.
TEE = """
................
...###....###...
..#####..#####..
.##############.
################
###.########.###
.#..########..#.
....########....
....########....
....########....
....########....
....########....
....########....
....########....
....########....
................"""
LONG = """
................
.....##..##.....
...##########...
..############..
..############..
.##.########.##.
.##.########.##.
.##.########.##.
.##.########.##.
.##.########.##.
.##.########.##.
.##.########.##.
.##.########.##.
....########....
....########....
................"""
HIGH = LONG.replace(".....##..##.....", ".....######.....")
HOOD = LONG.replace("................\n.....##..##.....", ".....######.....\n....###..###....", 1)
LEGS = """
................
...##########...
...##########...
...##########...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
...####..####...
................"""
SHOE = """
................
................
................
................
..####..........
..#####.........
..######........
..#########.....
..############..
..#############.
..#############.
..#############.
................
................
................
................"""
GLOVE = """
................
.....#.#.#......
....##.#.##.....
....##.#.##.#...
....##.#.##.#...
....########....
..#.########....
..##########....
..##########....
...#########....
....########....
.....######.....
.....######.....
.....######.....
.....######.....
................"""
PONCHO = """
................
......####......
.....######.....
....########....
...##########...
..############..
..############..
.##############.
.##############.
################
################
################
.##############.
...##########...
.....######.....
................"""
ICONS = {"tshirt": TEE, "turtleneck": HIGH, "long_shirt": LONG, "jumper": LONG, "down_jacket": HOOD,
         "jeans": LEGS, "ski_trousers": LEGS, "trainers": SHOE, "sports_shoes": SHOE, "gloves": GLOVE,
         "poncho": PONCHO}


def icon(name):
    colour, _, weave = GARMENTS[name]
    rows = ICONS[name].strip("\n").split("\n")
    assert len(rows) == 16 and all(len(r) == 16 for r in rows), name
    im, rng = Image.new("RGBA", (16, 16)), random.Random(name)

    def cloth(x, y):
        return 0 <= x < 16 and 0 <= y < 16 and rows[y][x] == "#"
    for y in range(16):
        for x in range(16):
            if cloth(x, y):
                edge = not all(cloth(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                by = rng.uniform(0.95, 1.05) * (0.68 if edge else 1) * (weave(x, y) if weave else 1)
                im.putpixel((x, y), shade(colour, by))
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    body().save(OUT / "sa_clothing_body.png")
    for name, (colour, boxes, weave) in GARMENTS.items():
        im, rng = Image.new("RGBA", (64, 32)), random.Random(name)
        for box in boxes:
            paint(im, box, colour, rng, weave)
        im.save(OUT / f"sa_clothing_worn_{name}.png")
        icon(name).save(OUT / f"sa_clothing_{name}.png")
    print(f"wrote {2 * len(GARMENTS) + 1} pictures to {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
