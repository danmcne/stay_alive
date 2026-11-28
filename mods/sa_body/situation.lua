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

-- Wind, m/s: 1 m/s near sea level in the open, rising with height to 8 m/s;
-- 0.2 m/s without open sky.
function W.wind(y, open_sky)
	if not open_sky then
		return 0.2
	end
	return math.min(1 + math.max(y, 0) / 30, 8)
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
-- body. In water, 1 met, whether swimming or floating: the level at which the
-- immersion checks were made (tools/validate_body.py).
W.MET = {still = 1.3 * 0.8, moving = 3.0 * 0.8, digging = 4.0 * 0.8, water = 1.0}

-- Clothing that holds water: 2 kg of water per clo when soaked (game choice).
W.WATER_PER_CLO = 2000

-- The model's environment from a situation:
--   heat, humidity      biome values at the player
--   y, timeofday        height (nodes) and time of day (0-1)
--   open_sky            whether the sky is open above the player
--   depth               0-4, how high water comes (W.immersion)
--   activity            "still", "moving" or "digging"
--   clo, wet            dry clothing insulation, clo; wetness 0-1
function W.env(sit, head_share)
	local imm_limbs, imm_core = W.immersion(sit.depth, head_share)
	local tdb = W.air(sit.heat, sit.y, sit.timeofday, sit.open_sky)
	return {
		tdb = tdb, tr = tdb,
		v = W.wind(sit.y, sit.open_sky),
		rh = W.rh(sit.humidity),
		met = (sit.depth >= 3) and W.MET.water or W.MET[sit.activity],
		clo = sit.clo,
		wet = sit.wet,
		imm_core = imm_core, imm_limbs = imm_limbs,
		t_water = W.water(sit.heat, sit.y),
	}
end

-- Clothing water after `minutes` of body time: water soaks the parts under it at
-- once; out of the water, clothing dries at the rate the model reports (g/h).
function W.cloth_water(water, sit, out, minutes, area_core, area_limbs, head_share)
	local full = W.WATER_PER_CLO * sit.clo
	local imm_limbs, imm_core = W.immersion(sit.depth, head_share)
	local soaked = full * (imm_core * area_core + imm_limbs * area_limbs) / (area_core + area_limbs)
	water = math.max(water - (out.cloth_dry or 0) * minutes / 60, 0)
	return math.min(math.max(water, soaked), full)
end

return W
