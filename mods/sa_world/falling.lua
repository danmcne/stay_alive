-- Stay Alive: what falls when nothing holds it up (the user, 2026-12-03: a fire left
-- in the air when the earth under it was dug, "most things should fall if left
-- unsupported (at least after player interaction)").
--
-- Luanti's own rule does it: a node in group falling_node falls (as sand and
-- gravel do in Minetest Game) when something next to it changes, or here when it is
-- stepped on (below), so a landscape stands as it was made until someone digs into
-- it or walks on it. Here earth (soil, sand, clay,
-- snow, and their slopes: anything crumbly that is not rock, nor already falling or
-- hanging from something) and sawn wood fall, as Exile's sediments do. Logs fall
-- too, unless they are part of a standing tree: a log felled, lying or placed
-- (mods/sa_fire marks one placed `cut`); a trunk standing as it grew does not, or
-- a tree's branches would drop. Rock stays: it holds as an arch. Stays too, by
-- choice: leaves a player places (and the tarp), which stand for brush laid over a
-- frame of poles, as in the lean-tos and debris huts of FM 21-76 (pp. 39-46),
-- unbuilt here; so a shelter of leaves needs no special blocks. Fires: mods/sa_fire.

minetest.register_on_mods_loaded(function()
	sa_world.override_nodes(function(_, def)
		local g = def.groups
		local earth = (g.crumbly or 0) > 0 and (g.cracky or 0) == 0 and (g.attached_node or 0) == 0
			and (g.free_hand or 0) == 0
		return (earth or (g.wood or 0) > 0) and (g.falling_node or 0) == 0
	end, function(_, def)
		local groups = table.copy(def.groups)
		groups.falling_node = 1
		return {groups = groups}
	end)
end)

-- A log not part of a standing tree.
local function loose_log(pos, node)
	if minetest.get_item_group(node.name, "tree") == 0 then
		return false
	end
	local meta = minetest.get_meta(pos)
	return node.param2 >= 4 or meta:get_int("cut") == 1 or meta:get_int("green") == 1
end

-- Luanti's check, which every dig and placing runs on the nodes around, extended to
-- loose logs: one falls as a falling node does, onto anything it would not rest on.
local single = minetest.check_single_for_falling
function minetest.check_single_for_falling(p)
	if single(p) then
		return true
	end
	local node = minetest.get_node(p)
	if not loose_log(p, node) then
		return false
	end
	local below = minetest.get_node_or_nil(vector.offset(p, 0, -1, 0))
	local def = below and minetest.registered_nodes[below.name]
	if def and (not def.walkable or def.buildable_to) then
		return (minetest.spawn_falling_node(p))
	end
	return false
end

-- Treading counts too (the user, 2026-12-03: sand and the like should fall "when it
-- is simply walked on, if it is unsupported"): what a body at pos stands on gets
-- Luanti's check, which also looks below it and around, so an overhang (as the map
-- makes them, over a cave or a bank) gives way under a step.
local FEET = {{0, 0}, {-0.3, -0.3}, {-0.3, 0.3}, {0.3, -0.3}, {0.3, 0.3}}  -- the body's width
function sa_world.tread(pos)
	local done = {}
	for _, d in ipairs(FEET) do
		local p = vector.round(vector.offset(pos, d[1], -0.6, d[2]))
		local h = minetest.hash_node_position(p)
		if not done[h] then
			done[h] = true
			minetest.check_for_falling(p)
		end
	end
end

local TREAD_S, since = 0.25, 0
minetest.register_globalstep(function(dtime)
	since = since + dtime
	if since < TREAD_S then
		return
	end
	since = 0
	for _, player in ipairs(minetest.get_connected_players()) do
		if player:get_hp() > 0 then
			sa_world.tread(player:get_pos())
		end
	end
end)
