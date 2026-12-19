-- Stay Alive: fish, of rivers, lakes, ponds and the sea (all water is fresh for
-- now): stand-ins for all small edible kinds (the user, 2026-12-06), of the size of a
-- small brown trout. "Fish represent a good source of protein and fat ... They are
-- usually more abundant than mammal wildlife, and the ways to get them are silent ... fish will
-- rest in places where there is an eddy, such as near rocks. Fish will also gather
-- where there are deep pools" (The Official U.S. Army Survival Handbook, Larsen ed.,
-- 2017, ch. 8). Model and texture: Exile's gundu (Jan Wielkiewicz, CC BY-SA 4.0), a
-- stand-in until a better model is found.

local STILL = {["default:water_source"] = true, ["default:river_water_source"] = true}
sa_animals.STILL = STILL

-- Noticing: a fish takes fright at a player within NOTICE m, or within NOTICE_SNEAK
-- m of one who creeps (the sneak key), and flees at its top speed for a few seconds
-- (game choices). "Place the spear point into the water and slowly move it toward
-- the fish. Then, with a sudden push, impale the fish on the stream bottom" (ch. 8):
-- creeping, you can come within reach (2.85 m from the eyes, mods/sa_world) unseen.
-- That reach is short: from the bank most fish are beyond it, and you must stand in
-- the water, or have a spear (weapons.lua).
sa_animals.NOTICE, sa_animals.NOTICE_SNEAK, sa_animals.FRIGHT_S = 6, 1.5, 4

function sa_animals.alarmed(fish_pos, player_pos, sneaking)
	return vector.distance(fish_pos, player_pos)
		<= (sneaking and sa_animals.NOTICE_SNEAK or sa_animals.NOTICE) * sa_animals.shyness()
end

-- A fish as caught, whole. "Gut fish that is more than 10 centimeters long" (FM 21-76,
-- 1992, p. 95), as these all are: a whole fish is not eaten or roasted (the user,
-- 2026-12-19: "Since our fish are big, force gutting"), nor used as bait ("why would I
-- use a fish as bait to catch a fish"). Gutted with a blade at a crafting spot, it gives
-- the gutted fish and offal (bait), each as far gone as the fish was. Whole, it goes
-- off as the gutted fish does.
local GUT_FIRST = "Gut it first, with a blade at a crafting spot."
minetest.register_craftitem("sa_animals:fish", {
	description = "Fish",
	inventory_image = "sa_animals_fish_item.png",
	on_use = function(stack, user)
		if user and user:is_player() then
			minetest.chat_send_player(user:get_player_name(), GUT_FIRST)
		end
	end,
})
sa_food.perishable("sa_animals:fish", 1)  -- spoiled in a game day at 20 C (mods/sa_food, spoil.lua)
sa_fire.register_cooking("sa_animals:fish", {
	minutes = function()
		return nil, GUT_FIRST
	end,
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:fish_gutted",
	items = {"sa_animals:fish"},
	tools = {"group:blade"},
	always_known = true,
	after_craft = sa_food.keep_stage,
	byproducts = {"sa_animals:offal"},
})

-- The gutted fish. Brown trout, raw, about 112 kcal per 100 g (UK food tables, by way of
-- sites that copy them); a small one, some 180 g of flesh (game choice). "Cook all
-- freshwater fish to kill parasites" (FM 21-76, p. 75): raw, one in ten makes you ill
-- (game choice); roasted on a fire in 15 body minutes (game choice), it does not.
minetest.register_craftitem("sa_animals:fish_gutted", {
	description = "Gutted Fish",
	inventory_image = "sa_animals_fish_item.png^[multiply:#f0d0c8",
})
sa_food.register("sa_animals:fish_gutted", {kg = 0.18, per_100g = 112, what = "a gutted fish, raw", raw = 1 / 10})
sa_food.perishable("sa_animals:fish_gutted", 1)  -- spoiled in a game day at 20 C (mods/sa_food, spoil.lua)
sa_food.cookable("sa_animals:fish_gutted", "sa_animals:fish_cooked", 15, "Roasted Fish", "a fish, roasted")
-- A fish burnt before gutting was forced was "sa_animals:fish_burnt"; worlds keep it.
minetest.register_alias("sa_animals:fish_burnt", "sa_animals:fish_gutted_burnt")

local function still(p)
	return STILL[minetest.get_node(p).name]
end

-- The squares of water at `pos`, the lowest and the highest (of at most 8 down and up).
local function column(pos)
	local p = vector.round(pos)
	local low, high = p.y, p.y
	while low > p.y - 8 and still(vector.new(p.x, low - 1, p.z)) do
		low = low - 1
	end
	while high < p.y + 8 and still(vector.new(p.x, high + 1, p.z)) do
		high = high + 1
	end
	return low, high
end

-- A depth for a leg (the height of a square of water there): the bottom, fleeing (as
-- fish make for deep water); at ease, any (game choices; the user, 2026-12-10: "fish
-- always stay at the same depth?").
function sa_animals.fish_depth(pos, fleeing)
	local low, high = column(pos)
	return fleeing and low or math.random(low, high)
end

-- Swim toward `yaw`, or the nearest way to it through still water, at its depth
-- (self._depth) as the water allows: where the water ahead is shallower, it rises.
local function swim(self, yaw, speed)
	local pos = self.object:get_pos()
	local level = math.floor(pos.y + 0.5)
	local low, high = column(pos)
	local function floor_ahead(y)  -- the lowest water ahead from its level up to the surface here
		local ahead = vector.round(mobkit.pos_translate2d(pos, y, 1))
		for h = level, high do
			if still(vector.new(ahead.x, h, ahead.z)) then
				return h
			end
		end
	end
	local way = sa_animals.way(yaw, function(y) return floor_ahead(y) ~= nil end)
	if not way then
		return
	end
	sa_animals.turn(self, way, 6)
	mobkit.go_forward_horizontal(self, speed)
	local depth = math.max(math.max(low, math.min(high, self._depth or level)), floor_ahead(way))
	local v = self.object:get_velocity()
	v.y = math.max(-1, math.min(1, 2 * (depth - pos.y)))
	self.object:set_velocity(v)
end

local function flee(self, from)
	if not self._fleeing then
		self._leg_ends = 0  -- it turns at once
		minetest.sound_play("default_water_footstep", {pos = self.object:get_pos(), gain = 0.6, max_hear_distance = 10}, true)
	end
	self._fleeing, self._from = self.time_total + sa_animals.FRIGHT_S * sa_animals.shyness(), from
end

local function brain(self)
	local now, pos = self.time_total, self.object:get_pos()
	if sa_animals.moved(self, pos) then
		return
	end
	if mobkit.timer(self, 1) then
		-- Out of water a fish dies in some twenty seconds, and lies there to be taken.
		self._dry = self.isinliquid and 0 or (self._dry or 0) + 1
		if self._dry >= 20 then
			sa_animals.take(self)
			return
		end
		for _, player in ipairs(minetest.get_connected_players()) do
			if sa_animals.alarmed(pos, player:get_pos(), player:get_player_control().sneak) then
				flee(self, player)
				break
			end
		end
	end
	local danger = self._fleeing and now < self._fleeing and self._from:get_pos()
	if not danger then
		self._fleeing = nil
	end
	if now >= (self._leg_ends or 0) then
		if danger then
			self._way = sa_animals.about(minetest.dir_to_yaw(vector.direction(danger, pos)), sa_animals.FLEEING)
			self._leg_ends = now + 1
		else
			local yaw, metres = sa_animals.roam(self)
			self._way, self._leg_ends = yaw, now + metres / self._pace
		end
		self._depth = sa_animals.fish_depth(pos, danger)
	end
	mobkit.animate(self, danger and "fast" or "def")
	swim(self, self._way, danger and self.max_speed or self._pace)
end

minetest.register_entity("sa_animals:fish", {
	initial_properties = {
		physical = true,
		collide_with_objects = true,
		collisionbox = {-0.15, -0.1, -0.15, 0.15, 0.1, 0.15},
		visual = "mesh",
		mesh = "sa_animals_fish.b3d",
		textures = {"sa_animals_fish.png"},
		visual_size = {x = 6, y = 6},
		makes_footstep_sound = false,
		static_save = false,  -- made from the numbers (numbers.lua)
	},
	_name = "fish",
	_item = "sa_animals:fish",
	_scare = flee,
	_pace = 1,  -- m/s, at ease
	max_hp = 10,
	buoyancy = 1,
	springiness = 0.5,
	max_speed = 4,   -- a burst (game choice; Luanti's swimmer makes about 2)
	jump_height = 1.5,
	view_range = sa_animals.NOTICE,
	armor_groups = {fleshy = 100},
	animation = {
		def = {range = {x = 1, y = 20}, speed = 20, loop = true},
		fast = {range = {x = 1, y = 20}, speed = 40, loop = true},
		stand = {range = {x = 20, y = 40}, speed = 20, loop = true},
	},
	on_step = mobkit.stepfunc,
	on_activate = sa_animals.activate,
	logic = brain,
	on_punch = sa_animals.punched,
})

-- Where they are: still water (the sea's too) two squares deep or more, lit by day (not
-- in caves), at the bank, that is beside land or shallower water (game choice: there
-- they can be found and reached). One to some 60 squares of bank on average, a few
-- (game choice: about as many as were placed before the numbers, 2026-12-06). A fish
-- is put in the middle of the top square of water, where it swims: lower, at that
-- square's foot, it struck the bottom of water one deep and could not swim into it
-- (the user, 2026-12-10: wading for fish soaked the clothes).
local LIT = 8  -- of 15, at noon
local SIDES = {vector.new(1, 0, 0), vector.new(-1, 0, 0), vector.new(0, 0, 1), vector.new(0, 0, -1)}

local function deep(p)
	return STILL[minetest.get_node(p).name] and STILL[minetest.get_node(vector.offset(p, 0, -1, 0)).name]
end

local function at_bank(p)
	for _, d in ipairs(SIDES) do
		local q = vector.add(p, d)
		if minetest.get_node_or_nil(q) and not deep(q) then
			return true
		end
	end
	return false
end

function sa_animals.fish_places(minp, maxp)
	local places = {}
	for _, p in ipairs(minetest.find_nodes_in_area_under_air(minp, maxp, {"default:water_source", "default:river_water_source"})) do
		if deep(p) and at_bank(p) and (minetest.get_natural_light(vector.offset(p, 0, 1, 0), 0.5) or 0) >= LIT then
			places[#places + 1] = p
		end
	end
	return places, #places / 60
end

sa_animals.numbers.register("sa_animals:fish", sa_animals.fish_places)
