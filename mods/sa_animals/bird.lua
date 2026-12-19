-- Stay Alive: birds, of three kinds, each standing in for the birds of a kind of place
-- that a survivor might take, as the rabbit stands in for hares too (the user,
-- 2026-12-11: "Much like we don't have every species of conifer, we want animal
-- types"): the pigeon of woodland (pigeons, doves, grouse), the quail of open grass
-- (quail, partridges), the duck of still water and its banks (ducks, coots). One body,
-- with a skin and a size to each kind, and the habits of its kind. "All species of
-- birds are edible"; "You can take pigeons, as well as some other species, from their
-- roost at night by hand"; "Roosting sites and waterholes are some of the most
-- promising areas for trapping or snaring" (FM 21-76, 1992, p. 115). The model and
-- textures are our own.

local B = {}
sa_animals.bird = B

-- Each kind: where it roosts at night (`roost`: a treetop, the ground, the water);
-- whether, frightened, it may come down in a tree (`perches`), or comes down only on
-- water and swims (`swims`); it flies off from a player within flush[1] m, or flush[2]
-- m of one who creeps (the sneak key); it flies a leg of `flight` m, rising `climb` m
-- over the higher end; its `size` (a pigeon's 10); the pieces of meat it gives. Game
-- choices: the pigeon wary, into the trees when frightened; the quail sitting tight in
-- the grass, flying low and short; the duck the warier, off over the water.
B.KINDS = {
	pigeon = {roost = "tree", perches = true, flush = {12, 6}, flight = {20, 40}, climb = 5, size = 10, pieces = 2},
	quail = {roost = "ground", flush = {3, 1.5}, flight = {12, 25}, climb = 1.5, size = 7, pieces = 1},
	duck = {roost = "water", swims = true, flush = {20, 12}, flight = {30, 60}, climb = 4, size = 14, pieces = 3},
}
-- Roosting at night, a bird flies off only from one within ROOST_FLUSH m who does not
-- creep. Birds fly at FLY m/s, walk or swim at WALK m/s, rest REST s between legs, and
-- stay frightened FRIGHT_S s. Game choices.
B.ROOST_FLUSH, B.FLY, B.WALK, B.REST, B.FRIGHT_S = 2, 10, 0.5, {3, 8}, 8

function B.flushes(kind, distance, sneaking, roosting)
	local s = sa_animals.shyness()
	if roosting then
		return not sneaking and distance <= B.ROOST_FLUSH * s
	end
	return distance <= B.KINDS[kind].flush[sneaking and 2 or 1] * s
end

-- Night, by the time of day (0 to 1): roosting time, dusk to dawn (game choice: 18:43
-- to 5:17, about when the sky darkens and lightens).
function B.night(tod)
	return tod < 0.22 or tod > 0.78
end

-- Plucked and cut up with a blade at a crafting spot, a bird gives pieces of meat of
-- some 125 g: a quail one, a pigeon two (a ready-to-cook squab of a pound yields 251 g
-- of meat), a duck three (game choices). Raw, meat only, by 100 g: squab 142 kcal,
-- quail 134, wild duck breast 123 (USDA, by way of sites that copy it): some 135. "After
-- killing the bird, remove its feathers by either plucking or skinning" (FM 21-76,
-- p. 141). Raw, one piece in ten makes you ill, as rabbit (FM 21-76, p. 37; game
-- choice); roasted over a fire in 25 body minutes (game choice), it does not.
minetest.register_craftitem("sa_animals:bird_meat", {
	description = "Bird Meat",
	inventory_image = "sa_animals_bird_meat.png",
})
sa_food.register("sa_animals:bird_meat", {kg = 0.125, per_100g = 135, what = "a piece of bird, raw", raw = 1 / 10})
sa_food.perishable("sa_animals:bird_meat", 2)  -- spoiled in two game days at 20 C (mods/sa_food, spoil.lua)
sa_food.cookable("sa_animals:bird_meat", "sa_animals:bird_meat_cooked", 25, "Roasted Bird Meat",
	"a piece of bird, roasted")
for name, k in pairs(B.KINDS) do
	k.name = name
	minetest.register_craftitem("sa_animals:" .. name, {
		description = (name:gsub("^%l", string.upper)),
		inventory_image = "sa_animals_" .. name .. "_item.png",
	})
	crafting.register_recipe({
		type = "crafting_spot",
		output = "sa_animals:bird_meat " .. k.pieces,
		items = {"sa_animals:" .. name},
		tools = {"group:blade"},
		always_known = true,
		after_craft = sa_food.keep_stage,  -- as far gone as the bird was
		byproducts = {"sa_animals:offal"},  -- gutted as it is cut up
	})
	sa_food.perishable("sa_animals:" .. name, 2)  -- whole, as its meat (mods/sa_food, spoil.lua)
end

local function tree(def)
	return (def.groups.leaves or 0) > 0 or (def.groups.tree or 0) > 0
end

-- Where a bird of kind `k` may come down in the column at (x, z), searching from y + 8
-- down to y - 20: a duck on open water only; the others on the ground, through leaves
-- and trunks, not on water, or on the first solid thing, treetops too, if it `perches`
-- and may `perch` now. None where the map is not loaded. Returns where it would stand.
function B.land(k, x, y, z, perch)
	for h = math.floor(y) + 8, math.floor(y) - 20, -1 do
		local node = minetest.get_node_or_nil(vector.new(x, h, z))
		local def = node and minetest.registered_nodes[node.name]
		if not def then
			return nil
		end
		if def.liquidtype ~= "none" then
			return k.swims and def.liquidtype == "source" and vector.new(x, h + B.AFLOAT, z) or nil
		end
		if def.walkable then
			if k.swims then
				return nil
			end
			if not tree(def) or (k.perches and perch) then
				return vector.new(x, h + 0.5, z)
			end
		end
	end
end

-- Whether a bird can go a step that way: a duck on the water, under open air; the
-- others on ground, not water, at most half a square up or a square down.
function B.clear(k, pos, yaw)
	local ahead = mobkit.pos_translate2d(pos, yaw, 0.6)
	if k.swims then
		local p = vector.round(ahead)
		return minetest.get_item_group(minetest.get_node(p).name, "water") > 0
			and minetest.get_node(vector.offset(p, 0, 1, 0)).name == "air"
	end
	local height, wet = mobkit.get_terrain_height(mobkit.get_node_pos(ahead), 2)
	return height ~= nil and not wet and height - pos.y <= 0.6 and pos.y - height <= 1.1
end

-- Take flight to `to`: steeply up to `climb` m over the higher end, level, and down at
-- the end, each slope a quarter of the way at most (no more than RISE m along): not a
-- peak midway, which made a short flight look like a bounce (the user, 2026-12-11,
-- "Ducks seem to 'bounce' a lot"). To be gone there, if `gone` (it has flown off out of
-- sight: the numbers make it again elsewhere).
B.RISE = 4
local function take_off(self, to, gone)
	local pos, k = self.object:get_pos(), B.KINDS[self._kind]
	local level = math.max(pos.y, to.y) + k.climb
	local flat = vector.new(to.x - pos.x, 0, to.z - pos.z)
	local along = math.min(B.RISE, vector.length(flat) / 4)
	local dir = vector.length(flat) > 0 and vector.normalize(flat) or vector.zero()
	local up = vector.add(vector.new(pos.x, level, pos.z), vector.multiply(dir, along))
	local down = vector.subtract(vector.new(to.x, level, to.z), vector.multiply(dir, along))
	local path, metres, from = {up, down, to}, 0, pos
	for _, p in ipairs(path) do
		metres, from = metres + vector.distance(from, p), p
	end
	self._flight = {path = path, i = 1, to = to, ends = self.time_total + metres / B.FLY + 2, gone = gone}
	self._roosting, self._way = nil, nil
	self.object:set_properties({physical = false})
end

local function land(self)
	local f = self._flight
	if f.gone then
		self.object:remove()
		return
	end
	self._flight, self._frame = nil, nil
	self.object:set_properties({physical = true, mesh = "sa_animals_bird.obj"})
	self.object:set_pos(f.to)
	self.object:set_velocity(vector.zero())
end

-- In flight, its wings beat: up, down, five times a second.
local function fly(self)
	local f, pos = self._flight, self.object:get_pos()
	local aim = f.path[f.i]
	if vector.distance(pos, aim) < 0.5 or self.time_total > f.ends then
		if f.i < #f.path and self.time_total <= f.ends then
			f.i = f.i + 1
			return
		end
		land(self)
		return
	end
	local frame = math.floor(self.time_total * 10) % 2 == 0 and "sa_animals_bird_up.obj" or "sa_animals_bird_down.obj"
	if frame ~= self._frame then
		self._frame = frame
		self.object:set_properties({mesh = frame})
	end
	local v = vector.multiply(vector.direction(pos, aim), B.FLY)
	self.object:set_velocity(v)
	self.object:set_acceleration(vector.zero())  -- (mobkit sets gravity each step before)
	sa_animals.turn(self, minetest.dir_to_yaw(v), 12)
end

-- Fly off about `yaw`, a leg of its kind's flight, to where it may come down; finding
-- none, on out of sight.
local function fly_off(self, yaw)
	local pos, k = self.object:get_pos(), B.KINDS[self._kind]
	local heading
	for _ = 1, 6 do
		heading = sa_animals.about(yaw, sa_animals.FLEEING)
		local metres = k.flight[1] + math.random() * (k.flight[2] - k.flight[1])
		local p = vector.round(mobkit.pos_translate2d(pos, heading, metres))
		local to = B.land(k, p.x, pos.y, p.z, true)
		if to then
			take_off(self, to)
			return
		end
	end
	take_off(self, vector.offset(mobkit.pos_translate2d(pos, heading, k.flight[2]), 0, 10, 0), true)
end

-- Frightened, it flies off, and puts up those of its kind within TOGETHER m: the flock
-- goes together (game choice).
B.TOGETHER = 10
local function scare(self, from)
	self._fleeing, self._from = self.time_total + B.FRIGHT_S, from
	local pos, danger = self.object:get_pos(), from and from:get_pos()
	if not self._flight then
		fly_off(self, danger and minetest.dir_to_yaw(vector.direction(danger, pos)) or math.random() * 2 * math.pi)
	end
	for _, obj in ipairs(minetest.get_objects_inside_radius(pos, B.TOGETHER)) do
		local other = obj:get_luaentity()
		if other and other ~= self and other.name == self.name and not other._fleeing then
			other:_scare(from)
		end
	end
end

-- A swimming bird afloat: the height it keeps on the water it is on (or just over,
-- bobbing), nil if none. It is held there, as a fish keeps its depth: mobkit's
-- buoyancy alone left it bouncing (the user, 2026-12-11).
B.AFLOAT = 0.35  -- over the water square's middle
local function water_at(p)
	return minetest.get_item_group(minetest.get_node(p).name, "water") > 0
end
local function afloat(pos)
	local p = vector.round(pos)
	for _ = 1, 2 do
		if water_at(p) and not water_at(vector.offset(p, 0, 1, 0)) then
			return p.y + B.AFLOAT
		end
		p.y = p.y - 1
	end
end

local function in_tree(pos)
	local def = minetest.registered_nodes[minetest.get_node(vector.round(vector.offset(pos, 0, -0.6, 0))).name]
	return def ~= nil and tree(def)
end

local function brain(self)
	local k, now, pos = B.KINDS[self._kind], self.time_total, self.object:get_pos()
	if self._flight then
		fly(self)
		return
	end
	if sa_animals.moved(self, pos) then
		return
	end
	self._unlooked = (self._unlooked or 0) + self.dtime
	if self._unlooked >= 0.3 then
		self._unlooked = 0
		for _, player in ipairs(minetest.get_connected_players()) do
			if B.flushes(k.name, vector.distance(pos, player:get_pos()), player:get_player_control().sneak, self._roosting) then
				scare(self, player)
				return
			end
		end
	end
	-- Night, or heavy rain but for a duck, is for roosting.
	local night = B.night(minetest.get_timeofday()) or (not k.swims and sa_animals.sheltering(pos))
	if self._fleeing and now >= self._fleeing then
		self._fleeing = nil
	end
	local frightened = self._fleeing ~= nil
	if night and not self._roosting and not frightened then
		-- To roost, at its home.
		if vector.distance(pos, self._home) < 0.6 then
			self._roosting = true
		else
			take_off(self, self._home)
			return
		end
	elseif not night and not frightened and (self._roosting or (k.perches and in_tree(pos))) then
		-- Up for the day; out of a tree, down to feed a few metres from its roost.
		self._roosting = nil
		if k.perches then
			local p = vector.round(mobkit.pos_translate2d(self._home, math.random() * 2 * math.pi, 3 + math.random() * 8))
			local to = B.land(k, p.x, self._home.y, p.z, false)
			if to then
				take_off(self, to)
				return
			end
		end
	end
	local v, level = self.object:get_velocity(), k.swims and afloat(pos)
	if level then
		v.y = math.max(-1, math.min(1, 4 * (level - pos.y)))
	end
	if self._roosting then
		self.object:set_velocity(vector.new(0, level and v.y or 0, 0))
		return
	end
	-- Feeding: a short walk, or swim, now and then, about its roost.
	if now > (self._until or 0) then
		if self._way then
			self._way, self._until = nil, now + B.REST[1] + (B.REST[2] - B.REST[1]) * math.random()
		else
			local yaw, metres = sa_animals.roam(self)
			self._way, self._until = yaw, now + math.min(metres, 6) / B.WALK
		end
	end
	if self._way then
		local way = sa_animals.way(self._way, function(y) return B.clear(k, pos, y) end)
		if way then
			sa_animals.turn(self, way, 8)
			local d = vector.multiply(minetest.yaw_to_dir(way), B.WALK)
			self.object:set_velocity(vector.new(d.x, v.y, d.z))
			return
		end
		self._way = nil
	end
	self.object:set_velocity(vector.new(0, v.y, 0))
end

-- Where they are, each kind made at its roost: a pigeon on a treetop (leaves with open
-- air over them), one to some 750 such squares, about two to a hectare of woodland; a
-- quail on grass, two to a hectare; a duck on still water (the sea's too) at the bank,
-- one to some 100 squares of it, a quarter as many in the deserts (at their shores and
-- springs) and none on the ice sheet. All under open sky. Game choices, about as many
-- birds as rabbits (the user, 2026-12-11: "Why would birds be more rare than
-- rabbits?"; of the ducks, first one to 40 squares of bank, "There seem to be a lot of
-- ducks too ... and they don't seem to flock").
-- And they go in flocks, pairs and coveys: their numbers lie in patches, a PATCH m
-- square of the land holding a kind with a chance of one in FLOCK, and then FLOCK times
-- its share (game choices). The birds of a block share a home (numbers.lua).
B.FLOCK, B.PATCH = 4, 64
function B.patch(kind, pos)
	local c = vector.floor(vector.divide(pos, B.PATCH))
	local seed = minetest.hash_node_position(vector.new(c.x, B.KINDS[kind].salt, c.z))
	return PcgRandom(seed):next(1, B.FLOCK) == 1 and B.FLOCK or 0
end
B.KINDS.pigeon.salt, B.KINDS.quail.salt, B.KINDS.duck.salt = 101, 202, 303
function B.duck_share(biome)
	if biome:find("^icesheet") then
		return 0
	end
	return (biome:find("^desert") or biome:find("^sandstone_desert") or biome:find("^cold_desert")) and 1 / 4 or 1
end
local function duck_weight(p)
	local data = minetest.get_biome_data(p)
	return B.duck_share(data and minetest.get_biome_name(data.biome) or "")
end
local LIT = 14  -- of 15, at noon
local function open(p)
	return (minetest.get_natural_light(vector.offset(p, 0, 1, 0), 0.5) or 0) >= LIT
end
local LEAVES = {"default:leaves", "default:jungleleaves", "default:pine_needles", "default:aspen_leaves",
	"default:acacia_leaves"}
local GRASS = {"default:dirt_with_grass", "default:dirt_with_dry_grass", "default:dry_dirt_with_dry_grass"}
local WATER = {"default:water_source", "default:river_water_source"}
local SIDES = {vector.new(1, 0, 0), vector.new(-1, 0, 0), vector.new(0, 0, 1), vector.new(0, 0, -1)}

function B.KINDS.pigeon.places(minp, maxp)
	local places = {}
	for _, p in ipairs(minetest.find_nodes_in_area_under_air(minp, maxp, LEAVES)) do
		if open(p) then
			places[#places + 1] = vector.offset(p, 0, 0.5, 0)
		end
	end
	local patch = B.patch("pigeon", minp)
	return patch > 0 and places or {}, #places / 750 * patch
end

function B.KINDS.quail.places(minp, maxp)
	local places = {}
	for _, p in ipairs(minetest.find_nodes_in_area(minp, maxp, GRASS)) do
		local def = minetest.registered_nodes[minetest.get_node(vector.offset(p, 0, 1, 0)).name]
		if def and not def.walkable and def.liquidtype == "none" and open(p) then
			places[#places + 1] = vector.offset(p, 0, 0.5, 0)
		end
	end
	local patch = B.patch("quail", minp)
	return patch > 0 and places or {}, #places * 2 / 10000 * patch
end

function B.KINDS.duck.places(minp, maxp)
	local places, weight, patch = {}, 0, B.patch("duck", minp)
	if patch == 0 then
		return places, 0
	end
	for _, p in ipairs(minetest.find_nodes_in_area_under_air(minp, maxp, WATER)) do
		local bank = false
		for _, d in ipairs(SIDES) do
			local q = minetest.get_node_or_nil(vector.add(p, d))
			bank = bank or (q ~= nil and minetest.get_item_group(q.name, "water") == 0)
		end
		local w = bank and open(p) and duck_weight(p) or 0
		if w > 0 then
			places[#places + 1] = vector.offset(p, 0, B.AFLOAT, 0)
			weight = weight + w
		end
	end
	return places, weight / 100 * patch
end

for name, k in pairs(B.KINDS) do
	local s = k.size / 10
	minetest.register_entity("sa_animals:" .. name, {
		initial_properties = {
			physical = true,
			collide_with_objects = false,
			stepheight = 0.6,
			collisionbox = {-0.1 * s, 0, -0.1 * s, 0.1 * s, 0.27 * s, 0.1 * s},
			visual = "mesh",
			mesh = "sa_animals_bird.obj",
			textures = {"sa_animals_" .. name .. ".png"},
			visual_size = {x = k.size, y = k.size},
			backface_culling = false,
			static_save = false,  -- made from the numbers (numbers.lua)
		},
		_name = name,
		_kind = name,
		_item = "sa_animals:" .. name,
		_scare = scare,
		buoyancy = k.swims and 0.4 or 0.9,  -- (mobkit: the part of it under water, afloat)
		on_step = mobkit.stepfunc,
		on_activate = function(self, ...)
			sa_animals.activate(self, ...)
			self._roosting = true  -- made at its roost (numbers.lua puts it at a place)
		end,
		logic = brain,
		on_punch = sa_animals.punched,
	})
	sa_animals.numbers.register("sa_animals:" .. name, k.places)
end
