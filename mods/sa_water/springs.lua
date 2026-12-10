-- Stay Alive: springs (the user, 2026-12-03: "sprinkle some fresh water
-- sources/springs about the landscape during world creation and let them flow a
-- bit before the player is loaded, creating rivers, ponds and lakes").
--
-- Luanti's own water cannot do this. Flow from a source runs a few squares on level
-- ground and stops, and only two sources side by side make more, so the water of
-- one spring never gathers into a pond. So each spring's course is worked out as
-- its part of the map is made, as the water would settle. It runs down the steepest
-- way. In a hollow it fills a pond up to the lowest point of the rim, and
-- runs on from there. It ends where it meets other water, sinks into a hole, or
-- reaches the limits below. Then the engine lets the water flow (update_liquids).
--
-- The water is river water (Minetest Game's fresh water, which does not spread far
-- or renew itself). A stream is a channel one square wide and one deep: the water
-- takes the place of the ground's top. A pond's water stands up to its rim, and
-- the squares at the rim's height stay dry, except the channel out.
--
-- A map chunk (80 squares a side) is all a mapgen callback may change. A stream
-- that reaches a chunk's edge goes on in the next chunk: when that chunk is made,
-- or at once if it already exists.

local S = {}

-- Springs tried for per map chunk (80 by 80 squares), on soil above the sea: the
-- setting stay_alive_springs (minetest.conf). About half the tries find a place
-- (chunks of sea or mountain have none). Low for now (the user, 2026-12-04: "a very
-- low probability for now"): at 0.05, about one spring in a square 500 m a side; at
-- 2 (the test rate of 2026-12-03), one every 80 m or so.
S.RATE = tonumber(minetest.settings:get("stay_alive_springs")) or 0.05
-- At most POND squares of one pond (a hollow larger than that becomes a lake with
-- no outlet), and BUDGET squares of water from one spring across all the chunks
-- it runs through (game choices).
S.POND, S.BUDGET = 300, 1200

-- A min-heap of values by key, first in first out among equal keys.
local function heap()
	local items, seq = {}, 0
	local function less(a, b)
		return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
	end
	local h = {}
	function h.push(k, v)
		seq = seq + 1
		local i = #items + 1
		items[i] = {k, seq, v}
		while i > 1 do
			local p = math.floor(i / 2)
			if not less(items[i], items[p]) then
				break
			end
			items[i], items[p] = items[p], items[i]
			i = p
		end
	end
	function h.pop()
		local top, last = items[1], table.remove(items)
		if #items > 0 then
			items[1] = last
			local i = 1
			while true do
				local l, r, m = 2 * i, 2 * i + 1, i
				if items[l] and less(items[l], items[m]) then m = l end
				if items[r] and less(items[r], items[m]) then m = r end
				if m == i then
					break
				end
				items[i], items[m] = items[m], items[i]
				i = m
			end
		end
		return top[1], top[3]
	end
	function h.empty()
		return #items == 0
	end
	return h
end

local SIDES = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

-- The course of water rising at (x, z), with no engine calls (mods/sa_check tests it
-- on made-up ground). ground(x, z) gives what is in a column:
--   "ground", y: the ground's top is at y, and holds water
--   "sink", y: the ground's top is at y, but there is a hole beneath it
--   "water", y: water, its surface at y
--   "wall": higher than the water can go (a tree, or land beyond the chunk's top)
--   "out", y: beyond what can be changed here (another chunk), its ground at y,
--     or y nil where that is not known (the chunk is not yet made)
-- rand(n), if given, gives 1..n to break ties among equally low sides. head is the
-- height the spring rises at (by default the ground at (x0, z0)): no pond rises
-- above it; one that would have to, to find a way out, stays a lake. came, for
-- water coming in from the next chunk, is the square it came from, {x, z, y}: its
-- own, not water to join. Returns the water, a list of {x, z, y0, y1} (water from
-- y0 up to y1), and where it leaves through the edge, a list of {x, z, level,
-- budget, head, came}.
function S.flow(ground, x0, z0, budget, rand, head, came)
	local water, list, exits = {}, {}, {}
	local function key(x, z)
		return x .. " " .. z
	end
	if came then
		water[key(came.x, came.z)] = {x = came.x, z = came.z, y0 = came.y, y1 = came.y}
	end
	local function wet(x, z, y0, y1)
		local w = water[key(x, z)]
		if w then
			w.y1 = math.max(w.y1, y1)
		else
			w = {x = x, z = z, y0 = y0, y1 = y1}
			water[key(x, z)] = w
			list[#list + 1] = w
		end
	end
	-- What is at (x, z) now: the ground, or this water ("own", y its bed).
	local function at(x, z)
		local w = water[key(x, z)]
		if w then
			return "own", w.y0
		end
		return ground(x, z)
	end
	local function sides()
		local s = {SIDES[1], SIDES[2], SIDES[3], SIDES[4]}
		if rand then
			for i = 4, 2, -1 do
				local j = rand(i)
				s[i], s[j] = s[j], s[i]
			end
		end
		return s
	end

	-- Fill the hollow at (x0, z0), whose ground is at h0: the lowest square around
	-- the water is flooded next, the level rising to it if it is higher. A square
	-- lower than the level, reached once the level has risen, lies beyond the rim:
	-- the water spills there, and runs on from it (returned). Returns nil where the
	-- water stops: at other water, a hole, the chunk's edge, or the size limits.
	local function pond(px, pz, h0)
		local L, q, seen, from, cells = h0, heap(), {[key(px, pz)] = true}, {}, {}
		q.push(h0, {x = px, z = pz, k = "own", y = h0})
		-- Water up to the level over the squares below it, and in the channel back
		-- from c (where the water leaves) over squares at the level.
		local function settle(c)
			for _, p in ipairs(cells) do
				if p.y < L then
					wet(p.x, p.z, p.y, L)
				end
			end
			local p = c and from[key(c.x, c.z)]
			while p and p.y == L do
				wet(p.x, p.z, p.y, L)
				p = from[key(p.x, p.z)]
			end
		end
		while not q.empty() do
			local y, c = q.pop()
			if y > L then
				if y > head or #cells >= S.POND or #list + #cells >= budget then
					settle(nil)  -- a lake with no outlet
					return nil
				end
				L = y
			end
			if c.k == "water" or c.k == "sink" then
				settle(c)
				return nil
			elseif c.k == "out" then
				settle(c)
				local p = from[key(c.x, c.z)]
				exits[#exits + 1] = {x = c.x, z = c.z, level = L, came = {x = p.x, z = p.z, y = L}}
				return nil
			elseif c.k == "ground" and y < L then  -- beyond the rim
				settle(c)
				return c
			end
			cells[#cells + 1] = c
			for _, d in ipairs(sides()) do
				local nx, nz = c.x + d[1], c.z + d[2]
				if not seen[key(nx, nz)] then
					seen[key(nx, nz)] = true
					local k, ny = at(nx, nz)
					if k ~= "wall" then
						from[key(nx, nz)] = c
						-- Beyond an unknown edge, the ground is taken to be as high
						-- as the square beside it.
						local y = ny or c.y
						q.push(y, {x = nx, z = nz, k = k, y = y})
					end
				end
			end
		end
		settle(nil)
		return nil
	end

	local kind, h = ground(x0, z0)
	if kind ~= "ground" then
		return list, exits
	end
	head = head or h
	local x, z = x0, z0
	while #list < budget do
		wet(x, z, h, h)
		local low, lk, lx, lz, edge
		local joined = false
		for _, d in ipairs(sides()) do
			local nx, nz = x + d[1], z + d[2]
			local k, y = at(nx, nz)
			if k == "water" and y <= h then
				joined = true
			elseif k == "out" and not y then
				edge = edge or {nx, nz}
			elseif (k == "ground" or k == "sink" or k == "out") and y < h and (not low or y < low) then
				low, lk, lx, lz = y, k, nx, nz
			end
		end
		if lk == "out" and not joined then  -- down into the next chunk
			edge = {lx, lz}
			low = nil
		end
		if joined or lk == "sink" then
			break
		elseif low then
			x, z, h = lx, lz, low
		elseif edge then  -- down into the next chunk, or, not knowing, over the edge
			exits[#exits + 1] = {x = edge[1], z = edge[2], level = h, came = {x = x, z = z, y = h}}
			break
		else
			local spill = pond(x, z, h)
			if not spill then
				break
			end
			x, z, h = spill.x, spill.z, spill.y
		end
	end
	for _, e in ipairs(exits) do
		e.budget, e.head = budget - #list, head
	end
	return list, exits
end

sa_water.springs = S

-- In the map.

local storage = minetest.get_mod_storage()
local CHUNK = tonumber(minetest.get_mapgen_setting("chunksize")) or 5
local SIZE, OFFSET = 16 * CHUNK, -16 * math.floor(CHUNK / 2)
local WATER_LEVEL = tonumber(minetest.get_mapgen_setting("water_level")) or 1
local C_WATER = minetest.get_content_id("default:river_water_source")
local C_AIR, C_IGNORE = minetest.CONTENT_AIR, minetest.CONTENT_IGNORE

-- The chunk holding p, by its lowest corner.
local function chunk_of(p)
	local function c(v)
		return math.floor((v - OFFSET) / SIZE) * SIZE + OFFSET
	end
	return vector.new(c(p.x), c(p.y), c(p.z))
end

-- What a node is to water: "air", "cover" (what water clears: plants, a snow
-- layer), "water", "wall" (a trunk, lava, the unknown) or "solid". Leaves count
-- as air: the ground is beneath them.
local CLASS = {}
local function class(id)
	local c = CLASS[id]
	if c then
		return c
	end
	local name = minetest.get_name_from_content_id(id)
	local def = minetest.registered_nodes[name]
	local g = def and def.groups or {}
	if name == "air" or (g.leaves or 0) > 0 then
		c = "air"
	elseif not def or name == "ignore" or (g.tree or 0) > 0 then
		c = "wall"
	elseif (g.water or 0) > 0 then
		c = "water"
	elseif def.liquidtype and def.liquidtype ~= "none" then
		c = "wall"
	elseif def.walkable == false or def.buildable_to then
		c = "cover"
	else
		c = "solid"
	end
	CLASS[id] = c
	return c
end

-- The column at (x, z) of a chunk being changed (ctx), as S.flow's ground() gives it.
-- Beyond the chunk, the voxel manipulator holds the next chunk's edge if that chunk
-- is made: its ground is "out" at its height, its water and walls are as they are.
local function column(ctx, x, z)
	local data, area = ctx.data, ctx.area
	if x < ctx.minp.x or x > ctx.maxp.x or z < ctx.minp.z or z > ctx.maxp.z then
		if not area:contains(x, ctx.maxp.y, z) or data[area:index(x, ctx.maxp.y, z)] == C_IGNORE then
			return "out"
		end
		local k, y = column({data = data, area = area, minp = vector.new(x, ctx.minp.y, z),
			maxp = vector.new(x, ctx.maxp.y, z)}, x, z)
		if k == "ground" or k == "sink" then
			return "out", y
		end
		return k, y
	end
	local top = class(data[area:index(x, ctx.maxp.y, z)])
	if top == "solid" or top == "wall" then
		return "wall"  -- the land goes on above this chunk
	end
	for y = ctx.maxp.y, ctx.minp.y + 1, -1 do
		local c = class(data[area:index(x, y, z)])
		if c == "water" then
			return "water", y
		elseif c == "wall" then
			return "wall"
		elseif c == "solid" then
			local below = class(data[area:index(x, y - 1, z)])
			return (below == "solid" or below == "water") and "ground" or "sink", y
		end
	end
	return "sink", ctx.minp.y  -- open to the chunk below
end
S.column = column  -- for mods/sa_check

-- Lay the water of one course in the chunk.
local function lay(ctx, list)
	local data, area = ctx.data, ctx.area
	ctx.laid = ctx.laid or {}
	for _, w in ipairs(list) do
		ctx.laid[#ctx.laid + 1] = w
		for y = w.y0, w.y1 do
			data[area:index(w.x, y, w.z)] = C_WATER
		end
		local floor = area:index(w.x, w.y0 - 1, w.z)  -- soil under water is bare (mods/sa_world)
		data[floor] = sa_world.BARE[data[floor]] or data[floor]
		local i = area:index(w.x, w.y1 + 1, w.z)
		if w.y1 < ctx.maxp.y and class(data[i]) == "cover" then
			data[i] = C_AIR
		end
	end
end

-- Cattails and water lilies in the water laid in the chunk (ctx.laid), as the map's
-- generator places them in its own (mods/sa_food, water_plants.lua).
S.lay = lay  -- for mods/sa_check

local function plant(ctx, vm)
	ctx.param2 = vm:get_param2_data()
	sa_food.water_plants.place(ctx, ctx.laid or {})
	vm:set_param2_data(ctx.param2)
	ctx.laid = nil
end

local later

-- Run water from (x, z) in the chunk ctx; `level`, for water coming in from the
-- next chunk, the height it comes at (it enters only at or below it), `head` its
-- spring's and `came` the square it came from. Returns whether any water was laid.
local function course(ctx, x, z, level, budget, rand, head, came)
	local function ground(gx, gz)
		return column(ctx, gx, gz)
	end
	if level then
		local k, y = ground(x, z)
		if k ~= "ground" or y > level then
			return false
		end
	end
	local list, exits = S.flow(ground, x, z, budget, rand, head, came)
	lay(ctx, list)
	for _, e in ipairs(exits) do
		local c = chunk_of(vector.new(e.x, ctx.minp.y, e.z))
		local h = minetest.hash_node_position(c)
		if storage:get_string("g" .. h) ~= "" then
			minetest.after(0, later, c, e)
		else
			local pending = minetest.deserialize(storage:get_string("p" .. h)) or {}
			pending[#pending + 1] = e
			storage:set_string("p" .. h, minetest.serialize(pending))
		end
	end
	return #list > 0
end

local function random(n)
	return math.random(n)
end

-- Water coming into a chunk that exists already.
function later(c, e)
	local vm = minetest.get_voxel_manip()
	local emin, emax = vm:read_from_map(vector.subtract(c, 16), vector.add(c, SIZE + 15))
	local ctx = {data = vm:get_data(), area = VoxelArea:new({MinEdge = emin, MaxEdge = emax}),
		minp = c, maxp = vector.add(c, SIZE - 1)}
	if course(ctx, e.x, e.z, e.level, e.budget, random, e.head, e.came) then
		plant(ctx, vm)
		vm:set_data(ctx.data)
		vm:write_to_map(true)
		vm:update_liquids()
	end
end

-- Where a spring rises: soil above the sea (not snow), on a slope, with room above.
local function head(ctx, rand)
	for _ = 1, 40 do
		local x = rand:next(ctx.minp.x + 1, ctx.maxp.x - 1)
		local z = rand:next(ctx.minp.z + 1, ctx.maxp.z - 1)
		local k, y = column(ctx, x, z)
		if k == "ground" and y >= WATER_LEVEL + 2 and y < ctx.maxp.y then
			local name = minetest.get_name_from_content_id(ctx.data[ctx.area:index(x, y, z)])
			if minetest.get_item_group(name, "soil") > 0 and minetest.get_item_group(name, "snowy") == 0 then
				for _, d in ipairs(SIDES) do
					local nk, ny = column(ctx, x + d[1], z + d[2])
					if nk == "ground" and ny < y then
						return x, z
					end
				end
			end
		end
	end
end

minetest.register_on_generated(function(minp, maxp, seed)
	local h = minetest.hash_node_position(minp)
	local pending = minetest.deserialize(storage:get_string("p" .. h)) or {}
	local rand = PcgRandom(seed)
	local n = math.floor(S.RATE) + (rand:next(0, 9999) < (S.RATE % 1) * 10000 and 1 or 0)
	storage:set_string("g" .. h, "1")
	if #pending == 0 and n == 0 then
		return
	end
	storage:set_string("p" .. h, "")
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	local ctx = {data = vm:get_data(), area = VoxelArea:new({MinEdge = emin, MaxEdge = emax}),
		minp = minp, maxp = maxp}
	local function pick(m)
		return rand:next(1, m)
	end
	local changed = false
	for _, e in ipairs(pending) do
		changed = course(ctx, e.x, e.z, e.level, e.budget, pick, e.head, e.came) or changed
	end
	for _ = 1, n do
		local x, z = head(ctx, rand)
		if x then
			changed = course(ctx, x, z, nil, S.BUDGET, pick) or changed
		end
	end
	if changed then
		plant(ctx, vm)
		vm:set_data(ctx.data)
		vm:calc_lighting()
		vm:write_to_map()
		vm:update_liquids()
	end
end)
