# Minetest Game, in part

These mods are copied unchanged from Minetest Game (ContentDB release 28879, as
installed with Luanti 5.10). Code: LGPL 2.1 or later; media: CC BY-SA 3.0; see
`LICENSE.txt` and each mod's own licence file.

Taken: default, player_api, sfinv, creative, game_commands, spawn, flowers, farming,
wool, dye, stairs, fire, butterflies, fireflies, vessels, env_sounds, weather, map,
bones, screwdriver. These make the world (terrain, trees, plants, weather, sounds) or
are needed by those that do; the screwdriver's rotation is used by Stay Alive's lever
(`mods/sa_craft`), and the screwdriver itself cannot be made.

Left out, because they only add things made at the crafting grid, which Stay Alive
removes, or because they would break survival: beds, binoculars, boats, bucket, carts,
doors, dungeon_loot, give_initial_stuff, keys, mtg_craftguide, sethome, tnt, walls,
xpanes.

Stay Alive changes these mods only from outside, in `mods/sa_world`.
