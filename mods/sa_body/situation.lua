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
-- The swing reaches wherever the outside air does: under open sky in full, under
-- cover as far as it is open around (`openness`, the share of directions open to
-- the wind, W.wind), so that a lean-to or a forest has the outside air and an
-- enclosed space, a cave, keeps the mean (game choice). (Until 2026-12-03 any cover
-- kept the mean, standing in for the night sky's radiation, now W.sky.)
function W.mean_air(heat, y)
	return -12 + 0.42 * heat - 0.0065 * math.max(y, 0)
end

function W.air(heat, y, timeofday, openness)
	return W.mean_air(heat, y) + 5 * openness * math.cos(2 * math.pi * (timeofday - 15 / 24))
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

-- Cloud cover, 0-1, from the same noise: clear below 0.6, about three hours in five
-- (game choice; the user, 2026-12-03: most nights clear), thickening to overcast
-- where it rains, and never more than Minetest Game lets the place's humidity
-- carry (W.cloud_max): dry places have thin clouds, if any.
W.CLEAR_BELOW = 0.6
function W.cloud_max(humidity)
	-- As Minetest Game's weather mod scales its cloud density by humidity.
	return math.min(math.max(0.8 + (humidity - 50) / 50 * 0.55, 0.2), 1.0)
end
function W.cover(n, humidity)
	if W.rain(n, humidity, 10) > 0 then
		return 1
	end
	local c = math.min(math.max((n - W.CLEAR_BELOW) / (W.RAIN_FROM - W.CLEAR_BELOW), 0), 1)
	return c * W.cloud_max(humidity)
end

-- The night sky. A body under open sky radiates to it, and the sky is colder than
-- the air: "This effective sky temperature usually lies between 5 and 30 K below
-- the ground level air temperature"; for a cloudless sky, from the dew point Tdp
-- (C) and the hour past midnight t, Tsky = Tair [0.711 + 0.0056 Tdp + 7.3e-5 Tdp^2
-- + 0.013 cos(2 pi t / 24)]^(1/4), kelvin, for dew points of -20 to 30 C
-- (Lienhard and Lienhard, A Heat Transfer Textbook, 6th ed., 2024, eq. 10.59,
-- p. 597). The dew point from the relative humidity by the Magnus formula (WMO
-- constants 17.62, 243.12 C). Clouds radiate about as the air does (game choice):
-- under cover c the sky's T^4 is (1 - c) of the clear sky's and c of the air's.
function W.dew_point(tdb, rh)
	local g = math.log(math.max(rh, 1) / 100) + 17.62 * tdb / (243.12 + tdb)
	return 243.12 * g / (17.62 - g)
end
function W.sky(tdb, rh, timeofday, cover)
	local tdp = math.min(math.max(W.dew_point(tdb, rh), -20), 30)
	local ta = tdb + 273.15
	local clear4 = ta ^ 4 * (0.711 + 0.0056 * tdp + 7.3e-5 * tdp * tdp
		+ 0.013 * math.cos(2 * math.pi * timeofday))
	return ((1 - cover) * clear4 + cover * ta ^ 4) ^ 0.25 - 273.15
end

-- The sky's share of a body's surroundings, by night under open sky: the rest is
-- ground, at the air's temperature. A surface tilted phi from facing up sees the
-- sky over (1 + cos phi)/2 of its view: an upright body (a vertical cylinder),
-- half; lying (a horizontal cylinder on the ground, its underside against it, a
-- sixth of its round not radiating), about 0.6. By day the sun's heat, which the
-- climate leaves out, outweighs the sky's cold, so the sky counts only at night:
-- fully from 18:45 to 05:15, fading in and out over the hour and a half beside
-- (game choice).
W.SKY_SHARE = {standing = 0.5, lying = 0.6}
function W.night(timeofday)
	local s = -math.cos(2 * math.pi * timeofday)  -- -1 at midnight, 1 at noon
	return math.min(math.max((0.2 - s) / 0.4, 0), 1)
end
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
-- The sky, a share f of the surroundings at t_sky, lowers it: tr^4 = (1 - f) ta^4 +
-- f t_sky^4, with the fire's term added.
W.F_P = 0.3
function W.mean_radiant(tdb, irradiance, sky_share, t_sky)
	local ta4 = (tdb + 273.15) ^ 4
	local f = sky_share or 0
	return ((1 - f) * ta4 + f * ((t_sky or tdb) + 273.15) ^ 4 + W.F_P * irradiance / 5.6697e-8) ^ 0.25
		- 273.15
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
-- Out of breath (`winded`: without the stamina a block's climb takes, E.can_jump) you
-- cannot hurry (the user, 2026-12-03: running on at no stamina was a bug).
function W.pace(control, in_water, winded)
	local hurry = control.aux1 and not winded
	if in_water then
		return hurry and 1 or W.SLOW_SWIM
	end
	return (hurry and not control.sneak) and W.RUN or 1
end

-- Heading, on land: walking backward or sideways is slower than forward (the user,
-- 2026-12-03). Young adults chose 1.38 m/s forward and 0.83 m/s backward (Backward
-- walking speed: a novel mobility measure for younger and older adults, Innovation
-- in Aging, 2023, an abstract), and 0.575 m/s sideways (Handford and Srinivasan,
-- Sideways walking: preferred is slow, slow is optimal, and optimal is expensive,
-- Biology Letters, 2014; known from search summaries, not read): 0.6 and 0.4 of
-- forward. Forward or a forward diagonal goes at full speed, a backward diagonal as
-- backward. The cost is by time (W.MET), so a metre backward or sideways costs more:
-- sideways 2.5 times forward, where the same study found over three. Returns the
-- multiplier of Luanti's walking and sneaking speeds.
W.BACKWARD, W.SIDEWAYS = 0.6, 0.4
function W.heading(control)
	if control.up then
		return 1
	end
	if control.down then
		return W.BACKWARD
	end
	if control.left or control.right then
		return W.SIDEWAYS
	end
	return 1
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

-- Clothing that holds water: soaked, 1.5 kg for each clo of its cloth (game choice), so
-- that what is worn holds what its garments hold. `clothing.cloth` is their clo summed
-- (mods/sa_clothing, insulation.lua); clothing given by its insulation alone holds by that.
W.WATER_PER_CLO = 1500
function W.holds(clothing)
	return W.WATER_PER_CLO * (clothing.cloth or clothing.clo)
end

-- The model's environment from a situation:
--   heat, humidity      biome values at the player
--   y, timeofday        height (nodes) and time of day (0-1)
--   open_sky            whether the sky is open above the player
--   exposure            share of the directions around open to the wind, 0-1
--   depth               0-4, how high water comes (W.immersion)
--   activity            "still", "moving", "running", "sneaking", "swimming", "digging" or "lying"
--   pace                swimming, a share of the fast pace (W.pace)
--   r_bed              bedding under a body lying down, m2 K/W (none if absent)
--   clothing            dry insulation, clo: {clo = the whole ensemble, core, limbs}, and
--                       cloth, for the water it holds (W.holds)
--   wet                 wetness of the clothing, 0-1
--   irradiance          radiant heat from fires at the body, W/m2 (none if absent)
--   rain                rain reaching the clothes, g/h (W.rain_on_body; none if absent)
--   cover               cloud cover, 0-1 (W.cover; clear if absent)
-- Besides the model's inputs, tr_fire and tr_sky: the mean radiant temperature
-- with the fire alone and with the sky alone, for the display.
function W.env(sit, head_share)
	local imm_limbs, imm_core = W.immersion(sit.depth, head_share)
	local tdb = W.air(sit.heat, sit.y, sit.timeofday, sit.open_sky and 1 or sit.exposure)
	local lying = sit.activity == "lying" and sit.depth < 3
	local rh = W.rh(sit.humidity)
	local f = sit.open_sky and W.night(sit.timeofday) * W.SKY_SHARE[lying and "lying" or "standing"] or 0
	local t_sky = W.sky(tdb, rh, sit.timeofday, sit.cover or 0)
	return {
		tdb = tdb, tr = W.mean_radiant(tdb, sit.irradiance or 0, f, t_sky),
		tr_fire = W.mean_radiant(tdb, sit.irradiance or 0), tr_sky = W.mean_radiant(tdb, 0, f, t_sky),
		v = W.wind(sit.y, sit.exposure),
		rh = rh,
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
	local full = W.holds(sit.clothing)
	local imm_limbs, imm_core = W.immersion(sit.depth, head_share)
	local soaked = full * (imm_core * area_core + imm_limbs * area_limbs) / (area_core + area_limbs)
	water = math.max(water - (out.cloth_dry or 0) * minutes / 60, 0) + (sit.rain or 0) * minutes / 60
	return math.min(math.max(water, soaked), full)
end

return W
