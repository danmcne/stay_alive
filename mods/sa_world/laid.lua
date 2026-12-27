-- Stay Alive: things laid on the ground (the user, 2026-12-22, of clothes: "clearly they
-- shouldn't disappear with time"). Something dropped is gone after fifteen real minutes
-- (Luanti's item_entity_ttl); something laid down with the place key, or dropped where it
-- can lie, is a node drawn flat on the ground, which stays, and is taken up at a touch
-- as it was: its wear, its wetness, all of the item is kept in the node.

-- Real seconds between looks at what the weather does to a thing.
local LOOK = 10

local function node_name(item)
	return "sa_world:laid_" .. item:gsub(":", "_")
end

local function show(meta, stack)
	meta:set_string("item", stack:to_string())
	meta:set_string("infotext", stack:get_description())
end

-- Whether something can lie at pos: air, or grass and the like, on something solid.
local function lies(pos)
	local at = minetest.registered_nodes[minetest.get_node(pos).name]
	local below = minetest.registered_nodes[minetest.get_node(vector.offset(pos, 0, -1, 0)).name]
	return at and at.buildable_to and at.liquidtype == "none" and below and below.walkable
end

-- Lay one of `stack` at pos. Returns whether it was.
local function lay(pos, stack, player)
	local name = player and player:get_player_name() or ""
	if not lies(pos) or minetest.is_protected(pos, name) then
		return false
	end
	local one = ItemStack(stack)
	one:set_count(1)
	local node = node_name(stack:get_name())
	minetest.set_node(pos, {name = node, param2 = 1})
	show(minetest.get_meta(pos), one)
	minetest.registered_nodes[node].on_timer(pos, 0)  -- wet or dry from the start: a fire may be near
	return true
end

-- Let `item`, already registered, be laid down. def:
--   image    its picture on the ground
--   groups   more groups for the node (flammable)
--   weather  function(stack, pos, seconds): what lying there does to it, on its stack
--   taken    function(stack): the stack as it is taken up (wrung out)
function sa_world.register_laid(item, def)
	local name = node_name(item)
	local groups = table.copy(def.groups or {})
	groups.dig_immediate, groups.falling_node, groups.not_in_creative_inventory = 3, 1, 1
	minetest.register_node(":" .. name, {
		description = minetest.registered_items[item].description,
		drawtype = "signlike",
		tiles = {def.image},
		inventory_image = def.image,
		use_texture_alpha = "clip",
		paramtype = "light",
		paramtype2 = "wallmounted",
		sunlight_propagates = true,
		walkable = false,
		floodable = false,
		selection_box = {type = "fixed", fixed = {-0.45, -0.5, -0.45, 0.45, -0.42, 0.45}},
		groups = groups,
		drop = item,
		on_construct = function(pos)
			minetest.get_node_timer(pos):start(LOOK)
		end,
		on_timer = function(pos, elapsed)
			local meta = minetest.get_meta(pos)
			local stack = ItemStack(meta:get_string("item"))
			if def.weather and not stack:is_empty() then
				def.weather(stack, pos, elapsed)
				show(meta, stack)
			end
			return true
		end,
		preserve_metadata = function(_, _, oldmeta, drops)
			if drops[1] and (oldmeta.item or "") ~= "" then
				local stack = ItemStack(oldmeta.item)
				drops[1]:replace(def.taken and def.taken(stack) or stack)
			end
		end,
	})
	local dropped = minetest.registered_items[item].on_drop or minetest.item_drop
	minetest.override_item(item, {
		on_place = function(stack, placer, pointed)
			local acted = sa_craft.node_action(stack, placer, pointed)
			if acted then
				return acted
			end
			if pointed.type == "node" then
				local under = minetest.registered_nodes[minetest.get_node(pointed.under).name]
				local pos = under and under.buildable_to and pointed.under or pointed.above
				if lay(pos, stack, placer) then
					stack:take_item()
				end
			end
			return stack
		end,
		on_drop = function(stack, dropper, pos)
			local feet = vector.round(vector.offset(pos, 0, 0.3, 0))
			if lay(feet, stack, dropper) then
				stack:take_item()
				return stack
			end
			return dropped(stack, dropper, pos)
		end,
	})
end
