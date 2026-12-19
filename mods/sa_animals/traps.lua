-- Stay Alive: snares, fish traps and fishing lines (ROADMAP, Phase 4). The user (2026-12-09): not
-- sure to catch, and catching only what came near; "A way to bait traps?"
--
-- "Success with an unbaited trap depends on its placement in a good location. A baited
-- trap can actually draw animals to it" (FM 21-76, 1992, p. 79). A trap takes only an
-- animal that comes into its square, and then only by chance (CATCH). Near a player,
-- where animals are made (numbers.lua), that is an animal there in the world
-- (sa_animals.moved). Away from players it is worked out when one comes near again, from
-- the numbers about the trap: the animals of each block come into the trap's square as
-- often as their roaming about their home makes them (sa_animals.visits). Bait draws the
-- animals whose home is within DRAW m: they roam about the trap instead of their home
-- (sa_animals.roam), and one that comes and is not caught eats the bait. Game choices,
-- all the numbers here.

local N = sa_animals.numbers
local T = {DRAW = 16}
sa_animals.traps = T

-- What each kind of trap takes; the chance that an animal coming into it is caught, the
-- trap unbaited and baited (an animal after the bait goes into it: so bait helps even
-- where animals come anyway, though one not caught eats it); what baits it; the chance
-- that one caught has eaten the bait (a fish shut in with it, most likely; a rabbit the
-- noose took on its way to it, as likely not; game choices: the user, 2026-12-10, took a
-- fish from a trap baited with grubs, and the grubs too); and for a snare of cord, the
-- time in game days by which half the animals held have slipped free.
-- A snare: "a noose placed over a trail or den hole and attached to a firmly planted
-- stake ... If you use cordage, it may loosen enough to slip off the animal's neck"
-- (FM 21-76, p. 80). Rabbits are baited with what they know and do not find all about
-- (p. 79): fruit, or the kit's nuts and dried fruit (its peanut butter, p. 79, "works
-- well on small mammals").
-- A fish trap: "lashing several sticks together with vines into a funnel shape. You
-- close the top, leaving a hole large enough for the fish to swim through" (p. 91);
-- "When catching fish, you must bait nearly all the devices" (p. 79); with bait, fish
-- "guided into the pen through the slit at the apex are, in enough cases, unable to find
-- their way out" (Angier, How to Stay Alive in the Woods, 1956).
-- A fishing line: a line with a hook or gorge, tied to a stick at the bank, its float on
-- the water; it takes a fish only with bait, "When the fish swallows the bait, it also
-- swallows the gorge" (FM 21-76, p. 89), and a line can be tended or left (FM 3-05.70,
-- 2002, para. 8-61, "If you are tending the fishing line when the fish bites").
-- Each kind's node stands `node` squares above the square it takes in, and a snare or line
-- holding a catch shows it (`full`).
local FISH_BAIT = {["sa_food:worms"] = true, ["sa_food:grubs"] = true, ["sa_animals:offal"] = true,
	["sa_animals:rabbit_meat"] = true, ["sa_animals:bird_meat"] = true}
T.KINDS = {
	snare = {takes = "sa_animals:rabbit", catch = {1 / 4, 1 / 2}, eats = 1 / 2, slips = 1, what = "snare",
		bait = {["default:apple"] = true, ["default:blueberries"] = true, ["sa_start:trail_food"] = true},
		node = 0, empty = "sa_animals:snare", full = "sa_animals:snare_full"},
	fish_trap = {takes = "sa_animals:fish", catch = {1 / 20, 1 / 2}, eats = 9 / 10, what = "fish trap",
		bait = FISH_BAIT, node = -1},
	fishing_line = {takes = "sa_animals:fish", catch = {0, 1 / 2}, eats = 1, what = "fishing line",
		bait = FISH_BAIT, node = 1, empty = "sa_animals:float", full = "sa_animals:float_under"},
}

local storage = minetest.get_mod_storage()
local hash = minetest.hash_node_position
-- The traps, by the square they take in (a fish trap's is the water over its node):
-- {pos, kind, day (last worked out), bait, caught, caught_day, from (its block's key)}.
T.list = {}
for key, value in pairs(storage:to_table().fields) do
	local rec = key:sub(1, 5) == "trap " and minetest.deserialize(value)
	if rec then
		T.list[hash(rec.pos)] = rec
	end
end

local function day()
	return minetest.get_day_count() + minetest.get_timeofday()
end

local function save(rec)
	storage:set_string("trap " .. minetest.pos_to_string(rec.pos), minetest.serialize(rec))
end

local function node_pos(rec)
	return vector.offset(rec.pos, 0, T.KINDS[rec.kind].node, 0)
end

-- In English: a translatable name carries escape codes, which lower() would spoil.
local function describe(item)
	local name = minetest.get_translated_string("en", ItemStack(item):get_short_description())
	return (name:gsub(" %(.*", ""):lower())
end

-- Show what is in it: a snare holding a rabbit shows it, a line's float is pulled under;
-- each says so when pointed at.
local function show(rec)
	local at = node_pos(rec)
	local node = minetest.get_node_or_nil(at)
	if not node then
		return
	end
	local kind = T.KINDS[rec.kind]
	if kind.full then
		local name = rec.caught and kind.full or kind.empty
		if node.name ~= name then
			minetest.swap_node(at, {name = name, param2 = node.param2})
		end
	end
	minetest.get_meta(at):set_string("infotext", ("%s%s%s"):format((kind.what:gsub("^%l", string.upper)),
		rec.caught and (", holding a " .. minetest.registered_entities[rec.caught]._name) or "",
		rec.bait and (", baited with " .. describe(rec.bait)) or ""))
end

function T.set(pos, kind)
	local rec = {pos = pos, kind = kind, day = day()}
	T.list[hash(pos)] = rec
	save(rec)
	show(rec)
	return rec
end

function T.remove(pos)
	T.list[hash(pos)] = nil
	storage:set_string("trap " .. minetest.pos_to_string(pos), "")
end

local function caught(rec, name, from, when, random)
	rec.caught, rec.from, rec.caught_day = name, from, when
	if rec.bait and (random or math.random)() < T.KINDS[rec.kind].eats then
		rec.bait = nil
	end
end

-- An animal has come into `square` (sa_animals.moved): a trap there, or under it, may
-- take it. Returns whether it did.
function T.enter(ent, square)
	local rec = T.list[hash(square)] or T.list[hash(vector.offset(square, 0, -1, 0))]
	local kind = rec and T.KINDS[rec.kind]
	if not kind or rec.caught or kind.takes ~= ent.name then
		return false
	end
	local taken = math.random() < kind.catch[rec.bait and 2 or 1]
	if taken then
		caught(rec, ent.name, ent._block, day())
		N.lose(ent)
		ent.object:remove()
	elseif rec.bait then
		rec.bait = nil
	else
		return false
	end
	save(rec)
	show(rec)
	return taken
end

-- Where an animal of entity `name`, of home `home`, is drawn to by bait, if anywhere.
function T.lure(name, home)
	if home then
		for _, rec in pairs(T.list) do
			if rec.bait and not rec.caught and T.KINDS[rec.kind].takes == name
				and vector.distance(rec.pos, home) <= T.DRAW then
				return rec.pos
			end
		end
	end
end

-- The animals expected in a block, summed over the days from `t0` to `t1` (numbers.lua:
-- from `n` at `since`, toward the capacity `cap`; before `since`, as then).
function T.animal_days(n, cap, since, t0, t1)
	local before = math.max(math.min(since, t1) - t0, 0) * n
	t0 = math.max(t0, since)
	if t1 <= t0 then
		return before
	end
	local tau = N.TURNOVER
	return before + cap * (t1 - t0) + (n - cap) * tau * (math.exp(-(t0 - since) / tau) - math.exp(-(t1 - since) / tau))
end

-- Work out a trap from when it was last worked out to `now`, away from players: the
-- visits of the animals of the blocks about it (homes up to some 40 m off), each block's
-- by its animals and the distance of its home. The first visit to a baited trap takes the
-- animal or the bait, at a time taken as even over the stretch.
function T.away(rec, now, random)
	random = random or math.random
	local kind = T.KINDS[rec.kind]
	local name = kind.takes
	local seconds = 86400 / (tonumber(minetest.settings:get("time_speed")) or 72)  -- in a game day
	local pace = minetest.registered_entities[name]._pace
	local scale = sa_animals.testing() and 10 or 1
	local blocks = {}
	local c = vector.floor(vector.divide(vector.round(rec.pos), 16))
	for x = -2, 2 do
		for y = -1, 1 do
			for z = -2, 2 do
				local key = N.key(name, vector.offset(c, x, y, z))
				local n, since = N.get(key)
				local cap, home = N.place(key)
				if n and home then
					local d = vector.distance(home, rec.pos)
					local per = seconds * T.animal_days(n, cap * scale, since, rec.day, now)
					blocks[#blocks + 1] = {key = key, plain = sa_animals.visits(d, pace) * per,
						baited = sa_animals.visits(d <= T.DRAW and 0 or d, pace) * per}
				end
			end
		end
	end
	local function visit(how, share, chance)  -- a block whose animal came, if one did and was caught
		local total = 0
		for _, b in ipairs(blocks) do
			total = total + b[how] * share
		end
		if random() >= 1 - math.exp(-total * chance) then
			return nil
		end
		local pick = random() * total
		for _, b in ipairs(blocks) do
			pick = pick - b[how] * share
			if pick <= 0 then
				return b
			end
		end
		return blocks[#blocks]
	end
	local function take(b, at)
		local n, since = N.get(b.key)
		N.set(b.key, math.max(n - 1, 0), since)
		caught(rec, name, b.key, rec.day + at * (now - rec.day), random)
	end
	local left = 1  -- of the stretch
	if rec.bait then
		local b = visit("baited", 1, 1)
		if b then
			local at = random()
			if random() < kind.catch[2] then
				take(b, at)
				return
			end
			rec.bait, left = nil, 1 - at
		end
	end
	local b = visit("plain", left, kind.catch[1])
	if b then
		take(b, 1 - left * random())
	end
end

-- Take the catch from a trap: an item, or nil if there is none, or it slipped free (and
-- is back among its own).
local function take_catch(rec)
	local kind, name = T.KINDS[rec.kind], rec.caught
	if not name then
		return nil
	end
	rec.caught = nil
	if kind.slips and math.random() > 0.5 ^ ((day() - rec.caught_day) / kind.slips) then
		local n, since = N.get(rec.from or "")
		if n then
			N.set(rec.from, n + 1, since)
		end
		return nil, true
	end
	return minetest.registered_entities[name]._item
end

local function give(player, item)
	local left = player:get_inventory():add_item("main", item)
	if not left:is_empty() then
		minetest.add_item(player:get_pos(), left)
	end
end

-- The place key: with an empty hand (or anything not bait) takes the catch, if any; with
-- bait, baits it.
local function rightclick(rec_pos)
	return function(pos, _, clicker, itemstack)
		local rec = T.list[hash(rec_pos(pos))]
		if not (rec and clicker and clicker:is_player()) then
			return itemstack
		end
		local kind, player = T.KINDS[rec.kind], clicker:get_player_name()
		local say = function(text) minetest.chat_send_player(player, text) end
		local bait = itemstack:get_name()
		if rec.caught then
			local item, slipped = take_catch(rec)
			if item then
				give(clicker, item)
				say(("You take a %s from the %s."):format(describe(item), kind.what))
			elseif slipped then
				say("The noose is loose: what it caught has slipped free. It is set again.")
			end
		elseif kind.bait[bait] then
			if rec.bait then
				say(("The %s is baited already."):format(kind.what))
			else
				rec.bait = bait
				itemstack:take_item()
				say(("You bait the %s with %s."):format(kind.what, describe(bait)))
			end
		else
			say(("Nothing in the %s yet%s."):format(kind.what, rec.bait and (", and the bait is there") or ""))
		end
		save(rec)
		show(rec)
		return itemstack
	end
end

-- Digging takes up the trap, with its catch and its bait.
local function lift(rec_pos, after)
	return function(pos, node, digger)
		local rec = T.list[hash(rec_pos(pos))]
		if not (digger and digger:is_player()) then
			return false
		end
		local item = rec and take_catch(rec)
		if item then
			give(digger, item)
		end
		if rec and rec.bait then
			give(digger, rec.bait)
		end
		give(digger, rec and ("sa_animals:" .. rec.kind) or minetest.registered_nodes[node.name].drop)
		if rec then
			T.remove(rec.pos)
		end
		after(pos, node)
		return true
	end
end

local function own(pos)
	return pos
end

local snare = {
	description = "Snare\n(set it where rabbits come and go; the place key with fruit or trail food baits it,"
		.. " with an empty hand takes a catch)",
	drawtype = "plantlike",
	tiles = {"sa_animals_snare.png"},
	inventory_image = "sa_animals_snare.png",
	wield_image = "sa_animals_snare.png",
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	selection_box = {type = "fixed", fixed = {-0.3, -0.5, -0.3, 0.3, 0.1, 0.3}},
	groups = {dig_immediate = 3, attached_node = 1},
	after_place_node = function(pos)
		T.set(pos, "snare")
	end,
	on_rightclick = rightclick(own),
	on_dig = lift(own, function(pos) minetest.remove_node(pos) end),
	on_destruct = function(pos)
		T.remove(pos)
	end,
}
minetest.register_node("sa_animals:snare", snare)
local full = table.copy(snare)
full.tiles = {"sa_animals_snare.png^sa_animals_rabbit_item.png"}
full.groups = {dig_immediate = 3, attached_node = 1, not_in_creative_inventory = 1}
full.drop = "sa_animals:snare"
minetest.register_node("sa_animals:snare_full", full)
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:snare",
	items = {"group:cord", "default:stick"},  -- the noose and its stake
	always_known = true,
})

-- A fish trap stands on the bottom, in the water: it is drawn in the water over a node of
-- the bottom (as kelp is), which it turns into one of these while it stands there.
local BOTTOMS = {"default:sand", "default:silver_sand", "default:desert_sand", "default:gravel",
	"default:dirt", "default:clay"}
local ON = {}  -- bottom node -> the trap on it
local function above(pos)
	return vector.offset(pos, 0, 1, 0)
end
for _, bottom in ipairs(BOTTOMS) do
	local def = minetest.registered_nodes[bottom]
	local name = "sa_animals:fish_trap_on_" .. bottom:gsub("^.*:", "")
	ON[bottom] = name
	minetest.register_node(name, {
		description = "Fish Trap",
		drawtype = "plantlike_rooted",
		tiles = def.tiles,
		special_tiles = {{name = "sa_animals_fish_trap.png", tileable_vertical = true}},
		inventory_image = "sa_animals_fish_trap.png",
		selection_box = {type = "fixed", fixed = {{-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}, {-0.4, 0.5, -0.4, 0.4, 1.4, 0.4}}},
		groups = {dig_immediate = 3, not_in_creative_inventory = 1},
		drop = "sa_animals:fish_trap",
		sounds = def.sounds,
		node_dig_prediction = bottom,
		on_rightclick = rightclick(above),
		on_dig = lift(above, function(pos) minetest.set_node(pos, {name = bottom}) end),
		on_destruct = function(pos)
			T.remove(above(pos))
		end,
	})
end
-- An item that sets a trap in still water: `where(pointed)` gives the node to set, its
-- name and the square the trap takes in, or nil and what to say. One trap to a square.
local function set_in_water(kind, where)
	return function(itemstack, placer, pointed)
		local acted = pointed.type == "node" and sa_craft.node_action(itemstack, placer, pointed)
		if acted or pointed.type ~= "node" then
			return acted or itemstack
		end
		local at, name, square = where(pointed)
		local refusal = not at and name or (T.list[hash(square)] and "There is a trap there already.")
		if refusal then
			if placer and placer:is_player() then
				minetest.chat_send_player(placer:get_player_name(), refusal)
			end
			return itemstack
		end
		minetest.set_node(at, {name = name})
		T.set(square, kind)
		itemstack:take_item()
		return itemstack
	end
end

minetest.register_craftitem("sa_animals:fish_trap", {
	description = "Fish Trap\n(set it on the bottom of still water, pointing through the water; the place key"
		.. " with worms, grubs, offal or meat baits it, with an empty hand takes a catch)",
	inventory_image = "sa_animals_fish_trap.png",
	on_place = set_in_water("fish_trap", function(pointed)
		local on = ON[minetest.get_node(pointed.under).name]
		if not (on and sa_animals.STILL[minetest.get_node(above(pointed.under)).name]) then
			return nil, "Set it on the bottom of still water: sand, gravel, earth or clay."
		end
		return pointed.under, on, above(pointed.under)
	end),
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:fish_trap",
	items = {"default:stick 6", "group:cord 2"},
	always_known = true,
})

-- A fishing line is set from the bank (or wading) on still water: its float on the surface
-- over the square the bait hangs in. The stick it is tied to is not drawn.
local function below(pos)
	return vector.offset(pos, 0, -1, 0)
end
local float = {
	description = "Fishing Line",
	drawtype = "nodebox",
	tiles = {"sa_animals_float_top.png", "sa_animals_float_top.png", "sa_animals_float_side.png"},
	node_box = {type = "fixed", fixed = {-0.06, -0.5, -0.06, 0.06, -0.3, 0.06}},
	selection_box = {type = "fixed", fixed = {-0.25, -0.5, -0.25, 0.25, -0.2, 0.25}},
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	groups = {dig_immediate = 3, not_in_creative_inventory = 1},
	drop = "sa_animals:fishing_line",
	on_rightclick = rightclick(below),
	on_dig = lift(below, function(pos) minetest.remove_node(pos) end),
	on_destruct = function(pos)
		T.remove(below(pos))
	end,
}
minetest.register_node("sa_animals:float", float)
local pulled = table.copy(float)
pulled.node_box = {type = "fixed", fixed = {-0.06, -0.5, -0.06, 0.06, -0.46, 0.06}}
minetest.register_node("sa_animals:float_under", pulled)
minetest.register_craftitem("sa_animals:fishing_line", {
	description = "Fishing Line\n(set it on still water from the bank, pointing at the surface; the place key with"
		.. " worms, grubs, offal or meat baits it, with an empty hand takes a catch)",
	inventory_image = "sa_animals_fishing_line.png",
	liquids_pointable = true,
	on_place = set_in_water("fishing_line", function(pointed)
		local float_at = above(pointed.under)
		if not (sa_animals.STILL[minetest.get_node(pointed.under).name] and minetest.get_node(float_at).name == "air") then
			return nil, "Set it on still water, pointing at its surface."
		end
		return float_at, "sa_animals:float", pointed.under
	end),
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:fishing_line",
	items = {"default:stick", "group:cord", "group:hook"},  -- the stick it is tied to, the line, the hook
	always_known = true,
})
-- A gorge: "a small shaft of wood, bone, metal, or other material. It is sharp on both
-- ends and notched in the middle where you tie cordage" (FM 21-76, p. 89). Whittled with a
-- blade, four from a stick (game choice). The prepared carry steel hooks (sa_start).
minetest.register_craftitem("sa_animals:gorge", {
	description = "Gorge\n(a hook for a fishing line)",
	inventory_image = "sa_animals_gorge.png",
	groups = {hook = 1},
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_animals:gorge 4",
	items = {"default:stick"},
	tools = {"group:blade"},
	always_known = true,
})

-- Every 2 s, the traps near players: one that was away from them is worked out (T.away);
-- near them, only animals in the world are caught (T.enter).
local AWAY = 10  -- real seconds since it was last near, after which it was away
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
	local now = day()
	local gap = AWAY * (tonumber(minetest.settings:get("time_speed")) or 72) / 86400
	for _, rec in pairs(T.list) do
		if N.live(rec.pos, players) and minetest.get_node_or_nil(rec.pos) then
			if now - rec.day > gap and not rec.caught then
				T.away(rec, now)
				show(rec)
			end
			rec.day = now
			save(rec)
		end
	end
end)
