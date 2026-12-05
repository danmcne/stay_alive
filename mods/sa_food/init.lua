-- Stay Alive: eating (ROADMAP, Phase 4).
--
-- The use key eats one of a food: it goes into the stomach, which it shares with
-- water (a litre), and as it passes on its energy tops up the reserve and then fat
-- (sa_body.effort). Each food has its energy and its mass. Energy from the USDA's
-- food tables (FoodData Central, SR Legacy, by way of sites that copy them) per
-- 100 g: raw apple with skin 52 kcal, raw blueberries 57, raw white mushrooms 22,
-- trail mix 462. Portions are game choices unless said. Minetest Game's eating
-- (minetest.item_eat) heals; here food feeds and nothing heals. The red mushroom
-- (fly agaric) keeps Minetest Game's harm and gives nothing: poisoning as an
-- illness waits for Phase 5.

sa_food = {}

local FOODS = {
	-- A medium apple, 182 g, 95 kcal (USDA).
	["default:apple"] = {kg = 0.182, per_100g = 52, what = "an apple"},
	-- A handful (game choice).
	["default:blueberries"] = {kg = 0.1, per_100g = 57, what = "a handful of blueberries"},
	-- A few small mushrooms (game choice).
	["flowers:mushroom_brown"] = {kg = 0.05, per_100g = 22, what = "the mushrooms"},
	-- A packet of the kit's food, 500 kcal of trail mix.
	["sa_start:trail_food"] = {kg = 0.5 / 4.62, per_100g = 462, what = "a packet of trail food"},
	-- A loaf (game choice; white bread, about 265 kcal per 100 g, from memory, not
	-- checked). Not to be had in the game for now: there is no oven or grid crafting.
	["farming:bread"] = {kg = 0.4, per_100g = 265, what = "the bread"},
}
sa_food.FOODS = FOODS

function sa_food.kcal(name)
	local f = FOODS[name]
	return f and f.kg * 10 * f.per_100g
end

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
	minetest.chat_send_player(name, ("You eat %s (%.0f kcal)."):format(f.what, kcal))
	minetest.sound_play("default_dig_snappy", {to_player = name, gain = 0.5}, true)
	if not minetest.is_creative_enabled(name) then
		stack:take_item()
	end
	return stack
end
sa_food.eat = eat

for name in pairs(FOODS) do
	local def = minetest.registered_items[name]
	minetest.override_item(name, {
		description = ("%s (%.0f kcal)"):format(def.description, sa_food.kcal(name)),
		on_use = eat,
	})
end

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
