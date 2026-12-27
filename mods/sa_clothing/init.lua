-- Stay Alive: what you wear (ROADMAP, "Next": the user, 2026-12-21, "removable
-- clothing"; 12-22, "use the character style tab from 'inventory' similar to Exile").
--
-- Garments are items. The inventory's Character tab has, as Exile's Clothing tab, slots
-- for what is worn beside a picture of the character wearing it; a garment moved there
-- is put on. One of each kind is worn at a time. What is worn sets the body's
-- insulation (insulation.lua, from measured clothing) and is drawn on the player.
-- "Wear your clothing loose and in layers"; "Adjust your clothing so that you do not
-- sweat" (FM 3-05.70, 2002, 15-16, p. 15-5).
--
-- The clothes' water is one stock in the body (sa_body). A garment taken off takes its
-- share along, by how much cloth it is, and brings it back when put on: it does not dry
-- while carried. Taken off, or up from the ground, it is wrung out (WRUNG). Laid on the ground (sa_world.register_laid) it dries in the air, faster
-- by a fire, and gets wet in the rain.

local path = minetest.get_modpath("sa_clothing")
local D = dofile(path .. "/garments.lua")
local insulation, bulk, cover = assert(loadfile(path .. "/insulation.lua"))(D)

-- In the order they are drawn, the innermost first. `kind`: one of each is worn.
local GARMENTS = {
	-- Measured as sports shoes with sports socks (tools/derive_clothing.py).
	{"sports_shoes", "Hiking Shoes", "shoes"},
	{"trainers", "Trainers", "shoes"},
	{"tshirt", "T-shirt", "undershirt"},
	{"turtleneck", "Turtleneck", "undershirt"},
	{"long_shirt", "Long-sleeved Shirt", "shirt"},
	{"jeans", "Jeans", "trousers"},
	{"ski_trousers", "Ski Trousers", "trousers"},
	{"jumper", "Jumper", "jumper"},
	{"gloves", "Gloves", "gloves"},
	{"down_jacket", "Hooded Down Jacket", "jacket"},
	-- Keeps out most rain (nine tenths, game choice). Its insulation is not counted: it
	-- was not part of a measured ensemble.
	{"poncho", "Poncho", "poncho", shell = 0.9},
}
local SLOTS = 8  -- one for each kind

local C = {insulation = insulation, data = D, garments = {}}  -- garments: by item name
sa_clothing = C

for order, g in ipairs(GARMENTS) do
	local id, title, kind = g[1], g[2], g[3]
	local item = "sa_clothing:" .. id
	C.garments[item] = {id = id, title = title, kind = kind, order = order, shell = g.shell, bulk = bulk(id),
		area = cover(id)}
	minetest.register_craftitem(item, {
		description = title,
		inventory_image = "sa_clothing_" .. id .. ".png",
		stack_max = 1,
		groups = {clothing = 1},
	})
	sa_world.register_laid(item, {
		image = "sa_clothing_" .. id .. ".png",
		groups = {flammable = 1, cloth = 1},
		weather = function(...) return C.weather(...) end,
		taken = function(stack) return C.wring(stack) end,
	})
end

-- The body's clothing (sa_body.begin_life, dress) for a list of garment item names.
function C.outfit(items)
	local ids, shell = {}, nil
	for _, item in ipairs(items) do
		local g = C.garments[item]
		if g then
			ids[#ids + 1] = g.id
			shell = shell or g.shell
		end
	end
	local o = insulation(ids)
	o.shell, o.garments = shell, #ids  -- (garments: none are worn, or how many)
	return o
end

local worn = {}  -- by player name: the item name in each slot, "" if none, as last seen

local function slots(inv)
	local names = {}
	for i, stack in ipairs(inv:get_list("worn") or {}) do
		names[i] = stack:get_name()
	end
	return names
end

-- The player's texture: the body, and what is worn over it.
function C.texture(items)
	local list = {}
	for _, item in ipairs(items) do
		list[#list + 1] = C.garments[item]
	end
	table.sort(list, function(a, b) return a.order < b.order end)
	local t = "sa_clothing_body.png"
	for _, g in ipairs(list) do
		t = t .. "^sa_clothing_worn_" .. g.id .. ".png"
	end
	return t
end

local PAGE = "sa_clothing:character"

local function show(player)
	if not minetest.get_player_by_name(player:get_player_name()) then
		return  -- a stand-in (mods/sa_check)
	end
	player_api.set_textures(player, {C.texture(slots(player:get_inventory()))})
	if sfinv.get_page(player) == PAGE then
		sfinv.set_player_inventory_formspec(player)
	end
end

-- Dress the player in these item names, dry, in place of what was worn.
-- Returns the outfit, for sa_body.begin_life.
function C.wear(player, items)
	local inv = player:get_inventory()
	inv:set_size("worn", SLOTS)
	inv:set_list("worn", {})
	for i, item in ipairs(items) do
		inv:set_stack("worn", i, item)
	end
	worn[player:get_player_name()] = slots(inv)
	show(player)
	return C.outfit(items)
end

-- The water a garment holds when soaked, g.
local function full_of(g)
	return sa_body.situation.WATER_PER_CLO * g.bulk
end

local function set_water(stack, water)
	local meta, g = stack:get_meta(), C.garments[stack:get_name()]
	meta:set_float("water", water)
	-- Carried, or pointed at where it lies, its name says how wet it is, in the words for
	-- worn clothes (sa_body.felt): soaked, wet, damp, or nothing when dry.
	local full = full_of(g)
	local how = full > 0 and sa_body.felt.wet(water / full)
	meta:set_string("description", how and g.title .. " (" .. how .. ")" or "")
	return stack
end

-- Whatever comes into your hands you wring out (the user, 2026-12-27): of the water a
-- garment can hold no more than this share stays in it, the middle of what is called wet
-- (game choice). Wringing makes nothing drier than that, and what you keep on stays as it is.
local WRUNG = 0.4
function C.wring(stack)
	local g = C.garments[stack:get_name()]
	return set_water(stack, math.min(stack:get_meta():get_float("water"), WRUNG * full_of(g)))
end

-- How fast something wet dries lying in the air, g of water per game hour and m2: the
-- balance of a wet surface that takes the heat to evaporate from the air and from a fire
-- (Penman's combination), with the body model's coefficients for the air (model.lua) and
-- a linear 4.7 W/(m2 K) of radiation. `irradiance`, W/m2, seven tenths taken in (game
-- choice).
function C.drying(t_air, rh, v, irradiance)
	local psat = sa_body.p_sat_torr
	local h = math.max(3, 8.6 * v ^ 0.53)
	local slope = psat(t_air + 0.5) - psat(t_air - 0.5)  -- torr/K
	local dry_air = psat(t_air) * (1 - rh / 100)
	local all = h + 4.7
	local w = 2.2 * h * (dry_air + slope * 0.7 * irradiance / all) / (1 + 2.2 * h * slope / all)
	return w / 0.68  -- W h per g of water
end

-- What lying at pos for `seconds` real seconds does to a garment.
function C.weather(stack, pos, seconds)
	local g, W = C.garments[stack:get_name()], sa_body.situation
	local hours = seconds * (tonumber(minetest.settings:get("time_speed")) or 72) / 3600
	local water = stack:get_meta():get_float("water")
	local rain = sa_fire.rain_on(pos)
	if rain > 0 then
		water = water + 1000 * rain * g.area * hours
	elseif water > 0 then
		local exposure = sa_body.exposure(pos, true)
		water = water - g.area * hours * C.drying(
			W.air(minetest.get_heat(pos) or 50, pos.y, minetest.get_timeofday(), exposure),
			W.rh(minetest.get_humidity(pos) or 50), W.wind(pos.y, exposure), sa_body.irradiance(pos, true))
	end
	water = math.max(math.min(water, full_of(g)), 0)
	set_water(stack, water)
	-- Wet, it does not catch fire (mods/sa_fire), until a look finds it dry: its own water
	-- says when, not the clock that a fire hurries for other wet things.
	minetest.get_meta(pos):set_int("wet_until",
		water > 0.1 * full_of(g) and minetest.get_gametime() + 2 ^ 30 or 0)
end

-- What changed in slot `i`: a garment taken off lies in `list` at `at`, if given.
function C.changed(player, i, list, at)
	local inv, name = player:get_inventory(), player:get_player_name()
	local old, now = worn[name] or {}, slots(inv)
	local water = sa_body.clothes_water(player)
	local was, is = old[i] or "", now[i] or ""
	local off = list and inv:get_stack(list, at)
	if was ~= "" and off and off:get_name() == was then
		local before = sa_body.clothing(player)
		local share = before and water * full_of(C.garments[was]) / sa_body.situation.holds(before) or 0
		inv:set_stack(list, at, C.wring(set_water(off, share)))
		water = water - share
	end
	if is ~= "" and is ~= was then
		local on = inv:get_stack("worn", i)
		water = water + on:get_meta():get_float("water")
		inv:set_stack("worn", i, set_water(on, 0))
	end
	worn[name] = now
	sa_body.dress(player, C.outfit(now), water)
	show(player)
end

-- Whether `stack` may go into slot `i`: a garment, of a kind not worn in another slot.
function C.fits(inv, stack, i)
	local g = C.garments[stack:get_name()]
	if not g then
		return false
	end
	for j, item in ipairs(slots(inv)) do
		if j ~= i and item ~= "" and C.garments[item] and C.garments[item].kind == g.kind then
			return false
		end
	end
	return true
end

-- The limits on moves (as the engine asks: the number of items allowed, or nil for no
-- view on it). Clothes come off into the inventory, not straight to the ground or into a
-- chest, so that their water goes with them.
function C.allow(_, action, inv, info)
	if action == "move" and info.to_list == "worn" then
		if info.from_list == "worn" then
			return 1
		end
		return C.fits(inv, inv:get_stack(info.from_list, info.from_index), info.to_index) and 1 or 0
	elseif action == "move" and info.from_list == "worn" then
		-- Onto something else, the two change places: only for a garment that fits.
		local there = inv:get_stack(info.to_list, info.to_index)
		return (there:is_empty() or C.fits(inv, there, info.from_index)) and 1 or 0
	elseif action == "put" and info.listname == "worn" then
		return C.fits(inv, info.stack, info.index) and 1 or 0
	elseif action == "take" and info.listname == "worn" then
		return 0
	end
end
minetest.register_allow_player_inventory_action(C.allow)

function C.moved(player, action, _, info)
	if action == "move" and info.from_list == "worn" and info.to_list == "worn" then
		worn[player:get_player_name()] = slots(player:get_inventory())
	elseif action == "move" and info.from_list == "worn" then
		C.changed(player, info.from_index, info.to_list, info.to_index)
	elseif action == "move" and info.to_list == "worn" then
		C.changed(player, info.to_index, info.from_list, info.from_index)
	elseif action == "put" and info.listname == "worn" then
		C.changed(player, info.index)
	end
end
minetest.register_on_player_inventory_action(C.moved)

-- What is worn goes with the rest when you die.
table.insert(bones.player_inventory_lists, "worn")

-- A life from before garments were things: dressed in the kit it began with, known by
-- its insulation.
local KITS = {  -- mods/sa_start, by the old clo of each
	{3.27, {"turtleneck", "down_jacket", "ski_trousers", "gloves", "sports_shoes", "poncho"}},
	{1.07, {"tshirt", "long_shirt", "jumper", "jeans", "trainers"}},
	{0.57, {"tshirt", "jeans", "trainers"}},
}
function C.old_kit(clo)
	for _, kit in ipairs(KITS) do
		if math.abs(kit[1] - clo) < 0.05 then
			local items = {}
			for i, id in ipairs(kit[2]) do items[i] = "sa_clothing:" .. id end
			return items
		end
	end
end

function C.join(player)
	local inv = player:get_inventory()
	inv:set_size("worn", SLOTS)
	local clothing, water = sa_body.clothing(player), sa_body.clothes_water(player)
	if clothing and not clothing.garments then
		local kit = C.old_kit(clothing.clo)
		if kit then
			C.wear(player, kit)
		end
	end
	worn[player:get_player_name()] = slots(inv)
	if clothing then
		sa_body.dress(player, C.outfit(slots(inv)), water)
	end
	show(player)
end
minetest.register_on_joinplayer(C.join)
minetest.register_on_respawnplayer(function(player)
	worn[player:get_player_name()] = slots(player:get_inventory())
	show(player)
end)
minetest.register_on_leaveplayer(function(player)
	worn[player:get_player_name()] = nil
end)

-- How warm an outfit is, in words, by its insulation, clo: a T-shirt and jeans 0.5, with a
-- jumper 1.0, the winter kit 3.4 (game choices).
function C.warmth(clo)
	return clo < 0.2 and "in your underwear" or clo < 0.7 and "lightly" or clo < 1.5 and "fairly warmly"
		or clo < 2.5 and "warmly" or "very warmly"
end

-- The tab: how warmly you are dressed, how you are, and how you look.
local function text(player)
	local c = sa_body.clothing(player)
	if not c then
		return ""
	end
	local lines = {"Dressed " .. C.warmth(c.clo)}
	if sa_body.numbers(player) then
		lines[#lines + 1] = ("%.1f clo; trunk %.1f, limbs %.1f"):format(c.clo, c.core, c.limbs)
	end
	lines[#lines + 1] = ""
	for _, sign in ipairs(sa_body.signs(player)) do
		-- Long lines would run under the picture.
		lines[#lines + 1] = minetest.wrap_text(sign, 30)
	end
	return table.concat(lines, "\n")
end

local shown = {}  -- by player name: the text on the tab
sfinv.register_page(PAGE, {
	title = "Character",
	get = function(_, player, context)
		local t = text(player)
		shown[player:get_player_name()] = t
		return sfinv.make_formspec(player, context, table.concat({
			"list[current_player;worn;0,0.4;2,4;]",
			"listring[current_player;main]listring[current_player;worn]",
			"label[2.2,0.3;", minetest.formspec_escape(t), "]",
			"model[5.5,0.2;2.6,5;character;character.b3d;",
			minetest.formspec_escape(C.texture(slots(player:get_inventory()))), ";0,200;false;true;0,79]",
		}), true)
	end,
})

-- Keep the signs on the tab current, sending it only when they change.
local since = 0
minetest.register_globalstep(function(dtime)
	since = since + dtime
	if since < 2 then
		return
	end
	since = 0
	for _, player in ipairs(minetest.get_connected_players()) do
		if sfinv.get_page(player) == PAGE and shown[player:get_player_name()] ~= text(player) then
			sfinv.set_player_inventory_formspec(player)
		end
	end
end)
