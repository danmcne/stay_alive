-- Stay Alive: lights that run on batteries (the user, 2026-11-29: "a flashlight or
-- lantern ... with batteries that run down"; 2026-12-03: a lantern, and a cell phone
-- "to use as a flashlight/torch"). A flashlight "is a must for doing camp chores in
-- the dark" (Fears, The Scouting Guide to Survival, 2018, sec. 4, "Light").
--
-- A lamp shines while it is in your hand: Luanti has no light that moves with a
-- player, so it lights the square at your head with an invisible node, moved as you
-- move (as the wielded-light mods do). A lamp that can be set down (a lantern) shines
-- where it stands. Its battery runs down on game time while it shines: a lamp gives
-- `hours` game hours of light from full. Its charge is the item's wear (none is
-- full), shown as its wear bar, and not in its meta: Luanti's client lowers and
-- raises the item in hand, as when it is swapped, whenever the meta of what is held
-- changes (Luanti 5.10, src/client/camera.cpp, Camera::wield), and a lamp's charge
-- changes at every step. Two lamps are not mended into one (Minetest Game's tool
-- repair), which would pool their batteries. "Cold quickly drains the
-- battery's power" (FM 21-76, 1992, p. 205, of a radio's), but carried, a battery
-- is kept "inside your clothing" (same page): the cold is not counted here.

sa_light = {}

local LAMPS = {}  -- by item name: the lamp's def
local GLOW = {}   -- by light level: the invisible node that gives it

local function time_speed()
	return tonumber(minetest.settings:get("time_speed")) or 72
end

local FLAT = 65534  -- the wear of a flat battery (65535 would break the item)

-- The charge of a lamp, 0 to 1.
function sa_light.charge(stack)
	return 1 - stack:get_wear() / FLAT
end

local function set_charge(stack, charge)
	stack:set_wear(math.floor((1 - charge) * FLAT + 0.5))
	return stack
end

-- An item string for a lamp charged to `share` (for a kit).
function sa_light.charged(name, share)
	return set_charge(ItemStack(name), share):to_string()
end

local function glow(level)
	local name = "sa_light:glow_" .. level
	if not GLOW[level] then
		minetest.register_node(":" .. name, {  -- made while the lamp's mod loads
			description = "Light",
			drawtype = "airlike",
			paramtype = "light",
			light_source = level,
			sunlight_propagates = true,
			walkable = false,
			pointable = false,
			diggable = false,
			buildable_to = true,
			floodable = true,
			drop = "",
			groups = {sa_glow = 1, not_in_creative_inventory = 1},
		})
		GLOW[level] = name
	end
	return name
end

-- def: description, image, light (level, 1-14), hours (of light from full), and,
-- for a lamp that can be set down, `node`: the fields of the node it stands as
-- (drawtype, tiles, node_box ...), registered as name .. "_lit", and as name ..
-- "_dark" for when its battery is flat, with def.tiles_dark. on_use is passed on.
function sa_light.register_lamp(name, def)
	glow(def.light)
	LAMPS[name] = def
	local item = {
		description = def.description,
		inventory_image = def.image,
		groups = {disable_repair = 1},
		on_use = def.on_use,
	}
	if def.node then
		local lit, dark = name .. "_lit", name .. "_dark"
		local function place_lamp(stack, placer, pointed)
			if pointed.type ~= "node" then
				return stack
			end
			local charge = sa_light.charge(stack)
			local placed = ItemStack(charge > 0 and lit or dark)
			local left, pos = minetest.item_place_node(placed, placer, pointed)
			if pos and left:is_empty() then
				minetest.get_meta(pos):set_float("charge", charge)
				if charge > 0 then
					minetest.get_node_timer(pos):start(10)
				end
				stack:take_item()
			end
			return stack
		end
		item.on_place = place_lamp
		local function node(lamp_name, light, tiles)
			local n = table.copy(def.node)
			n.tiles = tiles
			n.description = def.description
			n.paramtype = "light"
			n.light_source = light
			n.sunlight_propagates = true
			n.walkable = false
			n.groups = {dig_immediate = 3, attached_node = 1, not_in_creative_inventory = 1}
			n.drop = name
			n.preserve_metadata = function(_, _, oldmeta, drops)
				for _, stack in ipairs(drops) do
					if stack:get_name() == name then
						set_charge(stack, tonumber(oldmeta.charge) or 1)
					end
				end
			end
			if light > 0 then
				n.on_timer = function(pos, elapsed)
					local meta = minetest.get_meta(pos)
					local charge = math.max(meta:get_float("charge") - elapsed * time_speed() / 3600 / def.hours, 0)
					meta:set_float("charge", charge)
					if charge > 0 then
						return true
					end
					minetest.swap_node(pos, {name = dark, param2 = minetest.get_node(pos).param2})
					return false
				end
			end
			minetest.register_node(lamp_name, n)
		end
		node(lit, def.light, def.node.tiles)
		node(dark, 0, def.tiles_dark or def.node.tiles)
	end
	minetest.register_tool(name, item)
end

-- Where a body at pos gets light from what it holds: the square at its head, or
-- failing that at its middle, if it is open air (or the light already there).
local function light_pos(pos)
	for _, dy in ipairs({1.5, 0.5}) do
		local p = vector.round(vector.offset(pos, 0, dy, 0))
		local name = minetest.get_node(p).name
		if name == "air" or minetest.get_item_group(name, "sa_glow") > 0 then
			return p
		end
	end
end

local lights = {}  -- by player name: where their light is, and its node

local function put_out(name)
	local l = lights[name]
	if l and minetest.get_node(l.pos).name == l.node then
		minetest.remove_node(l.pos)
	end
	lights[name] = nil
end

-- One step for a body at pos holding `stack` (`seconds` real seconds on): runs the
-- lamp's battery down and moves its light. Returns the stack, changed if it is a
-- lamp. For players, the globalstep below; mods/sa_check calls it directly.
function sa_light.hold(name, pos, stack, seconds)
	local def = LAMPS[stack:get_name()]
	local charge = def and sa_light.charge(stack) or 0
	if charge > 0 then
		charge = math.max(charge - seconds * time_speed() / 3600 / def.hours, 0)
		set_charge(stack, charge)
	end
	local p = charge > 0 and light_pos(pos)
	local l = lights[name]
	if l and not (p and vector.equals(p, l.pos) and l.node == GLOW[def.light]) then
		put_out(name)
	end
	if p and not lights[name] then
		minetest.set_node(p, {name = GLOW[def.light]})
		lights[name] = {pos = p, node = GLOW[def.light]}
	end
	return stack
end

local STEP, since = 0.2, 0
minetest.register_globalstep(function(dtime)
	since = since + dtime
	if since < STEP then
		return
	end
	for _, player in ipairs(minetest.get_connected_players()) do
		local name, stack = player:get_player_name(), player:get_wielded_item()
		if LAMPS[stack:get_name()] and player:get_hp() > 0 then
			player:set_wielded_item(sa_light.hold(name, player:get_pos(), stack, since))
		elseif lights[name] then
			put_out(name)
		end
	end
	since = 0
end)

minetest.register_on_leaveplayer(function(player)
	put_out(player:get_player_name())
end)
minetest.register_on_dieplayer(function(player)
	put_out(player:get_player_name())
end)

-- A light left behind (the server stopped while it shone) goes when its block loads.
minetest.register_lbm({
	label = "Remove lights left behind",
	name = "sa_light:clear_glow",
	nodenames = {"group:sa_glow"},
	run_at_every_load = true,
	action = function(pos)
		minetest.remove_node(pos)
	end,
})
