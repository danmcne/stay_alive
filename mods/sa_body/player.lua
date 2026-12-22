-- Stay Alive: the body model running for each player.
--
-- Once a real second, each player's situation is read from the world, turned
-- into the model's environment (situation.lua) and the body is advanced by the
-- heat clock: body minutes per game minute (ROADMAP, "Time"); stamina and the
-- reserve (effort.lua) follow on their own clocks. The HUD shows the
-- temperatures, where the heat goes, and stamina and reserve. Failing limbs and
-- tiredness slow you down, and without stamina you cannot jump; the Special key
-- hurries (a run, a fast swim; W.pace); out of your depth,
-- without stamina or with failing limbs you sink and drown; blackout kills you, as
-- it would alone in the cold.

local M, W, E, F, I = sa_body, sa_body.situation, sa_body.effort, sa_body.fluids, sa_body.illness
local P = M.P
local HEAD_SHARE = P.area_head_neck / P.area_core

-- Body minutes per game minute for heat. 0.21 brings blackout in the harsh
-- reference (soaked, 5 C, 5 m/s wind, 1 clo, standing) at about 9.5 game hours, 16
-- real minutes: three hours in the cold, on a scale through air and water (ROADMAP,
-- "Time"). A setting, for testing.
local function heat_clock()
	return tonumber(minetest.settings:get("stay_alive_heat_clock")) or 0.21
end

-- Body minutes per game minute for the reserve: 1, so that walking on the level
-- through the daylight half of a game day leaves you tired (ROADMAP, 2b).
local function energy_clock()
	return tonumber(minetest.settings:get("stay_alive_energy_clock")) or 1
end

-- A body runs only during a life, which begins with the clothes it is dressed in
-- (M.begin_life, called by mods/sa_start); until then `clothing` is nil.
local bodies = {}  -- by player name: {state, water (in the clothes), effort, fluids, ill, clothing, hud, out}

local function save(player, b)
	player:get_meta():set_string("sa_body", minetest.serialize({
		state = b.state, water = b.water, effort = b.effort, fluids = b.fluids, ill = b.ill, clothing = b.clothing}))
end

local function fresh()
	return {state = M.neutral_state(), water = 0, effort = E.fresh(), fluids = F.fresh(), ill = I.fresh()}
end

local function load(player)
	local data = minetest.deserialize(player:get_meta():get_string("sa_body"))
	if type(data) == "table" and type(data.state) == "table" then
		local e = data.effort
		if type(e) ~= "table" or type(e.stamina) ~= "number" or type(e.reserve) ~= "number" then
			e = E.fresh()
		end
		if type(e.fat) ~= "number" then  -- a life from before there was food: well fed
			local f = E.fresh()
			e.fat, e.gut, e.gut_kg = f.fat, f.gut, f.gut_kg
		end
		local f = data.fluids
		if type(f) ~= "table" or type(f.deficit) ~= "number" or type(f.stomach) ~= "number" then
			f = F.fresh()
		end
		local ill = I.migrate(data.ill)  -- a life from before illness is well; from before kinds, an infection
		return {state = data.state, water = data.water or 0, effort = e, fluids = f, ill = ill, clothing = data.clothing}
	end
	return fresh()
end

local function watery(p)
	local def = minetest.registered_nodes[minetest.get_node(p).name]
	return def and (def.groups.water or 0) > 0
end

-- How high water comes up the body: sample points at the knees, waist, neck
-- and head (heights above the feet, nodes).
local DEPTHS = {0.3, 0.9, 1.3, 1.6}
local function water_depth(pos)
	local depth = 0
	for i, h in ipairs(DEPTHS) do
		if watery(vector.offset(pos, 0, h, 0)) then
			depth = i
		end
	end
	return depth
end

-- Out of your depth: the water where you are is two nodes deep or more, over your
-- head if you stood on the bottom (in one node of it you stand waist deep). There
-- you swim, or keep your head up with the jump key. Holding the jump key, Luanti
-- lifts a swimmer until the feet are near the surface, and lets them bob above it
-- (src/client/localplayer.cpp), so the water is looked for at the feet or just
-- under them, not up the body.
local function out_of_depth(pos)
	local p = vector.round(pos)
	if not watery(p) then
		p.y = p.y - 1
	end
	return watery(p) and (watery(vector.offset(p, 0, -1, 0)) or watery(vector.offset(p, 0, 1, 0)))
end

-- Climbing, measured at every server step: height gained and lost, and distance
-- covered on the level; not moves of more than 4 nodes in one step (teleports).
-- In water to the waist or deeper, or out of your depth, moving costs as swimming
-- does (E.swim, at the pace the keys set: W.pace) and rising as climbing does, a
-- push up to keep your head above water costing what a jump does on land (the user,
-- 2026-12-02); as effort only, since in water the body's heat goes into the water
-- (situation.lua). Sinking is free. Running on land costs by the metre as well
-- (E.run), the slope's climb or descent besides.
local tracks = {}  -- by player name: {pos, up, down, level, run, work, swim, water}

local function track(player)
	local name, pos = player:get_player_name(), player:get_pos()
	local t = tracks[name]
	if not t then
		tracks[name] = {pos = pos, up = 0, down = 0, level = 0, run = 0, work = 0, swim = 0}
		return
	end
	t.water = out_of_depth(pos) or water_depth(pos) >= 2
	local d = vector.subtract(pos, t.pos)
	t.pos = pos
	if vector.length(d) > 4 then
		return
	end
	local level = math.sqrt(d.x * d.x + d.z * d.z)
	t.level = t.level + level
	local b = bodies[name]
	local control, winded = player:get_player_control(), b ~= nil and not E.can_jump(b.effort)
	if t.water then
		t.swim = t.swim + E.swim(level, W.pace(control, true, winded))
			+ E.climb(math.max(d.y, 0), 0)
		return
	end
	if W.pace(control, false, winded) > 1 then
		t.run = t.run + level
	end
	if d.y > 0 then
		t.up = t.up + d.y
	else
		t.down = t.down - d.y
	end
end

-- Energy of the climbing, running and hard work done in a moment (M.exert) since
-- the last call, J, and of moving in water (effort only). Descent counts as walking
-- downhill up to a 45 degree slope; anything steeper is falling.
local function take_events(name)
	local t = tracks[name]
	if not t then
		return 0, 0
	end
	local j, swim = E.climb(t.up, math.min(t.down, t.level)) + E.run(t.run) + t.work, t.swim
	t.up, t.down, t.level, t.run, t.work, t.swim = 0, 0, 0, 0, 0, 0
	return j, swim
end

-- Hard work done in a moment (a stroke of a fire drill): `joules` of metabolism,
-- counted once in each stock, as climbing is. Returns false, and does nothing, if
-- the player has not the stamina left for it.
function M.exert(player, joules)
	local name = player:get_player_name()
	local b = bodies[name]
	if not b or not b.clothing then
		return true
	end
	local t = tracks[name]
	if not t then
		t = {pos = player:get_pos(), up = 0, down = 0, level = 0, run = 0, work = 0, swim = 0}
		tracks[name] = t
	end
	if b.effort.stamina - t.work < joules then
		return false
	end
	t.work = t.work + joules
	return true
end

-- Hard work with the arms (the user, 2026-12-03: "arm work (digging, chopping,
-- grinding, getting boulders, etc)" should count against energy and stamina;
-- gathering grass or leaves can cost less, picking up stones almost nothing).
-- Holding the dig key counts as digging, 4 METs (situation.lua), on the reserve's
-- clock: below the body's critical power, so stamina came back as you dug. But the
-- game's pace is beyond any measured, a block of wood or earth in a second or two,
-- and the fastest axe work the Compendium of Physical Activities lists, 51 blows a
-- minute with a 1.25 kg axe, is 17.5 METs (code 11250, "extremely vigorous effort";
-- Ainsworth et al. 2011, as tabled at pacompendium.com). So hard work costs the
-- difference besides, for as long as the dig takes, as momentary work (M.exert),
-- counted once in each stock: steady, it empties stamina from full in about two
-- minutes; the reserve, on its own clock, hardly notices. Out of breath, the dig
-- does nothing. Hard work is a dig of wood (choppy), earth, sand, gravel or snow
-- (crumbly), or rock, ice, frozen ground or a boulder (cracky), and grinding
-- (sa_craft); not leaves, grass or plants, nor what comes up at a touch or in the
-- free hand (groups dig_immediate, free_hand).
M.HARD_MET = 17.5 * 0.8
function M.hard_work(seconds)
	return (M.HARD_MET - W.MET.digging) * E.MET_W * seconds
end

-- The hard work of `digger` digging `node` now, J (0 if it is not hard work).
function M.dig_work(node, digger)
	local def = minetest.registered_nodes[node.name]
	local function g(group)
		return def and def.groups[group] or 0
	end
	if not def or g("dig_immediate") > 0 or g("free_hand") > 0
			or g("choppy") + g("crumbly") + g("cracky") == 0 then
		return 0
	end
	local stack = digger:get_wielded_item()
	local dp = minetest.get_dig_params(def.groups, stack:get_tool_capabilities(), stack:get_wear())
	if not dp.diggable then  -- the hand digs what the tool cannot
		local inv = digger.get_inventory and digger:get_inventory()
		local hand = inv and inv:get_stack("hand", 1) or ItemStack("")
		dp = minetest.get_dig_params(def.groups, (hand:is_empty() and ItemStack("") or hand):get_tool_capabilities())
	end
	return dp.diggable and M.hard_work(dp.time) or 0
end

local node_dig = minetest.node_dig
function minetest.node_dig(pos, node, digger)
	if digger and digger:is_player() then
		local joules = M.dig_work(node, digger)
		if joules > 0 and not M.exert(digger, joules) then
			minetest.chat_send_player(digger:get_player_name(), "You are too out of breath. Rest a moment.")
			return false
		end
	end
	return node_dig(pos, node, digger)
end

-- Radiant heat reaching the body from burning things nearby (nodes in group
-- `radiant`; `_radiant_w` is the power they radiate), W/m2: each a point source,
-- falling off with the square of the distance, unless a solid node is in the way.
local REACH = 6
local function clear_between(from, to)
	for hit in Raycast(from, to, false, false) do
		if hit.type == "node" and not vector.equals(hit.under, to) then
			local def = minetest.registered_nodes[minetest.get_node(hit.under).name]
			if def and def.walkable then
				return false
			end
		end
	end
	return true
end

local function solid(p)
	local def = minetest.registered_nodes[minetest.get_node(p).name]
	return def and def.walkable
end

-- Walls give part of a fire's heat back: a reflector wall beyond the fire (FM
-- 21-76, p. 46), and a rock or bank at your back ("The heat is reflected to the
-- rock or bank and back onto you while you sleep. You have heat from two sides",
-- Fears, The Scouting Guide to Survival, 2018, sec. 54). Wood, rock and earth
-- reflect little (emittance 0.8-0.95; Lienhard, A Heat Transfer Textbook, 6th ed.,
-- Table 10.1, p. 546) but warm and radiate: once warm, a wall gives back about half
-- of the fire's radiation falling on it (its extra emission against convection of
-- 5-10 W/m2 K: 0.35-0.65 of it; game choice 0.5; the hours a thick wall takes to
-- warm through are not counted), spread evenly over its face. Every face of a solid
-- block counts that is open to the air, lit by the fire and in sight of the body,
-- among the blocks around the fire and around the body (the user, 2026-12-02: a
-- wall behind the fire, one at your back, a roof, walls at the head and feet);
-- not faces that look up: the ground is everywhere, and its share of a fire's
-- heat is taken as part of the fire's own radiation.
local GIVE = 0.5
-- The solid angle of a block's face (a 1 m square) seen from r away on its axis;
-- off the axis it is taken times the cosine (first term).
local function face_angle(r)
	local a = 0.5 / r
	return 4 * math.asin(a * a / (1 + a * a))
end
-- What the face of block q that looks along the unit vector n gives back to the
-- body of the fire at p radiating w watts, W/m2.
local function given_back(body, p, w, q, n)
	local f = vector.add(q, vector.multiply(n, 0.5))
	local to_fire, to_body = vector.subtract(p, f), vector.subtract(body, f)
	local d, r = vector.length(to_fire), vector.length(to_body)
	local cos_in, cos_out = vector.dot(to_fire, n) / d, vector.dot(to_body, n) / r
	if cos_in <= 0 or cos_out <= 0 or solid(vector.add(q, n)) then
		return 0
	end
	local front = vector.add(f, vector.multiply(n, 0.05))
	if not (clear_between(front, p) and clear_between(body, front)) then
		return 0
	end
	local taken = w * face_angle(d) * cos_in / (4 * math.pi)
	return GIVE * taken * face_angle(r) * cos_out / math.pi
end

local FACES = {vector.new(1, 0, 0), vector.new(-1, 0, 0), vector.new(0, 0, 1), vector.new(0, 0, -1),
	vector.new(0, -1, 0)}  -- not up
-- The solid blocks from minp to maxp, into `into`, by position hash.
local function solids(minp, maxp, into)
	for x = minp.x, maxp.x do
		for y = minp.y, maxp.y do
			for z = minp.z, maxp.z do
				local q = vector.new(x, y, z)
				if solid(q) then
					into[minetest.hash_node_position(q)] = q
				end
			end
		end
	end
	return into
end

-- The body is taken as a point: standing, at its middle; lying, just above where
-- it lies (game choices). The blocks around it: two squares each way, and from
-- its feet up three.
function M.irradiance(pos, lying)
	local body = vector.offset(pos, 0, lying and 0.15 or 0.9, 0)
	local r = vector.new(REACH, REACH, REACH)
	local fires = minetest.find_nodes_in_area(vector.subtract(body, r), vector.add(body, r), {"group:radiant"})
	if #fires == 0 then
		return 0
	end
	local at = vector.round(pos)
	local near = solids(vector.offset(at, -2, 0, -2), vector.offset(at, 2, 3, 2), {})
	local e = 0
	for _, p in ipairs(fires) do
		local w = minetest.registered_nodes[minetest.get_node(p).name]._radiant_w or 0
		local d = math.max(vector.distance(body, p), 0.5)
		if d <= REACH then
			if clear_between(body, p) then
				e = e + w / (4 * math.pi * d * d)
			end
			local walls = solids(vector.offset(p, -1, -1, -1), vector.offset(p, 1, 1, 1), table.copy(near))
			for _, q in pairs(walls) do
				for _, n in ipairs(FACES) do
					e = e + given_back(body, p, w, q, n)
				end
			end
		end
	end
	return e
end

-- Exposure to the wind: rays from the body in the four directions, at the two
-- heights it fills (the lower only when lying), each blocked by a solid node,
-- leaves included, within three nodes. Returns the share not blocked.
local DIRS = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
function M.exposure(pos, lying)
	local open, n = 0, 0
	for _, h in ipairs(lying and {0.5} or {0.5, 1.5}) do
		for _, d in ipairs(DIRS) do
			n = n + 1
			local blocked = false
			for r = 1, 3 do
				local def = minetest.registered_nodes[minetest.get_node(
					vector.round(vector.offset(pos, d[1] * r, h, d[2] * r))).name]
				if def and def.walkable then
					blocked = true
					break
				end
			end
			if not blocked then
				open = open + 1
			end
		end
	end
	return open / n
end

-- Lying down to rest (the user, 2026-11-29: rest is lying down), on bedding of
-- insulation r_bed (m2 K/W) or on the bare ground (0), at pos (the surface the
-- body lies on), facing yaw (default: where the player looks), so lying back
-- with the head behind, as Minetest Game's beds lay a body; a move or a jump gets
-- you up. The body is attached to an unseen spot, as Exile's beds do
-- (mods/bed_rest), so that the engine neither moves it (while attached, the
-- client takes the player's position from the spot) nor turns it with the
-- camera. The spot must be drawn, and turn: like Exile's, it is an upright sprite
-- with a clear texture (an invisible entity has nothing for the body to hang
-- from, and a sprite does not turn). Minetest Game's "lay" animation lowers the
-- eyes; lying, its body runs from 0.89 m before its anchor to 0.84 m behind,
-- head behind, back at the anchor's height (measured from character.b3d).
minetest.register_entity("sa_body:lying_spot", {
	initial_properties = {visual = "upright_sprite", textures = {"sa_body_blank.png"},
		physical = false, pointable = false, static_save = false},
	on_step = function(self)
		if #self.object:get_children() == 0 then
			self.object:remove()
		end
	end,
})

function M.lie(player, pos, r_bed, yaw)
	local name = player:get_player_name()
	local b = bodies[name]
	if not b or not b.clothing or b.lying or player:get_hp() <= 0 then
		return false
	end
	local spot = minetest.add_entity(pos, "sa_body:lying_spot")
	if not spot then
		return false
	end
	spot:set_yaw(yaw or player:get_look_horizontal())
	b.lying = {r_bed = r_bed}
	player:set_attach(spot, "", vector.zero(), vector.zero())
	player_api.player_attached[name] = true
	player_api.set_animation(player, "lay", 0)
	return true
end

function M.get_up(player)
	local name = player:get_player_name()
	local b = bodies[name]
	if not b or not b.lying then
		return
	end
	b.lying = nil
	player:set_detach()  -- the spot then goes (its on_step)
	player_api.player_attached[name] = false
	player_api.set_animation(player, "stand", 30)
end

-- How soaked the clothes are, 0 (dry) to 1.
local function cloth_wet(b)
	local full = W.WATER_PER_CLO * b.clothing.clo
	return full > 0 and b.water / full or 0
end

-- How soaked a player's clothes are, 0 to 1 (the display calls them wet above a
-- fifth); 0 outside a life.
function M.clothes_wet(player)
	local b = bodies[player:get_player_name()]
	return (b and b.clothing) and cloth_wet(b) or 0
end

-- Whether the sky is open above a body at pos (its feet, or the surface it lies
-- on): sunlight undimmed 1.6 m up.
function M.open_sky(pos)
	local light = minetest.get_natural_light(vector.round(vector.offset(pos, 0, 1.6, 0)), 0.5)
	return light == nil or light >= 15
end

local function situation(player, b)
	local pos = player:get_pos()
	local vel = player:get_velocity()
	local control = player:get_player_control()
	local winded = not E.can_jump(b.effort)
	local open_sky = M.open_sky(pos)
	local exposure = M.exposure(pos, b.lying ~= nil)
	local wx = M.weather and M.weather[player:get_player_name()] or {mm_h = 0}
	-- Out of your depth, the body is in the water to the neck, however high Luanti
	-- floats it.
	local deep = out_of_depth(pos)
	local depth = deep and math.max(water_depth(pos), 3) or water_depth(pos)
	return {
		heat = minetest.get_heat(pos) or 50,
		humidity = minetest.get_humidity(pos) or 50,
		y = pos.y,
		timeofday = minetest.get_timeofday(),
		open_sky = open_sky,
		depth = depth,
		deep = deep,
		exposure = exposure,
		rain_mm = wx.mm_h, snow = wx.snow, cover = wx.cover,
		rain = (open_sky and not wx.snow) and W.rain_on_body(wx.mm_h, W.wind(pos.y, exposure),
			b.lying ~= nil, b.clothing.shell) or 0,
		activity = b.lying and "lying" or control.dig and "digging"
			or (vel.x * vel.x + vel.z * vel.z > 0.25) and ((deep or depth >= 2) and "swimming"
				or control.sneak and "sneaking" or W.pace(control, false, winded) > 1 and "running" or "moving")
			or "still",
		pace = W.pace(control, true, winded),
		r_bed = b.lying and b.lying.r_bed,
		clothing = b.clothing,
		wet = cloth_wet(b),
		irradiance = M.irradiance(pos, b.lying ~= nil),
	}
end

-- Movement as the limbs cool: full above 32 C, falling to a quarter at 28 C,
-- where the limbs fail (game choice between the two).
local function limb_factor(t_limbs)
	return math.min(math.max((t_limbs - 28) / (32 - 28), 0.25), 1)
end

local STAGE = {[0] = "", "mild hypothermia", "moderate hypothermia", "severe hypothermia",
	"severe hypothermia"}

-- Heat weakens ("weakness, dizziness", heat exhaustion, FM 3-05.70, 13-37): full speed
-- up to 39 C, half at heatstroke (game choices).
local function heat_factor(t_core)
	return math.min(math.max(1 - 0.5 * (t_core - 39) / (40.5 - 39), 0.5), 1)
end

local HOT = {"overheating", "heat exhaustion: weak and dizzy", "heatstroke"}
-- Water leaving by skin and breath, g/h: in a jumper and jeans some 30 standing at 20 C,
-- 105 walking at 10 C and 210 at 20 C; in the winter kit, walking, over 140 whatever the
-- air, hours before it is too hot (the model). Above these the body is seen to sweat
-- (game choices).
local SWEATING, SWEATING_HARD = 120, 230

-- What the body feels, in words: warmth and illness (the display's second line).
local function body_signs(out, b)
	local notes = {}
	if STAGE[out.stage] ~= "" then notes[#notes + 1] = STAGE[out.stage] end
	if out.limbs_fail then
		notes[#notes + 1] = "limbs failing"
	elseif out.t_limbs < 32 then
		notes[#notes + 1] = "limbs stiff with cold"
	end
	if out.shivering > E.SHIVERING then notes[#notes + 1] = "shivering" end  -- and not resting
	notes[#notes + 1] = HOT[out.hot]
	notes[#notes + 1] = out.water_loss > SWEATING_HARD and "sweating hard"
		or out.water_loss > SWEATING and "sweating" or nil
	notes[#notes + 1] = b.ill and I.note(b.ill) or nil
	return notes
end

-- And effort, food and water (the last line).
local function effort_signs(e, fl)
	local tired = {}
	if not E.can_jump(e) then
		tired[#tired + 1] = "out of breath"
	end
	if E.tired(e) then
		tired[#tired + 1] = "tired"
	end
	if e.fat <= 0 then
		tired[#tired + 1] = "starving"
	end
	tired[#tired + 1] = fl and F.note(fl) or nil
	return tired
end

local function clothes_word(wet)
	return wet > 0.66 and "soaked" or wet > 0.2 and "wet" or wet > 0.02 and "damp" or "dry"
end

local function hud_text(sit, env, out, b, e)
	local clothes = clothes_word(sit.wet)
	local lines = {}
	local where = ("Air %.0f °C, wind %.0f m/s"):format(env.tdb, env.v)
	if sit.depth > 0 then
		where = where .. (", in water at %.0f °C"):format(env.t_water)
	end
	if (sit.rain_mm or 0) > 0 then
		where = where .. (sit.snow and ", snow" or (", %s rain"):format(W.rain_class(sit.rain_mm)))
			.. (sit.open_sky and "" or " (under cover)")
	end
	if sit.open_sky and W.night(sit.timeofday) > 0 and (sit.rain_mm or 0) == 0 then
		local c = sit.cover or 0
		where = where .. (c < 0.2 and ", clear sky" or c < 0.8 and ", some cloud" or ", overcast")
	end
	lines[1] = where .. ". Clothes " .. clothes .. "."
	local state = ("Core %.1f °C, limbs %.1f °C, skin %.0f °C"):format(out.t_core, out.t_limbs, out.t_skin)
	local notes = body_signs(out, b)
	if #notes > 0 then state = state .. ": " .. table.concat(notes, ", ") end
	lines[2] = state
	-- A fire's heat and the night sky's cold are in the radiation term; shown apart:
	-- the air as if all around were at its temperature, the sky as a loss, the fire as
	-- the heat it puts on you.
	local fire = out.g_radiant * (env.tr_fire - env.tdb)
	local sky = out.g_radiant * (env.tdb - env.tr_sky)
	local causes = {
		{"water", out.q_water}, {"air", out.q_conv + out.q_rad + out.q_radiant}, {"sky", sky},
		{"wet clothes", out.q_wet},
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
	lines[3] = ("Net %+.0f W: losing %.0f W (%s); making %.0f W%s%s"):format(out.storage, lost,
		table.concat(parts, ", "), made,
		out.shivering > 5 and (" (shivering %.0f)"):format(out.shivering) or "",
		fire >= 5 and ("; fire +%.0f W"):format(fire) or "")
	local effort = ("Stamina %.0f%%, reserve %.0f kcal, fat %.0f kcal"):format(100 * e.stamina / E.W0,
		e.reserve / 4184, e.fat / 4184)
	if e.gut > 0 then
		effort = effort .. (" (%.0f kcal eaten, digesting)"):format(e.gut / 4184)
	end
	local fl = b.fluids
	local tired = effort_signs(e, fl)
	if fl and fl.deficit >= 0.05 then
		effort = effort .. (", %.1f L of water short"):format(fl.deficit)
	end
	if #tired > 0 then effort = effort .. ": " .. table.concat(tired, ", ") end
	lines[4] = effort
	return table.concat(lines, "\n")
end

-- Cold limbs and tiredness slow you, and so does water to the neck. You can climb
-- (jump) a block with the stamina for it, unless your limbs have failed or you are too
-- short of water to walk; slowed or not, a jump is a whole one (the user, 2026-12-09:
-- cold, tired, in a cave, "I can't clamber/jump over a 1 meter block to get out": the
-- jump was scaled as the speed was, and so rose a few centimetres). Out of your depth
-- the jump key keeps your head up, and without stamina or with failing limbs it cannot
-- (the user, 2026-12-01): you sink, and Luanti's breath and drowning do the rest.
-- A jump is lower than Luanti's, only as high as clambering onto a block needs (the
-- user, 2026-12-09: "decrease the jump height, but only to the point that the
-- character can still clamber over 1 meter heights"). Luanti 5.10 lifts a jump at
-- movement_speed_jump (6.5 nodes/s) times the factor, against twice movement_gravity
-- (9.81: "HACK the factor 2 for gravity is arbitrary", src/client/clientenvironment.cpp),
-- so its jump rises 6.5^2 / 39.24 = 1.08 m, times the factor squared; and a player in
-- the air steps up 0.2 m (src/client/localplayer.cpp), so the feet need reach only 0.8
-- m to get onto a block. At JUMP = 0.92 a jump rises 0.91 m (game choice: a margin of a
-- tenth of a metre).
M.JUMP = 0.92

-- Returns the speed and jump factors, and whether you sink.
function M.movement(out, e, lying, wading, deep, fluids)
	fluids = fluids or F.fresh()
	local sinking = deep and (out.limbs_fail or not E.can_jump(e))
	local f = (lying or sinking) and 0
		or limb_factor(out.t_limbs) * heat_factor(out.t_core) * E.speed(e) * F.speed(fluids) * (wading and W.SWIM_SPEED or 1)
	local climb = f > 0 and not out.limbs_fail and E.can_jump(e) and F.can_jump(fluids)
	return f, climb and M.JUMP or 0, sinking
end

local function apply_effects(player, out, e, lying, wading, deep, fluids)
	local f, jump, sinking = M.movement(out, e, lying, wading, deep, fluids)
	fluids = fluids or F.fresh()
	player:set_physics_override({speed = f, jump = jump})
	if out.blackout and player:get_hp() > 0 then
		minetest.chat_send_player(player:get_player_name(),
			"You lost consciousness from the cold.")
		player:set_hp(0, {type = "set_hp", cause = "sa_body:cold"})
	elseif out.hot >= 3 and player:get_hp() > 0 then
		minetest.chat_send_player(player:get_player_name(), "You collapsed with heatstroke.")
		player:set_hp(0, {type = "set_hp", cause = "sa_body:heat"})
	elseif F.dead(fluids) and player:get_hp() > 0 then
		minetest.chat_send_player(player:get_player_name(), "You lost consciousness from thirst.")
		player:set_hp(0, {type = "set_hp", cause = "sa_body:thirst"})
	elseif E.starved(e) and player:get_hp() > 0 then
		minetest.chat_send_player(player:get_player_name(), "You lost consciousness from hunger.")
		player:set_hp(0, {type = "set_hp", cause = "sa_body:hunger"})
	end
	return sinking
end

-- Advance a body (heat, clothing water, stamina and reserve, body fluids) through
-- `real_seconds` of play, `game_minutes` of game time, in situation `sit`, with
-- `climb` J of climbing and momentary work and `swim` J of moving in water. Work
-- is a rate on each stock's clock; climbing, momentary work and moving in water
-- are events, counted once in each: over the step's game time, on which the reserve
-- burns what the body makes, so that a kcal of climbing warms as one of walking does
-- (until 2026-12-22 it was over the heat clock's shorter time, and warmed some five
-- times as much). Moving in water is effort only: its heat, and
-- in water the activity's, goes into the water (situation.lua). Returns the
-- model's environment and output.
function M.advance(b, sit, real_seconds, game_minutes, climb, swim)
	local body_minutes = game_minutes * heat_clock()
	local env = W.env(sit, HEAD_SHARE)
	local work = W.activity_met(sit) * E.MET_W
	if game_minutes > 0 then
		env.met = env.met + climb / (game_minutes * energy_clock() * 60) / E.MET_W
	end
	env.shiver_cap = E.shiver_cap(b.effort)
	local loss, fever, absorbed = I.effects(b.ill or I.fresh())
	env.fever = fever
	local _, out = M.step(b.state, env, body_minutes)
	E.shiver_step(b.effort, out.shivering, body_minutes * 60)
	E.step(b.effort, work, out.shivering, climb + (swim or 0), real_seconds, game_minutes * energy_clock() * 60,
		sit.activity == "lying", out.stage > 0, absorbed)
	-- Clothing water is a stock of its own, on game time (the user, 2026-12-09: clothes
	-- took long to dry, even by a fire, and should dry in time from body heat alone); on
	-- the heat clock it took some five times as long.
	b.water = W.cloth_water(b.water, sit, out, game_minutes, P.area_core, P.area_limbs, HEAD_SHARE)
	if b.fluids then  -- on the reserve's clock
		F.step(b.fluids, out.water_loss, game_minutes * energy_clock() / 60, loss)
	end
	if b.ill then  -- on the reserve's clock too
		out.illness = I.step(b.ill, game_minutes * energy_clock() / 60, math.random)
	end
	b.air = env.tdb
	b.out = out
	return env, out
end

-- What a player is told when an illness begins and ends.
local ILL_BEGINS = {
	infection = "Stomach cramps, diarrhoea and a fever coming on: something you swallowed about a day ago "
		.. "was bad. It seems it was %s.",
	poisoning = "Nausea and cramps: something you ate a few hours ago was spoiled. It seems it was %s.",
}
local ILL_ENDS = {
	infection = "The diarrhoea and the fever have passed.",
	poisoning = "The nausea has passed.",
}

-- Vomiting empties the stomach: the water and the food in it are lost.
function M.vomit(b)
	b.fluids.stomach = 0
	b.effort.gut, b.effort.gut_kg = 0, 0
end

-- What a player is told on becoming too hot, once until the core is down to 38 C.
local HOT_SAYS = {
	"You are overheating. Take off a layer (the inventory's Character tab), slow down or rest in the shade.",
	"The heat is making you weak and dizzy. Stop, take clothes off, get into shade or water, and drink.",
}

local function step_player(player, real_seconds)
	local name = player:get_player_name()
	local b = bodies[name]
	if not b or not b.clothing or player:get_hp() <= 0 then
		return
	end
	local game_minutes = real_seconds * (tonumber(minetest.settings:get("time_speed")) or 72) / 60
	local sit = situation(player, b)
	local climb, swim = take_events(name)
	local env, out = M.advance(b, sit, real_seconds, game_minutes, climb, swim)
	player:hud_change(b.hud, "text", hud_text(sit, env, out, b, b.effort))
	local sinking = apply_effects(player, out, b.effort, b.lying ~= nil, sit.depth >= 3, sit.deep, b.fluids)
	if sinking and not b.sinking then
		minetest.chat_send_player(name, "You cannot keep your head above water.")
	end
	for _, e in ipairs(out.illness or {}) do
		local kind, what = e[1], e[2]
		if what == "began" then
			minetest.chat_send_player(name, (ILL_BEGINS[kind]):format(b.ill[kind].cause))
		elseif what == "ended" then
			minetest.chat_send_player(name, ILL_ENDS[kind])
		elseif what == "vomit" then
			M.vomit(b)
			minetest.chat_send_player(name, "You vomit, and lose what was in your stomach.")
		end
	end
	b.sinking = sinking
	if HOT_SAYS[out.hot] and out.hot > (b.hot or 0) then
		minetest.chat_send_player(name, HOT_SAYS[out.hot])
		b.hot = out.hot
	elseif out.t_core < 38 then
		b.hot = nil
	end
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

-- A new life: a body at ease, in dry clothes ({clo, core, limbs}, as in W.env).
function M.begin_life(player, clothing)
	local b = bodies[player:get_player_name()]
	b.state, b.water, b.effort, b.fluids, b.ill, b.clothing = M.neutral_state(), 0, E.fresh(), F.fresh(), I.fresh(),
		clothing
	tracks[player:get_player_name()] = nil
	save(player, b)
end

-- The stomach's room, litres: water and food share it (sa_body.fluids, effort).
local function room(b)
	return F.STOMACH - b.fluids.stomach - b.effort.gut_kg
end

-- Drink `litres` of water, as much as the stomach has room for (sa_body.fluids.drink).
-- Returns the litres drunk; 0 outside a life.
function M.drink(player, litres)
	local b = bodies[player:get_player_name()]
	if not (b and b.clothing and b.fluids) then
		return 0
	end
	return F.drink(b.fluids, math.max(math.min(litres, room(b)), 0))
end

-- Eat `kcal` of food weighing `kg`, if the stomach has room for it (sa_body.effort.eat).
-- Returns whether it was eaten; false outside a life.
function M.eat(player, kcal, kg)
	local b = bodies[player:get_player_name()]
	if not (b and b.clothing and b.fluids) then
		return false
	end
	return E.eat(b.effort, kcal, kg, room(b))
end

-- Swallow something with `risk` (0 to 1) of making you ill with `kind` ("infection" or
-- "poisoning"), `cause` saying what it was (illness.lua); whether it will is settled
-- now. Returns whether it will; false outside a life.
function M.swallow(player, kind, risk, cause)
	local b = bodies[player:get_player_name()]
	if not (b and b.clothing and b.ill) then
		return false
	end
	return I.swallow(b.ill, kind, risk, cause, math.random)
end

-- The air temperature where a player is, C (as the body last felt it); nil outside a
-- life. Food carried spoils by it (mods/sa_food, spoil.lua).
function M.air(player)
	local b = bodies[player:get_player_name()]
	return b and b.clothing and b.air or nil
end

-- What a player wears ({clo, core, limbs, shell}, mods/sa_clothing), nil outside a life;
-- the water in it, g; and changing both in the course of a life.
function M.clothing(player)
	local b = bodies[player:get_player_name()]
	return b and b.clothing
end

function M.clothes_water(player)
	local b = bodies[player:get_player_name()]
	return b and b.clothing and b.water or 0
end

function M.dress(player, clothing, water)
	local b = bodies[player:get_player_name()]
	if b and b.clothing then
		b.clothing, b.water = clothing, math.min(water, W.WATER_PER_CLO * clothing.clo)
	end
end

-- How a player is, in words, as on the display: a list, empty if well.
function M.signs(player)
	local b = bodies[player:get_player_name()]
	if not (b and b.clothing and b.out) then
		return {}
	end
	local signs = body_signs(b.out, b)
	for _, s in ipairs(effort_signs(b.effort, b.fluids)) do
		signs[#signs + 1] = s
	end
	local clothes = clothes_word(cloth_wet(b))
	if clothes ~= "dry" then
		signs[#signs + 1] = "clothes " .. clothes
	end
	return signs
end

function M.in_life(player)
	local b = bodies[player:get_player_name()]
	return b ~= nil and b.clothing ~= nil
end

-- The pace the keys set (W.pace), as they change, and on land the heading
-- (W.heading): Luanti's walking speed, which in water is the swimming speed, along
-- and up, and its sneaking speed. Cold, tiredness and deep water slow you as well
-- (apply_effects, through `speed`).
local function set_pace(player)
	local b, t = bodies[player:get_player_name()], tracks[player:get_player_name()]
	if not (b and b.clothing and t) then
		return
	end
	local control = player:get_player_control()
	local heading = t.water and 1 or W.heading(control)
	local pace = W.pace(control, t.water, not E.can_jump(b.effort)) * heading
	if pace ~= b.pace or heading ~= b.heading then
		b.pace, b.heading = pace, heading
		player:set_physics_override({speed_walk = pace, speed_crouch = heading})
	end
end

-- For mods/sa_check, which runs these with a stand-in player.
M.join_player, M.step_player, M.set_pace = join_player, step_player, set_pace
M.track, M.take_events = track, take_events

minetest.register_on_leaveplayer(function(player)
	-- Lying ends with the player: player_api clears its state, and the lying
	-- spot removes itself once nothing hangs from it.
	local name = player:get_player_name()
	if bodies[name] then
		save(player, bodies[name])
	end
	bodies[name] = nil
	tracks[name] = nil
end)

minetest.register_on_respawnplayer(function(player)
	M.get_up(player)
	local b = bodies[player:get_player_name()]
	if b then
		local fb = fresh()
		b.state, b.water, b.effort, b.clothing, b.sinking, b.pace, b.heading =
			fb.state, fb.water, fb.effort, nil, nil, nil, nil
		player:set_physics_override({speed = 1, jump = 1, speed_walk = 1, speed_crouch = 1})
		player:hud_change(b.hud, "text", "")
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
-- Sinking, a body is drawn down at this speed, nodes a second (game choice): Luanti
-- lets a player who holds the jump key hover in water even at speed 0.
local SINK = 1
-- Lying, the body covers some 1.7 m along its length (the lay pose, measured
-- above), not only the square under its anchor: whatever hurts anywhere under it
-- (a node's damage_per_second: fire) is the hurt, per second, of lying there.
function M.hurt_lying(pos, yaw)
	local dir = minetest.yaw_to_dir(yaw)
	local worst = 0
	for _, f in ipairs({-0.6, 0, 0.6}) do
		local def = minetest.registered_nodes[minetest.get_node(vector.round(
			vector.add(pos, vector.multiply(dir, f)))).name]
		worst = math.max(worst, def and def.damage_per_second or 0)
	end
	return worst
end

minetest.register_globalstep(function(dtime)
	for _, player in ipairs(minetest.get_connected_players()) do
		track(player)
		set_pace(player)
		local c = bodies[player:get_player_name()] and player:get_player_control()
		if c and bodies[player:get_player_name()].lying
				and (c.jump or c.up or c.down or c.left or c.right) then
			M.get_up(player)
		end
		-- Burnt where you lie, you wake with the burn.
		local spot = c and bodies[player:get_player_name()].lying and player:get_attach()
		local hurt = spot and M.hurt_lying(player:get_pos(), spot:get_yaw()) or 0
		if hurt > 0 then
			player:set_hp(player:get_hp() - hurt)
			M.get_up(player)
			minetest.chat_send_player(player:get_player_name(), "You wake, burnt.")
		end
		local v = c and bodies[player:get_player_name()].sinking and player:get_velocity()
		if v and v.y > -SINK then
			player:add_velocity(vector.new(0, -SINK - v.y, 0))
		end
	end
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
