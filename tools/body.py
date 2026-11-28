"""Load the Lua body model (mods/sa_body) into LuaJIT for tests and scripts."""

import pathlib

from lupa import luajit21

ROOT = pathlib.Path(__file__).resolve().parent.parent
MOD = ROOT / "mods" / "sa_body"


def load():
    lua = luajit21.LuaRuntime(unpack_returned_tuples=True)
    run = lua.eval("function(src, name) return assert(loadstring(src, name))() end")
    params = run((MOD / "params.lua").read_text(), "params.lua")
    model = run((MOD / "model.lua").read_text(), "model.lua")
    model.setup(params)
    return lua, model


def simulate(lua, model, env, minutes, state=None, every=None):
    """Run `minutes` of body time from `state` (default: neutral).
    Returns (state, list of (minute, output dict))."""
    s = state if state is not None else model.neutral_state()
    e = lua.table_from(env)
    rows = []
    for t in range(1, minutes + 1):
        _, out = model.step(s, e)
        if every and (t % every == 0 or t == minutes):
            rows.append((t, dict(out)))
    if not rows:
        rows.append((minutes, dict(out)))
    return s, rows
