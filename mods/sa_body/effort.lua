-- Stay Alive: stamina, reserve and fat, the stocks of effort and energy (ROADMAP,
-- 2b and Phase 4).
--
-- Pure Lua, no engine calls: mods/sa_body/player.lua measures the player's
-- activity and climbing; mods/sa_check and tools/ test these functions directly.
--
-- Stamina is the work above critical power (CP), the most a body can keep up:
-- it drains above CP and comes back below it, in real time (minutes), so a
-- short rest lets you go on. The reserve is the energy for a day's work (about
-- the body's glycogen): all metabolism above rest draws on it, shivering
-- included, on its own clock; light activity lets it refill, if the body is not cold.
-- Fat is the long store: metabolism up to resting draws on it, and the reserve
-- refills from it. Food eaten waits in the stomach, and as it is taken up it tops
-- up the reserve first, the rest going to fat. Either store makes up what the other
-- lacks; with both empty, the body has starved. Energy is conserved throughout.
-- Climbing is counted as an event, once in each stock (as heat, on this one's clock), at
-- the efficiencies of positive and negative work. Every number gives its source or says it is a game choice.

local E = {}

local G = 9.81
local KCAL = 4184  -- J

-- Efficiency of walking uphill (positive work, body lift) and downhill
-- (negative work): 0.25 and -1.2 (Margaria 1968, Int. Z. angew. Physiol. 25).
E.ETA_UP, E.ETA_DOWN = 0.25, 1.2
-- Maximal oxygen uptake: 48.0 mL/kg/min, the median for men aged 20-29 on the
-- treadmill (FRIEND registry, Kaminsky et al. 2015), in Compendium METs of
-- 3.5 mL/kg/min, each about 0.8 met for the model's body (situation.lua).
E.VO2MAX_MET = 48.0 / 3.5 * 0.8
-- Critical power at 75% of VO2max, within the 70-80% of healthy young people
-- (Poole et al. 2016, Med. Sci. Sports Exerc. 48).
E.CP_SHARE = 0.75
-- W', the work above CP: game choice, about 20 kJ of mechanical work (of the
-- order found in cycling) at the 25% efficiency of positive work: 80 kJ.
E.W0 = 80e3
-- Reserve: about 500 g of glycogen in muscle and liver at about 4 kcal/g
-- (BioNumbers 110214: 200-500 g), 2,000 kcal.
E.RESERVE = 2000 * KCAL
-- Light activity, under 3.0 METs (Ainsworth et al. 2011, Compendium of
-- Physical Activities): below it the reserve refills, toward full, unless the
-- body is cold: shivering (more than 20 W, when the HUD says so), or hypothermic
-- (core below 35 C), where shivering fades as the core cools. A cold body is not
-- resting, and the cold wears it down (game choice). Lying down, eight hours
-- restore nine tenths; standing or sitting, it refills at a quarter of that rate
-- (game choices; the user, 2026-11-29: rest is lying down).
E.LIGHT_MET = 3.0 * 0.8
E.SHIVERING = 20  -- W
E.REFILL_TAU = 8 * 3600 / math.log(10)  -- body seconds, lying down
E.UPRIGHT_REFILL = 0.25
-- Tired below a quarter of the reserve: slower, down to 0.4 of full speed when
-- it is empty (game choices; "hunger and exhaustion can further compound the
-- danger", BSA Fieldbook, 4th ed., 2004, p. 84). Shivering is not limited: with
-- glycogen spent, the body shivers as hard on fat ("heat production is not affected
-- by depleting CHO reserves", lipid and protein oxidation making up for it; F.
-- Haman, "The fire within: fuel selection in shivering muscles", Physiology News, on
-- his studies with Weber and others; known from a search summary, not read). Until
-- 2026-12-09 it was limited to 0.3 of its maximum, my game choice: so a body cold
-- with an empty reserve could not warm, nor, being cold, refill (the user: the
-- reserve "doesn't seem to refill from fat, even with rest").
E.TIRED = 0.25
E.SPEED_EMPTY = 0.4
-- Shivering endurance (the user, 2026-12-09: a night unprepared in snow country "should
-- have a pretty good chance of dying"; it did not, as the body could shiver at full for
-- ever). "Where a balance occurs, ST [survival time] is governed by the endurance time for
-- shivering" (Tikuisis, "Predicting survival time for cold exposure", Int. J.
-- Biometeorol. 39, 1995, abstract). How long shivering lasts falls steeply with how hard
-- it is, as a share f of the most (E.SHIVER_MAX): some 37 h at 200 W (Wissler's model,
-- 33 to 42 h, as a review cites it; known from a search summary, not read) and some 3 h
-- at 65% of the most (Tikuisis, Eyolfson, Xu and Giesbrecht, "Shivering endurance and
-- fatigue during cold water immersion in humans", Eur. J. Appl. Physiol. 87, 2002,
-- abstract: at 61% and 69%, immersions of 250 and 199 min on average, shivering going
-- on past their model's predicted endurance in 18 of 24 trials). A power law through
-- the two: 37 h (f / f at 200 W)^-7.3, some ten minutes at the most (game choice of
-- form). Spent shivering adds up as shares of that time; once the whole is spent,
-- shivering fades, "a significant downward trend of approximately 17% x h(-1) in the
-- normalized shivering intensity ... after the predicted end of shivering endurance"
-- (same abstract), taken as a share of what is left. Not shivering, both come back,
-- half in ENDURE_REST body hours (game choice: a night's rest restores it).
E.ENDURE_200, E.ENDURE_65 = 37, 3  -- hours
E.FADE = 0.17                       -- per hour
E.ENDURE_REST = 2                   -- hours
-- Fat. "Although you can live several weeks without food ... Without food your
-- mental and physical capabilities will deteriorate rapidly" (The Official U.S.
-- Army Survival Handbook, Larsen ed., 2017, ch. 4, "Food"): the user's
-- target (2026-12-21) is 5 to 7 game days in comfortable air. Fasting from full at
-- rest (1 met), fat and reserve are both gone in 6.6 days, and in 5.5 with four hours'
-- walking a day (mods/sa_check runs that body, with fluids.lua's STORE):
-- fat is some 12,800 kcal, a seventh of what a man of the model's 74 kg carries at
-- 15% body fat (11 kg at about 7,700 kcal a kg; game choice), while food
-- and work keep their real values, so that a game day's food is a day's food. At
-- rest a day costs some 2,250 kcal ("The average person needs 2,000 calories per
-- day to function at a minimum level", same chapter).
E.FAST_DAYS = 6.6
-- Food eaten waits in the stomach, which it shares with water (1 L; sa_body.fluids),
-- and passes on at 2.5 kcal a minute ("gastric emptying of liquid nutrient is
-- regulated at approximately 2-3 kcal/min"; a review, known from search summaries,
-- not read; the range given is 1-4), taken up at once (game choice). The body
-- restores its glycogen before it stores the surplus as fat: the reserve first.
E.ABSORB = 2.5 * KCAL / 60  -- W

function E.setup(P)
	E.MET_W = 58.2 * (P.area_core + P.area_limbs)  -- W per met
	E.REST = E.MET_W                               -- resting, 1 met
	E.CP = E.CP_SHARE * E.VO2MAX_MET * E.MET_W
	E.LIGHT = E.LIGHT_MET * E.MET_W
	E.MASS = P.weight
	E.BLOCK = E.MASS * G / E.ETA_UP                -- climbing one block, J
	E.FAT = E.FAST_DAYS * 86400 * E.REST - E.RESERVE
	-- Peak shivering 4.9 times resting metabolism, above a resting 1 met (model.lua).
	E.SHIVER_MAX = (4.9 - 1) * E.MET_W
	E.F_200 = 200 / E.SHIVER_MAX
	E.ENDURE_K = math.log(E.ENDURE_200 / E.ENDURE_65) / math.log(0.65 / E.F_200)
	return E
end

-- gut: food in the stomach, J; gut_kg: its mass, kg (taking as many litres).
function E.fresh()
	return {stamina = E.W0, reserve = E.RESERVE, fat = E.FAT, gut = 0, gut_kg = 0}
end

-- Eat `kcal` of food weighing `kg`, if the stomach has `room` litres free.
-- Returns whether it was eaten.
function E.eat(s, kcal, kg, room)
	if kg > room then
		return false
	end
	s.gut, s.gut_kg = s.gut + kcal * KCAL, s.gut_kg + kg
	return true
end

-- Whether the body has starved: fat and reserve both gone.
function E.starved(s)
	return s.fat <= 0 and s.reserve <= 0
end

-- Metabolic energy of climbing `up` and descending `down` metres, J.
function E.climb(up, down)
	return E.MASS * G * (up / E.ETA_UP + down / E.ETA_DOWN)
end

-- Metabolic energy of swimming or wading `metres`, beyond the walking counted as
-- the activity, J; an event, as climbing is (the user, 2026-12-02: moving in water
-- should cost about what walking uphill does). A crawl at about 50 yards a minute,
-- 0.76 m/s, is 8.3 METs in a swimsuit (Compendium of Physical Activities); clothed,
-- swimming takes about 1.4-1.8 times the energy (a study of six university swimmers,
-- known from search summaries, not read): 12.5 METs, of which walking, 3.0, is
-- the activity. In the game you swim about 2 m a second, so this is about 2.2 kW above
-- walking, as climbing a block every 1.3 seconds is. Wading waist deep costs the same
-- (game choice, after the user: "I don't know if you can tell the difference").
-- That is the fast pace; at a pace slower by `pace` (a share of the fast one), a
-- metre costs pace^2 as much, as water's drag grows as the square of speed.
E.SWIM_MET_S = (12.5 - 3.0) * 0.8 / 0.76  -- met seconds a metre
function E.swim(metres, pace)
	return metres * E.SWIM_MET_S * (pace or 1) ^ 2 * E.MET_W
end

-- Metabolic energy of running `metres` on land, beyond the run's rate (W.MET.running,
-- its cost to the reserve over a day), J; an event, as climbing is (the user,
-- 2026-12-06: running on the level should take stamina about as walking uphill does,
-- and running up or down a slope cost that and the slope's besides). Running costs
-- about 1 kcal per kg per km on the level, whatever the speed, about twice walking at
-- its most economical (Margaria, Cerretelli, Aghemo and Sassi, "Energy cost of
-- running", J. Appl. Physiol. 18, 1963, as summarised; not read): what climbing a
-- tenth of a metre costs, so a run on the level is like a walk up a slope of one in
-- six. At the game's run, 6.4 m a second, about 2 kW: with the run's rate, out of
-- breath in some 50 seconds, as walking up a slope of one in five.
E.RUN_J_KG_M = 1 * KCAL / 1000
function E.run(metres)
	return metres * E.RUN_J_KG_M * E.MASS
end

-- Advance both stocks:
--   work    metabolism of the activity, W (not shivering, not climbing)
--   shiver  shivering, W
--   climb   energy of climbing in this step, J (E.climb)
--   real_s  real seconds (stamina's clock)
--   body_s  body seconds on the reserve's clock
--   lying   whether the body is lying down, resting
--   hypothermic  whether the core is below 35 C
--   absorbed  share of the food passing on that is taken up (illness.lua; default 1)
function E.step(s, work, shiver, climb, real_s, body_s, lying, hypothermic, absorbed)
	local p = work + shiver + climb / real_s
	if p > E.CP then
		s.stamina = math.max(s.stamina - (p - E.CP) * real_s, 0)
	else  -- recovery with time constant W'/(CP - P) (Skiba et al. 2015)
		s.stamina = E.W0 - (E.W0 - s.stamina) * math.exp(-(E.CP - p) * real_s / E.W0)
	end
	-- Food taken up: the reserve first, then fat. Ill, part of it passes through wasted.
	local passed = math.min(s.gut, E.ABSORB * body_s)
	if passed > 0 then
		s.gut_kg = s.gut > passed and s.gut_kg * (1 - passed / s.gut) or 0
		s.gut = s.gut - passed
		local taken = passed * (absorbed or 1)
		local to_reserve = math.max(math.min(taken, E.RESERVE - s.reserve), 0)
		s.reserve, s.fat = s.reserve + to_reserve, s.fat + taken - to_reserve
	end
	-- Metabolism up to resting from fat; above it, and climbing, from the reserve.
	s.fat = s.fat - math.min(work + shiver, E.REST) * body_s
	s.reserve = s.reserve - math.max(work + shiver - E.REST, 0) * body_s - climb
	if work + shiver < E.LIGHT and shiver <= E.SHIVERING and not hypothermic and s.fat > 0 then
		local rate = lying and 1 or E.UPRIGHT_REFILL
		local full = E.RESERVE - (E.RESERVE - s.reserve) * math.exp(-rate * body_s / E.REFILL_TAU)
		local refill = math.min(math.max(full - s.reserve, 0), s.fat)
		s.reserve, s.fat = s.reserve + refill, s.fat - refill
	end
	-- Either store makes up what the other lacks: an empty reserve leaves you tired,
	-- working on fat; gone fat leaves you living on the reserve.
	if s.fat < 0 then
		s.reserve, s.fat = s.reserve + s.fat, 0
	end
	if s.reserve < 0 then
		s.fat, s.reserve = math.max(s.fat + s.reserve, 0), 0
	end
	return s
end

-- How long shivering at share f of the most can go on, body hours.
function E.endurance(f)
	return E.ENDURE_200 * (f / E.F_200) ^ -E.ENDURE_K
end

-- Shivering at `shiver` W for `body_s` seconds of body time (the heat clock).
function E.shiver_step(s, shiver, body_s)
	local h = body_s / 3600
	if shiver > E.SHIVERING then
		s.shiver_load = (s.shiver_load or 0) + h / E.endurance(shiver / E.SHIVER_MAX)
		if s.shiver_load >= 1 then
			s.shiver_spent = (s.shiver_spent or 0) + h
		end
	else
		local keep = 0.5 ^ (h / E.ENDURE_REST)
		s.shiver_load, s.shiver_spent = (s.shiver_load or 0) * keep, (s.shiver_spent or 0) * keep
	end
end

-- The share of the most shivering still possible, 0-1.
function E.shiver_cap(s)
	return math.exp(-E.FADE * (s.shiver_spent or 0))
end

-- Effects: speed when tired (0-1), and whether there is stamina enough to climb a
-- block (jump).
function E.speed(s)
	return math.min(E.SPEED_EMPTY + (1 - E.SPEED_EMPTY) * s.reserve / (E.TIRED * E.RESERVE), 1)
end
function E.can_jump(s) return s.stamina >= E.BLOCK end
function E.tired(s) return s.reserve < E.TIRED * E.RESERVE end

return E
