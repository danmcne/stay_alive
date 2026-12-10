-- Stay Alive: drinking (ROADMAP, Phase 4).
--
-- Water is drunk by hand, a sip (a quarter litre) at each use of the place key on
-- water, or from a bottle, filled at the water with the place key and drunk from
-- with the use key. The stomach takes what it has room for (sa_body.fluids).
-- All water is fresh for now (the user, 2026-12-03): Minetest Game's mapgens make
-- little fresh water above sea level besides rivers, and not in every world, so
-- salt seas wait for fresh water to find (ROADMAP, Phase 4). Not yet: illness from
-- untreated water (Phase 5), boiling, rain caught, snow and ice melted.

sa_water = {}

local F = sa_body.fluids

function sa_water.drinkable(name)
	return minetest.get_item_group(name, "water") > 0
end

-- Drink a sip (at most `most` litres). Returns the litres drunk.
local function sip(player, most)
	local drunk = sa_body.drink(player, math.min(F.SIP, most or F.SIP))
	if drunk > 0 then
		minetest.sound_play("default_water_footstep", {to_player = player:get_player_name(), gain = 0.4}, true)
		minetest.chat_send_player(player:get_player_name(), ("You drink %.2f L of water."):format(drunk))
	else
		minetest.chat_send_player(player:get_player_name(), "You cannot drink any more just now.")
	end
	return drunk
end

local function at_water(pointed)
	return pointed.type == "node" and sa_water.drinkable(minetest.get_node(pointed.under).name)
end

-- By hand: the hand points at water, and its place key drinks.
minetest.register_on_mods_loaded(function()
	local on_place = minetest.registered_items[""].on_place
	minetest.override_item("", {
		liquids_pointable = true,
		on_place = function(stack, placer, pointed)
			if at_water(pointed) and placer and placer:is_player() then
				sip(placer)
				return stack
			end
			return on_place(stack, placer, pointed)
		end,
	})
end)

-- Bottles, a litre each (game choice), carried full from home: the litres in one are
-- its stack meta `litres`, and a bottle without it is full.
local BOTTLES = {["vessels:steel_bottle"] = "Steel Water Bottle", ["sa_start:plastic_bottle"] = "Plastic Water Bottle"}
local CAPACITY = 1.0

-- What is in it, to about a tenth of a litre, in its name and on its picture (the
-- user, 2026-12-10: a bottle "should show about how much is in them").
local function amount(litres)
	return ("%.1f"):format(math.max(litres, 0))
end
local function label(name, litres)
	return litres <= 0 and BOTTLES[name] .. " (empty)" or ("%s (%s L of water)"):format(BOTTLES[name], amount(litres))
end

function sa_water.contents(stack)
	local meta = stack:get_meta()
	return meta:contains("litres") and meta:get_float("litres") or CAPACITY
end

local function set_contents(stack, litres)
	stack:get_meta():set_float("litres", litres)
	stack:get_meta():set_string("description", label(stack:get_name(), litres))
	stack:get_meta():set_string("count_meta", amount(litres))
	return stack
end

for name in pairs(BOTTLES) do
	minetest.override_item(name, {
		description = label(name, CAPACITY),
		liquids_pointable = true,
		stack_max = 1,
		-- Use key: drink a sip.
		on_use = function(stack, user)
			local litres = sa_water.contents(stack)
			if litres <= 0 or not (user and user:is_player()) then
				return
			end
			return set_contents(stack, litres - sip(user, litres))
		end,
		-- Place key at water: fill it. It is not placed.
		on_place = function(stack, _, pointed)
			if at_water(pointed) then
				return set_contents(stack, CAPACITY)
			end
		end,
	})
end

-- Springs, laid as the map is made.
dofile(minetest.get_modpath("sa_water") .. "/springs.lua")
