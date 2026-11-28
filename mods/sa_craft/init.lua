-- Stay Alive: materials, tools and crafts.
--
-- Things have properties (README, principle 2), given as item groups: fibre can
-- be twisted, a hammer strikes, a blade cuts. A recipe exists only for a real
-- change of material, and lists what it uses up (`items`) apart from what it
-- needs but keeps (`tools`). Numbers not taken from a source are game choices.

local modpath = minetest.get_modpath("sa_craft")

-- Crafting spot: where you sit down to make things. Adapted from Exile
-- (tech/craft_stations.lua, Dokimi, GPLv3; texture CC BY-SA 3.0).
crafting.register_type("crafting_spot")

minetest.register_node("sa_craft:crafting_spot", {
	description = "Crafting Spot",
	tiles = {"sa_craft_crafting_spot.png"},
	drawtype = "nodebox",
	node_box = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, -0.45, 0.5}},
	selection_box = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, -0.25, 0.5}},
	paramtype = "light",
	sunlight_propagates = true,
	use_texture_alpha = "clip",
	walkable = false,
	buildable_to = true,
	floodable = true,
	stack_max = 1,
	groups = {dig_immediate = 3, attached_node = 1},
	drop = "",
	sounds = default.node_sound_leaves_defaults(),
	on_rightclick = crafting.make_on_rightclick("crafting_spot", 1, {x = 8, y = 3}),
})

crafting.register_recipe({
	type = "inv",
	output = "sa_craft:crafting_spot",
	items = {},
	always_known = true,
})

-- Fibre. Grasses pass the manual's test for cordage: pull it, twist it, tie an
-- overhand knot in it (FM 21-76, 1992, p. 127). The manuals' first choices
-- are inner bark and sinew (FM 21-76, p. 127; Canterbury, Bushcraft 101, 2014,
-- "Making natural cordage"), which come with bark and animals.
for name, def in pairs(minetest.registered_nodes) do
	if (def.groups.grass or 0) > 0 then
		local groups = table.copy(def.groups)
		groups.fibre = 1
		minetest.override_item(name, {groups = groups})
	end
end

minetest.register_craftitem("sa_craft:cord", {
	description = "Grass Cord",
	inventory_image = "sa_craft_cord.png",
	groups = {cord = 1},
})

crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_craft:cord",
	items = {"group:fibre 4"},  -- game choice
	always_known = true,
})

-- Sticks. Breaking leafy twigs off a tree sometimes gives a stick; bush stems
-- and dead shrubs break into sticks. Rates are game choices. A stick digs soft
-- ground faster than the hand (a digging stick).
for name, def in pairs(minetest.registered_nodes) do
	local drop = def.drop
	if (def.groups.leaves or 0) > 0 and type(drop) == "table" and drop.items then
		drop = table.copy(drop)
		table.insert(drop.items, #drop.items, {items = {"default:stick"}, rarity = 2})
		drop.max_items = (drop.max_items or 1) + 1
		minetest.override_item(name, {drop = drop})
	end
end
for _, name in ipairs({"default:bush_stem", "default:acacia_bush_stem", "default:pine_bush_stem"}) do
	minetest.override_item(name, {drop = "default:stick 2"})
end
minetest.override_item("default:dry_shrub", {drop = "default:stick"})

minetest.override_item("default:stick", {
	description = "Stick",
	tool_capabilities = {  -- game choices; the hand digs soil in 0.7 s, gravel in 3 s
		full_punch_interval = 1.0,
		max_drop_level = 0,
		groupcaps = {crumbly = {times = {[2] = 1.6, [3] = 0.45}, uses = 0, maxlevel = 1}},
		damage_groups = {fleshy = 1},
	},
})

-- Loose stones: rocks that fit the hand, flint nodules, and boulders. Meshes
-- from Exile (nodes_nature: boulder by Dokimi, cobbles by Jan Wielkiewicz;
-- CC BY-SA 3.0), textured with Minetest Game's stones.
local function place_shape(shapes)
	return function(itemstack, placer, pointed_thing)
		local under = pointed_thing.under and minetest.get_node(pointed_thing.under)
		local udef = under and minetest.registered_nodes[under.name]
		if udef and udef.on_rightclick and not (placer and placer:get_player_control().sneak) then
			return udef.on_rightclick(pointed_thing.under, under, placer, itemstack, pointed_thing)
		end
		local shape = ItemStack(shapes[math.random(#shapes)])
		local _, placed = minetest.item_place_node(shape, placer, pointed_thing, math.random(0, 3))
		if placed and not minetest.is_creative_enabled(placer:get_player_name()) then
			itemstack:take_item()
		end
		return itemstack
	end
end

local small = {type = "fixed", fixed = {-5/16, -8/16, -5/16, 5/16, -4/16, 5/16}}

-- A loose stone, in three shapes; all drop the first.
local function register_loose(name, def)
	local shapes = {name, name .. "_2", name .. "_3"}
	for i, shape in ipairs(shapes) do
		minetest.register_node(shape, {
			description = def.description,
			drawtype = "mesh",
			mesh = "sa_craft_cobble" .. i .. ".obj",
			tiles = {def.tile},
			inventory_image = def.image,
			wield_image = def.image,
			paramtype = "light",
			paramtype2 = "facedir",
			selection_box = small,
			collision_box = small,
			groups = def.groups(i),
			drop = def.drop or name,
			sounds = default.node_sound_stone_defaults(),
			on_place = place_shape(shapes),
		})
	end
	return shapes
end

local function rock_groups(i)
	return {dig_immediate = 3, attached_node = 1, hammer = 1, rock = 1,
		not_in_creative_inventory = (i > 1) and 1 or nil}
end

local rock = register_loose("sa_craft:rock", {
	description = "Rock",
	tile = "default_stone.png",
	image = "sa_craft_rock.png",
	groups = rock_groups,
})
local desert_rock = register_loose("sa_craft:desert_rock", {
	description = "Desert Rock",
	tile = "default_desert_stone.png",
	image = "sa_craft_rock.png^[multiply:#e0a080",
	groups = rock_groups,
})
-- Flint lies loose as nodules, as rocks do; picked up, it is Minetest Game's flint.
local flint = register_loose("sa_craft:flint_nodule", {
	description = "Flint Nodule",
	tile = "default_stone.png^[multiply:#5a524c",
	image = "default_flint.png",
	drop = "default:flint",
	groups = function()
		return {dig_immediate = 3, attached_node = 1, not_in_creative_inventory = 1}
	end,
})

-- Boulders: too big to strike with, heavy to carry (one at a time), and broken
-- into rocks with a rock.
local big = {type = "fixed", fixed = {-7/16, -8/16, -7/16, 7/16, 7/16, 7/16}}
local function register_boulder(name, desc, tile, rock_item)
	minetest.register_node(name, {
		description = desc,
		drawtype = "mesh",
		mesh = "sa_craft_boulder.obj",
		tiles = {tile},
		paramtype = "light",
		paramtype2 = "facedir",
		selection_box = big,
		collision_box = big,
		stack_max = 1,
		groups = {cracky = 2, oddly_breakable_by_hand = 1, falling_node = 1, boulder = 1},
		sounds = default.node_sound_stone_defaults(),
	})
	crafting.register_recipe({
		type = "crafting_spot",
		output = rock_item .. " 4",  -- game choice
		items = {name},
		tools = {"group:hammer"},
		always_known = true,
	})
end
register_boulder("sa_craft:boulder", "Boulder", "default_stone.png", "sa_craft:rock")
register_boulder("sa_craft:desert_boulder", "Desert Boulder", "default_desert_stone.png",
	"sa_craft:desert_rock")

-- Where they lie. Fill ratios are game choices (Exile's are 0.0005-0.05).
local function scatter(nodes, place_on, fill_ratio, extra)
	local deco = {
		deco_type = "simple",
		place_on = place_on,
		sidelen = 16,
		fill_ratio = fill_ratio,
		y_min = -31000,
		y_max = 31000,
		decoration = nodes,
		param2 = 0,
		param2_max = 3,
	}
	for k, v in pairs(extra or {}) do
		deco[k] = v
	end
	minetest.register_decoration(deco)
end
local soils = {"default:dirt_with_grass", "default:dirt_with_coniferous_litter",
	"default:dirt_with_rainforest_litter", "default:dirt_with_snow",
	"default:dirt_with_dry_grass", "default:dry_dirt_with_dry_grass",
	"default:permafrost_with_stones"}
local beaches = {"default:sand", "default:silver_sand"}

scatter(rock, {"default:gravel"}, 0.03)
scatter(rock, {"default:stone", "default:permafrost_with_stones"}, 0.01)
scatter(rock, beaches, 0.005)
scatter(rock, soils, 0.001)
scatter(rock, {"default:stone"}, 0.02, {flags = "all_floors", y_max = -10})  -- caves
scatter(desert_rock, {"default:desert_stone"}, 0.01)
scatter(desert_rock, {"default:desert_sand"}, 0.003)
scatter(flint, {"default:gravel"}, 0.006)
scatter(flint, beaches, 0.001)
scatter(flint, soils, 0.0002)
scatter({"sa_craft:boulder"}, {"default:stone", "default:gravel"}, 0.004)
scatter({"sa_craft:boulder"}, soils, 0.0003)
scatter({"sa_craft:desert_boulder"}, {"default:desert_stone"}, 0.004)
scatter({"sa_craft:desert_boulder"}, {"default:desert_sand"}, 0.0005)

-- Gravel is only gravel: rocks and flint come from where they lie.
minetest.override_item("default:gravel", {drop = "default:gravel"})

-- Flint flake: a sharp-edged piece of stone, struck from flint with a rock.
-- "Some stones such as chert or flint can have very fine edges" (FM 21-76,
-- p. 123). The manual's stone knife starts from such a piece, then is shaped
-- with a chipping and a flaking tool and lashed to a hilt (pp. 122-123).
minetest.register_tool("sa_craft:flake", {
	description = "Flint Flake",
	inventory_image = "sa_craft_flake.png",
	groups = {blade = 1},
	tool_capabilities = {  -- game choices; the hand cuts grass in 0.4 s
		full_punch_interval = 1.0,
		max_drop_level = 0,
		groupcaps = {snappy = {times = {[2] = 1.2, [3] = 0.25}, uses = 40, maxlevel = 1}},
		damage_groups = {fleshy = 2},
	},
})

crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_craft:flake",  -- one flake per flint: game choice (tools do not stack)
	items = {"default:flint"},
	tools = {"group:hammer"},
	always_known = true,
})

dofile(modpath .. "/marks.lua")
