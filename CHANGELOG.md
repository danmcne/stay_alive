# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/).

## [Unreleased]

### Changed

- The body model is now two segments, core (head, neck, trunk) and limbs, each a
  node that stores heat, with skins that store none. Heat leaves each skin through
  resistances to air (convection, radiation, sweat, evaporation from wet clothing),
  water and ground; clothing is insulation per segment. Shivering is capped
  (Eyolfson et al. 2001) and fades out below a core of 33-32 °C; trunk muscle heat
  splits between core and skin by JOS-3's layer conductances.
- End points: limbs fail (muscle below 28 °C; Heus et al. 1995) and blackout (core
  below 30 °C; Tikuisis 1995), the two the game needs. Hypothermia stages (Swiss
  staging) reported.
- Clothing under water keeps 15% of its insulation, less than wet clothing in air
  (20%): chosen as the one value of four that met all the checks.
- `tools/test_body.py` now compares the model with pythermalcomfort's Gagge model in
  mild conditions. The Lua port of Gagge's model is removed; pythermalcomfort is the
  reference.

### Added

- The body in the game (`mods/sa_body/situation.lua`, `player.lua`): the model runs
  per player on the heat clock (0.15), with a first climate, immersion by depth,
  clothes that soak and dry, activity levels, a display of temperatures and heat by
  cause, slowing as the limbs cool and death at blackout.
- Rocks, flint nodules and boulders on the ground (Exile's meshes); boulders break
  into rocks; sticks from leaves, bush stems and dead shrubs; the stick as a digging
  stick; Exile's scratcher and symbols (`mods/grafitti`, `mods/sa_craft/marks.lua`).
- Menu icon (from Survive); author in `game.conf`.
- The game: `game.conf` (damage always on, creative mode off), a 40-minute day
  (`minetest.conf`).
- `mods/mtg`: 19 mods of Minetest Game, unchanged, for the world.
- `mods/sa_world`: no crafting-grid recipes; tree trunks cannot be broken by hand.
- `mods/crafting`: Exile's copy of rubenwardy's crafting mod, with `tools`, items a
  recipe needs but does not use up.
- `mods/sa_craft`: crafting spot; grass is fibre; grass cord (4 grasses); a flint
  flake (flint, with a rock as tool). Sources in the code. Gravel gives only gravel.
- `mods/sa_body/init.lua`: the body model loads in the game (not yet run per player).
- `mods/sa_check` and `tools/check_game.sh`: the rules checked in a headless server.
- `tools/derive_params.py` and `mods/sa_body/params.lua`: two-segment anatomy and
  tissue values added up from JOS-3.
- `tools/validate_body.py`: checks against Transport Canada TP 13822 (2003), energy
  balance, the shivering cap and ordering in air; prints the first balance sheet.
- `tools/body.py`: loads the Lua model into LuaJIT for the tools.
- Roadmap: one clock per stock (heat, water, food), from the user's targets.

### Accepted differences

- The model is meant to be reasonable and playable, not exact (user). In cool air it
  loses heat faster than Gagge's model; shivering never tires; there is no hands node.
  `tools/test_body.py` reports the comparison with Gagge instead of failing on it.

## [0.0.1] — 2026-11-27

### Added

- README, roadmap and GPLv3 licence.
- `mods/sa_body/model.lua`: the two-node model of human temperature regulation
  (Gagge, Fobelets and Berglund 1986), ported from pythermalcomfort 4.8.1 to pure Lua.
  One-minute steps; reports core and skin temperatures, heat flows in watts (with the
  sensible loss split into convection and radiation), water loss and energy spent.
- `tools/test_body.py`: checks the port against pythermalcomfort over 2,016 conditions;
  all agree exactly. A copy of the model with one constant changed fails the test, so
  the test can detect a faulty port.
