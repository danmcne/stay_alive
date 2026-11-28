"""Compare the body model with Gagge's two-node model in mild conditions.

In comfortable to warm conditions, where Gagge's model (as implemented in
pythermalcomfort) is well tested, the two-segment model should behave much
the same. Both run one hour from their own neutral state. Tolerances, fixed
before the first run:
  - change of core temperature over the hour within 0.3 C;
  - mean skin temperature within 2 C;
  - heat lost to the environment (dry + evaporative, skin and breath) within 25%.

This is a report, not a pass/fail test. The model is meant to be reasonable and
playable, not exact (user, 2026-11-27), and the heat clock runs body time at about
a tenth of game time, so differences of this size do not show in play. Known
difference: in cool air (15-20 C) the model's skin is warmer and its core cools
faster than Gagge's, because JOS-3's limbs pass heat to the skin more easily.

Run:  .venv/bin/python tools/test_body.py
"""

import itertools
import sys

from pythermalcomfort.models import two_nodes_gagge

import body

TOL_CORE, TOL_SKIN, TOL_LOSS = 0.3, 2.0, 0.25


def main():
    lua, M = body.load()
    n0 = M.neutral_state()["t_core"]
    A = M.P["area"]
    grid = itertools.product([15, 20, 25, 30, 35], [0.1, 0.5, 1.0], [40, 70],
                             [1.0, 1.5, 2.0], [0.5, 1.0])
    rows, failed = [], 0
    for tdb, v, rh, met, clo in grid:
        env = {"tdb": tdb, "tr": tdb, "v": v, "rh": rh, "met": met, "clo": clo}
        _, out = body.simulate(lua, M, env, 60)
        o = out[-1][1]
        ref = two_nodes_gagge(tdb=tdb, tr=tdb, v=v, rh=rh, met=met, clo=clo, round_output=False)
        loss = (o["q_conv"] + o["q_rad"] + o["e_skin"] + o["q_resp"]) / A
        ref_loss = float(ref.q_skin) + float(ref.q_res)
        d_core = (o["t_core"] - n0) - (float(ref.t_core) - 36.8)
        d_skin = o["t_skin"] - float(ref.t_skin)
        d_loss = (loss - ref_loss) / ref_loss
        bad = abs(d_core) > TOL_CORE or abs(d_skin) > TOL_SKIN or abs(d_loss) > TOL_LOSS
        failed += bad
        rows.append((tdb, v, rh, met, clo, d_core, d_skin, d_loss, bad))
    for r in rows:
        if r[-1]:
            print("outside: tdb={} v={} rh={} met={} clo={}: core change {:+.2f} C, skin {:+.2f} C, loss {:+.0%}".format(*r[:-1]))
    worst = [max(abs(r[i]) for r in rows) for i in (5, 6, 7)]
    print(f"{len(rows)} conditions, {failed} outside tolerance "
          f"(core change {TOL_CORE} C, skin {TOL_SKIN} C, heat loss {TOL_LOSS:.0%})")
    print(f"largest differences: core change {worst[0]:.2f} C, skin {worst[1]:.2f} C, heat loss {worst[2]:.0%}")
    print(f"neutral core: {n0:.2f} C (Gagge's set point 36.8 C)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
