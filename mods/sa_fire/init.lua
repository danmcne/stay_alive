-- Stay Alive: fire. A fire is built, not struck into the world (ROADMAP, Phase 3):
-- tinder and kindling are laid as a fire stack, a spark lights only tinder (the
-- stack, or dry grass where it grows), and the fire burns the fuel it is fed. "You need three types of materials to build a
-- fire--tinder, kindling, and fuel. Tinder is dry material that ignites with little
-- heat--a spark starts a fire" (FM 21-76, 1992, p. 66).
--
-- The burning fire radiates heat: its node carries `_radiant_w`, which
-- mods/sa_body turns into warmth for anyone nearby. It burns on the heat clock,
-- as the body cools on it, so that a fire and a night are measured alike.

-- Tinder: "dead grass ... fine wood shavings ... dead evergreen needles" (FM
-- 3-05.70, 2002, fig. 7-4). Minetest Game's dry grass is dead grass, and its dry
-- shrub a dead plant; green grass is not tinder. Shavings are carved from a stick
-- with any blade.
for _, name in ipairs({"default:dry_grass_1", "default:dry_grass_2", "default:dry_grass_3",
		"default:dry_grass_4", "default:dry_grass_5", "default:dry_shrub"}) do
	local groups = table.copy(minetest.registered_nodes[name].groups)
	groups.tinder = 1
	minetest.override_item(name, {groups = groups})
end

minetest.register_craftitem("sa_fire:shavings", {
	description = "Wood Shavings",
	inventory_image = "sa_fire_shavings.png",
	groups = {tinder = 1},
})

crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_fire:shavings",
	items = {"default:stick"},
	tools = {"group:blade"},
	always_known = true,
})

-- Fuel, kg of dry wood (game choices): a stick is kindling; a trunk block stands
-- for a length of log.
local FUEL = {["default:stick"] = 0.2, ["sa_fire:shavings"] = 0.05}
local function fuel_mass(stack)
	local name = stack:get_name()
	if name == "sa_fire:fire_out" then  -- a fire put out, with the wood it kept
		return stack:get_meta():get_float("fuel")
	end
	if FUEL[name] then
		return FUEL[name]
	end
	if minetest.get_item_group(name, "tree") > 0 or minetest.get_item_group(name, "wood") > 0 then
		return 5
	end
	if minetest.get_item_group(name, "leaves") > 0 then
		return 0.5
	end
	if minetest.get_item_group(name, "tinder") > 0 or minetest.get_item_group(name, "flora") > 0 then
		return 0.05
	end
end

-- Wet and dry (the user, 2026-11-29, after Exile). A thing is wet if it lies in
-- or beside water, or on wet earth (mods/sa_world, wet.lua), or is open to the sky
-- while it rains, and for some game hours after (DRY_H, game choice). Rain is known at players (sa_body.rain_near); far
-- from every player things are taken as dry. Wet things do not catch fire, wet
-- tinder cannot be lit, and a fire put out by rain stays wet for as long.
local DRY_H = 6
local function dry_s()  -- DRY_H game hours, in seconds of game time (real seconds)
	return DRY_H * 3600 / (tonumber(minetest.settings:get("time_speed")) or 72)
end

local function open_sky(pos)
	local light = minetest.get_natural_light(vector.offset(pos, 0, 1, 0), 0.5)
	return light ~= nil and light >= 15
end

local function rain_on(pos)  -- mm/h of rain falling on pos (not snow)
	local w = open_sky(pos) and sa_body.rain_near(pos)
	return w and not w.snow and w.mm_h or 0
end

local function wet(pos)
	if minetest.find_node_near(pos, 1, {"group:water"}) or sa_world.wet_earth(vector.offset(pos, 0, -1, 0)) then
		return true
	end
	if not open_sky(pos) then
		return false
	end
	local w = sa_body.rain_near(pos)
	return w ~= nil and (w.mm_h > 0 and not w.snow
		or w.last ~= nil and minetest.get_gametime() - w.last < dry_s())
end

-- What you carry stays dry, whatever your clothes (the user, 2026-12-01: when
-- carried things were as wet as the clothes, no fire could be made after a swim).
-- A thing is wet by where it is; a fire put out wet stays wet, carried or not.
local function wet_when_placed(itemstack)
	return itemstack:get_meta():get_int("wet_until")
end
-- But what is taken up wet where it lies stays wet for as long as it would have there
-- (the user, 2026-12-09: kindling wet in the rain dried at once in the inventory):
-- beside water or on wet earth, or in rain, DRY_H from now; after rain, from its end.
local function wet_until_at(pos)
	if not wet(pos) then
		return 0
	end
	local w = open_sky(pos) and sa_body.rain_near(pos)
	local raining = not w or w.mm_h > 0 or not w.last
	local by_water = minetest.find_node_near(pos, 1, {"group:water"}) or sa_world.wet_earth(vector.offset(pos, 0, -1, 0))
	return (by_water or raining) and minetest.get_gametime() + dry_s() or w.last + dry_s()
end

-- The fire: a small campfire releasing 15 kW, 30% of it as radiation (game
-- choices, within the range of small wood fires), from wood at 16 MJ/kg (air-dry
-- wood is about 15-19 MJ/kg). So it burns 3.4 kg an hour of body time: a fire
-- stack lasts about a quarter of an hour, a stick some three and a half minutes,
-- a log an hour and a half, which on the heat clock is most of a game night (about
-- seven game hours).
local POWER, RADIANT, WOOD = 15e3, 0.3, 16e6
local RATE = POWER / WOOD * 3600  -- kg per body hour
local STEP = 5                    -- seconds between burn steps

local function heat_clock()
	return tonumber(minetest.settings:get("stay_alive_heat_clock")) or 0.21
end

local spread, put_out  -- below

-- Cooking and boiling (ROADMAP, Phase 5; the user, 2026-12-17: "simply placing the
-- steel water bottle (or food) above the fire for a time"; then "It should go *on top*
-- of the fire ... so should any meat"). The place key at a burning fire, with a thing
-- that cooks in hand, sets it on top of the fire, one at a time; it sits above the
-- flames, where you can point at it and take it with either key without touching the
-- fire. It is heated on the fire's clock (the heat clock) for the body minutes its kind
-- needs, and is then done. Left on, food burns at BURN times its time, and is no longer
-- food; water boils away (the user, 2026-12-17: "I would, however, like the food to
-- burn and be uneatable if it stays on the fire too long ... perhaps double or three
-- times its cooking time? Similarly, water should boil away if it is left too long").
-- What it is doing shows: pointed at, it says (heating, boiling, boiled, boiled dry;
-- cooking, nearly done, done, burnt); steam rises from water while it boils, and from
-- food from three quarters of its time until it burns (the user, 2026-12-18: "make the
-- food steam/smoke when it is cooked/almost cooked and not when it is still heating or
-- when it has burned"); roasted food looks browned, burnt food black.
-- Taken off before it is done, it starts again the next time; if the fire goes out, it
-- drops (game choices). Other mods say what cooks: sa_fire.register_cooking(name,
-- {minutes = function(stack, pos) returning the body minutes, or nil and why not;
-- done = function(stack) returning what it becomes; and, for food, burnt =
-- function(stack) returning what it becomes when burnt; for water, boils =
-- function(stack) returning the body minutes until it boils, boil_off = function(stack,
-- minutes) returning it after that long boiling, and empty = function(stack) saying
-- whether it has boiled dry}).
sa_fire = {}
sa_fire.cooking = {}
function sa_fire.register_cooking(name, def)
	sa_fire.cooking[name] = def
end

local ON_TOP = 0.65  -- the thing's middle above the fire's, nodes: resting on the flames' top
local BURN = 3       -- food burns at this many times its cooking time (game choice; the user: 2 or 3)
local NEARLY = 0.75  -- food is nearly done, and steams, from this share of its time (game choice)

local take_cooking  -- below

-- What is on top of the fire at pos: drawn as the item, pointable, and taken by
-- punching it or with the place key.
minetest.register_entity("sa_fire:over_fire", {
	initial_properties = {visual = "wielditem", visual_size = {x = 0.3, y = 0.3}, physical = false,
		pointable = true, selectionbox = {-0.2, -0.15, -0.2, 0.2, 0.2, 0.2},
		collisionbox = {-0.2, -0.15, -0.2, 0.2, 0.2, 0.2}, static_save = false, textures = {"air"}},
	on_activate = function(self)
		self.object:set_armor_groups({immortal = 1})
	end,
	on_step = function(self, dtime)  -- gone with the fire, or what was on it
		self._t = (self._t or 0) + dtime
		if self._t < 1 then
			return
		end
		self._t = 0
		local p = self._fire
		if not p or minetest.get_node(p).name ~= "sa_fire:fire" or minetest.get_meta(p):get_string("cooking") == "" then
			self.object:remove()
		end
	end,
	on_punch = function(self, puncher)
		if self._fire then
			take_cooking(self._fire, puncher)
		end
		return true
	end,
	on_rightclick = function(self, clicker)
		if self._fire then
			take_cooking(self._fire, clicker)
		end
	end,
})

-- What is on the fire at `meta`, its kind's cooking (by what was put on), and the thing.
local function on_fire(meta)
	local item = meta:get_string("cooking")
	local kind = meta:get_string("kind")
	if kind == "" then  -- put on before kinds were kept
		kind = ItemStack(item):get_name()
	end
	return sa_fire.cooking[kind], ItemStack(item)
end

-- Where it stands in its cooking: water heating, boiling, boiled, boiled dry; food
-- cooking, nearly done, done, burnt.
local function cooking_state(meta)
	local def, stack = on_fire(meta)
	local cooked, need, boils = meta:get_float("cooked"), meta:get_float("need"), meta:get_float("boils")
	if boils > 0 then
		if def and def.empty and def.empty(stack) then
			return "boiled dry"
		end
		return cooked >= need and "boiled" or cooked >= boils and "boiling" or "heating"
	end
	if def and def.burnt and cooked >= need * BURN then
		return "burnt"
	end
	return cooked >= need and "done" or cooked >= need * NEARLY and "nearly done" or "cooking"
end

local function show_cooking(pos)
	local meta = minetest.get_meta(pos)
	local item = meta:get_string("cooking")
	local at = vector.offset(pos, 0, ON_TOP, 0)
	local ent
	for _, obj in ipairs(minetest.get_objects_inside_radius(at, 0.2)) do
		local e = obj:get_luaentity()
		if e and e.name == "sa_fire:over_fire" then
			if item == "" or ent then
				obj:remove()
			else
				ent = e
			end
		end
	end
	meta:set_string("infotext", "")
	if item == "" then
		return
	end
	if not ent then
		local obj = minetest.add_entity(at, "sa_fire:over_fire")
		ent = obj and obj:get_luaentity()
		if not ent then
			return
		end
		ent._fire = pos
	end
	local stack = ItemStack(item)
	local props = {infotext = ("%s, on the fire: %s\n(punch to take it off)"):format(stack:get_short_description(),
		cooking_state(meta))}
	if ent._item ~= item then
		props.textures = {stack:get_name()}
		ent._item = item
	end
	ent.object:set_properties(props)
end

-- Take off what is on the fire: to `taker`'s inventory, or dropped on top of the fire.
function take_cooking(pos, taker)
	local meta = minetest.get_meta(pos)
	local item = meta:get_string("cooking")
	if item == "" then
		return
	end
	meta:set_string("cooking", "")
	meta:set_float("cooked", 0)
	meta:set_float("need", 0)
	meta:set_float("boils", 0)
	meta:set_string("kind", "")
	show_cooking(pos)
	local left = ItemStack(item)
	if taker and taker.get_inventory then
		left = taker:get_inventory():add_item("main", left)
	end
	if not left:is_empty() then
		minetest.add_item(vector.offset(pos, 0, ON_TOP, 0), left)
	end
end

-- Steam, for `seconds` of play, from water while it boils and from food nearly done or
-- done; nothing from water heating or boiled dry, nor from food early on or burnt.
local STEAM = {rate = 3, size = 3, texture = "default_item_smoke.png^[brighten"}
local SIGNS = {boiling = STEAM, boiled = STEAM, ["nearly done"] = STEAM, done = STEAM}
local function cooking_signs(pos, meta, seconds)
	local sign = SIGNS[cooking_state(meta)]
	if not sign then
		return
	end
	local at = vector.offset(pos, 0, ON_TOP, 0)
	minetest.add_particlespawner({
		amount = math.ceil(sign.rate * seconds),
		time = seconds,
		minpos = vector.offset(at, -0.08, 0.15, -0.08), maxpos = vector.offset(at, 0.08, 0.25, 0.08),
		minvel = {x = -0.05, y = 0.5, z = -0.05}, maxvel = {x = 0.05, y = 0.9, z = 0.05},
		minexptime = 1, maxexptime = 2, minsize = sign.size / 2, maxsize = sign.size,
		texture = sign.texture,
	})
end

-- Heat what is on the fire for `body_min` body minutes, over `seconds` of play: water
-- that boils boils away, what has had its time is done, and food left on burns.
local function cook(pos, body_min, seconds)
	local meta = minetest.get_meta(pos)
	if meta:get_string("cooking") == "" then
		return
	end
	local def, stack = on_fire(meta)
	if def and not def.done then  -- no longer cooks (a whole fish, since gutting): let go of it
		take_cooking(pos)
		return
	end
	local before = meta:get_float("cooked")
	local cooked = before + body_min
	local need, boils = meta:get_float("need"), meta:get_float("boils")
	meta:set_float("cooked", cooked)
	if def then
		if boils > 0 and def.boil_off and cooked > boils then
			stack = def.boil_off(stack, cooked - math.max(before, boils))
		end
		if before < need and cooked >= need then
			stack = def.done(stack)
		end
		if def.burnt and before < need * BURN and cooked >= need * BURN then
			stack = def.burnt(stack)
		end
		meta:set_string("cooking", stack:to_string())
	end
	cooking_signs(pos, meta, seconds)
	show_cooking(pos)
end

-- Rain on an open fire: the water it must boil off costs wood, 0.14 kg an hour
-- for each mm/h on its square metre (2.26 MJ/kg to boil, against the wood's
-- 16 MJ/kg); a fire with less than SMALL kg left in rain goes out, wet.
local SMALL = 0.3

-- Ash on the ground where a fire was (nothing, if nothing is under it).
local function leave_ash(pos)
	local below = minetest.registered_nodes[minetest.get_node(vector.offset(pos, 0, -1, 0)).name]
	minetest.set_node(pos, {name = (below and below.walkable) and "sa_fire:ash" or "air"})
	minetest.check_for_falling(pos)  -- what the burnt wood held up
end

-- Burn `real_seconds` of play from the fire at pos, and let it spread; when the
-- fuel is gone, it leaves ash. Of its fuel, what is cloth (`cloth`, kg; the rest is
-- wood) burns first.
local function burn(pos, real_seconds)
	local meta = minetest.get_meta(pos)
	local game_minutes = real_seconds * (tonumber(minetest.settings:get("time_speed")) or 72) / 60
	local body_h = game_minutes * heat_clock() / 60
	local rain = rain_on(pos)
	local burnt = (RATE + 2.26 / 16 * rain) * body_h
	local fuel = meta:get_float("fuel") - burnt
	if fuel <= 0 then
		take_cooking(pos)
		leave_ash(pos)
		return false
	end
	meta:set_float("fuel", fuel)
	meta:set_float("cloth", math.max(meta:get_float("cloth") - burnt, 0))
	if rain > 0 and fuel < SMALL then
		put_out(pos, true)
		return false
	end
	cook(pos, body_h * 60, real_seconds)
	return spread(pos, real_seconds)
end

-- Putting a fire out: "When water is scarce, work sand or dirt into the coals.
-- Keep stirring soil through the fire until it is out" (Birkby, The Boy Scout
-- Handbook, 10th ed., 1990, p. 93). Struck with loose earth (Minetest Game's
-- crumbly nodes: soil, sand, gravel, clay, snow), a fire goes out and keeps its
-- unburnt wood, to be relit or carried, as in Exile (tech/fires.lua). Nothing
-- else puts it out; a bare hand is burned. Water that flows onto it drowns it.
-- Cloth on fire keeps nothing: put out, it is ash (the user, 2026-12-27: burning
-- clothes put out left an extinguished wood fire).
local function smothers(item)
	return minetest.get_item_group(item, "crumbly") > 0
end

function put_out(pos, wetted)
	take_cooking(pos)
	local meta = minetest.get_meta(pos)
	local cloth = meta:get_float("cloth")
	if cloth > 0 and cloth >= meta:get_float("fuel") then
		leave_ash(pos)
	else
		meta:set_float("fuel", meta:get_float("fuel") - cloth)
		meta:set_float("cloth", 0)
		minetest.swap_node(pos, {name = "sa_fire:fire_out"})  -- keeps the wood
		minetest.check_for_falling(pos)  -- a fire put out in the air drops
		if wetted then
			meta:set_int("wet_until", minetest.get_gametime() + dry_s())
		end
		minetest.get_node_timer(pos):stop()
	end
	minetest.sound_play("default_cool_lava", {pos = pos, gain = 0.25, max_hear_distance = 16}, true)
end

minetest.register_node("sa_fire:fire", {
	description = "Campfire",
	drawtype = "firelike",
	tiles = {{
		name = "fire_basic_flame_animated.png",
		animation = {type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 1},
	}},
	inventory_image = "fire_basic_flame.png",
	paramtype = "light",
	light_source = 13,
	walkable = false,
	buildable_to = false,
	floodable = true,
	sunlight_propagates = true,
	damage_per_second = 4,
	-- No digging it. It falls when what is under it goes (mods/sa_world, falling.lua);
	-- the fire put out, the fire stack and ash drop, as things attached to the ground.
	groups = {not_in_creative_inventory = 1, radiant = 1, falling_node = 1},
	drop = "",
	_radiant_w = POWER * RADIANT,
	on_construct = function(pos)  -- lit, or landed after a fall (which keeps the wood, not the timer)
		local timer = minetest.get_node_timer(pos)
		if not timer:is_started() then
			timer:start(STEP)
		end
	end,
	on_timer = function(pos, elapsed)
		return burn(pos, elapsed)
	end,
	on_flood = function(pos)
		take_cooking(pos)
	end,
	on_punch = function(pos, node, puncher)
		if not (puncher and puncher:is_player()) then
			return
		end
		local wielded = puncher:get_wielded_item()
		local item = wielded:get_name()
		if smothers(item) then
			put_out(pos, wielded:get_meta():get_int("wet") == 1)  -- wet earth leaves it wet
		elseif item == "" then
			puncher:set_hp(puncher:get_hp() - 1)
		end
	end,
	-- Feeding the fire: the place key with fuel in hand. Wet wood (a fire put out
	-- wet) or green wood (felled, below) heavier than the fire's own smothers it.
	-- Cooking: the place key with a thing that cooks sets it on top of the fire; it is
	-- taken off by pointing at it (above).
	on_rightclick = function(pos, node, clicker, itemstack)
		local meta = minetest.get_meta(pos)
		local name = clicker and clicker.get_player_name and clicker:get_player_name()
		local cooking = sa_fire.cooking[itemstack:get_name()]
		if cooking then
			local need, why = cooking.minutes(itemstack, pos)
			if meta:get_string("cooking") ~= "" then
				need, why = nil, "There is something on the fire already."
			end
			if not need then
				if name and why then
					minetest.chat_send_player(name, why)
				end
				return itemstack
			end
			meta:set_float("boils", cooking.boils and cooking.boils(itemstack, pos) or 0)
			meta:set_string("kind", itemstack:get_name())
			meta:set_string("cooking", itemstack:take_item(1):to_string())
			meta:set_float("cooked", 0)
			meta:set_float("need", need)
			show_cooking(pos)
			return itemstack
		end
		local mass = fuel_mass(itemstack)
		if mass then
			local meta = minetest.get_meta(pos)
			local fuel = meta:get_float("fuel")
			meta:set_float("fuel", fuel + mass)
			local damp = itemstack:get_meta():get_int("wet_until") > minetest.get_gametime()
				or itemstack:get_meta():get_int("green") == 1
			if damp and mass > fuel then
				put_out(pos, true)
			end
			if not minetest.is_creative_enabled(clicker and clicker:get_player_name() or "") then
				itemstack:take_item()
			end
		end
		return itemstack
	end,
})

-- The fire stack: tinder under a tepee of kindling. "Arrange the tinder and a
-- few sticks of kindling in the shape of a tepee or cone. Light the center"
-- (FM 21-76, p. 66). Texture from Exile (Dokimi, CC BY-SA 3.0).
local STACK = {tinder = 2, sticks = 4}  -- game choices
minetest.register_node("sa_fire:fire_stack", {
	description = "Fire Stack (tinder and kindling)",
	drawtype = "nodebox",
	node_box = {type = "fixed", fixed = {
		{-0.3, -0.5, -0.3, 0.3, -0.25, 0.3},
		{-0.15, -0.25, -0.15, 0.15, 0, 0.15},
	}},
	tiles = {"sa_fire_fire_stack.png"},
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	floodable = true,
	stack_max = 1,
	groups = {dig_immediate = 3, attached_node = 1, flammable = 1},
	sounds = default.node_sound_wood_defaults(),
	preserve_metadata = function(pos, oldnode, oldmeta, drops)
		local wet_until = math.max(tonumber(oldmeta.wet_until) or 0, wet_until_at(pos))
		for _, item in ipairs(drops) do
			item:get_meta():set_int("wet_until", wet_until)
			if wet_until > minetest.get_gametime() then
				item:get_meta():set_string("description", "Fire Stack (tinder and kindling, wet)")
			end
		end
	end,
	after_place_node = function(pos, placer, itemstack)
		minetest.get_meta(pos):set_int("wet_until", wet_when_placed(itemstack))
	end,
})

crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_fire:fire_stack",
	items = {"group:tinder " .. STACK.tinder, "default:stick " .. STACK.sticks},
	always_known = true,
})

-- A fire put out, with the wood it had left; dug, it is carried with it.
-- Texture from Exile (Dokimi, CC BY-SA 3.0).
minetest.register_node("sa_fire:fire_out", {
	description = "Extinguished Fire",
	drawtype = "nodebox",
	node_box = {type = "fixed", fixed = {-0.4, -0.5, -0.4, 0.4, -0.3, 0.4}},
	tiles = {"sa_fire_fire_out.png"},
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	floodable = true,
	stack_max = 1,
	groups = {dig_immediate = 3, attached_node = 1, flammable = 1, not_in_creative_inventory = 1},
	sounds = default.node_sound_dirt_defaults(),
	preserve_metadata = function(pos, oldnode, oldmeta, drops)
		local fuel = tonumber(oldmeta.fuel) or 0
		local wet_until = math.max(tonumber(oldmeta.wet_until) or 0, wet_until_at(pos))
		for _, item in ipairs(drops) do
			item:get_meta():set_float("fuel", fuel)
			item:get_meta():set_int("wet_until", wet_until)
			item:get_meta():set_string("description", ("Extinguished Fire (%.1f kg of wood%s)"):format(fuel,
				wet_until > minetest.get_gametime() and ", wet" or ""))
		end
	end,
	after_place_node = function(pos, placer, itemstack)
		local meta = minetest.get_meta(pos)
		meta:set_float("fuel", itemstack:get_meta():get_float("fuel"))
		meta:set_int("wet_until", wet_when_placed(itemstack))
	end,
})

-- What a fire leaves when its wood has burnt. Texture from Exile (cx384, WTFPL).
minetest.register_node("sa_fire:ash", {
	description = "Wood Ash",
	drawtype = "nodebox",
	node_box = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, -0.4, 0.5}},
	tiles = {"sa_fire_ash.png"},
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	floodable = true,
	groups = {crumbly = 3, attached_node = 1, free_hand = 1},  -- picked up by hand (sa_craft.strike)
	sounds = default.node_sound_dirt_defaults(),
})

-- Lighting a fire stack, or relighting a fire put out (with the wood it kept).
local function light(pos)
	local out = minetest.get_node(pos).name == "sa_fire:fire_out"
	local fuel = out and minetest.get_meta(pos):get_float("fuel")
		or STACK.tinder * 0.05 + STACK.sticks * FUEL["default:stick"]
	minetest.set_node(pos, {name = "sa_fire:fire"})
	minetest.get_meta(pos):set_float("fuel", fuel)
	minetest.get_node_timer(pos):start(STEP)
end
local LIGHTS = {["sa_fire:fire_stack"] = true, ["sa_fire:fire_out"] = true}

-- Whether the tinder or wood at pos is too wet to light.
local function soaked(pos)
	return wet(pos) or minetest.get_meta(pos):get_int("wet_until") > minetest.get_gametime()
end

-- Spread (the user, 2026-11-28/29: fire should be dangerous as well as useful;
-- woods differ, grouped into a few kinds) by flammability (the user, 2026-12-01): a
-- number from -1 to 1 for each thing touching a burning fire. Above 0 it catches:
-- across a face of the fire's square, on average in a minute times (1 - f) / f. At
-- 1 it catches at once, at any touch: tinder ("Tinder is dry material that ignites
-- with little heat--a spark starts a fire", FM 21-76, p. 66), a fire stack, and wood
-- that has burnt (a fire put out). Dead wood (a fallen log, wood cut and placed,
-- planks) is 1/2, a minute; pine, resinous even live, 1/4, three minutes; green
-- leaves and grass, a mat made of them, and live broadleaf trunks 1/20, some twenty.
-- Below 0 it puts the fire out (wet), by the same rule: water, -1, at once, at any
-- touch. Snow and ice melt as they do it: snow, -1/2, melts away, ice, -1/6, to water
-- ("make a platform on which to build the fire so that melting snow will not
-- extinguish it", FM 21-76, p. 201). At 0, nothing: rock, earth, anything else, and
-- anything wet. Across an edge it takes twice as long, across a corner four times
-- (the user, 2026-12-01); flames rise, so what is above takes half as long. Nothing
-- further off is touched: "Clear a circle at least 1 meter in diameter so there is
-- little chance of the fire spreading" (FM 21-76, p. 64); "A small fire kept at least
-- 6.5 feet (2 m) below the grass thatch should be safe" (Plant, "A-Frame Hut"). The
-- values and the minute are game choices.
local F = {tinder = 1, dead = 1 / 2, resin = 1 / 4, green = 1 / 20, water = -1}
-- Wet earth (the user, 2026-12-03: "some degree of negative flammability"): as ice,
-- a fire it touches across a face is put out in some five minutes (game choice).
local WET_EARTH = -1 / 6
local MELT = {["default:snow"] = {-1 / 2, "air"}, ["default:snowblock"] = {-1 / 2, "air"},
	["default:ice"] = {-1 / 6, "default:water_source"}, ["default:cave_ice"] = {-1 / 6, "default:water_source"}}
local MINUTE = 60  -- real seconds, across a face at f = 1/2

local function kind(pos, node)
	local name = node.name
	local function is(group)
		return minetest.get_item_group(name, group) > 0
	end
	if is("water") then
		return "water"
	end
	if LIGHTS[name] or is("tinder") then
		return "tinder"
	end
	local pine = name:find("pine") ~= nil
	if is("tree") then
		-- A tree just felled is green wood, lying or not (mods/sa_world, felling.lua).
		if minetest.get_meta(pos):get_int("green") == 1 then
			return pine and "resin" or "green"
		end
		local lying = node.param2 >= 4  -- a trunk on its side: a fallen log
		if lying or minetest.get_meta(pos):get_int("cut") == 1 then
			return "dead"
		end
		return pine and "resin" or "green"
	end
	if is("leaves") or is("flora") or is("grass") or is("thatch") then
		return pine and "resin" or "green"
	end
	return "dead"
end

-- The flammability of the thing at pos, -1 to 1 (0 for what is not flammable, nor
-- water, snow or ice).
local function flammability(pos, node)
	if MELT[node.name] then
		return MELT[node.name][1]
	end
	if sa_world.wet_earth(pos, node) then
		return WET_EARTH
	end
	if minetest.get_item_group(node.name, "flammable") == 0 and minetest.get_item_group(node.name, "water") == 0 then
		return 0
	end
	local f = F[kind(pos, node)]
	if f > 0 and soaked(pos) then
		return 0
	end
	return f
end

-- Wood that is cut and placed is dead wood, as against a standing tree; but green
-- wood stays green (the user, 2026-12-03: "felled logs should remain green in
-- inventory, not change immediately to seasoned/dead timber"; drying deferred). A
-- log dug from a living tree or a felled one is green (item meta `green`, which does
-- not stack with dead), and set down again it is green wood. A log lying dead on
-- the ground, or cut and placed dry, gives dead wood.
for name, def in pairs(minetest.registered_nodes) do
	if (def.groups.tree or 0) > 0 then
		local after, preserve = def.after_place_node, def.preserve_metadata
		minetest.override_item(name, {
			after_place_node = function(pos, placer, itemstack, ...)
				minetest.get_meta(pos):set_int("cut", 1)
				if itemstack and itemstack:get_meta():get_int("green") == 1 then
					minetest.get_meta(pos):set_int("green", 1)
				end
				if after then
					return after(pos, placer, itemstack, ...)
				end
			end,
			preserve_metadata = function(pos, oldnode, oldmeta, drops)
				if preserve then
					preserve(pos, oldnode, oldmeta, drops)
				end
				local k = kind(pos, oldnode)
				if k == "green" or k == "resin" then
					for _, stack in ipairs(drops) do
						if minetest.get_item_group(stack:get_name(), "tree") > 0 then
							stack:get_meta():set_int("green", 1)
							stack:get_meta():set_string("description",
								stack:get_definition().description .. " (green wood)")
						end
					end
				end
			end,
		})
	end
end

-- A block of trunk on fire through is as good as cut: the tree above it falls at
-- once, which way chance decides (mods/sa_world, felling.lua; the user, 2026-12-04:
-- a tree burnt at the base stood on, and "should fall as soon as part of its trunk
-- is completely on fire (not just the edge or side)"). A fire beside a trunk only
-- touches it; the trunk is on fire when its own block catches.
local function ignite(pos, node)
	if LIGHTS[node.name] then
		return light(pos)
	end
	local fuel = fuel_mass(ItemStack(node.name)) or 0.5
	minetest.set_node(pos, {name = "sa_fire:fire"})
	minetest.get_meta(pos):set_float("fuel", fuel)
	if minetest.get_item_group(node.name, "cloth") > 0 then
		minetest.get_meta(pos):set_float("cloth", fuel)
	end
	minetest.get_node_timer(pos):start(STEP)
	if minetest.get_item_group(node.name, "tree") > 0 then
		sa_world.fell(pos)
	end
end

local TOUCH = {1, 1 / 2, 1 / 4}  -- by the number of axes apart: a face, an edge, a corner
local NEAR = {"group:flammable", "group:water", "group:crumbly"}  -- crumbly: wet earth
for name in pairs(MELT) do
	NEAR[#NEAR + 1] = name
end

-- Beside a burning fire, a wet thing (one put out or taken up wet) dries BY_FIRE times
-- as fast across a face, less across an edge or a corner, as catching goes (the user,
-- 2026-12-09: wet things took long to dry even close to a fire; game choice: in an
-- hour of game time, not six).
local BY_FIRE = 6

-- Let the fire at pos act on what touches it for `real_seconds`. Returns false if
-- it was put out.
function spread(pos, real_seconds)
	local r = vector.new(1, 1, 1)
	local now = minetest.get_gametime()
	for _, p in ipairs(minetest.find_nodes_in_area(vector.subtract(pos, r), vector.add(pos, r), NEAR)) do
		local node = minetest.get_node(p)
		local meta = minetest.get_meta(p)
		local wet_until = meta:get_int("wet_until")
		if wet_until > now and not vector.equals(p, pos) then
			local touch = TOUCH[math.abs(p.x - pos.x) + math.abs(p.y - pos.y) + math.abs(p.z - pos.z)]
			meta:set_int("wet_until", math.floor(wet_until - real_seconds * (BY_FIRE - 1) * touch))
		end
		local f = flammability(p, node)
		if f ~= 0 then
			local touch = TOUCH[math.abs(p.x - pos.x) + math.abs(p.y - pos.y) + math.abs(p.z - pos.z)]
			local a = math.abs(f)
			local rate = a < 1 and a / (1 - a) / MINUTE * touch * (p.y > pos.y and 2 or 1) or math.huge
			if math.random() >= math.exp(-rate * real_seconds) then
				if f > 0 then
					ignite(p, node)
				else
					if MELT[node.name] then
						minetest.set_node(p, {name = MELT[node.name][2]})
					end
					put_out(pos, true)
					return false
				end
			end
		end
	end
	return true
end

-- Friction builds heat in the notch until there is an ember: "work the bow
-- faster. This action will grind hot black powder into the tinder, causing a
-- spark to catch" (FM 3-05.70, para. 7-29). Each try adds a share of the heat
-- needed, 1/strokes on average (from half to one and a half of it: technique
-- varies); the notch cools when the work stops, losing two thirds of its heat in
-- a minute. So an ember comes after some `strokes` tries made close together; a
-- player out of breath halfway must rest, and loses some of the heat. Smoke shows
-- how near it is. Rates are game choices.
local COOL_S = 60
local function friction(pos, strokes)
	local meta = minetest.get_meta(pos)
	local now = minetest.get_gametime()
	local heat = meta:get_float("heat") * math.exp(-(now - meta:get_int("heat_t")) / COOL_S)
		+ (0.5 + math.random()) / strokes
	meta:set_float("heat", heat)
	meta:set_int("heat_t", now)
	minetest.add_particlespawner({
		amount = math.ceil(4 + 30 * math.min(heat, 1)),
		time = 1.5,
		minpos = vector.offset(pos, -0.15, -0.3, -0.15), maxpos = vector.offset(pos, 0.15, -0.2, 0.15),
		minvel = {x = -0.1, y = 0.4, z = -0.1}, maxvel = {x = 0.1, y = 0.9, z = 0.1},
		minexptime = 1, maxexptime = 2.5, minsize = 1, maxsize = 3,
		texture = "default_item_smoke.png",
	})
	return heat >= 1
end

-- Practice: "repetition and skill are required to master the technique. I
-- practiced for weeks before being able to start a fire on the first try, but
-- now it's a routine part of a typical day in the bush" (Plant, "Fire Sticks").
-- Each try with a friction drill is practice with that kind of drill: after
-- PRACTICE tries an ember takes half the strokes, after three times as many a
-- quarter, and so on, until one try does it (game choice: by hand, some 40
-- fires).
local PRACTICE = 50
local function practised(strokes, tries)
	return strokes / (1 + tries / PRACTICE)
end

-- Each use (punch) of a fire-lighter at a fire stack, a fire put out, or tinder
-- where it lies (dry grass, a dry shrub: the user, 2026-12-04; a fire of tinder
-- alone, 0.05 kg, burns out in some ten real seconds unless fed) is one try: a spark (or flame) that catches with chance `chance`, or friction over
-- `strokes` tries. A try costs `effort` J of hard work (stamina and reserve, through
-- sa_body.exert) and wears the tool out after `uses` tries. Without the stamina
-- for it there is no try, and no wear; nor when `fails(user)`, if given, says why
-- not. At anything else, nothing happens. (sa_fire.lighter, for other mods' kit.)
local function lighter(name, def)
	minetest.register_tool(name, {
		description = def.description,
		inventory_image = def.image,
		on_use = function(itemstack, user, pointed_thing)
			if pointed_thing.type ~= "node" then
				return
			end
			local pos = pointed_thing.under
			local node = minetest.get_node(pos)
			if not (LIGHTS[node.name] or minetest.get_item_group(node.name, "tinder") > 0) then
				return
			end
			if soaked(pos) then
				if user then
					minetest.chat_send_player(user:get_player_name(),
						"It is wet. Make fire under cover, or wait for it to dry.")
				end
				return
			end
			local why = def.fails and def.fails(itemstack)
			if why then
				if user then
					minetest.chat_send_player(user:get_player_name(), why)
				end
				return
			end
			if def.effort > 0 and user and not sa_body.exert(user, def.effort) then
				minetest.chat_send_player(user:get_player_name(), "You are too out of breath. Rest a moment.")
				return
			end
			minetest.sound_play(def.sound, {pos = pos, gain = 0.5, max_hear_distance = 8}, true)
			local strokes = def.strokes
			if strokes and user then
				local meta, key = user:get_meta(), "practice:" .. name
				strokes = practised(strokes, meta:get_int(key))
				meta:set_int(key, meta:get_int(key) + 1)
			end
			if def.chance and math.random() < def.chance or strokes and friction(pos, strokes) then
				ignite(pos, node)
			end
			if def.uses then
				itemstack:add_wear(math.ceil(65535 / def.uses))
			end
			return itemstack
		end,
	})
end

-- Flint and steel: a spark from steel struck on flint. "The flint and steel
-- method is the most reliable of the direct spark methods ... This method
-- requires a loose-jointed wrist and practice" (FM 21-76, p. 69). One strike in
-- three lights the stack (game choice); the work of a strike is small. Texture
-- from Minetest Game.
lighter("sa_fire:flint_and_steel", {
	description = "Flint and Steel",
	image = "fire_flint_steel.png",
	sound = "fire_flint_and_steel",
	chance = 1 / 3, effort = 0,
})
-- The starting kit's flint and steel had this name before it moved here.
minetest.register_alias("sa_start:flint_and_steel", "sa_fire:flint_and_steel")

-- Friction fire. The bow drill: a drill, a fire board, a socket to press the
-- drill down, and a bow strung with cord (FM 3-05.70, 2002, para. 7-29; FM
-- 21-76, pp. 69-70; Canterbury, ch. 6). "The technique ... is simple, but you
-- must exert much effort and be persistent to produce a fire" (FM 3-05.70); such
-- methods "require the use of a lot of energy" (Fears, The Scouting Guide to
-- Survival, 2018). The hand drill (Plant's "fire sticks"), a thin dry spindle
-- spun between the palms on a baseboard, needs no cord and is harder to learn:
-- "a bow drill is a good alternative if you find it difficult to start a fire
-- with a hand drill" (Plant, Primitive Technology, 2019, "Bow Drill"). The tries
-- needed, the work of each and the wear are game choices: for a beginner, some
-- five tries with the bow, nine by hand, and a drill lasts some 24 fires with the
-- bow, 13 by hand. Practice shortens it (below).
lighter("sa_fire:bow_drill", {
	description = "Bow Drill",
	image = "sa_fire_bow_drill.png",
	sound = "default_dig_choppy",
	strokes = 5, effort = 4000, uses = 120,
})
lighter("sa_fire:hand_drill", {
	description = "Hand Drill",
	image = "sa_fire_hand_drill.png",
	sound = "default_dig_choppy",
	strokes = 9, effort = 6000, uses = 120,
})

-- Made from sticks with a blade: drill and fire board (hand drill); drill, fire
-- board, socket and bow, strung with cord (bow drill).
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_fire:hand_drill",
	items = {"default:stick 2"},
	tools = {"group:blade"},
	always_known = true,
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_fire:bow_drill",
	items = {"default:stick 4", "group:cord"},
	tools = {"group:blade"},
	always_known = true,
})

for k, v in pairs({RATE = RATE, light = light, burn = burn, fuel_mass = fuel_mass, put_out = put_out,
		flammability = flammability, wet = wet, rain_on = rain_on, lighter = lighter}) do
	sa_fire[k] = v
end
