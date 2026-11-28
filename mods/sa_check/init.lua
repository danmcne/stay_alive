-- Stay Alive: self-checks of the game's rules, run by tools/check_game.sh on a
-- fresh world. Does nothing unless the setting stay_alive_check is true.

if not minetest.settings:get_bool("stay_alive_check", false) then
	return
end

local results = {}
local function check(name, ok, detail)
	results[#results + 1] = {name = name, ok = ok and true or false, detail = detail}
end

local function find_recipe(type, output)
	for _, r in ipairs(crafting.recipes[type] or {}) do
		if ItemStack(r.output):get_name() == output then
			return r
		end
	end
end

local function drops(node)
	local drop = minetest.registered_nodes[node].drop
	local set = {}
	if type(drop) == "string" then
		set[ItemStack(drop):get_name()] = true
	elseif type(drop) == "table" then
		for _, d in ipairs(drop.items or {}) do
			for _, item in ipairs(d.items) do
				set[ItemStack(item):get_name()] = true
			end
		end
	end
	return set
end

local function run()
	local hand = minetest.registered_items[""].tool_capabilities
	local function dig_time(node, caps)
		local p = minetest.get_dig_params(minetest.registered_nodes[node].groups, caps or hand)
		return p.diggable and p.time or nil
	end

	-- You cannot punch a tree.
	local trunks, diggable = 0, {}
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.tree or 0) > 0 then
			trunks = trunks + 1
			if dig_time(name) then
				diggable[#diggable + 1] = name
			end
		end
	end
	check("trunks cannot be dug by hand", trunks > 0 and #diggable == 0,
		trunks .. " trunks; by hand: " .. table.concat(diggable, ", "))

	local left = {}
	for name in pairs(minetest.registered_items) do
		if name ~= "" and minetest.get_all_craft_recipes(name) then
			left[#left + 1] = name
		end
	end
	check("no crafting-grid recipes", #left == 0, #left .. " left, e.g. " .. (left[1] or ""))

	-- Materials: where they come from.
	check("grass is fibre", minetest.get_item_group("default:grass_1", "fibre") > 0
		and minetest.get_item_group("default:dry_grass_1", "fibre") > 0)
	local g = drops("default:gravel")
	check("gravel gives only gravel", g["default:gravel"] and not g["default:flint"] and not g["sa_craft:rock"])
	local placed = {}
	for _, d in pairs(minetest.registered_decorations) do
		local list = type(d.decoration) == "table" and d.decoration or {d.decoration}
		for _, n in ipairs(list) do
			placed[n] = true
		end
	end
	check("rocks, flint and boulders lie in the world", placed["sa_craft:rock"] and placed["sa_craft:desert_rock"]
		and placed["sa_craft:flint_nodule"] and placed["sa_craft:boulder"] and placed["sa_craft:desert_boulder"])
	check("rocks and flint are picked up by hand", dig_time("sa_craft:rock_2")
		and drops("sa_craft:rock_2")["sa_craft:rock"] and drops("sa_craft:flint_nodule_3")["default:flint"])
	check("leaves sometimes give sticks", drops("default:leaves")["default:stick"]
		and drops("default:leaves")["default:leaves"] and drops("default:pine_needles")["default:stick"])
	check("bush stems and dry shrubs give sticks", drops("default:bush_stem")["default:stick"]
		and drops("default:dry_shrub")["default:stick"])
	local stick = minetest.registered_items["default:stick"].tool_capabilities
	check("a stick digs soil faster than the hand",
		dig_time("default:dirt", stick) < dig_time("default:dirt")
		and dig_time("default:gravel", stick) < dig_time("default:gravel"))

	-- Crafting: cord, a flake knife, rocks from a boulder, a scratcher.
	local inv = minetest.create_detached_inventory("sa_check", {})
	inv:set_size("main", 8)
	local function craft(type, output)
		local r = find_recipe(type, output)
		return r ~= nil and crafting.perform_craft("sa_check", inv, "main", "main", r)
	end
	check("a crafting spot from nothing",
		craft("inv", "sa_craft:crafting_spot") and inv:contains_item("main", "sa_craft:crafting_spot"))

	inv:set_list("main", {"default:grass_1 3"})
	check("3 grass make no cord", not craft("crafting_spot", "sa_craft:cord"))
	inv:add_item("main", "default:dry_grass_1")
	check("4 grass (of two kinds) make cord", craft("crafting_spot", "sa_craft:cord")
		and inv:contains_item("main", "sa_craft:cord")
		and not inv:contains_item("main", "default:grass_1")
		and not inv:contains_item("main", "default:dry_grass_1"))

	inv:set_list("main", {"default:flint"})
	check("no flake without a rock", not craft("crafting_spot", "sa_craft:flake"))
	inv:add_item("main", "sa_craft:rock")
	check("flint and a rock make a flake; the rock is kept", craft("crafting_spot", "sa_craft:flake")
		and inv:contains_item("main", "sa_craft:flake") and inv:contains_item("main", "sa_craft:rock")
		and not inv:contains_item("main", "default:flint"))
	local made = craft("crafting_spot", "sa_craft:scratcher")
	local listed = {}
	for _, st in ipairs(inv:get_list("main")) do
		if not st:is_empty() then listed[#listed + 1] = st:to_string() end
	end
	check("a flake and a rock make a scratcher", made
		and inv:contains_item("main", "sa_craft:scratcher") and not inv:contains_item("main", "sa_craft:flake")
		and inv:contains_item("main", "sa_craft:rock"),
		("crafted %s; inventory: %s"):format(tostring(made), table.concat(listed, ", ")))

	inv:set_list("main", {"sa_craft:boulder", "sa_craft:desert_rock"})
	check("a boulder struck with a rock gives rocks", craft("crafting_spot", "sa_craft:rock")
		and inv:contains_item("main", "sa_craft:rock 4") and inv:contains_item("main", "sa_craft:desert_rock")
		and not inv:contains_item("main", "sa_craft:boulder"))

	local function listed_craftable(hash, output)
		for _, r in ipairs(crafting.get_all("crafting_spot", 1, hash, {})) do
			if ItemStack(r.recipe.output):get_name() == output then
				return r.craftable
			end
		end
	end
	check("the crafting menu shows the flake needs a rock",
		listed_craftable({["default:flint"] = 1}, "sa_craft:flake") == false
		and listed_craftable({["default:flint"] = 1, ["group:hammer"] = 1}, "sa_craft:flake") == true)

	check("a 40-minute day", tonumber(minetest.settings:get("time_speed")) == 36,
		"time_speed = " .. tostring(minetest.settings:get("time_speed")))

	-- The body in the game: climate and situation, through the model.
	local W, M = sa_body.situation, sa_body
	local head = M.P.area_head_neck / M.P.area_core
	check("snow country is cold and its water near freezing",
		W.mean_air(0, 0) < -5 and W.water(0, 0) <= 1 and W.mean_air(50, 0) > 5)
	local function run_body(sit, minutes)
		local s = M.neutral_state()
		local out
		for _ = 1, minutes do
			_, out = M.step(s, W.env(sit, head))
		end
		return out
	end
	local base = {heat = 5, humidity = 50, y = 0, timeofday = 0.5, open_sky = true,
		activity = "still", clo = 0.61, wet = 0, depth = 0}
	local swim = table.copy(base)
	swim.depth, swim.wet = 3, 1
	local o_swim, o_dry = run_body(swim, 30), run_body(base, 30)
	check("half an hour in icy water chills far more than in the air beside it",
		o_swim.t_limbs < 32 and o_swim.t_limbs < o_dry.t_limbs - 2 and o_swim.q_water > 300,
		("limbs %.1f in water, %.1f in air"):format(o_swim.t_limbs, o_dry.t_limbs))
	local o_long = run_body(swim, 90)
	check("an hour and a half in it: limbs fail, then blackout", o_long.limbs_fail and o_long.blackout,
		("limbs %.1f, core %.1f"):format(o_long.t_limbs, o_long.t_core))
	local wading = table.copy(base)
	wading.depth = 1
	local w = W.cloth_water(0, wading, {cloth_dry = 0}, 1, M.P.area_core, M.P.area_limbs, head)
	local after = W.cloth_water(w, base, {cloth_dry = 300}, 60, M.P.area_core, M.P.area_limbs, head)
	check("wading wets the clothes in part; they dry in the air",
		w > 0 and w < W.WATER_PER_CLO * 0.61 and after < w)

	-- The per-player loop, with a stand-in player: it runs, writes the HUD,
	-- and slows a player whose limbs have cooled.
	local meta, hud, physics = {}, nil, nil
	local fake = {
		get_player_name = function() return "sa_check" end,
		get_pos = function() return vector.new(0, 10, 0) end,
		get_velocity = function() return vector.new(0, 0, 0) end,
		get_player_control = function() return {} end,
		get_meta = function()
			return {get_string = function(_, k) return meta[k] or "" end,
				set_string = function(_, k, v) meta[k] = v end}
		end,
		hud_add = function() return 1 end,
		hud_change = function(_, _, _, text) hud = text end,
		set_physics_override = function(_, o) physics = o end,
		get_hp = function() return 20 end,
		set_hp = function() end,
	}
	local ok, err = pcall(function()
		M.join_player(fake)
		M.step_player(fake, 1)
	end)
	check("the per-player loop runs and writes the HUD", ok and type(hud) == "string"
		and hud:find("Core") and physics and physics.speed == 1, ok and hud or err)
	local cold = M.neutral_state()
	cold.t_limbs = 29
	meta.sa_body = minetest.serialize({state = cold, water = 0})
	ok, err = pcall(function()
		M.join_player(fake)
		M.step_player(fake, 1)
	end)
	check("cold limbs slow the player", ok and physics and physics.speed < 0.5,
		ok and ("speed " .. tostring(physics and physics.speed)) or err)

	local failed = 0
	for _, r in ipairs(results) do
		if not r.ok then
			failed = failed + 1
		end
		print(("[sa_check] %s %s%s"):format(r.ok and "ok  " or "FAIL", r.name,
			(not r.ok and r.detail) and (": " .. r.detail) or ""))
	end
	print(failed == 0 and "[sa_check] all passed" or ("[sa_check] " .. failed .. " failed"))
	minetest.request_shutdown("checks done")
end

minetest.after(0, run)
