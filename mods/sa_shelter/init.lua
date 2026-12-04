-- Stay Alive: shelter and rest (ROADMAP, Phase 3).
--
-- Rest is lying down (the user, 2026-11-29): the reserve refills fully only
-- then (mods/sa_body/effort.lua). Lying, part of the body lies on the ground,
-- which draws heat through flattened clothing unless there is bedding between.
-- Walls cut the wind (sa_body's exposure); a roof keeps off the open sky. A
-- lean-to or debris hut is built from what there is: leaves and other blocks.

-- Bedding: "Place straw, leaves, pine needles, or grass inside the shelter for
-- bedding" (FM 21-76, 1992, p. 46); in a debris hut, "a 30-centimeter layer of
-- insulating material" (p. 48). Leaves (pine needles among them) and grasses
-- serve. Its insulation under a body, 0.3 m2 K/W, about that of a foam sleeping
-- pad, and the amount, are game choices. It is laid as a mat a body long, two
-- nodes, like Exile's sleeping mat, whose shape and textures these are (Dokimi,
-- CC BY-SA 3.0): the foot half where it is placed, the head half beyond it, away
-- from the placer.
local R_BED = 0.3
local SURFACE = -0.4  -- the mat's top, above its node's centre: 10 cm thick

for name, def in pairs(minetest.registered_nodes) do
	if (def.groups.leaves or 0) > 0 or (def.groups.fibre or 0) > 0 then
		local groups = table.copy(def.groups)
		groups.bedding = 1
		minetest.override_item(name, {groups = groups})
	end
end

local MATS = {}  -- by node name, either half: {foot, head, r (m2 K/W), surface, what}

local function partner(pos, node)
	local dir = minetest.facedir_to_dir(node.param2 % 4)
	return node.name == MATS[node.name].head and vector.subtract(pos, dir) or vector.add(pos, dir)
end

-- Where a body lies on the mat with a half at pos: in the middle, on the
-- surface, head on the head half, and so facing the foot (the yaw sa_body.lie
-- takes), as Minetest Game's beds lay a body.
local function rest_at(pos, node)
	local m = MATS[node.name]
	local dir = minetest.facedir_to_dir(node.param2 % 4)
	local foot = node.name == m.head and vector.subtract(pos, dir) or pos
	return vector.new(foot.x + dir.x / 2, foot.y + m.surface, foot.z + dir.z / 2),
		minetest.dir_to_yaw(vector.multiply(dir, -1))
end

-- Either half goes with the other when it is taken up or washed away; when it
-- burns, the other half is left, to burn on its own.
local function drop_partner(pos, oldnode)
	local m = MATS[oldnode.name]
	local other = partner(pos, oldnode)
	if minetest.get_node(other).name == (oldnode.name == m.head and m.foot or m.head) then
		minetest.remove_node(other)
	end
end

-- A mat a body long, two nodes, laid from the foot (`foot`, the item) away from
-- the placer: def.description, def.what (its name in a message), def.r (its
-- insulation under a body, m2 K/W), def.surface (its top above its node's
-- centre), def.tiles, def.image, def.groups and def.sounds.
local function register_mat(foot, def)
	local head = foot .. "_head"
	local m = {foot = foot, head = head, r = def.r, surface = def.surface, what = def.what}
	MATS[foot], MATS[head] = m, m
	for _, half in ipairs({foot, head}) do
		local groups = table.copy(def.groups)
		groups.dig_immediate, groups.attached_node = 3, 1
		groups.not_in_creative_inventory = half == head and 1 or nil
		minetest.register_node(half, {
			description = def.description,
			stack_max = 1,  -- a mat a body long is bulky (mods/sa_world, stacks.lua)
			drawtype = "nodebox",
			node_box = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, def.surface, 0.5}},
			tiles = def.tiles,
			inventory_image = def.image,
			wield_image = def.image,
			paramtype = "light",
			paramtype2 = "facedir",
			sunlight_propagates = true,
			walkable = false,
			buildable_to = false,
			floodable = true,
			groups = groups,
			drop = foot,
			sounds = def.sounds,
			on_rightclick = function(pos, node, clicker, itemstack)
				if clicker then
					local at, yaw = rest_at(pos, node)
					sa_body.lie(clicker, at, def.r, yaw)
				end
				return itemstack
			end,
			-- Placing the foot lays the head beyond it, on level ground with room;
			-- else nothing is placed.
			after_place_node = half == foot and function(pos, placer)
				local node = minetest.get_node(pos)
				local at = partner(pos, node)
				local there = minetest.registered_nodes[minetest.get_node(at).name]
				local under = minetest.registered_nodes[minetest.get_node(vector.offset(at, 0, -1, 0)).name]
				local name = placer and placer:get_player_name() or ""
				if not (there and there.buildable_to and under and under.walkable) or minetest.is_protected(at, name) then
					minetest.remove_node(pos)
					minetest.chat_send_player(name, def.what .. " needs two squares of level ground.")
					return true  -- the item is kept
				end
				minetest.set_node(at, {name = head, param2 = node.param2})
			end or nil,
			after_destruct = function(pos, oldnode)
				if minetest.get_node(pos).name == "air" then
					drop_partner(pos, oldnode)
				end
			end,
			on_flood = drop_partner,
			on_rotate = false,  -- a lever would part the halves
		})
	end
end

register_mat("sa_shelter:bedding", {
	description = "Bedding (leaves and grass)",
	what = "Bedding",
	r = R_BED,
	surface = SURFACE,
	tiles = {"sa_shelter_thatch.png^[transformR90", "sa_shelter_thatch.png"},
	image = "sa_shelter_bedding.png",
	groups = {flammable = 2, thatch = 1},  -- leaves and grass: it burns as they do (sa_fire)
	sounds = default.node_sound_leaves_defaults(),
})

crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_shelter:bedding",
	items = {"group:bedding 8"},
	always_known = true,
})

-- Lying on the bare ground: the place key with an empty hand, on the top of a
-- node with room above it. A node with its own action (bedding, the crafting
-- spot, a fire) keeps it (sa_craft.node_action).
minetest.override_item("", {
	on_place = function(itemstack, placer, pointed_thing)
		local acted = placer and sa_craft.node_action(itemstack, placer, pointed_thing)
		if acted then
			return acted
		end
		if placer and pointed_thing.type == "node" and pointed_thing.above.y > pointed_thing.under.y then
			local above = minetest.registered_nodes[minetest.get_node(pointed_thing.above).name]
			if above and not above.walkable then
				sa_body.lie(placer, vector.offset(pointed_thing.above, 0, -0.5, 0), 0)
			end
		end
		return itemstack
	end,
})

sa_shelter = {R_BED = R_BED, rest_at = rest_at, register_mat = register_mat}
