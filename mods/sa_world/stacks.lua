-- Stay Alive: how much of a thing one slot holds, by bulk, as in Exile (the user,
-- 2026-11-28: "big, heavy things ... do not stack"; 2026-12-04: logs, wood, dirt,
-- clay, sand and snow blocks do not stack, sticks do; then: "stack sizes of just 1,
-- 8 and 16", leaves, snowballs, plants, saplings, stones, apples, sticks, hafts,
-- flint, sharpening stones and lumps of ore at 8, "the smaller things can be up to 16").
--
-- Exile has three sizes, bulky 2, medium 24 and light 288 (Exile, mods/minimal/init.lua);
-- here they are smaller:
-- - bulky, 1: a block of earth, rock, wood, snow or ice (a full cube, and its slopes),
--   and a mat a body long (mods/sa_shelter);
-- - medium, 8: anything else that is set down as a node (leaves, a layer of snow,
--   plants, saplings, loose rocks, apples), and the things the size of a stone or
--   longer that are not (sticks, hafts, flint nodules, sharpening stones, lumps of
--   clay or ore);
-- - small, 16: the rest (banknotes, cord, laces, shavings, berries).
-- Tools do not stack. Things a mod made smaller stay so.

local SIZES = {bulky = 1, medium = 8, small = 16}
local MEDIUM = {["default:stick"] = true, ["sa_craft:haft"] = true, ["default:flint"] = true,
	["sa_craft:sharpening_stone"] = true}

-- A node's or a craftitem's size (nil for air and lights, nothing to hold).
local function size(name, def)
	if def.type == "node" then
		if def.walkable and (def.drawtype == "normal" or (def.groups.natural_slope or 0) > 0) then
			return SIZES.bulky
		elseif def.drawtype ~= "airlike" then
			return SIZES.medium
		end
	elseif MEDIUM[name] or name:find("_lump$") then
		return SIZES.medium
	else
		return SIZES.small
	end
end

minetest.register_on_mods_loaded(function()
	local function smaller(name, def)
		local n = size(name, def)
		return n ~= nil and n < (def.stack_max or 99)
	end
	local function redef(name, def)
		return {stack_max = size(name, def)}
	end
	sa_world.override_nodes(smaller, redef)
	for name, def in pairs(minetest.registered_craftitems) do
		if smaller(name, def) then
			minetest.override_item(name, redef(name, def))
		end
	end
end)
