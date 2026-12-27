-- Stay Alive: rules over Minetest Game's world.
--
-- Runs once every mod has loaded, so that it covers whatever they registered.

sa_world = {}

local EYE = player_api.registered_models["character.b3d"].eye_height
local REACH = math.sqrt(2 + (EYE + 1) ^ 2)

minetest.register_on_mods_loaded(function()
	-- No crafting-grid recipes. What can be made is made by the crafting mod
	-- (mods/crafting), at a crafting spot, with the materials it really takes.
	-- Clearing by output removes every method (shaped, shapeless, cooking).
	for name in pairs(minetest.registered_items) do
		if name ~= "" and minetest.get_all_craft_recipes(name) then
			minetest.clear_craft({output = name})
		end
	end

	-- Tree trunks need a tool. Minetest Game lets the bare hand break them
	-- (group oddly_breakable_by_hand); here no one can.
	local trunks = {}
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.tree or 0) > 0 then
			trunks[#trunks + 1] = name
		end
	end
	for _, name in ipairs(trunks) do
		local groups = table.copy(minetest.registered_nodes[name].groups)
		groups.oddly_breakable_by_hand = nil
		minetest.override_item(name, {groups = groups})
	end

	-- No saplings (the user, 2026-11-29): leaves and bushes drop none. Gardening,
	-- if it comes, will come later and otherwise, as in Exile.
	for name, def in pairs(minetest.registered_nodes) do
		if type(def.drop) == "table" and def.drop.items then
			local kept = {}
			for _, entry in ipairs(def.drop.items) do
				local sapling = false
				for _, item in ipairs(entry.items) do
					sapling = sapling or minetest.get_item_group(ItemStack(item):get_name(), "sapling") > 0
				end
				if not sapling then
					kept[#kept + 1] = entry
				end
			end
			if #kept < #def.drop.items then
				local drop = table.copy(def.drop)
				drop.items = kept
				minetest.override_item(name, {drop = drop})
			end
		end
	end

	-- Reach (the user, 2026-11-29): short, but standing on a square you reach the
	-- eight around it, and the floor of a hole one deep in any of them (to place
	-- or dig there, bending). Luanti measures reach from the eyes, in every
	-- direction alike, so the hand reaches the middle of that floor in the far
	-- corner, 2.85 m from the eyes; on the level it reaches the ground two squares
	-- away. An item without its own range uses the hand's; none reaches further,
	-- but a spear by its length (`_length`, m: the user, 2026-12-08).
	minetest.override_item("", {range = REACH})
	for name, def in pairs(minetest.registered_items) do
		if def._length then
			minetest.override_item(name, {range = REACH + def._length})
		elseif name ~= "" and def.range and def.range > REACH then
			minetest.override_item(name, {range = REACH})
		end
	end
end)

-- Slopes (ROADMAP, 2c): the edges of soil, sand and gravel become half-block
-- slopes where the ground is bare (air above), as in Exile, so that you walk up
-- gentle ground instead of jumping. A slope is still one node: it digs and drops
-- as the full block. Shapes are made when the map is generated; Exile's chance
-- (20) and its settings (minetest.conf). Overrides made later to these nodes
-- (by sa_craft, for one) reach their slopes too.
-- Slopes copy their block; mods that change a block (Minetest Game's farming
-- makes desert sand soil) load first (mod.conf), since the library passes later
-- changes on by replacing the slope's own groups.
naturalslopeslib.propagate_overrides()
naturalslopeslib.default_definition.drop_source = true
local soft = {"dirt", "dirt_with_grass", "dirt_with_dry_grass", "dirt_with_snow",
	"dirt_with_rainforest_litter", "dirt_with_coniferous_litter", "dry_dirt",
	"dry_dirt_with_dry_grass", "permafrost", "permafrost_with_stones", "permafrost_with_moss",
	"sand", "desert_sand", "silver_sand", "gravel", "snowblock", "clay"}
-- What comes away when dug (before slopes copy it): moss, like grass on dirt,
-- stays behind, and stony permafrost gives its stone (Minetest Game drops both
-- as they are).
minetest.override_item("default:permafrost_with_moss", {drop = "default:permafrost"})
minetest.override_item("default:permafrost_with_stones", {drop = {max_items = 2,
	items = {{items = {"default:permafrost"}}, {items = {"sa_craft:rock"}}}}})
for _, name in ipairs(soft) do
	naturalslopeslib.register_slope("default:" .. name, {}, 20)
	-- Minetest Game marks the side textures of grass, litter and snow on dirt as
	-- not tiling vertically, so they are clamped at their edge. On a slope's
	-- half-height faces that smeared the edge row into streaks (the user's
	-- screenshots, 2026-11-28); on slopes they tile.
	for _, shape in ipairs(naturalslopeslib.get_all_shapes("default:" .. name)) do
		if shape ~= "default:" .. name then
			local tiles = table.copy(minetest.registered_nodes[shape].tiles)
			for _, tile in ipairs(tiles) do
				if type(tile) == "table" then
					tile.tileable_vertical, tile.tileable_horizontal = nil, nil
				end
			end
			minetest.override_item(shape, {tiles = tiles})
		end
	end
end

-- Slopes made by hand (the user, 2026-11-29): a ramp lets you walk up a step,
-- into a cave mouth or onto a ledge, without jumping. A block of soft ground is
-- shaped into a slope at the crafting spot, one for one (a slope drops its
-- block), placed, and turned with a lever (mods/sa_craft). Only blocks that are
-- dug as themselves (the user: not grass, litter, snow or moss on soil, which
-- dig as plain soil; not clay, which breaks into lumps), and not rock (the
-- user): rock slopes briefly existed, and any placed are now their rock. Listed
-- last in the crafting list, after the lever (registered once all is loaded).
local slope_of = {}  -- named while this mod loads: the library names slopes by it
for _, name in ipairs(soft) do
	slope_of["default:" .. name] = naturalslopeslib.get_straight_slope_name(name)
end
minetest.register_on_mods_loaded(function()
	for _, name in ipairs(soft) do
		local base = "default:" .. name
		local drops = minetest.get_node_drops(base, "")
		if #drops == 1 and drops[1] == base then
			crafting.register_recipe({
				type = "crafting_spot",
				output = slope_of[base],
				items = {base},
				always_known = true,
			})
		end
	end
end)
for _, name in ipairs({"stone", "cobble", "mossycobble", "desert_stone", "desert_cobble", "sandstone",
		"desert_sandstone", "silver_sandstone"}) do
	minetest.register_alias(naturalslopeslib.get_straight_slope_name(name), "default:" .. name)
end
naturalslopeslib.reset_defaults()

-- Override nodes chosen by want(name, def) with redef(name, def), each worked out
-- from its own definition before any is changed: blocks first, then their slopes,
-- since naturalslopeslib passes an override of a block on to its slopes as the
-- block's own fields (its groups, its callbacks), which the slopes' own then undo.
function sa_world.override_nodes(want, redef)
	local todo = {}
	for name, def in pairs(minetest.registered_nodes) do
		if want(name, def) then
			todo[#todo + 1] = {name, redef(name, def), (def.groups.natural_slope or 0) > 0}
		end
	end
	for _, slopes in ipairs({false, true}) do
		for _, t in ipairs(todo) do
			if t[3] == slopes then
				minetest.override_item(t[1], t[2])
			end
		end
	end
end

dofile(minetest.get_modpath("sa_world") .. "/felling.lua")
dofile(minetest.get_modpath("sa_world") .. "/falling.lua")
dofile(minetest.get_modpath("sa_world") .. "/wet.lua")
dofile(minetest.get_modpath("sa_world") .. "/laid.lua")
dofile(minetest.get_modpath("sa_world") .. "/stacks.lua")

-- Soil under water is bare (the user, 2026-12-10: "soil 1 meter below the water
-- shouldn't have had any kind of grassy top anyway"). The engine gives a column the
-- biome of its water's surface, so the floor of shallow water came out with the land
-- above's top: grass, dry grass, litter, snow, moss. As the map is made, a top with
-- water over it is made its bare soil, slopes too; Minetest Game's water lilies, put
-- on bare dirt there, had never grown (mods/sa_food, water_plants.lua). Where water is
-- laid later (mods/sa_water's springs), it does the same by sa_world.BARE.
sa_world.BARE = {}  -- content id of a top -> content id of its bare soil
minetest.register_on_mods_loaded(function()
	local bare_of = {dirt_with_grass = "dirt", dirt_with_dry_grass = "dirt", dirt_with_snow = "dirt",
		dirt_with_rainforest_litter = "dirt", dirt_with_coniferous_litter = "dirt",
		dry_dirt_with_dry_grass = "dry_dirt", permafrost_with_stones = "permafrost", permafrost_with_moss = "permafrost"}
	for top, bare in pairs(bare_of) do
		local shapes, bares = naturalslopeslib.get_all_shapes("default:" .. top),
			naturalslopeslib.get_all_shapes("default:" .. bare)
		for i, shape in ipairs(shapes) do
			if bares[i] and minetest.registered_nodes[bares[i]] then
				sa_world.BARE[minetest.get_content_id(shape)] = minetest.get_content_id(bares[i])
			end
		end
	end
end)

local WATER = {}
minetest.register_on_mods_loaded(function()
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.water or 0) > 0 then
			WATER[minetest.get_content_id(name)] = true
		end
	end
end)

-- Bare the tops under water in the area of `data` (a voxel manipulator's) between minp
-- and maxp, column by column from `top(x, z)`, the height of the ground there.
function sa_world.bare_under_water(data, area, minp, maxp, top)
	for z = minp.z, maxp.z do
		for x = minp.x, maxp.x do
			local y = top(x, z)
			if y and y >= minp.y and y < maxp.y then
				local i = area:index(x, y, z)
				local bare = sa_world.BARE[data[i]]
				if bare and WATER[data[area:index(x, y + 1, z)]] then
					data[i] = bare
				end
			end
		end
	end
end

minetest.register_on_generated(function(minp, maxp)
	local heightmap = minetest.get_mapgen_object("heightmap")
	if not heightmap then
		return
	end
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	local data, area = vm:get_data(), VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	local side = maxp.x - minp.x + 1
	sa_world.bare_under_water(data, area, minp, maxp, function(x, z)
		return heightmap[(z - minp.z) * side + (x - minp.x) + 1]
	end)
	vm:set_data(data)
	vm:write_to_map()
end)
