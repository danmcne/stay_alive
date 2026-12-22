"""Derive each garment's insulation, part by part, and write mods/sa_clothing/garments.lua.

The starting kits are ensembles whose insulation was measured, part by part, on a
female-shaped thermal manikin with sixteen segments: J. Lee, H. Zhang and E. Arens,
"Typical clothing ensemble insulation levels for sixteen body parts", CLIMA 2013
(https://escholarship.org/uc/item/18f0r375), as tabulated in pythermalcomfort's JOS-3
parameters (`local_clo_typical_ensembles`).

Garments were not measured alone. Each is the difference between measured ensembles,
on the parts it covers, so that a kit's garments add up to its ensemble; layers are
taken to add, part by part (a simplification: a layer worn under another traps
different air than alone). What belongs to which garment where two meet (the hips,
above all) is a choice, given in GARMENTS below.

The model has two segments, so what is worn is combined into one insulation for the
core (head, neck, chest, back, pelvis) and one for the limbs. Heat flows through each
part in parallel, and through each part's clothing and air layer in series:
    K = sum(A_i / (0.155 I_i + R_a / f_cl(I_i)))
with JOS-3's clothing area factor for f_cl and R_a for still air (h_c 3.0 and h_r
4.7 W/(m2 K)). The segment's insulation is the I that gives the same K in the
model's own form, 0.155 I + R_a / (1 + 0.15 I). The game does the same sum for
whatever is worn (mods/sa_clothing/insulation.lua); mods/sa_check compares the two.

Checks, asserted: no garment has less than no insulation on any part; each kit's
garments give back its measured whole-body value within 10%, and its core and limbs
within 5%.

Run:  .venv/bin/python tools/derive_clothing.py
"""

import pathlib
import warnings

import numpy as np

warnings.filterwarnings("ignore")

import pythermalcomfort
from pythermalcomfort.jos3_functions import construction as C
from pythermalcomfort.jos3_functions.parameters import Default, local_clo_typical_ensembles
from pythermalcomfort.jos3_functions.thermoregulation import clo_area_factor
from pythermalcomfort.classes_return import JOS3BodyParts

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "mods" / "sa_clothing" / "garments.lua"

# The kits: (ensemble as measured, the garments that make it up).
JEANS = "bra+panty, T-shirt, jeans, socks, sneakers"
JUMPER = "bra+panty, T-shirt, long sleeve shirts, jeans, sports jumper, socks, sneakers"
DOWN = "bra+panty, turtle neck, goose down-with hood{}, ski pants, sports socks, sports shoes"
ENSEMBLES = {
    "unprepared": (JEANS, ["tshirt", "jeans", "trainers"]),
    "partly": (JUMPER, ["tshirt", "long_shirt", "jumper", "jeans", "trainers"]),
    "prepared": (DOWN.format(" and gloves"),
                 ["turtleneck", "down_jacket", "ski_trousers", "gloves", "sports_shoes"]),
}
CORE, LIMBS, ALL = range(0, 5), range(5, 17), range(0, 17)
R_A = 1 / (3.0 + 4.7)   # m2 K/W, still air
TOLERANCE = 0.10

PARTS = list(JOS3BodyParts.get_attribute_names())   # JOS-3's segment order, as BSA
assert PARTS[:5] == ["head", "neck", "chest", "back", "pelvis"], PARTS
BSA = np.asarray(C.local_bsa(Default.height, Default.weight, Default.bsa_equation))


def combined(local, parts):
    """The model's insulation (clo) with the same conductance as these parts."""
    a = BSA[list(parts)]
    i = np.asarray(local)[list(parts)]
    target = a.sum() / (a / (0.155 * i + R_A / clo_area_factor(i))).sum()
    lo, hi = 0.0, 20.0
    for _ in range(80):
        mid = (lo + hi) / 2
        if 0.155 * mid + R_A / (1 + 0.15 * mid) < target:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def measured(name):
    e = local_clo_typical_ensembles[name]
    return np.array([getattr(e["local_body_part"], k) for k in PARTS])


def on(local, *names):
    """`local` on the parts whose names contain any of `names`, nothing elsewhere."""
    return np.array([v if any(n in p for n in names) else 0.0 for p, v in zip(PARTS, local)])


def garments():
    under = measured("bra+panty")
    jeans, jumper = measured(JEANS), measured(JUMPER)
    shirt = measured("bra+panty, long sleeve shirts, jeans, socks, sneakers")
    turtle = measured("bra+panty, turtleneck, wool skirt, socks, formal shoes")
    down, gloved = measured(DOWN.format("")), measured(DOWN.format(" and gloves"))
    ski = measured("bra+panty, turtle neck, ski-jumper, skin pants, sports socks, sports shoes")
    top, legs = ("neck", "chest", "back", "shoulder", "arm"), ("pelvis", "thigh", "leg")
    g = {
        "tshirt": on(jeans - under, *top),
        "jeans": on(jeans - under, *legs),
        "trainers": on(jeans - under, "foot"),       # with socks
        "long_shirt": on(shirt - under, *top, "hand"),
        "turtleneck": on(turtle - under, *top, "hand"),
        # The hips under the ski trousers alone, as with a ski jumper, which ends above them.
        "ski_trousers": on(gloved - under, "thigh", "leg") + on(ski - under, "pelvis"),
        "sports_shoes": on(gloved - under, "foot"),  # with socks
        "gloves": on(gloved - down, "hand"),
    }
    # The outer layer is the rest of its ensemble, but for the feet and shins.
    outer = ("head", *top, "hand", "pelvis")
    g["jumper"] = on(jumper - under - g["tshirt"] - g["long_shirt"] - g["jeans"], *outer, "thigh")
    g["down_jacket"] = on(gloved - under - g["turtleneck"] - g["ski_trousers"] - g["gloves"], *outer)
    return under, g


def main():
    under, g = garments()
    for name, local in g.items():
        assert local.min() > -1e-9, (name, dict(zip(PARTS, local)))
        g[name] = np.maximum(local, 0)

    def row(v):
        return "{" + ", ".join(f"{x:.4g}" for x in v) + "}"
    lines = [
        "-- Generated by tools/derive_clothing.py from measured local clothing insulation",
        "-- (Lee, Zhang and Arens, CLIMA 2013, https://escholarship.org/uc/item/18f0r375), in",
        f"-- pythermalcomfort {pythermalcomfort.__version__}. Do not edit by hand.",
        "-- Parts: " + ", ".join(PARTS) + ".",
        "return {",
        f"  core_parts = {len(CORE)},  -- the first parts are the core, the rest the limbs",
        f"  r_air = {R_A:.6f},  -- m2 K/W, still air",
        f"  area = {row(BSA)},  -- m2 of skin",
        "  -- clo on each part",
        f"  underwear = {row(under)},",
        "  garments = {",
        *(f"    {name} = {row(local)}," for name, local in g.items()),
        "  },",
        "  -- The kits: as measured (clo) and as combined here from their garments.",
        "  kits = {",
    ]
    for key, (name, worn) in ENSEMBLES.items():
        full, local = measured(name), under + sum(g[w] for w in worn)
        whole, back = local_clo_typical_ensembles[name]["whole_body"], combined(local, ALL)
        core, limbs = combined(local, CORE), combined(local, LIMBS)
        print(f"{key:>10}: measured {whole:.2f} clo, garments {back:.2f}; core {core:.2f} "
              f"(ensemble {combined(full, CORE):.2f}), limbs {limbs:.2f} ({combined(full, LIMBS):.2f})")
        assert abs(back - whole) / whole <= TOLERANCE, key
        assert abs(core / combined(full, CORE) - 1) <= 0.05, key
        assert abs(limbs / combined(full, LIMBS) - 1) <= 0.05, key
        lines.append(f"    {key} = {{measured = {whole:.2f}, clo = {back:.4f}, core = {core:.4f}, limbs = {limbs:.4f}}},")
    lines += ["  },", "}"]
    OUT.write_text("\n".join(lines) + "\n")
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
