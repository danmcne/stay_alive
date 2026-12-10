-- Stay Alive: plants of shallow water, cattails and water lilies, in patches.
--
-- Cattails: "grasslike plants with strap-shaped leaves ... growing up to 1.8 meters
-- tall"; "in full sun areas at the margins of lakes, streams, canals, rivers, and
-- brackish water" (FM 21-76, 1992, app. B, p. 390). They stand in water a square deep
-- (the user, 2026-12-10: "they tend to grow not so much on the shore, but in shallow
-- water"). Water lilies: "quiet, fresh, shallow water (never deeper than 1.8 meters)"
-- (yellow water lily, p. 446), here a square or two deep.
--
-- Each grows in patches, by a noise of its own: a pond may be ringed with them, the
-- next have none (the user, 2026-12-10). The noise gives, at each square, the chance
-- that a plant stands there, as a decoration's noise does in the engine: the map's
-- generator places them by it in the water it makes (the sea, all fresh for now), and
-- the springs (mods/sa_water) by the same noise in the water they lay.
--
-- Minetest Game's own water lilies never grow here: its decoration wants bare dirt a
-- square under the sea's surface, and a sea floor that shallow carries the top of the
-- land biome above (grass, litter; found 2026-12-10 in a Carpathian world, seed 1: no
-- bare dirt under 20,000 squares of such water, and no lilies).

local W = {}
sa_food.water_plants = W

W.NOISE = {
	cattail = {offset = -0.1, scale = 0.8, spread = {x = 80, y = 80, z = 80}, seed = 20261210, octaves = 2,
		persist = 0.5},
	lily = {offset = -0.15, scale = 0.8, spread = {x = 80, y = 80, z = 80}, seed = 1210, octaves = 2, persist = 0.5},
}

-- Where they grow, by biome (the biome the map gives the water's column: that of the
-- land above). Cattails anywhere but the ice, the tundra and the cold desert; lilies
-- where Minetest Game meant them, in the broadleaf forest, the savanna and the
-- rainforest.
function W.grows(kind, biome)
	if not biome then
		return false
	end
	if kind == "lily" then
		return biome:find("^deciduous_forest") or biome:find("^savanna") or biome:find("^rainforest")
	end
	return not (biome:find("^icesheet") or biome:find("^tundra") or biome:find("^cold_desert"))
end

local function biomes(kind)
	local list = {}
	for name in pairs(minetest.registered_biomes) do
		if W.grows(kind, name) then
			list[#list + 1] = name
		end
	end
	return list
end

-- A cattail is two nodes: its foot, rooted in the bottom and rising through the water
-- (plantlike_rooted, as Minetest Game's kelp, a square high), and its top, standing in
-- the air above the water. Digging either takes the plant: the rhizome, the leaves
-- (fibre: "The dried leaves are an excellent source of weaving material") and the fluff
-- ("The fluff makes excellent tinder", p. 390); the bottom is left bare.
minetest.register_craftitem("sa_food:cattail_leaves", {
	description = "Cattail Leaves",
	inventory_image = "sa_food_cattail_leaves.png",
	groups = {fibre = 1, flammable = 1},
})
minetest.register_craftitem("sa_food:cattail_fluff", {
	description = "Cattail Fluff",
	inventory_image = "sa_food_cattail_fluff.png",
	groups = {tinder = 1, flammable = 1},
})
W.GIVES = {"sa_food:cattail_root", "sa_food:cattail_leaves", "sa_food:cattail_fluff"}

-- The bottoms a cattail roots in, and the foot it makes of each.
W.FOOT = {}
local FOOT_OF = {sand = "default:sand", dirt = "default:dirt"}
for _, name in ipairs({"default:dirt", "default:dirt_with_grass", "default:dirt_with_dry_grass", "default:dry_dirt",
		"default:dry_dirt_with_dry_grass", "default:dirt_with_coniferous_litter", "default:dirt_with_rainforest_litter"}) do
	W.FOOT[name] = "sa_food:cattail_on_dirt"
end
W.FOOT["default:sand"] = "sa_food:cattail_on_sand"

-- Pull the cattail whose foot is at `foot`: the bottom bare, the top gone, the plant to
-- `digger`.
local function pull(foot, digger)
	local node = minetest.get_node(foot)
	local bottom = FOOT_OF[(node.name:match("^sa_food:cattail_on_(.*)$"))]
	if bottom then
		minetest.set_node(foot, {name = bottom})
	end
	local top = vector.offset(foot, 0, 2, 0)
	if minetest.get_node(top).name == "sa_food:cattail" then
		minetest.remove_node(top)
	end
	local inv = digger and digger.get_inventory and digger:get_inventory()
	for _, item in ipairs(W.GIVES) do
		local left = inv and inv:add_item("main", item) or ItemStack(item)
		if not left:is_empty() then
			minetest.add_item(vector.offset(foot, 0, 2, 0), left)
		end
	end
end
W.pull = pull

for kind, bottom in pairs(FOOT_OF) do
	minetest.register_node("sa_food:cattail_on_" .. kind, {
		description = "Cattail",
		drawtype = "plantlike_rooted",
		waving = 1,
		tiles = {minetest.registered_nodes[bottom].tiles[1]},
		special_tiles = {{name = "sa_food_cattail_stem.png", tileable_vertical = true}},
		inventory_image = "sa_food_cattail.png",
		paramtype = "light",
		paramtype2 = "leveled",
		groups = {snappy = 3, not_in_creative_inventory = 1},
		selection_box = {type = "fixed", fixed = {{-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}, {-3 / 16, 0.5, -3 / 16, 3 / 16, 1.5, 3 / 16}}},
		node_dig_prediction = bottom,
		sounds = default.node_sound_dirt_defaults(),
		on_dig = function(pos, _, digger)
			pull(pos, digger)
			return true
		end,
	})
end

minetest.register_node("sa_food:cattail", {
	description = "Cattail",
	drawtype = "plantlike",
	waving = 1,
	tiles = {"sa_food_cattail.png"},
	inventory_image = "sa_food_cattail.png",
	wield_image = "sa_food_cattail.png",
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	groups = {snappy = 3, flammable = 1, not_in_creative_inventory = 1},
	sounds = default.node_sound_leaves_defaults(),
	selection_box = {type = "fixed", fixed = {-4 / 16, -0.5, -4 / 16, 4 / 16, 0.5, 4 / 16}},
	on_dig = function(pos, _, digger)
		local foot = vector.offset(pos, 0, -2, 0)
		if minetest.get_node(foot).name:find("^sa_food:cattail_on_") then
			pull(foot, digger)
		else
			minetest.remove_node(pos)
			pull(foot, digger)  -- no foot: the top alone, as if it had one
		end
		return true
	end,
})

-- Placed as the map is made: a cattail where the bottom is a square under the sea's
-- surface (the foot in the bottom, the water left, the top above it); a water lily on
-- the surface over a bottom one or two squares down.
local sea = tonumber(minetest.get_mapgen_setting("water_level")) or 1
for kind, foot in pairs({sand = "sa_food:cattail_on_sand", dirt = "sa_food:cattail_on_dirt"}) do
	local place_on = {}
	for name, f in pairs(W.FOOT) do
		if f == foot then
			place_on[#place_on + 1] = name
		end
	end
	minetest.register_decoration({
		name = "sa_food:cattail_" .. kind,
		deco_type = "schematic",
		place_on = place_on,
		sidelen = 16,
		noise_params = W.NOISE.cattail,
		biomes = biomes("cattail"),
		y_min = sea - 1,
		y_max = sea - 1,
		place_offset_y = 0,  -- a schematic's base is the place_on node itself (seen 2026-12-10)
		schematic = {size = {x = 1, y = 3, z = 1}, data = {
			{name = foot, param2 = 16, force_place = true},
			{name = "air", prob = 0},
			{name = "sa_food:cattail"},  -- into air only: not through a tree's roots (the user, 2026-12-10)
		}},
	})
end

-- A foot whose top could not be put (a tree's roots there) or that has no water over
-- it is bare bottom again, as the map is made.
minetest.register_on_generated(function(minp, maxp)
	if minp.y > sea - 1 or maxp.y < sea + 1 then
		return
	end
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	local data, area = vm:get_data(), VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	local c = {top = minetest.get_content_id("sa_food:cattail")}
	local bare, water = {}, {}
	for kind, bottom in pairs(FOOT_OF) do
		bare[minetest.get_content_id("sa_food:cattail_on_" .. kind)] = minetest.get_content_id(bottom)
	end
	for _, name in ipairs({"default:water_source", "default:river_water_source"}) do
		water[minetest.get_content_id(name)] = true
	end
	local changed = false
	for z = minp.z, maxp.z do
		for x = minp.x, maxp.x do
			local i = area:index(x, sea - 1, z)
			if bare[data[i]] and not (water[data[area:index(x, sea, z)]] and data[area:index(x, sea + 1, z)] == c.top) then
				data[i], changed = bare[data[i]], true
			end
		end
	end
	if changed then
		vm:set_data(data)
		vm:write_to_map()
	end
end)
local bottoms = {}
for name in pairs(W.FOOT) do
	bottoms[#bottoms + 1] = name
end
for depth = 1, 2 do
	minetest.register_decoration({
		name = "sa_food:water_lily_" .. depth,
		deco_type = "simple",
		place_on = bottoms,
		sidelen = 16,
		noise_params = W.NOISE.lily,
		biomes = biomes("lily"),
		y_min = sea - depth,
		y_max = sea - depth,
		place_offset_y = depth,
		decoration = "flowers:waterlily_waving",
		param2 = 0,
		param2_max = 3,
	})
end

-- In water laid later (mods/sa_water's springs), by the same rule. `ctx`: data, param2
-- (from the voxel manipulator), area, minp, maxp; `columns`: {x, z, y0, y1}, the
-- water from y0 up to y1. Draws by the square's place, so a square is decided alike
-- whenever it is laid.
local C = {}
function W.place(ctx, columns)
	if not C.air then
		C.air, C.top, C.lily = minetest.CONTENT_AIR, minetest.get_content_id("sa_food:cattail"),
			minetest.get_content_id("flowers:waterlily_waving")
		C.foot = {}
		for name, foot in pairs(W.FOOT) do
			C.foot[minetest.get_content_id(name)] = minetest.get_content_id(foot)
		end
		C.noise = {cattail = minetest.get_perlin(W.NOISE.cattail), lily = minetest.get_perlin(W.NOISE.lily)}
	end
	local data, param2, area = ctx.data, ctx.param2, ctx.area
	for _, w in ipairs(columns) do
		local top, bottom = vector.new(w.x, w.y1 + 1, w.z), vector.new(w.x, w.y0 - 1, w.z)
		if w.x >= ctx.minp.x and w.x <= ctx.maxp.x and w.z >= ctx.minp.z and w.z <= ctx.maxp.z
				and top.y <= ctx.maxp.y and bottom.y >= ctx.minp.y and data[area:indexp(top)] == C.air then
			local depth = w.y1 - w.y0 + 1
			local rand = PcgRandom(minetest.hash_node_position(top))
			local biome = minetest.get_biome_data(top)
			biome = biome and minetest.get_biome_name(biome.biome)
			local foot = C.foot[data[area:indexp(bottom)]]
			if depth == 1 and foot and W.grows("cattail", biome)
					and rand:next(0, 9999) < C.noise.cattail:get_2d({x = w.x, y = w.z}) * 10000 then
				data[area:indexp(bottom)], param2[area:indexp(bottom)] = foot, 16
				data[area:indexp(top)] = C.top
			elseif depth <= 2 and W.grows("lily", biome)
					and rand:next(0, 9999) < C.noise.lily:get_2d({x = w.x, y = w.z}) * 10000 then
				data[area:indexp(top)], param2[area:indexp(top)] = C.lily, rand:next(0, 3)
			end
		end
	end
end
