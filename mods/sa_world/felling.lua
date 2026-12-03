-- Stay Alive: felling. A tree cut through falls (the user, 2026-12-03: "is there any
-- way to make a whole tree fall down when we cut the base?"; then: "I would prefer to
-- have the two dimensional projection of the tree fall on the ground").
--
-- When a trunk block is dug, the tree above it falls: the standing trunk blocks of
-- trees that grew (not ones a player placed: placed wood carries `cut` meta,
-- mods/sa_fire, and never falls) that rise from the cut, level by level, joined across
-- faces, edges and corners (as branches join), each standing on the cut, on the
-- falling tree, or on no trunk: a block that stands on another trunk belongs to that
-- one (a neighbour whose branch touches, a jungle tree's buttress roots, which stay
-- as stumps). With it go its leaves: those nearer to it than to any other standing
-- trunk (a stump below the cut holds none). It falls unless something holds it: a
-- block of it resting on solid ground or rock.
--
-- It topples away from whoever cut it, turning about its base: a block h up and b to
-- the side lands h out and b to the side, dropping from height h to whatever is solid
-- below, through what is soft (air, plants, leaves, snow, water); its depth along the
-- fall is lost, so the tree as seen from the stump lies on the ground, branches
-- beside the trunk, the crown at its end. Where several blocks land on one square
-- they pile two high, logs under leaves, and the rest drops (leaves as leaves, so
-- that they can be gathered). Something solid at the height the trunk passes (a rise,
-- a wall) stops the tree there, and what would have lain beyond drops; a block that
-- would come to rest on another standing tree drops rather than hang in it. Apples
-- and the like drop as items. Felled logs are green wood (meta `green`, read by
-- mods/sa_fire), as against a fallen dead log or cut timber. Fallen leaves are the
-- leaves they were in all but two things: they fall when nothing holds them up (the
-- user, 2026-12-03: "leaves on the felled tree need to have a 'falling if
-- unsupported' characteristic"; leaves on a standing tree cannot, or they would
-- fall at once), and they do not decay. Gathered, they are leaves again.
--
-- Then whatever rested on the tree and has lost its support falls or drops, as after
-- any dig (Luanti's check for falling): snow on the leaves falls, and marks scratched
-- on the trunk (attached to it) are gone (the user, 2026-12-03: both were left in
-- the air).
--
-- Not yet: a falling tree does not hurt what it lands on (ROADMAP, Phase 5); green
-- logs and fallen leaves do not dry (Deferred, "Ageing").

local REACH = 3      -- how far from the cut a tree's trunk may spread, nodes (the
                     -- emergent jungle tree's, the widest of Minetest Game's)
local MOST = 400     -- trunk blocks at most
local LEAF_REACH = 3 -- how far a trunk holds its leaves (Minetest Game's largest radius)
local DROP = 16      -- how far a block may fall to the ground, beyond its height
local PILE = 2       -- blocks a square of fallen tree piles up to

-- Fallen leaves, one for each kind of leaves: by the leaves' name.
local fallen = {}
local leaf_names = {}
for name, def in pairs(minetest.registered_nodes) do
	if (def.groups.leaves or 0) > 0 then
		leaf_names[#leaf_names + 1] = name
	end
end
for _, name in ipairs(leaf_names) do
	local def = table.copy(minetest.registered_nodes[name])
	for _, k in ipairs({"name", "type", "mod_origin", "on_timer", "after_place_node", "after_destruct"}) do
		def[k] = nil
	end
	def.groups.falling_node = 1
	def.groups.leafdecay = nil
	def.groups.not_in_creative_inventory = 1
	fallen[name] = "sa_world:fallen_" .. name:gsub(":", "_")
	minetest.register_node(fallen[name], def)
end
sa_world.fallen_leaves = fallen
-- Gathered, fallen leaves give what the leaves give (as they are once every mod has
-- had its say: sa_world's own rules drop sticks, not saplings).
minetest.register_on_mods_loaded(function()
	for name, f in pairs(fallen) do
		minetest.override_item(f, {drop = minetest.registered_nodes[name].drop or name})
	end
end)

local function standing_trunk(pos, node)
	return minetest.get_item_group(node.name, "tree") > 0 and node.param2 < 4
		and minetest.get_meta(pos):get_int("cut") == 0
end

-- What a falling tree passes through and replaces: not solid ground.
local function soft(name)
	if name == "air" then
		return true
	end
	local def = minetest.registered_nodes[name]
	return def ~= nil and (def.buildable_to or not def.walkable
		or (def.groups.leaves or 0) > 0 or (def.groups.leafdecay or 0) > 0)
end

-- The trunk blocks of the tree above the cut (see the top), or nil if there are more
-- than a tree would have.
local function trunk_above(cut)
	local found, list = {[minetest.hash_node_position(cut)] = true}, {}
	local level = {cut}
	while #level > 0 do
		local nxt, queue = {}, {}
		local function visit(p)
			local h = minetest.hash_node_position(p)
			if found[h] or math.abs(p.x - cut.x) > REACH or math.abs(p.z - cut.z) > REACH
					or not standing_trunk(p, minetest.get_node(p)) then
				return
			end
			local below = vector.offset(p, 0, -1, 0)
			if not found[minetest.hash_node_position(below)]
					and minetest.get_item_group(minetest.get_node(below).name, "tree") > 0 then
				return  -- it stands on another trunk
			end
			found[h] = true
			list[#list + 1] = p
			nxt[#nxt + 1] = p
			queue[#queue + 1] = p
		end
		for _, p in ipairs(level) do  -- up from the level below
			for dx = -1, 1 do
				for dz = -1, 1 do
					visit(vector.offset(p, dx, 1, dz))
				end
			end
		end
		local i = 1
		while queue[i] do  -- across this level
			local p = queue[i]
			i = i + 1
			for dx = -1, 1 do
				for dz = -1, 1 do
					visit(vector.offset(p, dx, 0, dz))
				end
			end
		end
		if #list > MOST then
			return nil
		end
		level = nxt
	end
	found[minetest.hash_node_position(cut)] = nil
	return list, found
end

-- Whether anything but the cut holds the trunk: a block of it standing on solid ground
-- or rock.
local function held(list, found, cut)
	for _, p in ipairs(list) do
		local below = vector.offset(p, 0, -1, 0)
		if not found[minetest.hash_node_position(below)] and not vector.equals(below, cut)
				and not soft(minetest.get_node(below).name) then
			return true
		end
	end
	return false
end

-- The leaves (and apples and the like) of the falling tree: within reach of it, and
-- nearer to it than to any other standing trunk, a stump below the cut not counting
-- (the user, 2026-12-03: leaves were left in the air); not leaves a player placed.
local function crown_of(list, found, cut)
	local crown, seen = {}, {}
	local r = vector.new(LEAF_REACH, LEAF_REACH, LEAF_REACH)
	local function nearest(q, trunks)
		local best = math.huge
		for _, t in ipairs(trunks) do
			local d = vector.subtract(q, t)
			best = math.min(best, d.x * d.x + d.y * d.y + d.z * d.z)
		end
		return best
	end
	for _, p in ipairs(list) do
		for _, q in ipairs(minetest.find_nodes_in_area(vector.subtract(p, r), vector.add(p, r), {"group:leafdecay"})) do
			local h = minetest.hash_node_position(q)
			if not seen[h] and minetest.get_node(q).param2 ~= 1 then
				seen[h] = true
				local others = {}
				for _, t in ipairs(minetest.find_nodes_in_area(vector.subtract(q, r), vector.add(q, r), {"group:tree"})) do
					if t.y >= cut.y and not found[minetest.hash_node_position(t)]
							and standing_trunk(t, minetest.get_node(t)) then
						others[#others + 1] = t
					end
				end
				if nearest(q, list) <= nearest(q, others) then
					crown[#crown + 1] = q
				end
			end
		end
	end
	return crown
end

-- The way it falls: away from the one who cut it, along the nearer axis; the side
-- axis across it; and how a log lies along it (Minetest Game's trunks lie by param2).
local function away(cut, digger)
	local from = digger and digger.get_pos and digger:get_pos()
	local d = from and vector.subtract(cut, from) or vector.new(math.random() - 0.5, 0, math.random() - 0.5)
	if math.abs(d.x) >= math.abs(d.z) then
		return vector.new(d.x >= 0 and 1 or -1, 0, 0), vector.new(0, 0, 1), 12
	end
	return vector.new(0, 0, d.z >= 0 and 1 or -1), vector.new(1, 0, 0), 4
end

-- Where a block falling from height h above the cut lands in the column at c: the
-- first place, going down, above something solid; nil if something solid is already
-- at that height, or it would come to rest on a standing tree.
local function landing(c, h)
	local p = vector.offset(c, 0, h, 0)
	if not soft(minetest.get_node(p).name) then
		return nil
	end
	for _ = 1, DROP + h do
		local below = vector.offset(p, 0, -1, 0)
		local node = minetest.get_node(below)
		if not soft(node.name) then
			if standing_trunk(below, node) then
				return nil
			end
			break
		end
		p = below
	end
	return p
end

-- Drop items, in stacks, a little apart.
local function drop(pos, counts)
	for name, count in pairs(counts) do
		local most = ItemStack(name):get_stack_max()
		while count > 0 do
			local n = math.min(count, most)
			minetest.add_item(vector.offset(pos, math.random() - 0.5, 0.3, math.random() - 0.5), name .. " " .. n)
			count = count - n
		end
	end
end

-- Fell the tree whose trunk block at `cut` was just dug, if it falls.
local function fell(cut, digger)
	local list, found = trunk_above(cut)
	if not list or #list == 0 or held(list, found, cut) then
		return false
	end
	local dir, side, param2 = away(cut, digger)
	-- What falls, by the square it lands on: h out, b to the side; logs first.
	local squares, falling = {}, {}
	local function add(p, name, log)
		local r = vector.subtract(p, cut)
		local h, b = math.max(r.y, 1), vector.dot(r, side)
		local key = h .. ":" .. b
		if not squares[key] then
			squares[key] = {h = h, b = b, logs = {}, leaves = {}}
			falling[#falling + 1] = squares[key]
		end
		table.insert(log and squares[key].logs or squares[key].leaves, name)
	end
	for _, p in ipairs(list) do
		add(p, minetest.get_node(p).name, true)
	end
	local loose = {}  -- what drops as items, by name
	local function lose(name, n)
		loose[name] = (loose[name] or 0) + (n or 1)
	end
	local crown = crown_of(list, found, cut)
	for _, q in ipairs(crown) do
		local name = minetest.get_node(q).name
		if minetest.get_item_group(name, "leaves") > 0 then
			add(q, name, false)
		else  -- an apple and the like: what it drops
			for _, item in ipairs(minetest.get_node_drops(name)) do
				local st = ItemStack(item)
				lose(st:get_name(), st:get_count())
			end
		end
		minetest.remove_node(q)
	end
	for _, p in ipairs(list) do
		minetest.remove_node(p)
	end
	-- Where something solid at the trunk's height stops the tree.
	local stop = math.huge
	for _, sq in ipairs(falling) do
		if sq.b == 0 and #sq.logs > 0 and sq.h < stop
				and not landing(vector.add(cut, vector.multiply(dir, sq.h)), sq.h) then
			stop = sq.h
		end
	end
	local last = vector.add(cut, dir)
	for _, sq in ipairs(falling) do
		local c = vector.add(vector.add(cut, vector.multiply(dir, sq.h)), vector.multiply(side, sq.b))
		local p = sq.h < stop and landing(c, sq.h) or nil
		local placed = 0
		local function lay(name, log)
			if p and placed < PILE and soft(minetest.get_node(p).name) then
				minetest.set_node(p, {name = log and name or fallen[name] or name, param2 = log and param2 or 0})
				if log then
					minetest.get_meta(p):set_int("green", 1)
				end
				placed, last, p = placed + 1, p, vector.offset(p, 0, 1, 0)
			else
				lose(name)
			end
		end
		for _, name in ipairs(sq.logs) do
			lay(name, true)
		end
		for _, name in ipairs(sq.leaves) do
			lay(name, false)
		end
	end
	drop(vector.offset(last, 0, 1, 0), loose)
	for _, ps in ipairs({list, crown}) do
		for _, p in ipairs(ps) do
			minetest.check_for_falling(p)
		end
	end
	minetest.sound_play("default_dig_choppy", {pos = cut, gain = 1.0, max_hear_distance = 32}, true)
	return true
end
sa_world.fell = fell

minetest.register_on_mods_loaded(function()
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.tree or 0) > 0 then
			local after = def.after_dig_node
			minetest.override_item(name, {after_dig_node = function(pos, oldnode, oldmetadata, digger)
				fell(pos, digger)
				if after then
					return after(pos, oldnode, oldmetadata, digger)
				end
			end})
		end
	end
end)
