-- Stay Alive: eating (ROADMAP, Phase 4).
--
-- The use key eats one of a food: it goes into the stomach, which it shares with
-- water (a litre), and as it passes on its energy tops up the reserve and then fat
-- (sa_body.effort). Each food has its energy and its mass. Energy from the USDA's
-- food tables (FoodData Central, SR Legacy, by way of sites that copy them) per
-- 100 g: raw apple with skin 52 kcal, raw blueberries 57, trail mix 462. Portions
-- are game choices unless said. Minetest Game's eating (minetest.item_eat) heals;
-- here food feeds and nothing heals. Mushrooms are not eaten (the user, 2026-12-05:
-- "we shouldn't encourage eating any kind of mushrooms -- they are difficult to
-- identify"). Some foods eaten raw risk illness (`raw`, a chance a portion; sa_body.
-- illness; ROADMAP, Phase 5); cooked over a fire (sa_food.cookable) they do not.

sa_food = {}

local FOODS = {
	-- A medium apple, 182 g, 95 kcal (USDA).
	["default:apple"] = {kg = 0.182, per_100g = 52, what = "an apple"},
	-- A handful (game choice).
	["default:blueberries"] = {kg = 0.1, per_100g = 57, what = "a handful of blueberries"},
	-- Grubs and worms, a handful (20 g, game choice) from a rotting log or the earth
	-- under it (below). Beetle larvae: 490 kcal per 100 g of dry matter (a review of
	-- edible insects' composition, Coleoptera, known from a search summary), at some
	-- 62% water (from memory), about 185 kcal fresh. Earthworms: no figure found;
	-- about 65 kcal per 100 g fresh, an estimate (game choice). "You can eat most
	-- soft-shelled insects raw" (grubs are soft beetle larvae), and worms, dropped "into
	-- clean, potable water for about fifteen minutes ... will naturally purge or wash
	-- themselves out, after which you can eat them raw"; but "Some classes of animals and
	-- insects may be eaten raw if necessary, but you should, if possible, thoroughly cook
	-- all food sources whenever possible to avoid illness" (The Official U.S. Army
	-- Survival Handbook, Larsen ed., 2017, ch. 8; FM 21-76, p. 73). So raw, one handful
	-- in 20 makes you ill (the user, 2026-12-19: "let's give some risk"; the rate a game
	-- choice, as for water plants); grubs can be roasted, worms not ("allow cooking of
	-- grubs, if not worms"). Purging is not done in the game. Gathered, they die and go
	-- off as meat does (below).
	["sa_food:grubs"] = {kg = 0.02, per_100g = 185, what = "a handful of grubs, raw", raw = 1 / 20},
	["sa_food:worms"] = {kg = 0.02, per_100g = 65, what = "a handful of worms", raw = 1 / 20},
	-- Wild plants that Minetest Game has, as the manuals' food plants they look like.
	-- Dandelion: "All parts are edible. Eat the leaves raw or cooked. Boil the roots as
	-- a vegetable" (FM 21-76, 1992, app. B, p. 400): a plant, leaves and root, some 50 g
	-- (game choice), at 45 kcal per 100 g (raw dandelion greens, USDA, from memory).
	["flowers:dandelion_yellow"] = {kg = 0.05, per_100g = 45, what = "a dandelion, leaves and root"},
	["flowers:dandelion_white"] = {kg = 0.05, per_100g = 45, what = "a dandelion, leaves and root"},
	-- Water lily: "The flowers, seeds, and rhizomes are edible raw or cooked. To prepare
	-- rhizomes for eating, peel off the corky rind" (FM 21-76, app. B, p. 461). A plant's
	-- rhizome, peeled, some 200 g (game choice); about 120 kcal per 100 g: Nymphaea lotus
	-- root, 64% water, 29.5% carbohydrate (an FAO food table), N. candida 23% carbohydrate,
	-- 5% protein, 1% fat (Purdue's Famine Foods), both known from search summaries.
	-- "To avoid parasites, always cook aquatic plants" (p. 462); "Plants growing in
	-- contaminated water ... are contaminated themselves" (p. 100). Raw, one in 20 makes
	-- you ill (game choice).
	["sa_food:water_lily_root"] = {kg = 0.2, per_100g = 120, what = "a water lily rhizome, peeled", raw = 1 / 20},
	-- Cattail: "The rhizome is often very tough but is a rich source of starch. Pound the
	-- rhizome to remove the starch and use as a flour" (FM 21-76, app. B, p. 390). A
	-- plant's rhizome, some 100 g (game choice), chewed raw and the fibre spat out: its
	-- starch, 15.4% (Purdue's Famine Foods: root 17.5% carbohydrate, 15.4% starch, 6%
	-- protein, 0.3% fat, taken as fresh weight; known from a search summary), 60 kcal
	-- per 100 g. Pounding it into flour is to come. An aquatic plant: raw, as the lily.
	["sa_food:cattail_root"] = {kg = 0.1, per_100g = 60, what = "a cattail rhizome, chewed, the fibre spat out",
		raw = 1 / 20},
	-- Kelp: "One plant you should never overlook is seaweed"; kelp is among those named
	-- (The Official U.S. Army Survival Handbook, Larsen ed., 2017, ch. 9). A plant's
	-- fronds, some 200 g (game choice), at 43 kcal per 100 g (raw kelp, USDA, from
	-- memory). "Large quantities of seaweed in an unaccustomed stomach can produce a
	-- severe laxative effect" (same): with illness, Phase 5. It grows in the sea, which
	-- is fresh for now.
	["default:sand_with_kelp"] = {kg = 0.2, per_100g = 43, what = "kelp"},
	-- A packet of the kit's food, 500 kcal of trail mix.
	["sa_start:trail_food"] = {kg = 0.5 / 4.62, per_100g = 462, what = "a packet of trail food"},
	-- A loaf (game choice; white bread, about 265 kcal per 100 g, from memory, not
	-- checked). Not to be had in the game for now: there is no oven or grid crafting.
	["farming:bread"] = {kg = 0.4, per_100g = 265, what = "the bread"},
}
sa_food.FOODS = FOODS

minetest.register_craftitem("sa_food:grubs", {
	description = "Grubs",
	inventory_image = "sa_food_grubs.png",
})
minetest.register_craftitem("sa_food:worms", {
	description = "Worms",
	inventory_image = "sa_food_worms.png",
})
minetest.register_craftitem("sa_food:water_lily_root", {
	description = "Water Lily Rhizome",
	inventory_image = "sa_food_water_lily_root.png",
})
minetest.register_craftitem("sa_food:cattail_root", {
	description = "Cattail Rhizome",
	inventory_image = "sa_food_cattail_root.png",
})
dofile(minetest.get_modpath("sa_food") .. "/water_plants.lua")  -- cattails, water lilies
dofile(minetest.get_modpath("sa_food") .. "/spoil.lua")  -- food that goes off


function sa_food.kcal(name)
	local f = FOODS[name]
	return f and f.kg * 10 * f.per_100g
end

-- Eaten going off, one in four poisons you; spoiled, three in four (game choices),
-- raw or roasted ("Cooking does not ensure that spoiled fish will be edible", FM 21-76,
-- p. 95).
local POISON = {[1] = 1 / 4, [2] = 3 / 4}

-- Eat one of `stack` (a food) as `user`. Returns the stack left.
local function eat(stack, user)
	if not (user and user:is_player()) then
		return
	end
	local name = user:get_player_name()
	local f, kcal = FOODS[stack:get_name()], sa_food.kcal(stack:get_name())
	if not sa_body.eat(user, kcal, f.kg) then
		minetest.chat_send_player(name, "You cannot eat any more just now.")
		return
	end
	local stage, gone = sa_food.stage(stack), sa_food.stage_words(stack)
	minetest.chat_send_player(name, ("You eat %s%s (%.0f kcal)."):format(f.what,
		gone ~= "" and (", " .. gone) or "", kcal))
	minetest.sound_play("default_dig_snappy", {to_player = name, gain = 0.5}, true)
	if f.raw then
		sa_body.swallow(user, "infection", f.raw, f.what)
	end
	if POISON[stage] then
		sa_body.swallow(user, "poisoning", POISON[stage], f.what .. ", " .. gone)
	end
	if not minetest.is_creative_enabled(name) then
		stack:take_item()
	end
	return stack
end
sa_food.eat = eat

-- Make `name` a food (f: kg, per_100g, what); other mods add theirs here. What a food
-- is worth goes in the guide and README, not on the item (the user, 2026-12-10).
function sa_food.register(name, f)
	FOODS[name] = f
	minetest.override_item(name, {on_use = eat})
end

for name, f in pairs(table.copy(FOODS)) do
	sa_food.register(name, f)
end

-- Make `raw` (a food) cook on a fire (sa_fire) in `minutes` body minutes into
-- `cooked`, registered here with `description` and `what` (for eating): the same
-- food, its energy and mass unchanged (game choice), without the risk. Its picture is
-- the raw one, browned. Left on the fire it burns (sa_fire) into `raw`_burnt, which is
-- not food (the user, 2026-12-17: "burn and be uneatable"), drawn black. If the raw food
-- goes off (spoil.lua), the roasted does too, keeping half as long again (game choice),
-- and roasting does not freshen it: it keeps the raw one's stage.
function sa_food.cookable(raw, cooked, minutes, description, what)
	local f, rdef = FOODS[raw], minetest.registered_items[raw]
	minetest.register_craftitem(":" .. cooked, {
		description = description,
		inventory_image = rdef.inventory_image .. "^[multiply:#b07a4a",
	})
	local burnt = raw .. "_burnt"
	minetest.register_craftitem(":" .. burnt, {
		description = "Burnt " .. rdef.description,
		inventory_image = rdef.inventory_image .. "^[multiply:#3c2c20",
	})
	sa_food.register(cooked, {kg = f.kg, per_100g = f.per_100g, what = what})
	if sa_food.PERISH[raw] then
		sa_food.perishable(cooked, sa_food.PERISH[raw] * 1.5)
	end
	sa_fire.register_cooking(raw, {
		minutes = function()
			return minutes
		end,
		done = function(stack)
			return sa_food.set_stage(ItemStack(cooked), sa_food.stage(stack))
		end,
		burnt = function()
			return ItemStack(burnt)
		end,
	})
end

-- Roasted over the fire (FM 21-76, p. 75: "You can impale a whole fish on a stick and
-- cook it over an open fire"); the times are game choices.
-- Grubs and worms go off as meat does, spoiled in two game days at 20 C (game choice;
-- spoil.lua). As bait they serve at any stage.
sa_food.perishable("sa_food:grubs", 2)
sa_food.perishable("sa_food:worms", 2)
-- Grubs roast in five body minutes, a handful being small (game choice).
sa_food.cookable("sa_food:grubs", "sa_food:grubs_cooked", 5, "Roasted Grubs", "a handful of grubs, roasted")

sa_food.cookable("sa_food:water_lily_root", "sa_food:water_lily_root_cooked", 20, "Roasted Water Lily Rhizome",
	"a water lily rhizome, roasted")
sa_food.cookable("sa_food:cattail_root", "sa_food:cattail_root_cooked", 20, "Roasted Cattail Rhizome",
	"a cattail rhizome, roasted, the fibre spat out")

-- Wild fruit is rare (the user, 2026-11-28: in Minetest Game every broadleaf tree of
-- the deciduous forest is an apple tree, and a domestic apple does not belong in
-- the wild). As the map is made, one tree in FRUITING keeps its apples (game
-- choice), the rest have leaves there; the tree is the trunk nearest an apple, and
-- the draw goes by the trunk's place, so a tree is decided alike from either map
-- chunk it reaches into. Worlds made before keep theirs until each part is next
-- loaded (an LBM, once). Picked fruit does not grow back: Minetest Game regrows an
-- apple in 5 to 25 real minutes, a few game hours, where a tree fruits once a year
-- (seasons are deferred).
local FRUITING = 10

local function bears(x, z)
	return PcgRandom(minetest.hash_node_position(vector.new(x, 0, z))):next(1, FRUITING) == 1
end

local function trunk_of(pos)
	local best, d2
	for _, t in ipairs(minetest.find_nodes_in_area(vector.offset(pos, -3, -6, -3), vector.offset(pos, 3, 1, 3),
			{"default:tree"})) do
		local d = (t.x - pos.x) ^ 2 + (t.z - pos.z) ^ 2
		if not d2 or d < d2 then
			best, d2 = t, d
		end
	end
	return best
end

-- An apple grown on a tree (param2 0; one set down has 1) stays only on a tree that
-- bears. A lone apple, with no trunk found (not loaded), is drawn by its own place.
local function thin_one(pos, node)
	if node.param2 ~= 0 then
		return
	end
	local t = trunk_of(pos) or pos
	if not bears(t.x, t.z) then
		minetest.set_node(pos, {name = "default:leaves"})
	end
end

function sa_food.thin(minp, maxp)
	for _, pos in ipairs(minetest.find_nodes_in_area(minp, maxp, {"default:apple"})) do
		thin_one(pos, minetest.get_node(pos))
	end
end

-- A tree reaches at most three squares from its trunk into the next chunk.
minetest.register_on_generated(function(minp, maxp)
	sa_food.thin(vector.subtract(minp, 3), vector.add(maxp, 3))
end)

minetest.register_lbm({
	label = "Wild fruit is rare (parts of worlds made before)",
	name = "sa_food:rare_apples",
	nodenames = {"default:apple"},
	run_at_every_load = false,
	action = thin_one,
})

minetest.override_item("default:apple", {after_dig_node = function() end})
minetest.override_item("default:apple_mark", {  -- markers left in worlds made before
	on_timer = function(pos)
		minetest.remove_node(pos)
	end,
})

-- Mushrooms are not eaten (above): the use key leaves them be.
for _, name in ipairs({"flowers:mushroom_brown", "flowers:mushroom_red"}) do
	minetest.override_item(name, {
		on_use = function(_, user)
			if user and user:is_player() then
				minetest.chat_send_player(user:get_player_name(),
					"Mushrooms are hard to tell apart, and some kill. You do not eat it.")
			end
		end,
	})
end

-- Grubs and worms (the user, 2026-12-05: "simply collecting dead logs, or digging
-- the earth under them (assuming the right temperature) should simply give one some
-- bugs and/or worms with some probability"). "Rotting logs lying on the ground are
-- excellent places to look for a variety of insects including ants, termites,
-- beetles, and grubs"; worms: "Dig for them in damp humus soil" (Army Survival
-- Handbook, ch. 8). A rotting log is a trunk lying on its side, neither just felled
-- (green) nor cut and set down by a player (mods/sa_fire, mods/sa_world). Digging one
-- finds grubs one time in two; digging the earth under one, or the earth one lay on
-- (marked when the log is taken: the user, 2026-12-05, lifted a log and dug where it
-- had been), finds worms one time in two and grubs one time in four (game choices). Only where the ground is at 5 C or
-- more, the place's mean air temperature (game choice: in cold ground they are deep
-- or still).
sa_food.FIND = {log = {["sa_food:grubs"] = 1 / 2}, earth = {["sa_food:worms"] = 1 / 2, ["sa_food:grubs"] = 1 / 4}}
sa_food.WARM = 5

local function rotting(node, fields)
	return minetest.get_item_group(node.name, "tree") > 0 and node.param2 >= 4
		and (fields.green or "") ~= "1" and (fields.cut or "") ~= "1"
end

local function warm_ground(pos)
	local W = sa_body.situation
	return W.mean_air(minetest.get_heat(pos) or 50, pos.y) >= sa_food.WARM
end

local function find(pos, digger, where)
	if not (digger and digger:is_player()) or not warm_ground(pos) then
		return
	end
	for item, chance in pairs(sa_food.FIND[where]) do
		if math.random() < chance then
			local left = digger:get_inventory():add_item("main", item)
			if not left:is_empty() then
				minetest.add_item(pos, left)
			end
			minetest.chat_send_player(digger:get_player_name(),
				("You find %s."):format(item == "sa_food:grubs" and "grubs" or "worms"))
		end
	end
end
sa_food.find = find

-- The log itself, whose marks are gone once it is dug, and the earth under one,
-- before what it held up falls: both in after_dig_node, which runs before the
-- engine's falling check (wrapping mods/sa_world's felling, set up before this mod's).
local function after_dig(name, where, test)
	local after = minetest.registered_nodes[name].after_dig_node
	minetest.override_item(name, {after_dig_node = function(pos, oldnode, oldmetadata, digger)
		if test(pos, oldnode, oldmetadata) then
			find(pos, digger, where)
		end
		if after then
			return after(pos, oldnode, oldmetadata, digger)
		end
	end})
end

minetest.register_on_mods_loaded(function()
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.tree or 0) > 0 then
			after_dig(name, "log", function(pos, oldnode, oldmetadata)
				if not rotting(oldnode, oldmetadata and oldmetadata.fields or {}) then
					return false
				end
				local below = vector.offset(pos, 0, -1, 0)
				if minetest.get_item_group(minetest.get_node(below).name, "soil") > 0 then
					minetest.get_meta(below):set_int("sa_food:log_lay", 1)
				end
				return true
			end)
		elseif (def.groups.soil or 0) > 0 then
			after_dig(name, "earth", function(pos, _, oldmetadata)
				local above = vector.offset(pos, 0, 1, 0)
				return (oldmetadata and oldmetadata.fields or {})["sa_food:log_lay"] == "1"
					or rotting(minetest.get_node(above), minetest.get_meta(above):to_table().fields)
			end)
		end
	end
end)
