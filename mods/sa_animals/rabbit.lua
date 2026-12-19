-- Stay Alive: rabbits, standing in for hares too. They freeze when they see you far
-- off, and bolt when you come nearer, dodging. The throwing stick (weapons.lua) is
-- "very effective against small game that stops and freezes as a defense" (The Official
-- U.S. Army Survival Handbook, Larsen ed., 2017, ch. 8). The model and textures are
-- our own.

-- A rabbit freezes when a player is within FREEZE m, and bolts within BOLT m, or
-- BOLT_SNEAK m of one who creeps (the sneak key). It runs at RUN m/s, faster than a
-- player (6.4), for FRIGHT_S seconds after it last took fright. Game choices.
local R = {FREEZE = 28, BOLT = 14, BOLT_SNEAK = 7, FRIGHT_S = 6, RUN = 10, WALK = 1.2}
-- Cornered, it swims (as rabbits can, a little), at SWIM m/s, for land within REACH m.
-- Game choices.
R.SWIM, R.REACH = 1, 8
-- One in water longer than WET_S s (stuck: its swim for land takes some 8 at most) is
-- taken away, its block's number unchanged, so that another is made at one of the
-- block's places, out of sight (numbers.lua; the user, 2026-12-10). Game choice.
R.WET_S = 20
sa_animals.rabbit = R

function R.mood(distance, sneaking)
	return distance <= (sneaking and R.BOLT_SNEAK or R.BOLT) * sa_animals.shyness() and "bolt"
		or distance <= R.FREEZE and "freeze" or nil
end

-- The way it runs, in legs of 8 to 16 m (R.LEG_S): away from the danger, then at a right
-- angle to that, to either side, and so on (the user, 2026-12-08: run straight, it was
-- too easy to follow). But with the danger close behind (R.CLOSE m) only away: a turn
-- would let it be headed off. Each leg is drawn about that way (sa_animals.about).
R.LEG_S, R.CLOSE = {0.8, 1.6}, 8
function R.heading(away, leg, distance)
	local way = away
	if leg % 2 == 0 and distance >= R.CLOSE then
		way = away + (math.random() < 0.5 and 1 or -1) * math.pi / 2
	end
	return sa_animals.about(way, sa_animals.FLEEING)
end

-- At ease it rests 4 to 10 s between legs (game choice): so on average it goes at PACE m/s.
R.REST = {4, 10}
local leg = sa_animals.LEG[1] * (1 + math.log(sa_animals.LEG[2] / sa_animals.LEG[1]))  -- mean, m
R.PACE = leg / (leg / R.WALK + (R.REST[1] + R.REST[2]) / 2)

minetest.register_craftitem("sa_animals:rabbit", {
	description = "Rabbit",
	inventory_image = "sa_animals_rabbit_item.png",
})
minetest.register_craftitem("sa_animals:rabbit_meat", {
	description = "Rabbit Meat",
	inventory_image = "sa_animals_rabbit_meat.png",
})
-- Skinned and cut up with a blade, a rabbit gives some 600 g of meat, in four pieces
-- (game choice); wild rabbit, raw, 114 kcal per 100 g (USDA, by way of sites that copy
-- it). "The most effective way to prevent intestinal parasites is to avoid uncooked
-- meat" (FM 21-76, 1992, p. 37): raw, one piece in ten makes you ill (game choice);
-- roasted over a fire in 30 body minutes (game choice), it does not.
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:rabbit_meat 4",
	items = {"sa_animals:rabbit"},
	tools = {"group:blade"},
	always_known = true,
	after_craft = sa_food.keep_stage,  -- as far gone as the rabbit was
	byproducts = {"sa_animals:offal"},  -- gutted as it is cut up
})
sa_food.register("sa_animals:rabbit_meat", {kg = 0.15, per_100g = 114, what = "a piece of rabbit, raw", raw = 1 / 10})
sa_food.perishable("sa_animals:rabbit_meat", 2)  -- spoiled in two game days at 20 C (mods/sa_food, spoil.lua)
sa_food.perishable("sa_animals:rabbit", 2)       -- whole, the same; its meat keeps how far gone it is
sa_food.cookable("sa_animals:rabbit_meat", "sa_animals:rabbit_meat_cooked", 30, "Roasted Rabbit Meat",
	"a piece of rabbit, roasted")

-- Whether a rabbit can go on a step that way (or reach ground `metres` off): ground at
-- most a square up or three down, and not water unless it may `swim`.
local function clear(pos, yaw, swim, metres)
	local height, wet = mobkit.get_terrain_height(mobkit.get_node_pos(mobkit.pos_translate2d(pos, yaw, metres or 1.2)), 4)
	return height ~= nil and (swim or not wet) and height - pos.y <= 1.1 and pos.y - height <= 3
end

-- Whether, swimming, it finds land within R.REACH m that way.
local function landing(pos, yaw)
	for metres = 1, R.REACH do
		if clear(pos, yaw, false, metres) then
			return true
		end
	end
	return false
end

local function halt(self)
	self.object:set_velocity(vector.new(0, self.object:get_velocity().y, 0))
end

-- Hop on toward `yaw`, or the nearest clear way to it: that way at once, turning to face
-- it (moving the way it faced while it turned, a rabbit fleeing along a bank ran into the
-- water; the user, 2026-12-09). Of two ways as near, first the one to the side it already
-- faces: taking now one side, now the other, it ran up and down a bank (the user,
-- 2026-12-10). It keeps out of water, unless `fleeing` with no way on land short of a
-- turn back toward the danger (over 2 rad): then it swims. In water it swims for land,
-- the nearest way to `yaw` with land within reach, else home.
local function hop(self, yaw, speed, fleeing)
	local pos = self.object:get_pos()
	local side = math.sin(self.object:get_yaw() - yaw) < 0 and -1 or 1
	local way
	if self.isinliquid then
		speed = R.SWIM
		way = sa_animals.way(yaw, function(y) return landing(pos, y) end, side)
			or minetest.dir_to_yaw(vector.direction(pos, self._home))
	else
		way = sa_animals.way(yaw, function(y) return clear(pos, y) end, side)
		if fleeing and not (way and math.abs(way - yaw) < 2) then
			way = sa_animals.way(yaw, function(y) return clear(pos, y, true) end, side)
		end
	end
	if not way then
		halt(self)
		return
	end
	sa_animals.turn(self, way, 12)
	local v = vector.multiply(minetest.yaw_to_dir(way), speed)
	v.y = self.isonground and 2 or self.object:get_velocity().y
	self.object:set_velocity(v)
end

local function bolt(self, from)
	self._fleeing, self._from = self.time_total + R.FRIGHT_S * sa_animals.shyness(), from
end

local function brain(self)
	local now, pos = self.time_total, self.object:get_pos()
	self._wet = self.isinliquid and (self._wet or 0) + self.dtime or 0
	if self._wet > R.WET_S then
		self.object:remove()
		return
	end
	if sa_animals.moved(self, pos) then
		return
	end
	self._unlooked = (self._unlooked or 0) + self.dtime  -- (mobkit.timer keeps only whole seconds)
	if self._unlooked >= 0.3 then
		self._unlooked, self._frozen = 0, nil
		for _, player in ipairs(minetest.get_connected_players()) do
			local mood = R.mood(vector.distance(pos, player:get_pos()), player:get_player_control().sneak)
			if mood == "bolt" then
				bolt(self, player)
			elseif mood == "freeze" then
				self._frozen = true
			end
		end
	end
	local danger = self._fleeing and now < self._fleeing and self._from:get_pos()
	if danger then
		local distance = vector.distance(danger, pos)
		if not self._leg or now > self._leg_ends or (distance < R.CLOSE and self._leg % 2 == 0) then
			self._leg = (self._leg or 0) + 1
			self._run = R.heading(minetest.dir_to_yaw(vector.direction(danger, pos)), self._leg, distance)
			self._leg_ends = now + R.LEG_S[1] + math.random() * (R.LEG_S[2] - R.LEG_S[1])
		end
		hop(self, self._run, R.RUN, true)
		return
	end
	self._fleeing, self._leg = nil, nil
	if self._frozen and not self.isinliquid then
		halt(self)
		return
	end
	-- In heavy rain, home to its warren, and still there.
	if sa_animals.sheltering(pos) and not self.isinliquid then
		local home = vector.subtract(self._home, pos)
		home.y = 0
		self._way = nil
		if vector.length(home) > 1 then
			hop(self, minetest.dir_to_yaw(home), R.WALK)
		else
			halt(self)
		end
		return
	end
	-- Otherwise it grazes, hopping a leg about its home now and then (REST s between).
	if now > (self._until or 0) then
		if self._way then
			self._way, self._until = nil, now + R.REST[1] + (R.REST[2] - R.REST[1]) * math.random()
		else
			local yaw, metres = sa_animals.roam(self)
			self._way, self._until = yaw, now + metres / R.WALK
		end
	end
	if self._way or self.isinliquid then
		hop(self, self._way or self.object:get_yaw(), R.WALK)
	else
		halt(self)
	end
end

minetest.register_entity("sa_animals:rabbit", {
	initial_properties = {
		physical = true,
		collide_with_objects = false,
		stepheight = 1.1,
		collisionbox = {-0.17, 0, -0.17, 0.17, 0.34, 0.17},
		visual = "mesh",
		mesh = "sa_animals_rabbit.obj",
		textures = {"sa_animals_rabbit.png"},
		visual_size = {x = 10, y = 10},
		backface_culling = false,
		static_save = false,  -- made from the numbers (numbers.lua)
	},
	_name = "rabbit",
	_item = "sa_animals:rabbit",
	_scare = bolt,
	_pace = R.PACE,
	buoyancy = 0.9,
	on_step = mobkit.stepfunc,
	on_activate = sa_animals.activate,
	logic = brain,
	on_punch = sa_animals.punched,
})

-- Where they are: on open ground lit by day, by the hectare (100 m a side): two where
-- grass grows, a third as many on the litter of conifers and in snow, a quarter in
-- deserts (game choices; few, by the side of what real land can carry). Plants may
-- stand on it. Snow counts where it lies on earth or sand, not on trees.
local LAND = {
	["default:dirt_with_grass"] = 2, ["default:dirt_with_dry_grass"] = 2, ["default:dry_dirt_with_dry_grass"] = 2,
	["default:dirt_with_coniferous_litter"] = 2 / 3, ["default:dirt_with_snow"] = 2 / 3, ["default:snow"] = 2 / 3,
	["default:silver_sand"] = 1 / 2, ["default:desert_sand"] = 1 / 2,
}
local NAMES = {}
for name in pairs(LAND) do
	NAMES[#NAMES + 1] = name
end

function R.places(minp, maxp)
	local places, capacity = {}, 0
	for _, p in ipairs(minetest.find_nodes_in_area(minp, maxp, NAMES)) do
		local above = vector.offset(p, 0, 1, 0)
		local def = minetest.registered_nodes[minetest.get_node(above).name]
		if def and not def.walkable and def.liquidtype == "none" and (minetest.get_natural_light(above, 0.5) or 0) >= 8 then
			local name = minetest.get_node(p).name
			local snow = name == "default:snow"
			if not snow or minetest.get_item_group(minetest.get_node(vector.offset(p, 0, -1, 0)).name, "crumbly") > 0 then
				places[#places + 1] = vector.offset(p, 0, snow and -0.2 or 0.5, 0)
				capacity = capacity + LAND[name] / 10000
			end
		end
	end
	return places, capacity
end

sa_animals.numbers.register("sa_animals:rabbit", R.places)
