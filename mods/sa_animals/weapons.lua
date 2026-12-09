-- Stay Alive: the spear and the throwing stick (the user, 2026-12-08).
--
-- One spear, for fish and other animals alike: "You can make a spear to kill small game
-- and to fish. Jab with the spear--do not throw it" (The Official U.S. Army Survival
-- Handbook, Larsen ed., 2017, ch. 8). "Select a 1.2- to 1.5-meter (4- to 5-foot) long
-- straight hardwood shaft and shave one end to a point" (ch. 12). It reaches further
-- than the hand, by its length (`_length`, mods/sa_world); so that it does not also
-- dig and gather from afar, its punch is a thrust at an animal or a thing lying
-- about, and nothing else.
--
-- What is thrown is the throwing stick, or rabbit stick: "a stout stick as long as your
-- arm ... You can throw it either overhand or sidearm and with considerable force. It
-- is best thrown so that it flies sideways, increasing the chance of hitting the
-- target" (ch. 8); "Shave off two opposite sides so that the stick is flat like a
-- boomerang" (ch. 12). The place key throws either. What it meets on its way is hit
-- and killed: the stick, flying sideways, sweeps SWEEP m to each side, the spear only
-- its point. So it is the aim that counts, and a thrown spear mostly misses. A spear
-- turns along its flight and stands in soft ground or wood until it is pulled out, as
-- in Exile (its spears mod, by Echoes91, LGPL 2.1; the sounds are from there, CC BY
-- 3.0); stone and ice it does not enter, and they wear either the more (the user,
-- 2026-12-08).

local W = {SPEED = 18, SWEEP = {["sa_animals:throwing_stick"] = 0.35, ["sa_animals:spear"] = 0.05}}
sa_animals.weapons = W
local SPEAR = "sa_animals:spear"
local GRAVITY = 9.81
local HALF = 0.5            -- m from a spear's middle to where it has gone in
local BODY = 0.17           -- half the breadth of an animal, m
local STARTLE = 5           -- m about where it comes down, that animals take fright
local WEAR = 65535 / 50     -- a throw's (game choice)
local WEAR_HARD = 65535 / 10  -- against stone or ice (game choice)

-- How a spear flying at velocity `v` is turned. Its picture stands upright, its point
-- at the upper right.
function W.rotation(v)
	return vector.new(0, minetest.dir_to_yaw(v) + math.pi / 2, math.pi / 4 - math.asin(v.y / vector.length(v)))
end

-- Send `stack`'s item flying from `pos` at velocity `v`. Returns the object.
function W.fly(pos, stack, v, thrower)
	local obj = minetest.add_entity(pos, "sa_animals:thrown",
		minetest.serialize({stack = ItemStack(stack):peek_item():to_string()}))
	if obj then
		obj:get_luaentity()._thrower = thrower
		obj:set_velocity(v)
	end
	return obj
end

-- The place key acts on what is pointed at, if that has an action; else it throws.
local function throw(stack, thrower, pointed)
	local acted = pointed.type == "node" and sa_craft.node_action(stack, thrower, pointed)
	if acted then
		return acted
	end
	local from = vector.offset(thrower:get_pos(), 0, thrower:get_properties().eye_height, 0)
	local v = vector.add(thrower:get_velocity(), vector.multiply(thrower:get_look_dir(), W.SPEED))
	local obj = W.fly(from, stack, v, thrower)
	if obj then
		obj:set_rotation(stack:get_name() == SPEAR and W.rotation(v) or vector.new(math.pi / 2, 0, 0))  -- the stick flat
		minetest.sound_play("sa_animals_throw", {pos = from, gain = 0.5, max_hear_distance = 20}, true)
		stack:take_item()
	end
	return stack
end

minetest.register_tool("sa_animals:spear", {
	description = "Spear\n(punch thrusts, with a long reach; place key throws it)",
	inventory_image = "sa_animals_spear.png",
	wield_scale = {x = 2, y = 2, z = 1},
	groups = {spear = 1},
	_length = 1.2,
	on_use = function(_, user, pointed)
		if pointed.type == "object" then  -- which may wear the spear: so nothing is returned
			pointed.ref:punch(user, 1, {full_punch_interval = 1, damage_groups = {fleshy = 4}}, user:get_look_dir())
		end
	end,
	on_place = throw,
	on_secondary_use = throw,
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:spear",
	items = {"default:stick 2"},  -- a long one
	tools = {"group:blade"},
	always_known = true,
})

minetest.register_tool("sa_animals:throwing_stick", {
	description = "Throwing Stick\n(place key throws it)",
	inventory_image = "sa_animals_throwing_stick.png",
	groups = {club = 1},
	on_place = throw,
	on_secondary_use = throw,
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:throwing_stick",
	items = {"default:stick"},
	tools = {"group:blade"},
	always_known = true,
})

-- In the air. Its static data is the thing thrown.
local function nearest_on(from, to, p)
	local d = vector.subtract(to, from)
	local l2 = vector.dot(d, d)
	local s = l2 > 0 and math.max(0, math.min(1, vector.dot(vector.subtract(p, from), d) / l2)) or 0
	return vector.add(from, vector.multiply(d, s)), s
end

local function animals()
	local list = {}
	for _, ent in pairs(minetest.luaentities) do
		local p = ent._scare and ent.object:get_pos()
		if p then
			list[#list + 1] = {ent = ent, pos = vector.offset(p, 0, 0.15, 0)}
		end
	end
	return list
end

local function drop(self, p)
	minetest.add_item(p, self._stack)
	self.object:remove()
end

-- It stops at `p`, flying toward `dir` against the node at `at`, if any, startling what
-- is near; a throw wears it. A spear that has struck soft ground or wood stands there.
local function come_down(self, p, dir, at)
	local name = at and minetest.get_node(at).name
	local def, hard = name and minetest.registered_nodes[name], name and minetest.get_item_group(name, "cracky") > 0
	if self._thrower and self._thrower:get_pos() then
		for _, a in ipairs(animals()) do
			if vector.distance(a.pos, p) <= STARTLE then
				a.ent:_scare(self._thrower)
			end
		end
	end
	self._stack:add_wear(hard and WEAR_HARD or WEAR)
	local broken = self._stack:is_empty()
	minetest.sound_play(broken and "default_tool_breaks" or "sa_animals_hit",
		{pos = p, gain = 0.5, max_hear_distance = 20}, true)
	if broken then
		self.object:remove()
	elseif def and def.walkable and not hard and self._stack:get_name() == SPEAR then
		self._stuck = at
		self.object:set_velocity(vector.zero())
		self.object:set_acceleration(vector.zero())
		self.object:set_pos(vector.subtract(p, vector.multiply(dir, HALF)))
		self.object:set_properties({pointable = true})
	else
		drop(self, dir and vector.subtract(p, vector.multiply(dir, 0.2)) or p)
	end
end

minetest.register_entity("sa_animals:thrown", {
	initial_properties = {
		physical = false,
		pointable = false,
		selectionbox = {-0.4, -0.4, -0.4, 0.4, 0.4, 0.4},
		visual = "wielditem",
		visual_size = {x = 0.35, y = 0.35},
	},
	on_activate = function(self, staticdata)
		local data = minetest.deserialize(staticdata) or {}
		self._stack, self._stuck = ItemStack(data.stack), data.stuck
		if self._stack:is_empty() then
			self.object:remove()
			return
		end
		local name = self._stack:get_name()
		self.object:set_properties({wield_item = name, pointable = self._stuck ~= nil,
			automatic_rotate = name ~= SPEAR and 15 or 0})
		self.object:set_acceleration(vector.new(0, self._stuck and 0 or -GRAVITY, 0))
	end,
	get_staticdata = function(self)
		return minetest.serialize({stack = self._stack:to_string(), stuck = self._stuck})
	end,
	on_punch = function(self, puncher)
		if puncher and puncher:is_player() then
			self._stack = puncher:get_inventory():add_item("main", self._stack)
			if self._stack:is_empty() then
				self.object:remove()
			end
		end
		return true
	end,
	on_step = function(self, dtime)
		local to = self.object:get_pos()
		if self._stuck then  -- until what it stands in is gone
			self._waited = (self._waited or 0) + dtime
			if self._waited >= 1 then
				self._waited = 0
				local def = minetest.registered_nodes[minetest.get_node(self._stuck).name]
				if def and not def.walkable then
					drop(self, to)
				end
			end
			return
		end
		local from = self._at or to
		self._at = to
		local node
		local dir = vector.direction(from, to)
		for hit in minetest.raycast(from, to, false, true) do
			local def = minetest.registered_nodes[minetest.get_node(hit.under).name]
			if not def or def.walkable or def.liquidtype ~= "none" then
				node, to = hit.under, hit.intersection_point
				break
			end
		end
		local struck, first
		for _, a in ipairs(animals()) do
			local p, s = nearest_on(from, to, a.pos)
			if vector.distance(p, a.pos) <= BODY + (W.SWEEP[self._stack:get_name()] or 0) and (not first or s < first) then
				struck, first = a, s
			end
		end
		if struck then
			if self._thrower and self._thrower:get_pos() then
				minetest.chat_send_player(self._thrower:get_player_name(), ("You hit a %s."):format(struck.ent._name))
			end
			sa_animals.take(struck.ent)
			come_down(self, struck.pos)
		elseif node then
			come_down(self, to, dir, node)
		elseif self._stack:get_name() == SPEAR then
			self.object:set_rotation(W.rotation(self.object:get_velocity()))
		end
	end,
})
