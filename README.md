# Stay Alive

A wilderness survival game for [Luanti](https://www.luanti.org/) (formerly Minetest),
built from survival manuals.

> **Status:** unreleased. In the game you can gather rocks, flint and sticks, make
> cord, a flint flake and a scratcher, and get cold: the body model runs for each
> player and the display shows where your heat goes. See [`ROADMAP.md`](./ROADMAP.md) for the plan and
> [`CHANGELOG.md`](./CHANGELOG.md) for what changed.

## The idea

You are alone in the woods with whatever you happened to bring. You stay alive by
doing what the manuals say: shelter, fire, water and food, in the order the weather
demands. The rules of the game come from a physical model of the body and from the
manuals, not from arbitrary meters, so what keeps you alive in the game is what would
keep you alive outside it. You can lose easily; you can also learn not to.

## Design principles

1. **One body model.** A heat and water balance of a person: a core (head and trunk)
   and limbs, each with a skin, built from JOS-3 and Gagge, Fobelets and Berglund
   (1986). Every gain and loss of heat is labelled with
   its cause: activity and shivering, air and wind, radiation to the sky or from a
   fire, wet clothing, the ground you lie on, the water you are in, sweat. Cold water,
   wind chill, wet clothes, cold ground and sweating in the cold all follow from the
   physics, not from separate rules, and the game shows you the budget.
2. **Things have properties.** A stick digs soft ground, probes and levers; a rock
   hammers and knaps; a flint flake cuts. Recipes exist only for real changes of
   material: twisting fibre into cord, knapping, lashing, a bow drill, drying, cooking.
   Better tools make work faster; they do not unlock it.
3. **Sources.** Every rule, recipe and number cites a manual and page, or is marked as
   a game choice.
4. **Easy to lose, possible to learn.** Balance is a table of numeric targets (how long
   you last doing nothing, by season and starting condition; how far to water; how
   much foraging buys a day's food) checked by script and adjusted by playtesting.

## Starting conditions

| Condition | What you have |
|---|---|
| Prepared | Steel axe, knife, flint and steel, steel water bottle, food, layered clothing |
| Partly prepared | Pocket knife, plastic water bottle, a single layer of clothes |
| Unprepared | The clothes you are wearing |

## What works now

- `mods/sa_body/model.lua`: the body model, two segments (core and limbs) that store
  heat, with skins that lose it to air, water or ground through clothing. It reports
  core, limb and skin temperatures, each heat flow in watts by cause, water and
  energy spent, and two end points: limbs that fail, and blackout.
- `tools/validate_body.py`: checks against published cold-water figures (core
  cooling, and the time until the limbs fail), that water is worse than air and wet
  worse than dry, energy balance and the shivering limit. All pass.
- `tools/test_body.py`: reports how the model differs from Gagge's two-node model in
  mild conditions (in cool air its skin is warmer and its core cools faster).

The model aims to be reasonable and playable, not exact; ROADMAP.md, Phase 1b, lists
what it leaves out.

In the game:

- Minetest Game's world, with all its crafting-grid recipes removed; tree trunks cannot
  be broken by hand (`mods/sa_world`).
- Exile's crafting mod in place of the grid, extended so a recipe can need a tool that
  it does not use up (`mods/crafting`).
- Materials (`mods/sa_craft`): rocks, flint nodules and boulders lie on gravel, beaches,
  bare stone and cave floors, and more rarely on soil (Exile's meshes); rocks and flint
  are picked up by hand. Leaves sometimes give a stick, and bush stems and dead shrubs
  break into sticks; a stick in hand digs soil faster (a digging stick). Grasses are
  fibre.
- At a crafting spot: grass cord (4 grasses), a flint flake (flint, struck with a rock,
  which you keep), rocks from a boulder (struck with a rock), and a scratcher (a flake
  retouched with a rock) that scratches Exile's symbols on surfaces.
- The body (`mods/sa_body`): every real second each player's body is advanced on the
  heat clock (0.15 body minutes per game minute), in air whose temperature comes from
  the biome, height and time of day, with wind in the open and water near freezing in
  snow country. Water up to the knees, waist or neck soaks the clothes below it, and
  wet clothes dry in the air. The display, top right, shows air, wind and water
  temperatures, your core, limb and skin temperatures, and the heat lost by cause
  against the heat made. Limbs below 32 °C slow you down; at 28 °C they fail; a core
  below 30 °C is a blackout, and alone in the cold that kills you.
- A 40-minute day; damage always on, creative mode off.
- `tools/check_game.sh` starts a headless server on a fresh world and checks these
  rules in Luanti itself (24 checks, including the per-player loop with a stand-in
  player).

## Playing

Luanti looks for games in its `games` folder. For the snap, link the repository there
once:

```bash
ln -s ~/Projects/stay_alive ~/snap/minetest/current/games/stay_alive
```

Then start Luanti, choose Stay Alive and create a new world. To make things, open the
inventory, click the crafting spot to make one, place it, and right-click it. The
place key does the same as a right-click, and can be set in Settings, Controls. With
the scratcher, the place key opens the symbols; punching a surface scratches the
chosen one. To try things out without gathering, grant yourself creative in a test
world: `/grant singleplayer creative`.

## Running the tests

In Luanti (needs the game installed, as above):

```bash
tools/check_game.sh
```

The body model, outside Luanti:

```bash
python3 -m venv .venv
.venv/bin/pip install pythermalcomfort lupa
cd tools
../.venv/bin/python derive_params.py    # writes mods/sa_body/params.lua
../.venv/bin/python validate_body.py    # cold-water figures and other checks
../.venv/bin/python test_body.py        # comparison with Gagge in mild conditions
```

`lupa` runs the Lua module in LuaJIT, the Lua that Luanti uses, so no separate Lua
installation is needed.

## Built on

- **Minetest Game** for the world, plants and basic nodes: 19 of its mods, unchanged,
  in `mods/mtg` (code LGPL 2.1+, media CC BY-SA 3.0; `mods/mtg/README.md` lists what is
  taken and what is left out).
- **Exile** (GPLv3): the crafting mod by rubenwardy (LGPL 2.1+), in `mods/crafting`,
  with the change noted in its README; the grafitti API (AspireMint, adapted by Dokimi),
  in `mods/grafitti`; in `mods/sa_craft`, the crafting spot and its texture, the
  scratcher's symbols (Dokimi, CC BY-SA 3.0) and the rock and boulder meshes (Dokimi
  and Jan Wielkiewicz, CC BY-SA 3.0). The menu icon is from Survive, Dan McNeill's
  Exile fork. Planned: the temperature field, the illness
  framework, the shelter check and the animal ecosystem (permanent populations on
  mobkit), credited file by file when copied.

## Sources

The manuals the game draws on, all in the author's library:

- U.S. Department of the Army, *Survival* (FM 21-76), 1992
- Bradford Angier, *How to Stay Alive in the Woods*, 1956
- Dave Canterbury, *Bushcraft 101*, 2014
- J. Wayne Fears, *The Scouting Guide to Survival*, 2018
- Boy Scouts of America, *Fieldbook*, 4th ed., 2004

For the body model: A. P. Gagge, A. P. Fobelets and L. G. Berglund, "A standard
predictive index of human response to the thermal environment", *ASHRAE Transactions*
92 (1986); ASHRAE Standard 55-2020; pythermalcomfort (Tartarini and Schiavon, MIT
licence).

## Licence

GPLv3 (see `LICENSE`), including Stay Alive's own textures. Copied mods and media keep
their own licences, given above and in their folders.
