-- Stay Alive: stamina and reserve, the two stocks of effort (ROADMAP, 2b).
--
-- Pure Lua, no engine calls: mods/sa_body/player.lua measures the player's
-- activity and climbing; mods/sa_check and tools/ test these functions directly.
--
-- Stamina is the work above critical power (CP), the most a body can keep up:
-- it drains above CP and comes back below it, in real time (minutes), so a
-- short rest lets you go on. The reserve is the energy for a day's work (about
-- the body's glycogen): all metabolism above rest draws on it, shivering
-- included, on its own clock; light activity lets it refill, if the body is not cold.
-- Climbing is counted as an event, once in each stock, at the efficiencies of
-- positive and negative work. Every number gives its source or says it is a game choice.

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
-- it is empty, and shivering limited, down to 0.3 of its maximum (game choices;
-- "hunger and exhaustion can further compound the danger", BSA Fieldbook,
-- 4th ed., 2004, p. 84).
E.TIRED = 0.25
E.SPEED_EMPTY, E.SHIVER_EMPTY = 0.4, 0.3

function E.setup(P)
	E.MET_W = 58.2 * (P.area_core + P.area_limbs)  -- W per met
	E.REST = E.MET_W                               -- resting, 1 met
	E.CP = E.CP_SHARE * E.VO2MAX_MET * E.MET_W
	E.LIGHT = E.LIGHT_MET * E.MET_W
	E.MASS = P.weight
	E.BLOCK = E.MASS * G / E.ETA_UP                -- climbing one block, J
	return E
end

function E.fresh()
	return {stamina = E.W0, reserve = E.RESERVE}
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

-- Advance both stocks:
--   work    metabolism of the activity, W (not shivering, not climbing)
--   shiver  shivering, W
--   climb   energy of climbing in this step, J (E.climb)
--   real_s  real seconds (stamina's clock)
--   body_s  body seconds on the reserve's clock
--   lying   whether the body is lying down, resting
--   hypothermic  whether the core is below 35 C
function E.step(s, work, shiver, climb, real_s, body_s, lying, hypothermic)
	local p = work + shiver + climb / real_s
	if p > E.CP then
		s.stamina = math.max(s.stamina - (p - E.CP) * real_s, 0)
	else  -- recovery with time constant W'/(CP - P) (Skiba et al. 2015)
		s.stamina = E.W0 - (E.W0 - s.stamina) * math.exp(-(E.CP - p) * real_s / E.W0)
	end
	s.reserve = s.reserve - math.max(work + shiver - E.REST, 0) * body_s - climb
	if work + shiver < E.LIGHT and shiver <= E.SHIVERING and not hypothermic then
		local rate = lying and 1 or E.UPRIGHT_REFILL
		s.reserve = E.RESERVE - (E.RESERVE - s.reserve) * math.exp(-rate * body_s / E.REFILL_TAU)
	end
	s.reserve = math.max(s.reserve, 0)
	return s
end

-- Effects, each 0-1: speed when tired, the share of shivering available, and
-- whether there is stamina enough to climb a block (jump).
local function tiredness(s, empty)
	local r = s.reserve / (E.TIRED * E.RESERVE)
	return math.min(empty + (1 - empty) * r, 1)
end
function E.speed(s) return tiredness(s, E.SPEED_EMPTY) end
function E.shiver_cap(s) return tiredness(s, E.SHIVER_EMPTY) end
function E.can_jump(s) return s.stamina >= E.BLOCK end
function E.tired(s) return s.reserve < E.TIRED * E.RESERVE end

return E
