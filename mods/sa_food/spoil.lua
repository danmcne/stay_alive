-- Stay Alive: food that goes off (ROADMAP, Phase 5).
--
-- "Fish spoils quickly after death, especially on a hot day"; "Cooking does not ensure
-- that spoiled fish will be edible" (FM 21-76, 1992, p. 95). Fish and meat, raw or
-- roasted, and whole animals not yet cut up, go off in three stages: fresh, going off,
-- spoiled. Eaten going off or spoiled they may poison you (sa_body.illness, poisoning),
-- roasted or not.
--
-- An item moves on a stage by chance, at a rate set by the air where it is, rather than
-- by its age (the user, 2026-12-19: "the random rate rather than time"). Each stage is
-- memoryless, so all items in one stage are alike whatever their past, and can share a
-- stack: only the stage is kept (stack meta `stage`; a fresh item keeps nothing), never
-- an age, which would keep two fish caught a minute apart from stacking. A stack moves
-- on as one. Two steps to spoiled, so the time it takes varies about its mean (by some
-- 70%, the spread of the sum of two equal exponential waits).
--
-- Where: in a player's inventory, at the air where the player stands (sa_body.air), as
-- carried in a pocket or pack. Not on the ground (Luanti removes dropped items after
-- 15 real minutes, item_entity_ttl 900), not in a trap (the catch is taken fresh), not
-- on the fire while it cooks (game choices).
--
-- How fast, game choices for want of a source to hand (Emery's Encyclopedia of Country
-- Living has keeping times; its text was not to be had): at 20 C a raw fish is spoiled
-- in about a game day, raw meat and whole animals in about two, roasted food in half as
-- long again; slower in the cold by a factor Q10 = 2.2 for each 10 C (about a fifth as
-- fast near 0 C), and not at all at 0 C or below, frozen.

local STAGES = {"", " (going off)", " (spoiled)"}  -- what the name adds, by stage 0, 1, 2
local TINTS = {"", "^[multiply:#c8d0a0", "^[multiply:#8a9a60"}  -- what the picture takes on
local SPOILED = #STAGES - 1
local Q10 = 2.2
local TICK = 10  -- real seconds between looks

local PERISH = {}  -- by item name: mean game days to spoiled at 20 C
sa_food.PERISH = PERISH

-- `name` goes off, spoiled in `days` game days on average at 20 C.
function sa_food.perishable(name, days)
	PERISH[name] = days
end

-- Its stage: 0 fresh, 1 going off, 2 spoiled.
function sa_food.stage(stack)
	return stack:get_meta():get_int("stage")
end

-- Set its stage, and its name and picture to say so. Returns the stack.
function sa_food.set_stage(stack, stage)
	local meta, def = stack:get_meta(), stack:get_definition()
	if stage <= 0 then  -- fresh: nothing kept, so it stacks with any fresh one
		for _, k in ipairs({"stage", "description", "inventory_image", "wield_image"}) do
			meta:set_string(k, "")
		end
		return stack
	end
	local image = def.inventory_image .. TINTS[stage + 1]
	meta:set_int("stage", stage)
	meta:set_string("description", def.description .. STAGES[stage + 1])
	meta:set_string("inventory_image", image)
	meta:set_string("wield_image", image)
	return stack
end

-- What it adds to a description of it ("going off", "spoiled"), or "".
function sa_food.stage_words(stack)
	return (STAGES[sa_food.stage(stack) + 1]:gsub("^ %((.*)%)$", "%1"))
end

-- A stage a game day, by stage, of `name` in air at `t` C.
function sa_food.spoil_rate(name, t)
	local days = PERISH[name]
	if not days or t <= 0 then
		return 0
	end
	return SPOILED / days * Q10 ^ ((t - 20) / 10)
end

-- Look at the stacks in `list` of `inv`, in air at `t` C, `dt_days` game days since the
-- last look: each perishable stack moves on a stage with the chance its rate gives.
-- `random()` gives 0 to 1.
function sa_food.spoil_look(inv, list, t, dt_days, random)
	for i, stack in ipairs(inv:get_list(list) or {}) do
		local name = stack:get_name()
		local stage = PERISH[name] and sa_food.stage(stack)
		if stage and stage < SPOILED then
			local p = 1 - math.exp(-sa_food.spoil_rate(name, t) * dt_days)
			if random() < p then
				inv:set_stack(list, i, sa_food.set_stage(stack, stage + 1))
			end
		end
	end
end

-- For a recipe's after_craft (mods/crafting): what is made from perishable things
-- (meat cut from a whole animal) is as far gone as the furthest gone of them.
function sa_food.keep_stage(output, taken)
	local stage = 0
	for _, stack in ipairs(taken or {}) do
		if PERISH[stack:get_name()] then
			stage = math.max(stage, sa_food.stage(stack))
		end
	end
	return sa_food.set_stage(output, stage)
end

local timer = 0
minetest.register_globalstep(function(dtime)
	timer = timer + dtime
	if timer < TICK then
		return
	end
	local dt_days = timer * (tonumber(minetest.settings:get("time_speed")) or 72) / 86400
	timer = 0
	for _, player in ipairs(minetest.get_connected_players()) do
		local t = sa_body.air(player)
		if t then
			sa_food.spoil_look(player:get_inventory(), "main", t, dt_days, math.random)
		end
	end
end)
