"""Derive the body model's two-segment parameters from JOS-3 and write params.lua.

JOS-3 (Takahashi et al. 2021, "Thermoregulation model JOS-3 with new open source
code", Energy and Buildings 231) divides the body into 17 segments with several
layers each. Stay Alive uses two segments: the core (head, neck, chest, back,
pelvis) and the limbs (shoulders, arms, hands, thighs, legs, feet). This script
adds up JOS-3's own values, as implemented in pythermalcomfort, for its standard
body (1.72 m, 74.43 kg, 15% fat, age 20, male):

- surface area of each segment;
- heat capacity of all nodes in each segment (the central blood pool goes to
  the core);
- conductance from each segment's tissue to its skin (layers in series where
  JOS-3 has muscle and fat);
- basal metabolism, and how JOS-3 distributes work and shivering heat;
- where muscle heat enters the core segment (beta_core);
- basal blood flow to the limbs' tissue.
Skin blood flow is not taken from JOS-3: its basal flows go with its own set
points, and the model uses Gagge's control law, so it uses Gagge's flows too.

Run:  .venv/bin/python tools/derive_params.py
"""

import pathlib
import warnings

import numpy as np

warnings.filterwarnings("ignore")

import pythermalcomfort
from pythermalcomfort.jos3_functions import construction as C
from pythermalcomfort.jos3_functions import thermoregulation as T
from pythermalcomfort.jos3_functions.matrix import IDICT, LAYER_NAMES
from pythermalcomfort.jos3_functions.parameters import Default
from pythermalcomfort.classes_return import JOS3BodyParts

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "mods" / "sa_body" / "params.lua"

PARTS = ["head", "neck", "chest", "back", "pelvis",
         "left_shoulder", "left_arm", "left_hand",
         "right_shoulder", "right_arm", "right_hand",
         "left_thigh", "left_leg", "left_foot",
         "right_thigh", "right_leg", "right_foot"]
CORE = range(0, 5)
LIMBS = range(5, 17)

H, W, AGE, FAT, CI = Default.height, Default.weight, Default.age, Default.body_fat, Default.cardiac_index
BSA_EQ = Default.bsa_equation


def part_names():
    # JOS-3's own segment order, the order of all its per-segment arrays.
    # (IDICT's keys are in a different order: head and pelvis come first.)
    keys = list(JOS3BodyParts.get_attribute_names())
    assert len(keys) == 17 and keys[:5] == ["head", "neck", "chest", "back", "pelvis"], keys
    return keys


def main():
    names = part_names()
    bsa = np.asarray(C.local_bsa(H, W, BSA_EQ))
    cap = np.asarray(C.capacity(H, W, BSA_EQ, AGE, CI))        # J/K per node
    cdt = np.asarray(C.conductance(H, W, BSA_EQ, FAT))          # W/K, node x node

    def nodes(i):
        d = IDICT[names[i]]
        return [d[l] for l in LAYER_NAMES if d[l] is not None]

    def tissue_to_skin(i):
        d = IDICT[names[i]]
        if d["muscle"] is not None:   # core -> muscle -> fat -> skin, in series
            r = (1 / cdt[d["core"], d["muscle"]] + 1 / cdt[d["muscle"], d["fat"]]
                 + 1 / cdt[d["fat"], d["skin"]])
            return 1 / r
        return cdt[d["core"], d["skin"]]

    # Where muscle heat enters the core segment. JOS-3 has muscle and fat layers
    # only in the head and pelvis; there, muscle heat meets conductance k_in
    # inward to the core and k_out outward to the skin. For the neck, chest and
    # back (core and skin only in JOS-3), the pelvis's split of resistance is
    # assumed. beta = k_out / (k_in + k_out) is the share of muscle heat that
    # flows out to the skin rather than into the core.
    def split(i):
        d = IDICT[names[i]]
        r_in = 1 / cdt[d["core"], d["muscle"]]
        r_out = 1 / cdt[d["muscle"], d["fat"]] + 1 / cdt[d["fat"], d["skin"]]
        return r_in, r_out
    pr_in, pr_out = split(names.index("pelvis"))
    pelvis_in_share = pr_in / (pr_in + pr_out)
    k_in = k_out = 0.0
    for i in CORE:
        if IDICT[names[i]]["muscle"] is not None:
            r_in, r_out = split(i)
        else:
            r = 1 / cdt[IDICT[names[i]]["core"], IDICT[names[i]]["skin"]]
            r_in, r_out = r * pelvis_in_share, r * (1 - pelvis_in_share)
        k_in += 1 / r_in
        k_out += 1 / r_out
    beta_core = k_out / (k_in + k_out)

    cap_core = cap[0] + sum(cap[n] for i in CORE for n in nodes(i))
    cap_limbs = sum(cap[n] for i in LIMBS for n in nodes(i))
    k_core = sum(tissue_to_skin(i) for i in CORE)
    k_limbs = sum(tissue_to_skin(i) for i in LIMBS)

    mb = T.local_mbase(H, W, AGE, Default.sex, Default.bmr_equation)  # core, muscle, fat, skin
    mbase = sum(np.asarray(x) for x in mb)
    bmr = mbase.sum()

    work = np.asarray(T.local_q_work(bmr, 2.0))       # (par - 1) * bmr, distributed
    workf = work / work.sum()

    zeros = np.zeros(17)
    q_shiv = np.asarray(T.shivering(-np.ones(17), -np.ones(17), np.full(17, 36.0),
                                    np.full(17, 30.0), H, W, BSA_EQ, AGE, Default.sex))
    shivf = q_shiv / q_shiv.sum()

    bf_core, bf_ms, bf_fat = T.cr_ms_fat_blood_flow(zeros, zeros, H, W, BSA_EQ, AGE, CI)
    bf_tissue = np.asarray(bf_core) + np.asarray(bf_ms) + np.asarray(bf_fat)

    p = {
        "weight": W, "height": H,
        "area_core": bsa[list(CORE)].sum(), "area_limbs": bsa[list(LIMBS)].sum(),
        "area_head_neck": bsa[0] + bsa[1],
        "cap_core": cap_core, "cap_limbs": cap_limbs,
        "k_core": k_core, "k_limbs": k_limbs,
        "bmr_core": mbase[list(CORE)].sum(), "bmr_limbs": mbase[list(LIMBS)].sum(),
        "work_core": workf[list(CORE)].sum(), "work_limbs": workf[list(LIMBS)].sum(),
        "shiver_core": shivf[list(CORE)].sum(), "shiver_limbs": shivf[list(LIMBS)].sum(),
        "flow_limbs": bf_tissue[list(LIMBS)].sum(),
        "beta_core": beta_core,
    }
    comments = {
        "weight": "kg, JOS-3 standard body",
        "height": "m",
        "area_core": "m2, head, neck, chest, back, pelvis",
        "area_limbs": "m2, shoulders, arms, hands, thighs, legs, feet",
        "area_head_neck": "m2, the part of the core out of the water when floating",
        "cap_core": "J/K, all core nodes and the central blood pool",
        "cap_limbs": "J/K, all limb nodes",
        "k_core": "W/K, tissue to skin (no skin blood flow)",
        "k_limbs": "W/K, tissue to skin (no skin blood flow)",
        "bmr_core": "W, basal metabolism",
        "bmr_limbs": "W, basal metabolism",
        "work_core": "share of work heat (JOS-3 workf)",
        "work_limbs": "share of work heat",
        "shiver_core": "share of shivering heat (JOS-3 shivf)",
        "shiver_limbs": "share of shivering heat",
        "flow_limbs": "L/h, basal blood flow to limb tissue",
        "beta_core": "share of core-segment muscle heat that flows out to the skin",
    }
    lines = [
        "-- Generated by tools/derive_params.py from JOS-3 (Takahashi et al. 2021),",
        f"-- as implemented in pythermalcomfort {pythermalcomfort.__version__}. Do not edit by hand.",
        "return {",
    ]
    for k, v in p.items():
        v = np.asarray(v).squeeze()
        assert v.ndim == 0, (k, v)
        lines.append(f"  {k} = {float(v):.6g},  -- {comments[k]}")
    lines.append("}")
    OUT.write_text("\n".join(lines) + "\n")
    print(OUT.read_text())


if __name__ == "__main__":
    main()
