-- Stay Alive: the body model running for each player.
--
-- Once a real second, each player's situation is read from the world, turned
-- into the model's environment (situation.lua) and the body is advanced by the
-- heat clock: body minutes per game minute (ROADMAP, "Time"). The HUD shows the
-- temperatures and where the heat goes. Failing limbs slow you down; blackout
-- kills you, as it would alone in the cold.

local M, W = sa_body, sa_body.situation
local P = M.P
local HEAD_SHARE = P.area_head_neck / P.area_core

-- Body minutes per game minute for heat. 0.15 makes the harsh reference
-- (soaked, 5 C, 5 m/s wind, 1 clo, standing) last about 12 game hours
-- (ROADMAP, 1c). A setting, for testing.
local function heat_clock()
	return tonumber(minetest.settings:get("stay_alive_heat_clock")) or 0.15
end

-- Everyday clothes until the starting conditions exist: trousers and a
-- long-sleeved shirt, 0.61 clo (ASHRAE Standard 55, typical ensembles).
local CLO = 0.61

local bodies = {}  -- by player name: {state, water, hud, out}

local function save(player, b)
	player:get_meta():set_string("sa_body", minetest.serialize({
		state = b.state, water = b.water}))
end

local function fresh()
	return {state = M.neutral_state(), water = 0}
end

local function load(player)
	local data = minetest.deserialize(player:get_meta():get_string("sa_body"))
	if type(data) == "table" and type(data.state) == "table" then
		return {state = data.state, water = data.water or 0}
	end
	return fresh()
end

-- How high water comes up the body: sample points at the knees, waist, neck
-- and head (heights above the feet, nodes).
local DEPTHS = {0.3, 0.9, 1.3, 1.6}
local function water_depth(pos)
	local depth = 0
	for i, h in ipairs(DEPTHS) do
		local node = minetest.get_node(vector.offset(pos, 0, h, 0))
		local def = minetest.registered_nodes[node.name]
		if def and (def.groups.water or 0) > 0 then
			depth = i
		end
	end
	return depth
end

local function situation(player, b)
	local pos = player:get_pos()
	local head = vector.round(vector.offset(pos, 0, 1.6, 0))
	local light = minetest.get_natural_light(head, 0.5)
	local vel = player:get_velocity()
	local control = player:get_player_control()
	local full = W.WATER_PER_CLO * CLO
	return {
		heat = minetest.get_heat(pos) or 50,
		humidity = minetest.get_humidity(pos) or 50,
		y = pos.y,
		timeofday = minetest.get_timeofday(),
		open_sky = light == nil or light >= 15,
		depth = water_depth(pos),
		activity = control.dig and "digging"
			or (vel.x * vel.x + vel.z * vel.z > 0.25) and "moving" or "still",
		clo = CLO,
		wet = full > 0 and b.water / full or 0,
	}
end

-- Movement as the limbs cool: full above 32 C, falling to a quarter at 28 C,
-- where the limbs fail (game choice between the two).
local function limb_factor(t_limbs)
	return math.min(math.max((t_limbs - 28) / (32 - 28), 0.25), 1)
end

local STAGE = {[0] = "", "mild hypothermia", "moderate hypothermia", "severe hypothermia",
	"severe hypothermia"}

local function hud_text(sit, env, out, b)
	local wet = sit.wet
	local clothes = wet > 0.66 and "soaked" or wet > 0.2 and "wet" or wet > 0.02 and "damp" or "dry"
	local lines = {}
	local where = ("Air %.0f °C, wind %.0f m/s"):format(env.tdb, env.v)
	if sit.depth > 0 then
		where = where .. (", in water at %.0f °C"):format(env.t_water)
	end
	lines[1] = where .. ". Clothes " .. clothes .. "."
	local state = ("Core %.1f °C, limbs %.1f °C, skin %.0f °C"):format(out.t_core, out.t_limbs, out.t_skin)
	local notes = {}
	if STAGE[out.stage] ~= "" then notes[#notes + 1] = STAGE[out.stage] end
	if out.limbs_fail then
		notes[#notes + 1] = "limbs failing"
	elseif out.t_limbs < 32 then
		notes[#notes + 1] = "limbs stiff with cold"
	end
	if out.shivering > 20 then notes[#notes + 1] = "shivering" end
	if #notes > 0 then state = state .. ": " .. table.concat(notes, ", ") end
	lines[2] = state
	local causes = {
		{"water", out.q_water}, {"air", out.q_conv + out.q_rad}, {"wet clothes", out.q_wet},
		{"evaporation", out.e_skin}, {"breath", out.q_resp}, {"ground", out.q_ground},
	}
	table.sort(causes, function(a, c) return a[2] > c[2] end)
	local lost, parts = 0, {}
	for _, c in ipairs(causes) do
		lost = lost + c[2]
		if math.abs(c[2]) >= 5 then
			parts[#parts + 1] = ("%s %.0f"):format(c[1], c[2])
		end
	end
	local made = out.metabolic + out.shivering
	lines[3] = ("Losing %.0f W (%s); making %.0f W%s"):format(lost, table.concat(parts, ", "), made,
		out.shivering > 5 and (" (shivering %.0f)"):format(out.shivering) or "")
	return table.concat(lines, "\n")
end

local function apply_effects(player, out)
	local f = limb_factor(out.t_limbs)
	player:set_physics_override({speed = f, jump = f, speed_climb = f})
	if out.blackout and player:get_hp() > 0 then
		minetest.chat_send_player(player:get_player_name(),
			"You lost consciousness from the cold.")
		player:set_hp(0, {type = "set_hp", cause = "sa_body:cold"})
	end
end

local function step_player(player, real_seconds)
	local name = player:get_player_name()
	local b = bodies[name]
	if not b or player:get_hp() <= 0 then
		return
	end
	local game_minutes = real_seconds * (tonumber(minetest.settings:get("time_speed")) or 72) / 60
	local body_minutes = game_minutes * heat_clock()
	local sit = situation(player, b)
	local env = W.env(sit, HEAD_SHARE)
	local _, out = M.step(b.state, env, body_minutes)
	b.water = W.cloth_water(b.water, sit, out, body_minutes, P.area_core, P.area_limbs, HEAD_SHARE)
	b.out = out
	player:hud_change(b.hud, "text", hud_text(sit, env, out, b))
	apply_effects(player, out)
end

local function join_player(player)
	local b = load(player)
	b.hud = player:hud_add({
		type = "text",
		position = {x = 0.99, y = 0.02},
		alignment = {x = -1, y = 1},
		offset = {x = 0, y = 0},
		number = 0xFFFFFF,
		text = "",
	})
	bodies[player:get_player_name()] = b
end
minetest.register_on_joinplayer(join_player)

-- For mods/sa_check, which runs these with a stand-in player.
M.join_player, M.step_player = join_player, step_player

minetest.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	if bodies[name] then
		save(player, bodies[name])
	end
	bodies[name] = nil
end)

minetest.register_on_respawnplayer(function(player)
	local b = bodies[player:get_player_name()]
	if b then
		local fb = fresh()
		b.state, b.water = fb.state, fb.water
		player:set_physics_override({speed = 1, jump = 1, speed_climb = 1})
		save(player, b)
	end
end)

minetest.register_on_shutdown(function()
	for _, player in ipairs(minetest.get_connected_players()) do
		local b = bodies[player:get_player_name()]
		if b then
			save(player, b)
		end
	end
end)

local timer, since_save = 0, 0
minetest.register_globalstep(function(dtime)
	timer = timer + dtime
	if timer < 1 then
		return
	end
	since_save = since_save + timer
	for _, player in ipairs(minetest.get_connected_players()) do
		step_player(player, timer)
		if since_save >= 10 then
			local b = bodies[player:get_player_name()]
			if b then save(player, b) end
		end
	end
	if since_save >= 10 then
		since_save = 0
	end
	timer = 0
end)
