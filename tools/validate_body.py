"""Check the body model against published figures, and print the first balance sheet.

Figures (Transport Canada, Survival in Cold Waters, TP 13822, 2003):
  ch. 2: "the predicted 50% survival times for fully clothed men in water wearing
         lifejackets are 1 hour at 5°C, 2 hours at 10°C, and 6 hours at 15°C."
         "these figures are difficult to validate in the laboratory where the body
         temperature only falls about two or three degrees in the equivalent time."
  ch. 1: the survival curves "are all based on time to incapacitation".

The model is meant to be reasonable and playable, not exact (user, 2026-11-27):
cold water must be much worse than cold air, wet worse than dry.

Asserted:
  A. core falls 1.5-4.0 C in those times (the laboratory statement);
  C. energy balance: heat made = heat lost + heat stored, to 1e-6 W;
  D. total metabolism never exceeds 4.9 x resting (Eyolfson et al. 2001);
  E. ordering in air: wet is worse than dry, wind worse than calm, more clothing
     better than less;
  F. water is worse than air: soaked in 10 C water the limbs fail sooner than
     soaked in 10 C air with a 5 m/s wind, in the same clothing.
Reported, not asserted:
  B. time for the limbs to fail (muscle below 28 C, Heus et al. 1995) against the
     accident times; calm floating in the model, while accidents add waves,
     swimming and cold shock, so the model is expected to be somewhat slower.
  The balance sheet (times to failing limbs and blackout in harsh air for three
  clothing levels), and resting water loss.

Run:  .venv/bin/python tools/validate_body.py
"""

import sys

import body

LUA, M = body.load()
RESTING_W = 58.2 * M.P["area"]   # 1 met over the whole body


def times(env, minutes=48 * 60, every=1):
    """First minute at which each end point is reached (None if not)."""
    _, rows = body.simulate(LUA, M, env, minutes, every=every)
    first = {}
    for t, o in rows:
        for k in ("limbs_fail", "blackout"):
            if o[k] and k not in first:
                first[k] = t
    return first, rows


def immersion(tw):
    # Head-out in a lifejacket, fully clothed (1.0 clo dry) and soaked, at rest.
    # Head and neck (20% of the core's skin) in air at the water's temperature.
    f_out = M.P["area_head_neck"] / M.P["area_core"]
    return {"tdb": tw, "tr": tw, "v": 1.0, "rh": 80, "met": 1.0, "clo": 1.0,
            "wet": 1.0, "imm_core": 1 - f_out, "imm_limbs": 1.0, "t_water": tw}


def hrs(m):
    return "never (48 h)" if m is None else f"{m / 60:.1f} h"


def main():
    ok = True
    n0 = M.neutral_state()["t_core"]

    print("A/B. Head-out immersion, clothed, lifejacket")
    for tw, hours in [(5, 1), (10, 2), (15, 6)]:
        first, rows = times(immersion(tw), minutes=24 * 60)
        at = rows[hours * 60 - 1][1]
        fall = n0 - at["t_core"]
        a_ok = 1.5 <= fall <= 4.0
        lf = first.get("limbs_fail")
        ok &= a_ok
        print(f"   {tw:>2} C: core falls {fall:.2f} C in {hours} h {'ok' if a_ok else 'FAIL (1.5-4.0)'}; "
              f"limbs fail at {hrs(lf)} (accidents: {hours} h); blackout {hrs(first.get('blackout'))}")

    print("\nC. Energy balance over all runs here")
    worst = 0.0
    for env in [immersion(5), immersion(15), dict(M.REFERENCE),
                {"tdb": 35, "tr": 45, "v": 0.5, "rh": 40, "met": 3.0, "clo": 0.5},
                {"tdb": 0, "tr": -5, "v": 3, "rh": 90, "met": 1.0, "clo": 0.8, "wet": 0.5,
                 "ground_core": 0.3, "ground_limbs": 0.2, "t_ground": 2}]:
        _, rows = body.simulate(LUA, M, env, 6 * 60, every=1)
        worst = max(worst, max(abs(o["balance"]) for _, o in rows))
    c_ok = worst < 1e-6
    ok &= c_ok
    print(f"   largest imbalance {worst:.2g} W {'ok' if c_ok else 'FAIL'}")

    print("\nD. Metabolism never above 4.9 x resting")
    peak = 0.0
    for tw in (0, 5, 10):
        _, rows = body.simulate(LUA, M, immersion(tw), 6 * 60, every=1)
        peak = max(peak, max((o["metabolic"] + o["shivering"]) / RESTING_W for _, o in rows))
    d_ok = peak <= 4.9 + 1e-9
    ok &= d_ok
    print(f"   peak {peak:.2f} x resting {'ok' if d_ok else 'FAIL'}")

    print("\nE. Harsh air: 5 C, 95% humidity, standing still (1.2 met)")
    base = {"tdb": 5, "tr": 5, "rh": 95, "met": 1.2}
    cases = {}
    for clo in (0.5, 1.0, 2.0):
        for wet in (0.0, 1.0):
            for v in (0.5, 5.0):
                first, _ = times(dict(base, clo=clo, wet=wet, v=v))
                cases[(clo, wet, v)] = first
    print("   clothing  wet   wind      limbs fail      blackout")
    for (clo, wet, v), f in cases.items():
        print(f"   {clo:>4} clo  {'wet' if wet else 'dry'}  {v:>3} m/s   "
              f"{hrs(f.get('limbs_fail')):>13}  {hrs(f.get('blackout')):>13}")

    def t_end(f):  # earliest of the two disabling end points, inf if none
        xs = [f[k] for k in ("limbs_fail", "blackout") if k in f]
        return min(xs) if xs else float("inf")
    order_ok = True
    for clo in (0.5, 1.0, 2.0):
        for v in (0.5, 5.0):
            order_ok &= t_end(cases[(clo, 1.0, v)]) <= t_end(cases[(clo, 0.0, v)])
        for wet in (0.0, 1.0):
            order_ok &= t_end(cases[(clo, wet, 5.0)]) <= t_end(cases[(clo, wet, 0.5)])
    for wet in (0.0, 1.0):
        for v in (0.5, 5.0):
            order_ok &= (t_end(cases[(0.5, wet, v)]) <= t_end(cases[(1.0, wet, v)])
                         <= t_end(cases[(2.0, wet, v)]))
    ok &= order_ok
    print(f"   ordering (wet <= dry, windy <= calm, less clothing <= more): {'ok' if order_ok else 'FAIL'}")

    print("\nF. Water against air, 10 C, soaked, 1.0 clo")
    f_water, _ = times(immersion(10))
    f_air, _ = times({"tdb": 10, "tr": 10, "v": 5.0, "rh": 95, "met": 1.2, "clo": 1.0, "wet": 1.0})
    f_ok = t_end(f_water) < t_end(f_air)
    ok &= f_ok
    print(f"   in water: limbs fail {hrs(f_water.get('limbs_fail'))}; in wind: {hrs(f_air.get('limbs_fail'))} "
          f"{'ok' if f_ok else 'FAIL'}")

    print("\nStarting conditions in the same harsh air (reported; game hours at heat clock 0.21)")
    dress = LUA.eval(f"function(src) return assert(loadstring(src))() end")(
        (body.MOD.parent / "sa_clothing" / "garments.lua").read_text())["kits"]
    print("   condition     clo   wet   wind      limbs fail             blackout")
    for key in ("prepared", "partly", "unprepared"):
        d = dress[key]
        for wet in (0.0, 1.0):
            for v in (0.5, 5.0):
                f, _ = times(dict(base, clo_core=d["core"], clo_limbs=d["limbs"], wet=wet, v=v))
                cells = [f"{hrs(f.get(k)):>12}" + (f" ({f[k] / 60 / 0.21:4.0f} g)" if k in f else " " * 9)
                         for k in ("limbs_fail", "blackout")]
                print(f"   {key:<12} {d['clo']:4.2f}  {'wet' if wet else 'dry'}  {v:>3} m/s  {'  '.join(cells)}")

    print("\nWater loss at rest, 20 C, 50% humidity, 0.6 clo (reported)")
    _, rows = body.simulate(LUA, M, {"tdb": 20, "tr": 20, "v": 0.2, "rh": 50, "met": 1.0, "clo": 0.6}, 120)
    w = rows[-1][1]["water_loss"]
    print(f"   {w:.0f} g/h ({w * 24 / 1000:.2f} L/day; sweat, skin and breath, not urine)")

    print("\nall asserted checks passed" if ok else "\nSOME CHECKS FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
