-- Stay Alive: from a player's situation to the body model's environment.
--
-- Pure Lua, no engine calls: mods/sa_body/player.lua reads the world and passes
-- a situation table; mods/sa_check tests these functions directly.
--
-- Minetest Game has no seasons, weather or wind; this is the first, simple
-- climate. Every number here is a game choice unless a source is given.

local W = {}

-- Air temperature, C. Minetest Game's biomes carry a "heat" value, 0 (ice sheet,
-- tundra) to about 100 (desert, rainforest); it becomes the place's mean
-- temperature (heat 0: -12 C; 25, taiga: -1.5 C; 50, grassland: 9 C; 92, desert:
-- 26.6 C), less 6.5 C per km of height above sea level (the standard lapse rate),
-- with a daily swing of 5 C either side, warmest at 15:00 and coldest at 03:00.
-- Without open sky (caves, under cover) there is no daily swing.
function W.mean_air(heat, y)
	return -12 + 0.42 * heat - 0.0065 * math.max(y, 0)
end

function W.air(heat, y, timeofday, open_sky)
	local mean = W.mean_air(heat, y)
	if not open_sky then
		return mean
	end
	return mean + 5 * math.cos(2 * math.pi * (timeofday - 15 / 24))
end

-- Water follows the mean air temperature, and does not go below 0.5 C while liquid.
function W.water(heat, y)
	return math.max(0.5, W.mean_air(heat, y))
end

-- Relative humidity, %, from the biome's humidity (0-100).
function W.rh(humidity)
	return 30 + 0.65 * math.min(math.max(humidity, 0), 100)
end

-- Wind, m/s: 1 m/s near sea level in the open, rising with height to 8 m/s,
-- times the body's exposure, the share of the directions around it open to the
-- wind (0-1): walls, a lean-to's back or a cave keep it off. At least 0.2 m/s,
-- still air. Minetest Game has no wind direction, so every side counts alike
-- ("place the lean-to's backside into the wind", FM 21-76, p. 46).
function W.wind(y, exposure)
	return math.max(math.min(1 + math.max(y, 0) / 30, 8) * exposure, 0.2)
end

-- Rain. Minetest Game's clouds (mods/mtg/weather) follow a noise n, 0 to 1,
-- that drifts over some ten real minutes (hours of game time). Rain falls while n
-- is above 0.85 (game choice: about one hour in ten, in spells of some five game
-- hours, measured by mods/sa_check), harder as n rises, to 10 mm/h: light rain is under 2.5 mm/h, moderate to 7.6,
-- heavy above (American Meteorological Society, Glossary of Meteorology). None
-- where the biome is dry (humidity under 25); below 0 C it snows, and snow does
-- not wet clothing here (game choice).
W.RAIN_FROM = 0.85
function W.rain(n, humidity, tdb)
	if n <= W.RAIN_FROM or humidity < 25 then
		return 0, false
	end
	return 10 * (n - W.RAIN_FROM) / (1 - W.RAIN_FROM), tdb < 0
end

function W.rain_class(mm_h)
	return mm_h < 2.5 and "light" or mm_h <= 7.6 and "moderate" or "heavy"
end

-- Rain reaching the clothes, g/h: what falls on the body's top, and what the
-- wind lays onto its side. Drops of about 2 mm fall at about 6.5 m/s (Gunn and
-- Kinzer 1949), so a wind of v m/s lays them over by v/6.5. The areas (m2),
-- standing and lying, are game choices; rain gear keeps out its share `shell`.
W.RAIN_AREA = {standing = {top = 0.12, side = 0.6}, lying = {top = 0.5, side = 0.15}}
function W.rain_on_body(mm_h, v, lying, shell)
	local a = lying and W.RAIN_AREA.lying or W.RAIN_AREA.standing
	return 1000 * mm_h * (a.top + a.side * v / 6.5) * (1 - (shell or 0))
end

-- Radiant heat from fires: irradiance E (W/m2) at the body raises the mean
-- radiant temperature, tr^4 = ta^4 + f_p E / sigma (absorptivity and emissivity
-- taken as equal), with f_p = 0.3, about the projected area factor of a standing
-- person (Fanger 1970). The heat the body takes in is the model's (q_radiant): about
-- f_p E over the part of the clothed body that radiates (73%, emissivity 0.95) and
-- is not against the ground.
W.F_P = 0.3
function W.mean_radiant(tdb, irradiance)
	return ((tdb + 273.15) ^ 4 + W.F_P * irradiance / 5.6697e-8) ^ 0.25 - 273.15
end

-- How much of each segment is in water, from how high the water comes up the
-- body: depth 0 (dry) to 4 (head under). Shares of skin are game choices;
-- with the head out, the core's share is the head and neck's (from params).
function W.immersion(depth, head_share)
	if depth <= 0 then return 0, 0 end
	if depth == 1 then return 0.3, 0 end            -- legs to the knees
	if depth == 2 then return 0.6, 0.3 end          -- to the waist
	if depth == 3 then return 1.0, 1 - head_share end  -- to the neck, swimming
	return 1.0, 1.0                                 -- head under
end

-- Activity, met. Compendium of Physical Activities (Ainsworth et al. 2011):
-- standing quietly 1.3 METs, walking at about 2.5 mph 3.0, digging 4.0; one
-- Compendium MET (3.5 mL O2/kg/min) is about 0.8 met for the model's standard
-- body. In water, 1 met for the body's heat, whether swimming or floating (below):
-- the level at which the immersion checks were made (tools/validate_body.py).
W.MET = {still = 1.3 * 0.8, moving = 3.0 * 0.8, digging = 4.0 * 0.8, water = 1.0,
	lying = 1.0 * 0.8,  -- lying quietly, 1.0 MET
	running = 6.0 * 0.8, sneaking = 2.0 * 0.8}  -- running at 4 mph; walking under 2 mph

-- Paces (the user, 2026-12-02): the Special key (aux1, E by default) hurries, a run
-- on land and a fast swim in water; without it you walk, or swim at half the fast
-- pace; the sneak key creeps on land (Luanti's crouch speed, about a third of a
-- walk) and dives in water. The game's walk stands for a walk at 2.5 mph, so its
-- run, 1.6 times as fast, for a run at 4 mph (6.0 METs, against 3.0), and its creep
-- for a stroll under 2 mph (2.0). The slow swim costs a quarter as much a metre as the
-- fast one (E.swim), since water's drag grows as the square of speed. Returns the
-- multiplier of Luanti's walking speed, which in water is the swimming speed, along
-- and up.
W.RUN, W.SLOW_SWIM = 1.6, 1 / 2
function W.pace(control, in_water)
	if in_water then
		return control.aux1 and 1 or W.SLOW_SWIM
	end
	return (control.aux1 and not control.sneak) and W.RUN or 1
end

-- The activity's metabolism, met. Swimming (moving in water to the waist or deeper)
-- is counted in two parts: by the metre (E.swim), and as walking's rate at the fast
-- pace; at a slower pace (sit.pace, a share of the fast one) its rate above floating
-- falls as the cube of the pace, as the power against water's drag does. At half
-- pace, an eighth: a swim you can keep up, at little more than floating's cost.
function W.activity_met(sit)
	if sit.activity == "swimming" then
		return W.MET.still + (W.MET.moving - W.MET.still) * (sit.pace or 1) ^ 3
	end
	return W.MET[sit.activity]
end

-- Swimming: moving in water costs effort by the metre, and keeping your head up by
-- the height risen, as climbing does (effort.lua, E.swim; player.lua). Floating
-- still costs little ("Floating on your back takes the least energy", FM 21-76,
-- p. 164). The heat of swimming goes into the water, not the body (game choice): in
-- the model the limbs, one node with the legs, would keep it, and a swimmer would
-- stay warm in icy water, against "Remain still ... to help you retain body heat"
-- (FM 21-76, p. 165). So in water the body model sees floating, 1 met.

-- Swimming is slower than walking, about half as fast (the user, 2026-12-01; a
-- crawl at about 50 yards a minute, 0.76 m/s, against a walk at 3 mph, 1.34 m/s,
-- Compendium of Physical Activities). Luanti's water already slows a swimmer to
-- about 3 nodes a second against 4 walking; two thirds of that is about 2.
W.SWIM_SPEED = 2 / 3

-- Lying down: a share of each segment's skin lies on the ground, through
-- clothing pressed flat and whatever bedding there is ("Place straw, leaves,
-- pine needles, or grass inside the shelter for bedding", FM 21-76, p. 46). The
-- shares, and the ground at the place's mean air temperature, are game choices.
W.GROUND = {core = 0.25, limbs = 0.2}

-- Clothing that holds water: 2 kg of water per clo when soaked (game choice).
W.WATER_PER_CLO = 2000

-- The model's environment from a situation:
--   heat, humidity      biome values at the player
--   y, timeofday        height (nodes) and time of day (0-1)
--   open_sky            whether the sky is open above the player
--   exposure            share of the directions around open to the wind, 0-1
--   depth               0-4, how high water comes (W.immersion)
--   activity            "still", "moving", "running", "sneaking", "swimming", "digging" or "lying"
--   pace                swimming, a share of the fast pace (W.pace)
--   r_bed              bedding under a body lying down, m2 K/W (none if absent)
--   clothing            dry insulation, clo: {clo = the whole ensemble, core, limbs}
--   wet                 wetness of the clothing, 0-1
--   irradiance          radiant heat from fires at the body, W/m2 (none if absent)
--   rain                rain reaching the clothes, g/h (W.rain_on_body; none if absent)
function W.env(sit, head_share)
	local imm_limbs, imm_core = W.immersion(sit.depth, head_share)
	local tdb = W.air(sit.heat, sit.y, sit.timeofday, sit.open_sky)
	local lying = sit.activity == "lying" and sit.depth < 3
	return {
		tdb = tdb, tr = W.mean_radiant(tdb, sit.irradiance or 0),
		v = W.wind(sit.y, sit.exposure),
		rh = W.rh(sit.humidity),
		met = (sit.depth >= 3) and W.MET.water or W.activity_met(sit),
		clo_core = sit.clothing.core, clo_limbs = sit.clothing.limbs,
		wet = sit.wet,
		imm_core = imm_core, imm_limbs = imm_limbs,
		t_water = W.water(sit.heat, sit.y),
		ground_core = lying and W.GROUND.core or 0, ground_limbs = lying and W.GROUND.limbs or 0,
		t_ground = W.mean_air(sit.heat, sit.y), r_bed = sit.r_bed or 0,
	}
end

-- Clothing water after `minutes` of body time: water soaks the parts under it at
-- once; rain adds to it; it dries at the rate the model reports (g/h).
function W.cloth_water(water, sit, out, minutes, area_core, area_limbs, head_share)
	local full = W.WATER_PER_CLO * sit.clothing.clo
	local imm_limbs, imm_core = W.immersion(sit.depth, head_share)
	local soaked = full * (imm_core * area_core + imm_limbs * area_limbs) / (area_core + area_limbs)
	water = math.max(water - (out.cloth_dry or 0) * minutes / 60, 0) + (sit.rain or 0) * minutes / 60
	return math.min(math.max(water, soaked), full)
end

return W
