-- Stay Alive: drinking (ROADMAP, Phase 4).
--
-- Water is drunk by hand, a sip (a quarter litre) at each use of the place key on
-- water, or from a bottle, filled at the water with the place key and drunk from
-- with the use key. The stomach takes what it has room for (sa_body.fluids).
-- All water is fresh for now (the user, 2026-12-03): Minetest Game's mapgens make
-- little fresh water above sea level besides rivers, and not in every world, so
-- salt seas wait for fresh water to find (ROADMAP, Phase 4). Untreated water can make
-- you ill (sa_body.illness; ROADMAP, Phase 5); water boiled in a steel bottle cannot.
-- Not yet: rain caught, snow and ice melted.

sa_water = {}

local F = sa_body.fluids

function sa_water.drinkable(name)
	return minetest.get_item_group(name, "water") > 0
end

-- What a sip of the water at `pos` risks, and what it is: "purify water from lakes,
-- ponds, swamps, springs, or streams" (FM 21-76, 1992, p. 61). The chances are game
-- choices (the user, 2026-12-17): still water (Minetest Game's lakes and seas) one sip
-- in 50, a stream (its river water, and the springs' streams) one in 200, and either
-- twice that where the water touches soil or clay ("near soil is worse than near
-- sand", the user; "muddy, stagnant, and foul smelling", FM 21-76, p. 61). Springs do
-- not yet mark where they rise, so water there counts as a stream's.
local RISK = {
	["default:water_source"] = 1 / 50, ["default:water_flowing"] = 1 / 50,
	["default:river_water_source"] = 1 / 200, ["default:river_water_flowing"] = 1 / 200,
}
local MUDDY = 2
local FACES = {{1, 0, 0}, {-1, 0, 0}, {0, 1, 0}, {0, -1, 0}, {0, 0, 1}, {0, 0, -1}}

function sa_water.risk(pos)
	local name = minetest.get_node(pos).name
	local risk = RISK[name] or 1 / 50
	local what = name:find("river_water", 1, true) and "stream water" or "still water"
	for _, d in ipairs(FACES) do
		local n = minetest.get_node(vector.offset(pos, d[1], d[2], d[3])).name
		if minetest.get_item_group(n, "soil") > 0 or n == "default:clay" then
			return risk * MUDDY, what .. " from a muddy edge"
		end
	end
	return risk, what
end

-- Drink a sip (at most `most` litres) of water carrying `risk` a sip, from `cause`.
-- Returns the litres drunk.
local function sip(player, most, risk, cause)
	local drunk = sa_body.drink(player, math.min(F.SIP, most or F.SIP))
	if drunk > 0 then
		if risk > 0 then
			sa_body.swallow(player, "infection", risk * drunk / F.SIP, cause)
		end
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
				sip(placer, nil, sa_water.risk(pointed.under))
				return stack
			end
			return on_place(stack, placer, pointed)
		end,
	})
end)

-- Bottles, a litre each (game choice), carried full from home: the litres in one are
-- its stack meta `litres`, and a bottle without it is full. Filled at water, it takes
-- that water's risk (meta `risk`, `cause`); water from home, or boiled, has none.
local BOTTLES = {["vessels:steel_bottle"] = "Steel Water Bottle", ["sa_start:plastic_bottle"] = "Plastic Water Bottle"}
local CAPACITY = 1.0

-- What is in it, to about a tenth of a litre, in its name and on its picture (the
-- user, 2026-12-10: a bottle "should show about how much is in them").
local function amount(litres)
	return ("%.1f"):format(math.max(litres, 0))
end
local function label(name, litres, boiled)
	return litres <= 0 and BOTTLES[name] .. " (empty)"
		or ("%s (%s L of water%s)"):format(BOTTLES[name], amount(litres), boiled and ", boiled" or "")
end

function sa_water.contents(stack)
	local meta = stack:get_meta()
	return meta:contains("litres") and meta:get_float("litres") or CAPACITY
end

local function set_contents(stack, litres)
	local meta = stack:get_meta()
	meta:set_float("litres", litres)
	meta:set_string("description", label(stack:get_name(), litres, meta:get_int("boiled") == 1 and litres > 0))
	meta:set_string("count_meta", amount(litres))
	return stack
end

-- Fill it at the water at `pos`, which it now holds, whatever it held.
local function fill(stack, pos)
	local meta = stack:get_meta()
	local risk, cause = sa_water.risk(pos)
	meta:set_float("risk", risk)
	meta:set_string("cause", cause)
	meta:set_int("boiled", 0)
	return set_contents(stack, CAPACITY)
end

-- Boiling makes it safe ("Boiling water for 1 minute at sea level, adding 1 minute for
-- each additional 300 meters above sea level", FM 21-76, p. 61). sa_fire heats it.
function sa_water.boil(stack)
	local meta = stack:get_meta()
	meta:set_float("risk", 0)
	meta:set_string("cause", "")
	meta:set_int("boiled", 1)
	return set_contents(stack, sa_water.contents(stack))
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
			local meta = stack:get_meta()
			return set_contents(stack, litres - sip(user, litres, meta:get_float("risk"), meta:get_string("cause")))
		end,
		-- Place key: at a node with an action of its own (a fire, to boil it) that acts
		-- first, as the engine's own place action does; at water, fill it. Overriding
		-- on_place takes away the engine's dispatch to the node, so it is done here
		-- (sa_craft.node_action). The bottle is never placed as a node.
		on_place = function(stack, placer, pointed)
			local acted = sa_craft.node_action(stack, placer, pointed)
			if acted then
				return acted
			end
			if at_water(pointed) then
				return fill(stack, pointed.under)
			end
		end,
	})
end

-- On a fire (sa_fire): the steel bottle's water is brought to the boil, some five
-- minutes a litre (game choice), and boiled "for 1 minute at sea level" (FM 21-76,
-- p. 61). The manual adds a minute for each 300 m above the sea; left out (the user,
-- 2026-12-17: "an overcomplication"). Left on the fire once it boils, the water boils
-- away (the user, the same day): the heat that brought it to the boil, some 1.3 kW
-- (from 10 C, game choice), now turns it to steam at 2.26 MJ a litre, a litre in some 30
-- body minutes. A plastic bottle would melt.
local HEAT_UP = 5  -- body minutes a litre
local BOIL_OFF = 4186 * 90 / (HEAT_UP * 60) / 2.26e6 * 60  -- litres a body minute
sa_fire.register_cooking("vessels:steel_bottle", {
	minutes = function(stack)
		local litres = sa_water.contents(stack)
		if litres <= 0 then
			return nil, "The bottle is empty."
		elseif stack:get_meta():get_int("boiled") == 1 then
			return nil, "That water is boiled already."
		end
		return HEAT_UP * litres + 1
	end,
	boils = function(stack)  -- when it comes to the boil, and steams
		return HEAT_UP * sa_water.contents(stack)
	end,
	boil_off = function(stack, minutes)
		return set_contents(stack, math.max(sa_water.contents(stack) - BOIL_OFF * minutes, 0))
	end,
	empty = function(stack)
		return sa_water.contents(stack) <= 0
	end,
	done = sa_water.boil,
})
sa_fire.register_cooking("sa_start:plastic_bottle", {
	minutes = function()
		return nil, "A plastic bottle would melt."
	end,
})

-- Springs, laid as the map is made.
dofile(minetest.get_modpath("sa_water") .. "/springs.lua")
