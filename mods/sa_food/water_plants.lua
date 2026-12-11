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
-- land above). Cattails anywhere but the ice and the tundra; in the deserts, hot and
-- cold, only at springs (`fresh`), not at their salt shores: cattails grow at desert
-- springs and oases (southern cattail in the Gran Desierto of Sonora; broadleaf cattail
-- at Diamond Pond, in Oregon's semiarid Harney County), but their seeds and seedlings
-- are salt-sensitive (the user, 2026-12-11: "Do cattails belong in dry places, even if
-- there is water?"). Lilies where Minetest Game meant them, in the broadleaf forest,
-- the savanna and the rainforest.
function W.grows(kind, biome, fresh)
	if not biome then
		return false
	end
	if kind == "lily" then
		return biome:find("^deciduous_forest") or biome:find("^savanna") or biome:find("^rainforest")
	end
	local dry = biome:find("^desert") or biome:find("^sandstone_desert") or biome:find("^cold_desert")
	return not (biome:find("^icesheet") or biome:find("^tundra")) and (fresh or not dry)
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

-- Each plant is two nodes: its foot, rooted in the bottom and rising through the water
-- to the surface (plantlike_rooted, as Minetest Game's kelp; its height, param2, is
-- the water's depth), and its top above the water. Digging either takes the plant,
-- and leaves the bottom bare.
-- A cattail: its top stands in the air; dug, it gives the rhizome, the leaves (fibre:
-- "The dried leaves are an excellent source of weaving material") and the fluff ("The
-- fluff makes excellent tinder", p. 390).
-- A water lily: its top is the pad on the surface (Minetest Game's water lily); dug, it
-- gives the rhizome, which lies in the mud: "Dig it out of the mud, peel off the
-- outside" (yellow water lily, p. 446). So it is dug standing in the water, wading or
-- swimming, not from the bank, and it is a dig of earth: some 3 s by hand, 1.2 with a
-- digging stick, and hard work (sa_body). The user, 2026-12-10: a lily from the bank
-- at a click made food trivial wherever lilies grow; then, "they have neither stem nor
-- root": now they have both. Game choices.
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

W.KINDS = {
	cattail = {tops = {"sa_food:cattail"}, foot = "sa_food:cattail_on_", stem = "sa_food_cattail_stem.png", depths = {1},
		image = "sa_food_cattail.png",
		gives = {"sa_food:cattail_root", "sa_food:cattail_leaves", "sa_food:cattail_fluff"},
		groups = {snappy = 3}},
	lily = {tops = {"flowers:waterlily_waving", "flowers:waterlily"}, foot = "sa_food:water_lily_on_",
		stem = "sa_food_water_lily_stem.png", depths = {1, 2}, gives = {"sa_food:water_lily_root"}, image = "flowers_waterlily.png",
		groups = {crumbly = 2}, wading = true},
}

-- The bottoms a plant roots in, and what each is called in the foot's name; the bottom
-- a foot leaves when dug.
local BOTTOM = {}
for _, name in ipairs({"default:dirt", "default:dirt_with_grass", "default:dirt_with_dry_grass", "default:dry_dirt",
		"default:dry_dirt_with_dry_grass", "default:dirt_with_coniferous_litter", "default:dirt_with_rainforest_litter"}) do
	BOTTOM[name] = "dirt"
end
BOTTOM["default:sand"] = "sand"
local BARE = {dirt = "default:dirt", sand = "default:sand"}

-- The kind and the bare bottom of a foot's node name, if it is one.
local FOOT = {}
for kind, k in pairs(W.KINDS) do
	for bottom, bare in pairs(BARE) do
		FOOT[k.foot .. bottom] = {kind = kind, bare = bare}
	end
end
local TOP = {}
for kind, k in pairs(W.KINDS) do
	for _, top in ipairs(k.tops) do
		TOP[top] = kind
	end
end

-- The foot a plant of `kind` makes of the bottom `name`, if it roots there.
function W.foot(kind, name)
	return BOTTOM[name] and W.KINDS[kind].foot .. BOTTOM[name]
end

-- Whether `player` stands in water (wading or swimming).
function W.in_water(player)
	local feet = vector.round(vector.offset(player:get_pos(), 0, 0.1, 0))
	return minetest.get_item_group(minetest.get_node(feet).name, "water") > 0
end

-- Pull the plant whose foot (or, with no foot, whose top) is at `pos`, of `kind`: the
-- bottom bare, the top gone, the plant to `digger`.
local function pull(kind, foot, top, digger)
	if foot then
		minetest.set_node(foot, {name = FOOT[minetest.get_node(foot).name].bare})
	end
	if top and TOP[minetest.get_node(top).name] == kind then
		minetest.remove_node(top)
	end
	local inv = digger and digger.get_inventory and digger:get_inventory()
	for _, item in ipairs(W.KINDS[kind].gives) do
		local left = inv and inv:add_item("main", item) or ItemStack(item)
		if not left:is_empty() then
			minetest.add_item(top or foot, left)
		end
	end
end

-- The top over a foot, and the foot under a top (through at most two squares of water).
local function top_of(foot)
	return vector.offset(foot, 0, math.floor(minetest.get_node(foot).param2 / 16) + 1, 0)
end
local function foot_of(top, kind)
	for d = 1, 2 do
		local p = vector.offset(top, 0, -d - 1, 0)
		local f = FOOT[minetest.get_node(p).name]
		if f and f.kind == kind and vector.equals(top_of(p), top) then
			return p
		end
	end
end

-- Dig a plant at `pos` (its foot or top), hard work as its groups make it (sa_body).
-- A lily from the bank: its pad is torn off, nothing more; its stalk and rhizome stay,
-- to be dug from the water (the user, 2026-12-10: "The pad falls down and disappears
-- when I try to dig it from the shore, which is fine").
local function dig(kind, pos, node, digger)
	local k = W.KINDS[kind]
	if digger and digger:is_player() then
		if k.wading and not W.in_water(digger) then
			minetest.chat_send_player(digger:get_player_name(),
				"The rhizome is deep in the mud: get into the water to dig it out.")
			if TOP[node.name] then
				minetest.remove_node(pos)
				return true
			end
			return false
		end
		local joules = sa_body.dig_work(node, digger)
		if joules > 0 and not sa_body.exert(digger, joules) then
			minetest.chat_send_player(digger:get_player_name(), "You are too out of breath. Rest a moment.")
			return false
		end
	end
	if FOOT[node.name] then
		pull(kind, pos, top_of(pos), digger)
	else
		pull(kind, foot_of(pos, kind), pos, digger)
	end
	return true
end
W.dig = dig

for kind, k in pairs(W.KINDS) do
	for bottom, bare in pairs(BARE) do
		minetest.register_node(k.foot .. bottom, {
			description = kind == "lily" and "Water Lily" or "Cattail",
			drawtype = "plantlike_rooted",
			waving = 1,
			tiles = {minetest.registered_nodes[bare].tiles[1]},
			special_tiles = {{name = k.stem, tileable_vertical = true}},
			inventory_image = k.image,
			paramtype = "light",
			paramtype2 = "leveled",
			groups = table.copy(k.groups),
			selection_box = {type = "fixed", fixed = {{-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}, {-3 / 16, 0.5, -3 / 16, 3 / 16, 1.5, 3 / 16}}},
			node_dig_prediction = k.wading and "" or bare,  -- (refused from the bank: no guess)
			sounds = default.node_sound_dirt_defaults(),
			drop = "",
			on_dig = function(pos, node, digger) return dig(kind, pos, node, digger) end,
		})
	end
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
	on_dig = function(pos, node, digger) return dig("cattail", pos, node, digger) end,
})
for _, name in ipairs(W.KINDS.lily.tops) do
	local groups = table.copy(minetest.registered_nodes[name].groups)
	groups.snappy, groups.crumbly = nil, 2
	minetest.override_item(name, {
		groups = groups,
		drop = "sa_food:water_lily_root",  -- (a pad with no foot, as one placed, still has its rhizome)
		on_dig = function(pos, node, digger) return dig("lily", pos, node, digger) end,
	})
end

-- Placed as the map is made, in the sea's shallows: the foot in the bottom, the water
-- left as it is, the top above it, only into air (not through a tree's roots: the
-- user, 2026-12-10); a cattail where the water is a square deep, a lily one or two.
local sea = tonumber(minetest.get_mapgen_setting("water_level")) or 1
for kind, k in pairs(W.KINDS) do
	for bottom in pairs(BARE) do
		local place_on = {}
		for name, b in pairs(BOTTOM) do
			if b == bottom then
				place_on[#place_on + 1] = name
			end
		end
		for _, depth in ipairs(k.depths) do
			local data = {{name = k.foot .. bottom, param2 = 16 * depth, force_place = true}}
			for _ = 1, depth do
				data[#data + 1] = {name = "air", prob = 0}
			end
			data[#data + 1] = {name = k.tops[1]}
			minetest.register_decoration({
				name = ("sa_food:%s_%s_%d"):format(kind, bottom, depth),
				deco_type = "schematic",
				place_on = place_on,
				sidelen = 16,
				noise_params = W.NOISE[kind],
				biomes = biomes(kind),
				y_min = sea - depth,
				y_max = sea - depth,
				place_offset_y = 0,  -- a schematic's base is the place_on node itself (seen 2026-12-10)
				rotation = "random",
				schematic = {size = {x = 1, y = depth + 2, z = 1}, data = data},
			})
		end
	end
end

-- As the map is made: a foot whose top could not be put (something there already), or
-- without water up to it, is bare bottom again; a top whose foot is gone (a dungeon cut
-- through it, seen 2026-12-10) is taken away. Over the whole area the generator holds,
-- the strip of the chunks about included: a dungeon of this chunk may reach into it.
minetest.register_on_generated(function(minp, maxp)
	if minp.y > sea - 2 or maxp.y < sea + 1 then
		return
	end
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	local data, param2, area = vm:get_data(), vm:get_param2_data(), VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	local foot, top, water = {}, {}, {}
	for name, f in pairs(FOOT) do
		foot[minetest.get_content_id(name)] = {kind = f.kind, bare = minetest.get_content_id(f.bare)}
	end
	for name, kind in pairs(TOP) do
		top[minetest.get_content_id(name)] = kind
	end
	for _, name in ipairs({"default:water_source", "default:river_water_source"}) do
		water[minetest.get_content_id(name)] = true
	end
	local function whole(x, y, z, kind, depth)  -- a foot at y, of `kind`, with its water and top
		local i = area:index(x, y, z)
		local f = foot[data[i]]
		local ok = f and f.kind == kind and math.floor(param2[i] / 16) == depth
			and top[data[area:index(x, y + depth + 1, z)]] == kind
		for d = 1, depth do
			ok = ok and water[data[area:index(x, y + d, z)]]
		end
		return ok
	end
	local changed = false
	for z = emin.z, emax.z do
		for x = emin.x, emax.x do
			local i = area:index(x, sea + 1, z)
			local kind = top[data[i]]
			if kind and not (whole(x, sea - 1, z, kind, 1) or whole(x, sea - 2, z, kind, 2)) then
				data[i], changed = minetest.CONTENT_AIR, true
			end
		end
	end
	for z = emin.z, emax.z do
		for y = sea - 2, sea - 1 do
			for x = emin.x, emax.x do
				local i = area:index(x, y, z)
				local f = foot[data[i]]
				if f then
					local depth = math.floor(param2[i] / 16)
					local ok = depth >= 1 and top[data[area:index(x, y + depth + 1, z)]] == f.kind
					for d = 1, depth do
						ok = ok and water[data[area:index(x, y + d, z)]]
					end
					if not ok then
						data[i], changed = f.bare, true
					end
				end
			end
		end
	end
	if changed then
		vm:set_data(data)
		vm:write_to_map()
	end
end)

-- In water laid later (mods/sa_water's springs), by the same rule. `ctx`: data, param2
-- (from the voxel manipulator), area, minp, maxp; `columns`: {x, z, y0, y1}, the
-- water from y0 up to y1. Draws by the square's place, so a square is decided alike
-- whenever it is laid.
local C = {}
function W.place(ctx, columns)
	if not C.air then
		C.air, C.top, C.foot, C.noise = minetest.CONTENT_AIR, {}, {}, {}
		for kind, k in pairs(W.KINDS) do
			C.top[kind], C.foot[kind] = minetest.get_content_id(k.tops[1]), {}
			for name in pairs(BOTTOM) do
				C.foot[kind][minetest.get_content_id(name)] = minetest.get_content_id(W.foot(kind, name))
			end
			C.noise[kind] = minetest.get_perlin(W.NOISE[kind])
		end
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
			local b = area:indexp(bottom)
			for _, kind in ipairs({"cattail", "lily"}) do
				local k = W.KINDS[kind]
				if C.foot[kind][data[b]] and depth <= k.depths[#k.depths] and W.grows(kind, biome, true)
						and rand:next(0, 9999) < C.noise[kind]:get_2d({x = w.x, y = w.z}) * 10000 then
					data[b], param2[b] = C.foot[kind][data[b]], 16 * depth
					data[area:indexp(top)], param2[area:indexp(top)] = C.top[kind], rand:next(0, 3)
					break
				end
			end
		end
	end
end
