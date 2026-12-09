-- Stay Alive: how many animals there are (ROADMAP, Phase 4, "Numbers over time").
--
-- The user (2026-12-06): animals should not breed at a rate one notices, but a place
-- hunted out should fill again as others move in; and they should be put on the map
-- near the player according to the carrying capacity of the land there, without
-- always being at it. So each map block (16 squares a side) keeps a number of each
-- kind of animal, and the animals themselves are made from it only near a player.
--
-- Animals wander into a block at random, at a rate of capacity / TURNOVER a day, and
-- each one there leaves (or dies) at a rate of 1 / TURNOVER. So after t days each is
-- still there with a chance of e^(-t / TURNOVER), and the newcomers are Poisson, of
-- mean capacity * (1 - e^(-t / TURNOVER)) (the M/M/infinity queue). Left alone, the
-- number varies about the capacity; hunted out, it comes back with the time constant
-- TURNOVER. This is exact over any stretch of time, so a block is worked out only when
-- a player is near, from the time since it last was. Blocks need no link between
-- them: the sum of their numbers behaves as one larger block's would.
--
-- The animals of a block share a home, one of its places chosen when it is first worked
-- out and kept (a warren; where fish gather), about which they roam (sa_animals.roam).
-- So a player who watches where they go back to knows where to set a trap (traps.lua).

local N = {}

N.TURNOVER = 14  -- game days (game choice: a place hunted out is poor for days, and
                 -- comes back over weeks)
N.UNSEEN = 32    -- m from every player, where an animal may come or go (game choice)
local BLOCK = 16
local RANGE = 3  -- blocks about a player; Luanti keeps four active
local HOUR = 1 / 24  -- day; how often a block near a player is worked out again

local storage = minetest.get_mod_storage()
N.kinds = {}        -- by entity name: its places (N.register)
local looked = {}   -- by key, this session: {at = day, places = {positions}}

-- A kind of animal, by its entity's name: `places(minp, maxp)` gives the positions in
-- a block where one may be put, and the block's capacity.
function N.register(name, places)
	N.kinds[name] = places
end

local function poisson(mean, random)
	local n, p, floor = 0, random(), math.exp(-mean)
	while p > floor do
		n, p = n + 1, p * random()
	end
	return n
end

-- The number `days` after it was `n`.
function N.later(n, capacity, days, random)
	local stay = math.exp(-days / N.TURNOVER)
	local left = 0
	for _ = 1, n do
		if random() < stay then
			left = left + 1
		end
	end
	return left + poisson(capacity * (1 - stay), random)
end

function N.key(name, block)
	return ("%s %d,%d,%d"):format(name, block.x, block.y, block.z)
end

local function slot(key)
	return (sa_animals.testing() and "test " or "") .. key
end

-- The number in a block, and the day it was worked out; nil if it never was.
function N.get(key)
	local n, day = storage:get_string(slot(key)):match("^(%d+) (%S+)$")
	return tonumber(n), tonumber(day)
end

function N.set(key, n, day)
	storage:set_string(slot(key), ("%d %.4f"):format(n, day))
end

-- A block's capacity (as in the game, not testing) and its animals' home; nil if it
-- has none yet.
function N.place(key)
	local cap, x, y, z = storage:get_string("place " .. key):match("^(%S+) (%S+) (%S+) (%S+)$")
	if cap then
		return tonumber(cap), vector.new(tonumber(x), tonumber(y), tonumber(z))
	end
end

function N.set_place(key, cap, home)
	storage:set_string("place " .. key, ("%.6g %.1f %.1f %.1f"):format(cap, home.x, home.y, home.z))
end

-- An animal is caught or has died: its block has one fewer. (One made by hand, with
-- /spawnentity, belongs to no block.)
function N.lose(ent)
	if ent._block then
		local n, day = N.get(ent._block)
		N.set(ent._block, math.max(n - 1, 0), day)
	end
end

local function look(key, find, minp, day)
	local places, capacity = find(minp, vector.add(minp, BLOCK - 1))
	local _, home = N.place(key)
	if #places > 0 then
		home = home or places[math.random(#places)]
		N.set_place(key, capacity, home)
		local n, since = N.get(key)
		capacity = capacity * (sa_animals.testing() and 10 or 1)
		N.set(key, N.later(n or 0, capacity, n and math.max(day - since, 0) or math.huge,
			math.random), day)
	end
	return {at = day, places = places, home = home}
end

-- Whether animals are made about `pos` (are live there) for players at `players`.
local function block_of(p)
	return vector.floor(vector.divide(vector.round(p), BLOCK))
end
function N.live(pos, players)
	local b = block_of(pos)
	for _, q in ipairs(players) do
		local d = vector.subtract(b, block_of(q))
		if d.x * d.x + d.y * d.y + d.z * d.z <= RANGE * RANGE then
			return true
		end
	end
	return false
end

-- Make the animals near the players match the numbers: out of their sight, except
-- in a block not yet looked at since the game was started, which no one has seen.
-- The animals are not saved with the map (static_save): when the players have gone
-- the engine drops them, and the number stays.
function N.step(players, day)
	local function unseen(p)
		for _, q in ipairs(players) do
			if vector.distance(p, q) < N.UNSEEN then
				return false
			end
		end
		return true
	end
	local live = {}
	for _, ent in pairs(minetest.luaentities) do
		if ent._block and ent.object:get_pos() then
			live[ent._block] = live[ent._block] or {}
			table.insert(live[ent._block], ent)
		end
	end
	local function tend(name, find, block)
		local minp = vector.multiply(block, BLOCK)
		if not minetest.get_node_or_nil(minp) then
			return  -- not loaded
		end
		local key = N.key(name, block)
		local cell = looked[key]
		local new = cell == nil
		if new or math.abs(day - cell.at) >= HOUR then
			cell = look(key, find, minp, day)
			looked[key] = cell
		end
		if #cell.places == 0 then
			return
		end
		local n, here = N.get(key), live[key] or {}
		for _ = #here + 1, n do
			local p = cell.places[math.random(#cell.places)]
			local obj = (new or unseen(p)) and minetest.add_entity(p, name)
			if obj then
				local ent = obj:get_luaentity()
				ent._block, ent._home = key, cell.home
			end
		end
		local over = #here - n
		for _, ent in ipairs(here) do
			if over > 0 and unseen(ent.object:get_pos()) then
				ent.object:remove()
				over = over - 1
			end
		end
	end
	local done = {}
	for _, q in ipairs(players) do
		local c = block_of(q)
		for x = -RANGE, RANGE do
			for y = -RANGE, RANGE do
				for z = -RANGE, RANGE do
					local block = vector.offset(c, x, y, z)
					local id = minetest.hash_node_position(block)
					if x * x + y * y + z * z <= RANGE * RANGE and not done[id] then
						done[id] = true
						for name, find in pairs(N.kinds) do
							tend(name, find, block)
						end
					end
				end
			end
		end
	end
end

local since = 0
minetest.register_globalstep(function(dtime)
	since = since + dtime
	if since < 2 then
		return
	end
	since = 0
	local players = {}
	for _, player in ipairs(minetest.get_connected_players()) do
		players[#players + 1] = player:get_pos()
	end
	N.step(players, minetest.get_day_count() + minetest.get_timeofday())
end)

return N
