-- Stay Alive: materials, tools and crafts.
--
-- Things have properties (README, principle 2), given as item groups: fibre can
-- be twisted, a hammer strikes, a blade cuts. A recipe exists only for a real
-- change of material, and lists what it uses up (`items`) apart from what it
-- needs but keeps (`tools`). Numbers not taken from a source are game choices.

local modpath = minetest.get_modpath("sa_craft")

sa_craft = {}

-- The place key acts first on the node pointed at, if it has an action of its
-- own (a fire, bedding, the crafting spot), unless the player sneaks, as the
-- engine's own place action does (core.item_place). Returns that action's
-- result, or nothing if there was none.
function sa_craft.node_action(itemstack, placer, pointed_thing)
	local under = pointed_thing.under and minetest.get_node(pointed_thing.under)
	local udef = under and minetest.registered_nodes[under.name]
	if udef and udef.on_rightclick and not (placer and placer:get_player_control().sneak) then
		return udef.on_rightclick(pointed_thing.under, under, placer, itemstack, pointed_thing) or itemstack
	end
end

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

-- Grinding spot: a flat place on rock where stone is ground with sand, as
-- Exile's grinding spot (tech/craft_stations.lua, Dokimi; texture CC BY-SA 3.0):
-- free, but placed only on rock (stone, a boulder or sandstone).
--
-- Grinding takes time, and is done a bit at a time (the user, 2026-12-03): a thing
-- that is ground (its definition has `_grinds_into`, the name of what it becomes,
-- and `_grind_steps`) is held to a grinding spot with the dig key, a step every
-- GRIND_S seconds; its wear bar shows the grinding still to do, and it keeps it
-- between times. Ground through, it becomes `_grinds_into`, passed to its
-- `_on_ground` if it has one. Holding the key costs what digging does, and each step
-- is hard work besides (sa_body.hard_work, as chopping or digging earth is; the user,
-- 2026-12-03: stamina rose while grinding). Out of breath, a step does nothing. Its
-- tool capabilities: sa_craft.GRIND_CAPS.
crafting.register_type("grinding_spot")
local GRIND_S, FULL_WEAR = 5, 65535
sa_craft.GRIND_CAPS = {full_punch_interval = 1.0, max_drop_level = 0,
	groupcaps = {grind = {times = {[1] = GRIND_S}, uses = 0, maxlevel = 1}}}

-- Show how far a thing is ground, from its wear.
function sa_craft.show_ground(stack)
	local def = stack:get_definition()
	stack:get_meta():set_string("description", ("%s\nGround %d%%"):format(def.description,
		math.floor(100 * (1 - stack:get_wear() / FULL_WEAR))))
	return stack
end

-- One step of grinding the stack (a thing with `_grinds_into`): the stack after it.
function sa_craft.grind(stack, user)
	local def = stack:get_definition()
	if user and not sa_body.exert(user, sa_body.hard_work(GRIND_S)) then
		minetest.chat_send_player(user:get_player_name(), "You are too out of breath. Rest a moment.")
		return stack
	end
	local wear = math.max(stack:get_wear() - math.ceil(FULL_WEAR / def._grind_steps), 0)
	if wear > 0 then
		stack:set_wear(wear)
		return sa_craft.show_ground(stack)
	end
	local done = ItemStack(def._grinds_into)
	if user then
		minetest.chat_send_player(user:get_player_name(), ("Ground: %s."):format(
			done:get_definition().description:match("^[^\n]*")))
	end
	return def._on_ground and def._on_ground(done) or done
end
local GRIND_ON = {["default:sandstone"] = true, ["default:desert_sandstone"] = true,
	["default:silver_sandstone"] = true}
minetest.register_node("sa_craft:grinding_spot", {
	description = "Grinding Spot\n(place it on rock: stone, a boulder or sandstone)",
	tiles = {"sa_craft_grinding_spot.png"},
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
	-- Taken up by hand; ground on with a thing to grind (grind), which leaves it.
	groups = {oddly_breakable_by_hand = 3, grind = 1, attached_node = 1, free_hand = 1},
	drop = "",
	sounds = default.node_sound_stone_defaults(),
	node_dig_prediction = "sa_craft:grinding_spot",
	on_dig = function(pos, node, digger)
		local stack = digger and digger:is_player() and digger:get_wielded_item()
		if stack and stack:get_definition()._grinds_into then
			digger:set_wielded_item(sa_craft.grind(stack, digger))
			return false
		end
		return minetest.node_dig(pos, node, digger)
	end,
	on_rightclick = crafting.make_on_rightclick("grinding_spot", 1, {x = 8, y = 3}),
	on_place = function(itemstack, placer, pointed_thing)
		local acted = sa_craft.node_action(itemstack, placer, pointed_thing)
		if acted then
			return acted
		end
		local under = pointed_thing.under and minetest.get_node(pointed_thing.under).name
		if not under or not (GRIND_ON[under] or minetest.get_item_group(under, "stone") > 0
				or minetest.get_item_group(under, "boulder") > 0) then
			if placer then
				minetest.chat_send_player(placer:get_player_name(),
					"A grinding spot goes on rock: stone, a boulder or sandstone.")
			end
			return itemstack
		end
		return minetest.item_place_node(itemstack, placer, pointed_thing)
	end,
})

crafting.register_recipe({
	type = "inv",
	output = "sa_craft:grinding_spot",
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
-- break into sticks; a dead shrub gives itself (tinder, mods/sa_fire) and a
-- stick. Rates are game choices.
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
	local groups = table.copy(minetest.registered_nodes[name].groups)
	groups.brush = 1  -- what axes cut fast (the hand axe below, the stone axe in edges.lua)
	minetest.override_item(name, {drop = "default:stick 2", groups = groups})
end

-- A tool in the hand is a better hand (the user, 2026-11-30). Whatever the bare
-- hand gathers (soil and gravel, grass and leaves, the stems of bushes, a boulder
-- prised loose), a tool gathers in 0.8 of the hand's time, and a stick, a raw
-- material rather than a tool, in 0.9, only just faster. Where a tool has a time
-- of its own (a digging stick in soil, a knife in grass, an axe in brush) the
-- faster counts, so a blunt edge is never slower than a hand. What is not a
-- tool, a water bottle, is a bare hand, and so is a thing being ground (it digs
-- nothing but the grinding spot, the engine falling back on the hand for the
-- rest). Soil's grit wears a tool, some 15 digs blunting an edge or wearing out a
-- flint blade; the rest costs it nothing. Rates are game choices.
local AS_TOOL, AS_STICK, SOIL_USES = 0.8, 0.9, 5
function sa_craft.better_hand(def, caps)
	local f = def.type == "tool" and AS_TOOL or AS_STICK
	caps = table.copy(caps)
	caps.groupcaps = caps.groupcaps or {}
	for group, hand in pairs(minetest.registered_items[""].tool_capabilities.groupcaps) do
		local cap = caps.groupcaps[group]
			or {times = {}, uses = group == "crumbly" and SOIL_USES or 0, maxlevel = hand.maxlevel}
		for level, t in pairs(hand.times) do
			cap.times[level] = math.min(cap.times[level] or math.huge, f * t)
		end
		caps.groupcaps[group] = cap
	end
	return caps
end
minetest.register_on_mods_loaded(function()
	for name, def in pairs(minetest.registered_items) do
		if name ~= "" and def.tool_capabilities and not def._grinds_into then
			minetest.override_item(name, {tool_capabilities = sa_craft.better_hand(def, def.tool_capabilities)})
		end
	end
end)
minetest.override_item("default:dry_shrub", {drop = {max_items = 2,
	items = {{items = {"default:dry_shrub"}}, {items = {"default:stick"}}}}})

minetest.override_item("default:stick", {
	description = "Stick",
	tool_capabilities = {full_punch_interval = 1.0, max_drop_level = 0, groupcaps = {},
		damage_groups = {fleshy = 1}},
})

-- Digging stick: a stick with one end shaved to a point ("shave one end to a
-- point. If possible, fire-harden the point", FM 3-05.70, 2002, para. 12-18, of
-- a spear). It digs soil and gravel faster than the hand, which digs soil in
-- 0.7 s and gravel in 3 s; a plain stick only just faster (above). Times and wear
-- are game choices.
minetest.register_tool("sa_craft:digging_stick", {
	description = "Digging Stick",
	inventory_image = "sa_craft_digging_stick.png",
	tool_capabilities = {
		full_punch_interval = 1.0,
		max_drop_level = 0,
		groupcaps = {crumbly = {times = {[2] = 1.2, [3] = 0.35}, uses = 60, maxlevel = 1}},
		damage_groups = {fleshy = 2},
	},
	-- Struck at a fish in the water, it stuns one now and then (mods/sa_animals); it is
	-- no fish spear (the user, 2026-12-06).
	groups = {club = 1},
})

crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_craft:digging_stick",
	items = {"default:stick"},
	tools = {"group:blade"},
	always_known = true,
})

-- Lever: a stout stick kept to prise blocks round, which wears, as Exile's lever
-- (tech/lever.lua; texture Dokimi, CC BY-SA 3.0), with Minetest Game's
-- screwdriver rotation. Punch turns a block about its axis; the place key tips it
-- onto another face, after the block's own action (sa_craft.node_action). Two
-- sticks, as Exile; worn out after 200 turns (game choice). It and the slopes it
-- turns (mods/sa_world) come last in the crafting list (the user, 2026-11-29:
-- they matter to play, but are not what the game is about): their recipes are
-- registered once every mod has loaded, the lever's first.
minetest.register_tool("sa_craft:lever", {
	description = "Lever\n(punch turns a block; place key tips it over)",
	inventory_image = "sa_craft_lever.png",
	on_use = function(itemstack, user, pointed_thing)
		return screwdriver.handler(itemstack, user, pointed_thing, screwdriver.ROTATE_FACE, 200)
	end,
	on_place = function(itemstack, placer, pointed_thing)
		return sa_craft.node_action(itemstack, placer, pointed_thing)
			or screwdriver.handler(itemstack, placer, pointed_thing, screwdriver.ROTATE_AXIS, 200)
	end,
})

minetest.register_on_mods_loaded(function()
	crafting.register_recipe({
		type = "crafting_spot",
		output = "sa_craft:lever",
		items = {"default:stick 2"},
		always_known = true,
	})
end)


-- Rock: there is no easy mining (the user, 2026-11-29), but a way out for the
-- trapped: the axe breaks stone, slowly, some ten blocks blunting it and the
-- first nicking it (mods/sa_craft/edges.lua; game choices). A knife's point
-- would snap.
-- Chopping takes half as long again as in Minetest Game (the user, 2026-12-03:
-- felling was too quick); the stone axe's times follow the steel axe's (edges.lua).
local CHOP = 1.5
local axe_caps = table.copy(minetest.registered_items["default:axe_steel"].tool_capabilities)
for level, t in pairs(axe_caps.groupcaps.choppy.times) do
	axe_caps.groupcaps.choppy.times[level] = CHOP * t
end
axe_caps.groupcaps.cracky = {times = {[3] = 6}, uses = 10, maxlevel = 0}
minetest.override_item("default:axe_steel", {tool_capabilities = axe_caps})

-- Sticks from a log: split with an axe ("Split the half pieces into quarters and
-- the quarters into eighths", Hillcourt, Official Boy Scout Handbook, 1986,
-- p. 85), or with a full-tang knife (group split) driven with a stick as a baton
-- ("Batoning is a method of cutting and splitting wood; you use a baton, or
-- stick, to strike the spine of your knife", Canterbury, Bushcraft 101, 2014,
-- ch. 2). The baton is kept. A folding knife cannot take it. Eight sticks a log:
-- game choice.
crafting.register_recipe({
	type = "crafting_spot",
	output = "default:stick 8",
	items = {"group:tree"},
	tools = {"group:axe"},
	always_known = true,
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "default:stick 8",
	items = {"group:tree"},
	tools = {"group:split", "default:stick"},
	always_known = true,
})

-- Loose stones: rocks that fit the hand, flint nodules, and boulders. Meshes
-- from Exile (nodes_nature: boulder by Dokimi, cobbles by Jan Wielkiewicz;
-- CC BY-SA 3.0), textured with Minetest Game's stones.
local function place_shape(shapes)
	return function(itemstack, placer, pointed_thing)
		local acted = sa_craft.node_action(itemstack, placer, pointed_thing)
		if acted then
			return acted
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
-- Flint lies loose as nodules, as rocks do; picked up, it is Minetest Game's
-- flint, which is a nodule too: a rounded stone (the user, 2026-11-29), not the
-- knapped point Minetest Game draws, which is the flint blade's (below).
local FLINT_IMAGE = "sa_craft_rock.png^[multiply:#5a524c"
minetest.override_item("default:flint", {description = "Flint Nodule", inventory_image = FLINT_IMAGE,
	wield_image = FLINT_IMAGE})
local flint = register_loose("sa_craft:flint_nodule", {
	description = "Flint Nodule",
	tile = "default_stone.png^[multiply:#5a524c",
	image = FLINT_IMAGE,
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

-- Where they lie: on bare stone and gravel, in caves, and on soil or sand mostly
-- beside bare rock, at the foot of every step of stone, and only now and then on
-- level ground or a beach far from it (the user, 2026-12-03: stones near where
-- there is rock, though not never elsewhere). Fill ratios are game choices
-- (Exile's are 0.0005-0.05), halved twice (the user, 2026-11-29 and 2026-12-03:
-- too many rocks, boulders and flint); on soil and sand, set to give on Carpathian
-- land about half the rocks that lay there before, some four in five of them beside
-- rock (about a quarter of soil and sand lies beside rock).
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

-- Beside bare rock: one of the eight squares around, at the stone's level or the
-- one below (the engine's spawn_by).
local by_rock = {spawn_by = {"default:stone", "default:gravel"}, num_spawn_by = 1}
local by_desert_rock = {spawn_by = {"default:desert_stone"}, num_spawn_by = 1}
local soil_and_sand = table.copy(soils)
for _, name in ipairs(beaches) do
	soil_and_sand[#soil_and_sand + 1] = name
end
scatter(rock, {"default:gravel"}, 0.0075)
scatter(rock, {"default:stone", "default:permafrost_with_stones"}, 0.0025)
scatter(rock, soil_and_sand, 0.002, by_rock)
scatter(rock, soil_and_sand, 0.00015)
scatter(rock, {"default:stone"}, 0.005, {flags = "all_floors", y_max = -10})  -- caves
scatter(desert_rock, {"default:desert_stone"}, 0.0025)
scatter(desert_rock, {"default:desert_sand"}, 0.002, by_desert_rock)
scatter(desert_rock, {"default:desert_sand"}, 0.00015)
scatter(flint, {"default:gravel"}, 0.0015)
scatter(flint, beaches, 0.00025)
scatter(flint, soils, 0.00005)
scatter({"sa_craft:boulder"}, {"default:stone", "default:gravel"}, 0.001)
scatter({"sa_craft:boulder"}, soil_and_sand, 0.0001, by_rock)
scatter({"sa_craft:boulder"}, soil_and_sand, 0.00002)
scatter({"sa_craft:desert_boulder"}, {"default:desert_stone"}, 0.001)
scatter({"sa_craft:desert_boulder"}, {"default:desert_sand"}, 0.0001, by_desert_rock)
scatter({"sa_craft:desert_boulder"}, {"default:desert_sand"}, 0.00002)

-- Gravel is only gravel: rocks and flint come from where they lie.
minetest.override_item("default:gravel", {drop = "default:gravel"})

-- Flint blade: a sharp-edged piece of stone, struck from flint with a rock.
-- "Some stones such as chert or flint can have very fine edges" (FM 21-76,
-- p. 123). The manual's stone knife starts from such a piece, then is shaped
-- with a chipping and a flaking tool and lashed to a hilt (pp. 122-123); stone
-- blades serve "for fine cutting and carving work or as knives, scrapers, and
-- awls" (Plant, Primitive Technology, 2019, "Stone Blades"). Named a flake
-- until 2026-11-29 (the item keeps its name). Minetest Game's flint image, a
-- knapped point, is the same as Exile's stone knife (CC BY-SA 3.0).
minetest.register_tool("sa_craft:flake", {
	description = "Flint Blade",
	inventory_image = "default_flint.png",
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

-- Hand axe: a hard stone knapped to an edge on both faces with a hammerstone and
-- held in the hand, not ground (the user, 2026-11-29). "Best used for light
-- woodcutting tasks rather than large-scale logging ... I often use basalt,
-- which is common, but flint and obsidian are also good options"; it cuts
-- "small trees or saplings about 2 inches (5 cm) thick" (Plant, "Hand Axe").
-- Grey rock stands for basalt; desert rock will not do. It cuts brush, the stems
-- of bushes, into sticks in about a second, where a bare hand takes three and a
-- half; it cannot fell a tree. Its edge is not honed: worn out, knap another.
-- Time and wear are game choices. Texture drawn for Stay Alive from Minetest
-- Game's stone (CC BY-SA 3.0).
minetest.register_tool("sa_craft:hand_axe", {
	description = "Hand Axe",
	inventory_image = "sa_craft_hand_axe.png",
	tool_capabilities = {
		full_punch_interval = 1.0,
		max_drop_level = 0,
		groupcaps = {brush = {times = {[1] = 1.0}, uses = 60, maxlevel = 1}},
		damage_groups = {fleshy = 3},
	},
	sound = {breaks = "default_tool_breaks"},
})
for _, stone in ipairs({"sa_craft:rock", "default:flint"}) do
	crafting.register_recipe({
		type = "crafting_spot",
		output = "sa_craft:hand_axe",
		items = {stone},
		tools = {"group:hammer"},
		always_known = true,
	})
end

dofile(modpath .. "/marks.lua")
dofile(modpath .. "/edges.lua")
