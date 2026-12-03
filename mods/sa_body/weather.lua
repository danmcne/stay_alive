-- Stay Alive: rain and snow, from Minetest Game's clouds.
--
-- Minetest Game's weather mod sets each player's clouds every eight seconds
-- from `weather.get(player)`, which a game may replace. Here it is wrapped: the
-- cloud noise it used is recovered from the density it returns, and when the
-- noise is high it rains (situation.lua, W.rain). The sky darkens, rain or snow
-- falls around the player, and sa_body reads the rain at each player from
-- `M.weather`. The same noise gives the cloud cover (W.cover), which the clouds
-- drawn show, and which keeps a body from radiating to the cold night sky (W.sky).
-- If Minetest Game's weather is off, there is no rain, and the sky is clear.

local M, W = sa_body, sa_body.situation

M.weather = {}  -- by player name: {mm_h, snow, cover, last (game time it last rained there)}

-- Rain at a place: rain is computed at players, so a place takes the weather of
-- a player within 64 nodes (nil if none: far from everyone, things are left dry).
function M.rain_near(pos)
	for _, player in ipairs(minetest.get_connected_players()) do
		if vector.distance(player:get_pos(), pos) < 64 then
			return M.weather[player:get_player_name()]
		end
	end
end

local CYCLE = 8.5  -- a little longer than Minetest Game's update, so rain never gaps

local function fall(player, mm_h, snow)
	local amount = math.ceil((snow and 30 or 60) * mm_h)
	minetest.add_particlespawner({
		amount = amount,
		time = CYCLE,
		minpos = {x = -8, y = 6, z = -8},
		maxpos = {x = 8, y = 10, z = 8},
		minvel = {x = 0, y = snow and -1.5 or -10, z = 0},
		maxvel = {x = snow and 0.3 or 0, y = snow and -1 or -12, z = snow and 0.3 or 0},
		minexptime = snow and 6 or 1,
		maxexptime = snow and 8 or 1.4,
		minsize = snow and 1 or 2,
		maxsize = snow and 1.5 or 3,
		collisiondetection = true,
		collision_removal = true,
		vertical = not snow,
		texture = snow and "sa_body_snow.png" or "sa_body_rain.png",
		attached = player,
		playername = player:get_player_name(),
	})
end

local base_get = weather.get
function weather.get(player)
	local params = base_get(player)
	local pos = player:get_pos()
	local humid = minetest.get_humidity(pos) or 50
	local density = params.clouds and params.clouds.density or 0
	local tdb = W.air(minetest.get_heat(pos) or 50, pos.y, minetest.get_timeofday(), 1)
	local n = density / W.cloud_max(humid)
	local mm_h, snow = W.rain(n, humid, tdb)
	local cover = W.cover(n, humid)
	local old = M.weather[player:get_player_name()]
	M.weather[player:get_player_name()] = {mm_h = mm_h, snow = snow, cover = cover,
		last = (mm_h > 0 and not snow) and minetest.get_gametime() or old and old.last}
	if mm_h > 0 then
		params.clouds.density = 1
		params.clouds.color = "#8c9097e6"
		params.lighting = params.lighting or {}
		params.lighting.shadows = {intensity = 0.1}
		fall(player, mm_h, snow)
	elseif params.clouds then
		params.clouds.density = cover
		params.clouds.color = "#fff0f0e5"  -- Luanti's default
		if params.lighting and params.lighting.shadows then
			params.lighting.shadows.intensity = 0.7 * (1 - cover)  -- as Minetest Game's
		end
	end
	return params
end

minetest.register_on_leaveplayer(function(player)
	M.weather[player:get_player_name()] = nil
end)
