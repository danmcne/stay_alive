-- Stay Alive: the body model in the game.
-- model.lua, params.lua and situation.lua are pure Lua, tested outside Luanti
-- (tools/) and by mods/sa_check; player.lua runs the model for each player.

local path = minetest.get_modpath("sa_body")
sa_body = dofile(path .. "/model.lua").setup(dofile(path .. "/params.lua"))
sa_body.situation = dofile(path .. "/situation.lua")
dofile(path .. "/player.lua")
