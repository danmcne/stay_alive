-- Stay Alive: self-checks of the game's rules, run by tools/check_game.sh on a
-- fresh world. Does nothing unless the setting stay_alive_check is true.

if not minetest.settings:get_bool("stay_alive_check", false) then
	return
end

local results = {}
local function check(name, ok, detail)
	results[#results + 1] = {name = name, ok = ok and true or false, detail = detail}
end

-- Fresh effort stocks (sa_body.effort) with some values set.
local function effort_with(values)
	local e = sa_body.effort.fresh()
	for k, v in pairs(values) do
		e[k] = v
	end
	return e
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

-- Clothes (mods/sa_clothing), as the engine reports moves in the Character tab: each
-- kit is as warm as tools/derive_clothing.py makes it; a garment off leaves you with
-- less, takes its share of the clothes' water, and brings it back; one of a kind is
-- worn, and only clothes; nothing worn is dropped; two of a kind change places.
-- (A function of its own: run() is at Lua's limit of 200 local variables.)
local function clothes_checks(fake, pinv, dress)
	local M = sa_body
	local C, same = sa_clothing, true
	for id, kit in pairs(C.data.kits) do
		for _, k in ipairs({"clo", "core", "limbs"}) do
			same = same and math.abs(dress[id][k] - kit[k]) < 0.002
		end
	end
	local n = "sa_clothing:"
	local function move(from, i, to, j)  -- as the engine does, both ways if the two change places
		local info = {from_list = from, from_index = i, to_list = to, to_index = j, count = 1}
		if C.allow(fake, "move", pinv, info) == 0 then return false end
		local a, b = pinv:get_stack(from, i), pinv:get_stack(to, j)
		pinv:set_stack(from, i, b)
		pinv:set_stack(to, j, a)
		C.moved(fake, "move", pinv, info)
		if not b:is_empty() then
			C.moved(fake, "move", pinv, {from_list = to, from_index = j, to_list = from, to_index = i, count = 1})
		end
		return true
	end
	local wore = pinv:get_stack("worn", 2):get_name() == n .. "down_jacket" and M.clothing(fake).shell == 0.9
	M.dress(fake, M.clothing(fake), 2000)  -- wet, not soaked
	local warm = M.clothing(fake)
	local off = move("worn", 2, "main", 30)
	local jacket, cooler, left = pinv:get_stack("main", 30), M.clothing(fake), M.clothes_water(fake)
	local carried = jacket:get_meta():get_float("water")
	local wet_name = jacket:get_description()
	pinv:set_stack("main", 31, n .. "jeans")
	pinv:set_stack("main", 32, "default:apple")
	local refused = not move("main", 31, "worn", 2) and not move("main", 32, "worn", 2)
		and not move("worn", 3, "main", 32)
		and C.allow(fake, "take", pinv, {listname = "worn", index = 1, stack = pinv:get_stack("worn", 1)}) == 0
	local swapped = move("main", 31, "worn", 3) and pinv:get_stack("main", 31):get_name() == n .. "ski_trousers"
		and move("worn", 3, "main", 31)  -- and back
	local on = move("main", 30, "worn", 2)
	-- The jeans, tried on, took some of the water with them.
	local again = M.clothing(fake)
	local water = M.clothes_water(fake) + pinv:get_stack("main", 31):get_meta():get_float("water")
	check("clothes come off and go on in the Character tab: the kits as warm as measured, less on is less "
		.. "warm, wet clothes keep their water; one of a kind, only clothes, none dropped",
		same and wore and off and jacket:get_name() == n .. "down_jacket" and cooler.core < warm.core / 2
		and cooler.shell == 0.9 and carried > 1000 and math.abs(left + carried - 2000) < 1
		and wet_name == "Hooded Down Jacket (wet)" and refused and swapped and on and again.core == warm.core
		and math.abs(water - 2000) < 1 and pinv:get_stack("worn", 2):get_description() == "Hooded Down Jacket",
		("same %s, wore %s, off %s: core %.2f to %.2f clo, %.0f g left, %.0f carried (%s); refused %s, swapped "
			.. "%s; on %s: %.2f clo, %.0f g"):format(tostring(same), tostring(wore), tostring(off), warm.core,
			cooler.core, left, carried, wet_name, tostring(refused), tostring(swapped), tostring(on), again.core,
			water))
	-- Soaked through: on you clothes stay so; each garment off is wrung out, the rest of its
	-- water gone (what is left is the underwear's); all of them put on again, the clothes are wet, no longer soaked.
	pinv:set_list("main", {})
	M.dress(fake, M.clothing(fake), math.huge)
	local soaked = M.clothes_water(fake)
	local function how() return M.felt.wet(M.clothes_water(fake) / M.situation.holds(M.clothing(fake))) end
	local worn_how, names = how(), {}
	for i = 1, 6 do move("worn", i, "main", i) end
	local none = M.clothes_water(fake)
	for i = 1, 5 do names[i] = pinv:get_stack("main", i):get_description() end
	for i = 1, 6 do move("main", i, "worn", i) end
	local back, back_how = M.clothes_water(fake), how()
	for _ = 1, 10 do  -- and again and again
		for i = 1, 6 do move("worn", i, "main", i) end
		for i = 1, 6 do move("main", i, "worn", i) end
	end
	names = table.concat(names, ", ")
	check("soaked clothes are wrung out as they come off, to wet and no drier however often; put on again they are wet",
		worn_how == "soaked" and none < 0.02 * soaked and select(2, names:gsub("%(wet%)", "")) == 5 and back_how == "wet"
		and back < 0.5 * soaked and M.clothes_water(fake) > 0.4 * soaked - 1 and M.clothes_water(fake) <= back,
		("%s, %.0f g; off: %s, %.0f g left; on again %s, %.0f g; ten times more, %.0f g"):format(tostring(worn_how), soaked, names,
			none, tostring(back_how), back, M.clothes_water(fake)))
	-- A life saved before clothes were things: joining dresses it in its kit, as wet as it
	-- was; joining again changes nothing, whatever has been taken off since.
	pinv:set_list("worn", {})
	pinv:set_size("worn", 0)
	M.dress(fake, {clo = 3.27, core = 5.94, limbs = 2.60, shell = 0.9}, 1000)
	C.join(fake)
	local dressed, damp = pinv:get_list("worn"), M.clothes_water(fake)
	local whole = M.clothing(fake).core
	pinv:set_list("main", {})
	move("worn", 2, "main", 1)
	C.join(fake)
	check("a life from before clothes could be taken off is dressed in its kit on joining, once",
		#dressed == 8 and dressed[2]:get_name() == n .. "down_jacket" and dressed[6]:get_name() == n .. "poncho"
		and damp == 1000 and math.abs(whole - dress.prepared.core) < 1e-9 and M.clothing(fake).core < 1
		and pinv:get_stack("worn", 2):is_empty(),
		("%d slots, %s, %.0f g, core %.2f clo, then %.2f"):format(#dressed, dressed[2] and dressed[2]:get_name() or "none",
			damp, whole, M.clothing(fake).core))
	pinv:set_list("main", {})
	sa_start.begin(fake, "prepared")
	M.step_player(fake, 1)
	-- The look: every garment has its pictures, and the tab is made without error.
	local drawn, missing = C.texture({n .. "down_jacket", n .. "jeans"}), {}
	for _, g in pairs(C.garments) do
		for _, t in ipairs({"sa_clothing_" .. g.id, "sa_clothing_worn_" .. g.id}) do
			local f = io.open(minetest.get_modpath("sa_clothing") .. "/textures/" .. t .. ".png")
			if f then f:close() else missing[#missing + 1] = t end
		end
	end
	local made, page = pcall(function()
		return sfinv.pages["sa_clothing:character"]:get(fake, {nav_titles = {}, nav_idx = 1})
	end)
	check("the Character tab shows what is worn, its warmth and how you are; the jacket is drawn over the jeans",
		made and page:find("list[current_player;worn;", 1, true) and page:find("very warmly", 1, true) and not page:find("clo;", 1, true)
		and page:find("You feel ", 1, true) and page:find("worn_down_jacket", 1, true) and #missing == 0
		and drawn == "sa_clothing_body.png^sa_clothing_worn_jeans.png^sa_clothing_worn_down_jacket.png",
		tostring(page):sub(1, 600) .. "; missing " .. table.concat(missing, ", "))
end

-- What is felt (sa_body/felt.lua) warns: each sign comes before the effect it warns of, on
-- the way into the cold, into the heat and into thirst; and a body nearly dead of cold
-- feels warm, having been very cold.
local function felt_checks()
	local M, W = sa_body, sa_body.situation
	local E, Fl, T = M.effort, M.fluids, M.felt
	local game_min = tonumber(minetest.settings:get("time_speed")) / 60
	local function heat_for(t_air)
		local lo, hi = -200, 200
		for _ = 1, 40 do
			local mid = (lo + hi) / 2
			if W.mean_air(mid, 0) < t_air then lo = mid else hi = mid end
		end
		return lo
	end
	-- When, in seconds, words and effects first came.
	local function live(t_air, activity, ids, wet, hours)
		local list, first = {}, {}
		for i, id in ipairs(ids) do list[i] = "sa_clothing:" .. id end
		local b = {state = M.neutral_state(), effort = E.fresh(), water = 0}
		local sit = {heat = heat_for(t_air), humidity = 50, y = 0, timeofday = 9 / 24, exposure = 1, open_sky = false,
			activity = activity, clothing = sa_clothing.outfit(list), wet = wet, depth = 0}
		for s = 10, hours * 3600 / (60 * game_min), 10 do
			local _, out = M.advance(b, sit, 10, 10 * game_min, 0)
			local now = {[T.limbs(out) or "-"] = true}
			for _, w in ipairs(T.warmth(out)) do now[w] = true end
			now.slow = M.movement(out, effort_with({}), false, false, false) < 1
			now.blackout = out.blackout
			for k, v in pairs(now) do
				if v and not first[k] then first[k] = s end
			end
			if out.blackout then break end
		end
		return first
	end
	local function said(first)
		local parts = {}
		for k, s in pairs(first) do parts[#parts + 1] = k .. " " .. s end
		table.sort(parts)
		return table.concat(parts, ", ")
	end
	local function order(first, ...)
		local last = -1
		for _, k in ipairs({...}) do
			if not first[k] or first[k] < last then return false end
			last = first[k]
		end
		return true
	end
	local cold = live(0, "still", {"tshirt", "jeans", "trainers"}, 1, 48)
	check("soaked at freezing: cold, shivering hard, numb before stiff and slow; then a false warmth, then blackout",
		order(cold, "cold", "shivering hard", "warm", "blackout")
		and order(cold, "hands and feet numb", "slow") and cold["hands and feet numb"] < cold.slow
		and cold.warm < cold.blackout and cold["very cold"] < cold.warm, said(cold))
	local hot = live(15, "moving", {"turtleneck", "jumper", "down_jacket", "ski_trousers", "gloves", "sports_shoes"}, 0, 24)
	check("into the heat: warm, sweating, far too hot, all before it slows you",
		order(hot, "warm", "sweating", "far too hot", "slow") and hot["far too hot"] < hot.slow, said(hot))
	local mild = live(20, "still", {"tshirt", "long_shirt", "jumper", "jeans", "trainers"}, 0, 12)
	local cool = live(16, "still", {"tshirt", "jeans", "trainers"}, 0, 2)
	check("at rest in mild air, comfortable and nothing else; in a T-shirt at 16 C, cool", cool.cool and mild.comfortable and not mild.cold and not mild.warm
		and not mild.sweating and not mild.shivering and not mild.slow, said(mild) .. "; " .. said(cool))
	local function thirst(share) return {deficit = share * Fl.FLUIDS, stomach = 0} end
	local function effort(t) return effort_with(t) end
	local dry = Fl.note(thirst(Fl.WEAK - 0.005))
	local calm = T.effort(effort({})) == nil and T.tired(effort({})) == nil and T.hunger(effort({})) == nil
	local winded = T.effort(effort({stamina = E.W0 * 0.4}))
	local stop = T.effort(effort({stamina = 0}))
	local tiring = effort({reserve = E.RESERVE * (E.TIRED + 0.1)})
	local hungry, fed = effort({fat = E.FAT * 0.1}), effort({fat = E.FAT * 0.1})
	fed.gut = 1e6
	check("thirst, hunger, breath and strength warn before they weaken you, and are silent when all is well",
		dry == "very thirsty" and Fl.speed(thirst(Fl.WEAK - 0.005)) == 1 and calm and winded == "breathing hard"
		and stop == "out of breath" and T.tired(tiring) == "tiring" and E.speed(tiring) == 1
		and T.hunger(hungry) == "famished" and T.hunger(fed) == nil and T.hunger(effort({fat = 0})) == "starving",
		("%s, %s, %s, %s, %s, %s"):format(tostring(dry), tostring(calm), tostring(winded), tostring(stop),
			tostring(T.tired(tiring)), tostring(T.hunger(hungry))))
end

-- Laid on the ground (sa_world/laid.lua): a thing stays, dries or gets wet there, and is
-- taken up as it was.
local function laid_checks()
	local C = sa_clothing
	local base = vector.new(-10, 43, 14)
	local at = vector.offset(base, 0, 1, 0)
	local function on(p) return {type = "node", under = p, above = vector.offset(p, 0, 1, 0)} end
	minetest.set_node(base, {name = "default:stone"})
	minetest.set_node(at, {name = "air"})
	local jeans = ItemStack("sa_clothing:jeans")
	jeans:get_meta():set_float("water", 180)
	jeans:get_meta():set_string("description", "Jeans (wet)")
	local left = minetest.registered_items["sa_clothing:jeans"].on_place(ItemStack(jeans), nil, on(base))
	local lies = minetest.get_node(at).name == "sa_world:laid_sa_clothing_jeans" and left:is_empty()
	local def = minetest.registered_nodes["sa_world:laid_sa_clothing_jeans"]
	local hour = 3600 / tonumber(minetest.settings:get("time_speed"))
	local function taken()
		local drops = {ItemStack("sa_clothing:jeans")}
		def.preserve_metadata(at, minetest.get_node(at), minetest.get_meta(at):to_table().fields, drops)
		return drops[1]
	end
	local same = taken():equals(jeans)
	-- Pointed at, it says how wet it is as it dries.
	local said = {minetest.get_meta(at):get_string("infotext")}
	def.on_timer(at, hour)
	local after = taken():get_meta():get_float("water")
	for _ = 1, 600 do
		local now = minetest.get_meta(at):get_string("infotext")
		if said[#said] ~= now then said[#said + 1] = now end
		def.on_timer(at, hour / 10)
	end
	said = table.concat(said, ", ")
	local dry = taken()
	local rain_on = sa_fire.rain_on
	sa_fire.rain_on = function() return 5 end
	def.on_timer(at, hour)
	-- Soaked, and wrung out as it is taken up.
	local in_rain, rained = minetest.get_meta(at):get_string("infotext"), taken()
	local full = ItemStack(minetest.get_meta(at):get_string("item")):get_meta():get_float("water")
	local wrung = rained:get_meta():get_float("water")
	-- The lighter, set down: used, then rained on.
	minetest.remove_node(at)
	local lighter = ItemStack("sa_start:lighter")
	lighter:set_wear(1000)
	local L = minetest.registered_items["sa_start:lighter"]
	local gone = L.on_drop(ItemStack(lighter), nil, vector.offset(at, 0, -0.5, 0)):is_empty()
	local ldef = minetest.registered_nodes["sa_world:laid_sa_start_lighter"]
	ldef.on_timer(at, 10)
	sa_fire.rain_on = rain_on
	local up = ItemStack(minetest.get_meta(at):get_string("item"))
	local lighter_ok = gone and up:get_wear() == 1000 and up:get_description() == "Lighter (wet)"
	minetest.remove_node(at)
	minetest.remove_node(base)
	local by_air, by_fire, cold = C.drying(20, 60, 1, 0), C.drying(20, 60, 1, 300), C.drying(5, 60, 1, 0)
	check("clothes and the lighter lie where they are put, for good, and are taken up as they were; clothes dry in "
		.. "the air, faster by a fire, slower in the cold, and rain wets both",
		lies and same and after < 180 and after > 0 and dry:get_meta():get_float("water") == 0
		and dry:get_description() == "Jeans" and in_rain == "Jeans (soaked)"
		and rained:get_description() == "Jeans (wet)" and math.abs(wrung - 0.4 * full) < 0.1 and lighter_ok
		and said:find("Jeans (wet), Jeans (damp), Jeans", 1, true) and not said:find("damp.*wet") and by_fire > 1.5 * by_air and cold < by_air
		and C.drying(20, 100, 1, 0) == 0,
		("said " .. said .. "; lies %s, same %s, 180 g then %.0f after an hour, %.0f; rained on %.0f g; lighter %s (%s); drying %.0f, by a "
			.. "fire %.0f, cold %.0f g/h m2"):format(tostring(lies), tostring(same), after,
			dry:get_meta():get_float("water"), rained:get_meta():get_float("water"), tostring(lighter_ok),
			up:to_string(), by_air, by_fire, cold))
end

-- Wet clothes by a real fire, with the likeliest draw (what can catch, does at once): laid
-- soaked between two fires a jacket does not catch until it has dried, and dries sooner
-- than with a square clear between, and there sooner than with no fire. A square off it
-- never catches. Clothes and a sleeping pad on fire leave ash when put out, not wood,
-- but wood fed to them is kept.
local function clothes_by_fire()
	local base = vector.new(40, 43, 14)
	local at = vector.offset(base, 0, 1, 0)
	local full = sa_body.situation.WATER_PER_CLO * sa_clothing.garments["sa_clothing:down_jacket"].bulk
	local random = math.random
	local function fire(p)
		minetest.set_node(vector.offset(p, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(p, {name = "sa_fire:fire"})
		minetest.get_meta(p):set_float("fuel", 100)
	end
	local function lay(item, water)
		for x = -3, 3 do for z = -1, 1 do
			minetest.set_node(vector.offset(base, x, 0, z), {name = "default:stone"})
			minetest.set_node(vector.offset(at, x, 0, z), {name = "air"})
		end end
		local stack = ItemStack(item)
		if water then
			stack:get_meta():set_float("water", water)
		end
		minetest.registered_items[item].on_place(stack, nil, {type = "node", under = base, above = at})
		return minetest.get_node(at).name
	end
	-- Lies there, its timer and the fires' run in turn, until it is dry or on fire. Returns
	-- the seconds it took, whether it caught, and the water it last held.
	local function dry(fires)
		local lying = lay("sa_clothing:down_jacket", full)
		for _, f in ipairs(fires) do fire(vector.add(at, f)) end
		local def, water = minetest.registered_nodes[lying], full
		math.random = function() return 0.9999 end
		for s = 0, 20000, 10 do
			for _ = 1, 2 do
				for _, f in ipairs(fires) do sa_fire.burn(vector.add(at, f), 5) end
			end
			if minetest.get_node(at).name ~= lying then
				math.random = random
				return s, true, water
			end
			def.on_timer(at, 10)
			water = ItemStack(minetest.get_meta(at):get_string("item")):get_meta():get_float("water")
			if water == 0 and #fires < 2 then
				for _, f in ipairs(fires) do sa_fire.burn(vector.add(at, f), 600) end
				math.random = random
				return s, minetest.get_node(at).name ~= lying, water
			end
		end
		math.random = random
		return math.huge, false, water
	end
	local side, far = vector.new(1, 0, 0), vector.new(2, 0, 0)
	local by_s, by_caught, by_water = dry({side, vector.new(-1, 0, 0)})
	local off_s, off_caught = dry({far})
	local air_s = dry({})
	-- On fire, then put out with earth, as a player does it.
	local function burnt(item, fed)
		lay(item)
		fire(vector.offset(at, 1, 0, 0))
		math.random = function() return 0.9999 end
		sa_fire.burn(vector.offset(at, 1, 0, 0), 5)
		math.random = random
		local caught = minetest.get_node(at).name == "sa_fire:fire"
		sa_fire.burn(at, 5)
		local def = minetest.registered_nodes["sa_fire:fire"]
		if fed then
			def.on_rightclick(at, minetest.get_node(at), nil, ItemStack("default:tree"))
		end
		def.on_punch(at, minetest.get_node(at), {is_player = function() return true end,
			get_wielded_item = function() return ItemStack("default:dirt") end})
		return caught and minetest.get_node(at).name, minetest.get_meta(at):get_float("fuel")
	end
	local jacket, pad = burnt("sa_clothing:down_jacket"), burnt("sa_start:sleeping_pad")
	local fed, wood = burnt("sa_clothing:down_jacket", true)
	for x = -3, 3 do for z = -1, 1 do
		minetest.remove_node(vector.offset(at, x, 0, z))
		minetest.remove_node(vector.offset(base, x, 0, z))
	end end
	check("soaked clothes dry by a fire, and do not catch until they have; a square off they dry safely, sooner than "
		.. "with no fire", by_caught and by_water <= 0.1 * full and not off_caught and by_s < off_s and off_s < air_s
		and air_s < math.huge, ("of %.0f g: beside, %s after %.0f s holding %.0f g; a square off, %s after %.0f s; no fire, "
			.. "%.0f s"):format(full, by_caught and "caught" or "not caught", by_s, by_water,
			off_caught and "caught" or "dry", off_s, air_s))
	check("clothes and a sleeping pad on fire leave ash when put out; wood fed to them is kept",
		jacket == "sa_fire:ash" and pad == "sa_fire:ash" and fed == "sa_fire:fire_out" and math.abs(wood - 5) < 0.001,
		("jacket %s, pad %s, fed %s with %.3f kg"):format(tostring(jacket), tostring(pad), tostring(fed), wood))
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
	local digger = minetest.registered_items["sa_craft:digging_stick"].tool_capabilities
	check("a digging stick digs soil and gravel faster than a plain stick",
		dig_time("default:dirt", digger) < (dig_time("default:dirt", stick) or dig_time("default:dirt"))
		and dig_time("default:gravel", digger) < (dig_time("default:gravel", stick) or dig_time("default:gravel")))

	-- Rock: only the axe breaks it, slowly, a block costing a tenth of its life
	-- (a log a 180th); not the hand or a knife.
	local axe = minetest.registered_items["default:axe_steel"].tool_capabilities
	local rock_dig = minetest.get_dig_params(minetest.registered_nodes["default:stone"].groups, axe)
	local log_dig = minetest.get_dig_params(minetest.registered_nodes["default:tree"].groups, axe)
	check("in need the axe breaks stone, slowly and at great cost to its edge; nothing else does",
		rock_dig.diggable and rock_dig.time >= 5 and rock_dig.wear >= 65535 / 12
		and rock_dig.wear > 10 * log_dig.wear and dig_time("default:stone") == nil
		and dig_time("default:stone", minetest.registered_items["sa_start:knife"].tool_capabilities) == nil,
		("%.0f s and %.0f%% of the axe a block; a log %.1f%%"):format(rock_dig.time,
			100 * rock_dig.wear / 65535, 100 * log_dig.wear / 65535))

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

	-- Shaped wood and earth: a digging stick from a stick with a blade (kept); a
	-- lever from two sticks; a slope from a block of soft ground, one for one; not
	-- from rock.
	inv:set_list("main", {"default:stick 3", "sa_craft:flake", "default:dirt", "default:stone"})
	check("a digging stick, a lever, and slopes of soft ground (not rock), by hand",
		craft("crafting_spot", "sa_craft:digging_stick") and inv:contains_item("main", "sa_craft:flake")
		and craft("crafting_spot", "sa_craft:lever") and craft("crafting_spot", "sa_world:slope_dirt")
		and not craft("crafting_spot", "sa_world:slope_stone")
		and inv:contains_item("main", "sa_craft:digging_stick") and inv:contains_item("main", "sa_craft:lever")
		and inv:contains_item("main", "sa_world:slope_dirt") and inv:contains_item("main", "default:stone")
		and not inv:contains_item("main", "default:stick") and not inv:contains_item("main", "default:dirt")
		and minetest.registered_aliases["sa_world:slope_stone"] == "default:stone")

	-- Edged tools (sa_craft/edges.lua): the wear bar is the edge. An axe dulls as
	-- it cuts, and cuts slower, but never breaks; on rock it is nicked; now and
	-- then its haft breaks, leaving the head, which keeps its edge when rehafted.
	local AXE = "default:axe_steel"
	local tree = minetest.registered_nodes["default:tree"].groups
	local function cut(stack, node)
		local dp = minetest.get_dig_params(minetest.registered_nodes[node].groups, stack:get_tool_capabilities(),
			stack:get_wear())
		local after_use = stack:get_definition().after_use  -- none once the haft is broken
		return after_use and after_use(stack, nil, {name = node}, dp) or stack
	end
	local random = math.random
	math.random = function() return 1 end  -- no haft breaks while dulling
	local axe_stack = ItemStack(AXE)
	local sharp_s = minetest.get_dig_params(tree, axe_stack:get_tool_capabilities()).time
	for _ = 1, 400 do
		axe_stack = cut(axe_stack, "default:tree")
	end
	local blunt_s = minetest.get_dig_params(tree, axe_stack:get_tool_capabilities()).time
	do
		-- Strikes (sa_craft.strike): the first two on rock in a row cost nothing (a
		-- misclick), the third nicks; sand likewise, then blunts; a clean cut between
		-- starts the count again; loose stones come up in the free hand.
		local on_stone, two_on_stone = ItemStack(AXE), nil
		for i = 1, 3 do
			on_stone = cut(on_stone, "default:stone")
			if i == 2 then
				two_on_stone = ItemStack(on_stone)
			end
		end
		local two_sand = cut(cut(ItemStack(AXE), "default:sand"), "default:sand")
		local three_sand = cut(ItemStack(two_sand), "default:sand")
		local reset = cut(cut(cut(cut(ItemStack(AXE), "default:sand"), "default:sand"), "default:tree"), "default:sand")
		local tree_wear = cut(ItemStack(AXE), "default:tree"):get_wear()
		local knife = ItemStack("sa_start:knife")
		for _ = 1, 3 do
			knife = cut(knife, "sa_craft:boulder")
		end
		local snow = ItemStack(AXE)  -- snow is clean and soft
		for _ = 1, 3 do
			snow = cut(snow, "default:snow")
		end
		local made_free = true  -- the things the game makes come up in the free hand
		for _, n in ipairs({"sa_craft:crafting_spot", "sa_craft:grinding_spot", "sa_fire:ash", "sa_fire:fire_out",
				"sa_fire:fire_stack", "sa_shelter:bedding", "sa_start:sleeping_pad", "sa_start:tarp_sheet"}) do
			local st = ItemStack(AXE)
			for _ = 1, 3 do
				st = cut(st, n)
			end
			made_free = made_free and st:get_wear() == 0
		end
		local frozen = cut(cut(cut(ItemStack(AXE), "default:permafrost"), "default:ice"), "default:permafrost")
		local blade = cut(cut(ItemStack("sa_craft:flake"), "default:sand"), "default:sand")
		local blade_two = blade:get_wear()
		blade = cut(blade, "default:sand")
		math.random = function() return 0 end  -- the haft breaks, if it can
		local broken = cut(ItemStack(AXE), "default:tree")
		local leaf_broken = cut(ItemStack(AXE), "default:leaves")
		local stones = cut(cut(cut(ItemStack(AXE), "sa_craft:rock"), "sa_craft:rock"), "sa_craft:flint_nodule")
		math.random = random
		check("an axe dulls as it cuts and then cuts three times slower, never breaking; a haft breaks now and "
			.. "then, cutting wood or leaves alike, leaving the head; two strikes on rock or sand in a row cost "
			.. "nothing, the third nicks or blunts, a clean cut between starts again; loose stones and the things "
			.. "the game makes cost nothing; snow is soft; frozen ground is hard; knives and flint blades the same",
			axe_stack:get_name() == AXE and axe_stack:get_wear() == 65535 and math.abs(blunt_s / sharp_s - 3) < 0.01
			and two_on_stone:get_name() == AXE and two_on_stone:get_wear() == 0
			and on_stone:get_name() == "sa_craft:axe_steel_nicked"
			and two_sand:get_wear() == 0 and three_sand:get_wear() > 0 and reset:get_wear() == tree_wear
			and broken:get_name() == "sa_craft:axe_head_steel" and leaf_broken:get_name() == "sa_craft:axe_head_steel"
			and stones:get_name() == AXE and stones:get_wear() == 0
			and snow:get_name() == AXE and snow:get_wear() == 0 and made_free
			and frozen:get_name() == "sa_craft:axe_steel_nicked"
			and minetest.get_dig_params(tree, broken:get_tool_capabilities()).diggable == false
			and knife:get_wear() > 0 and blade_two == 0 and blade:get_wear() > 0,
			("%.1f s sharp, %.1f s blunt; on rock twice %s %d, thrice %s; sand %d, %d, reset %d (a cut %d); "
				.. "haft: wood %s, leaves %s; loose stones %s %d; snow %d; made things free %s; frozen %s; "
				.. "knife on boulders %d; blade on sand %d, %d"):format(
				sharp_s, blunt_s, two_on_stone:get_name(), two_on_stone:get_wear(), on_stone:get_name(),
				two_sand:get_wear(), three_sand:get_wear(), reset:get_wear(), tree_wear, broken:get_name(),
				leaf_broken:get_name(), stones:get_name(), stones:get_wear(), snow:get_wear(), tostring(made_free),
				frozen:get_name(), knife:get_wear(), blade_two, blade:get_wear()))
	end

	-- Honing, grinding out nicks, rehafting: at the crafting spot, with a
	-- sharpening stone (kept) made from three rocks and sand. An axe has several
	-- recipes; each is found by what it uses up.
	local function craft_from(output, item)
		for _, r in ipairs(crafting.recipes.crafting_spot) do
			if ItemStack(r.output):get_name() == output then
				for _, i in ipairs(r.items) do
					if ItemStack(i):get_name() == item then
						return crafting.perform_craft("sa_check", inv, "main", "main", r)
					end
				end
			end
		end
		return false
	end
	inv:set_size("main", 16)
	inv:set_list("main", {"sa_craft:rock 3", "default:sand 2"})
	local stones = craft("grinding_spot", "sa_craft:sharpening_stone")
		and inv:contains_item("main", "sa_craft:sharpening_stone 3")
	local dull_knife = ItemStack("sa_start:knife")
	dull_knife:set_wear(40000)
	inv:add_item("main", dull_knife)
	local honed = craft("crafting_spot", "sa_start:knife") and inv:get_stack("main", 3):get_wear() == 0
	inv:set_list("main", {"sa_craft:sharpening_stone", "sa_craft:axe_steel_nicked", "default:sand"})
	local ground = craft_from(AXE, "sa_craft:axe_steel_nicked") and inv:contains_item("main", AXE)
		and not inv:contains_item("main", "sa_craft:axe_steel_nicked") and not inv:contains_item("main", "default:sand")
	local old_head = ItemStack("sa_craft:axe_head_steel")
	old_head:set_wear(30000)
	inv:set_list("main", {old_head, "default:stick", "sa_craft:flake"})
	local rehafted = craft("crafting_spot", "sa_craft:haft") and craft_from(AXE, "sa_craft:axe_head_steel")
	local refitted = inv:get_stack("main", 1):get_name() == AXE and inv:get_stack("main", 1):get_wear() == 30000
		or inv:get_stack("main", 2):get_name() == AXE and inv:get_stack("main", 2):get_wear() == 30000
	check("three rocks and sand make sharpening stones; a stone hones a knife; with sand it grinds out "
		.. "nicks; a head with a new haft keeps its edge",
		stones and honed and ground and rehafted and refitted,
		("stones %s, honed %s, ground %s, rehafted %s, edge kept %s"):format(tostring(stones), tostring(honed),
			tostring(ground), tostring(rehafted), tostring(refitted)))

	-- Body fluids (sa_body.fluids): a day at rest at 20 C (the heat model's 46 g/h
	-- through sweat, skin and breath) costs about two litres; with nothing to drink,
	-- death comes in some days; thirst at 2% of the body's fluids, weak at 5%, unable
	-- to walk (a crawl, no jumps) at 10%, dead at 15%. You can drink, thirsty or not,
	-- as long as the stomach (a litre) has room; it passes on at a litre an hour, and
	-- what the body does not need is lost.
	do
		local Fl = sa_body.fluids
		local f = Fl.step(Fl.fresh(), 46, 24)
		local day = f.deficit
		local g, hours = Fl.fresh(), 0
		while not Fl.dead(g) and hours < 24 * 30 do
			Fl.step(g, 46, 1)
			hours = hours + 1
		end
		local function at(share)
			return {deficit = share * Fl.FLUIDS + 1e-9, stomach = 0}
		end
		local stages = Fl.note(at(0.005)) == nil and Fl.note(at(Fl.MILD)) == "mild" and Fl.note(at(Fl.THIRSTY)) == "thirsty"
			and Fl.speed(at(Fl.WEAK)) > 0.99 and Fl.speed(at((Fl.WEAK + Fl.LAME) / 2)) < 0.99
			and math.abs(Fl.speed(at(Fl.LAME)) - 0.2) < 0.01 and Fl.can_jump(at(0.09)) and not Fl.can_jump(at(Fl.LAME))
			and not Fl.dead(at(0.14)) and Fl.dead(at(Fl.DEATH))
		local d = Fl.fresh()
		local sips = 0
		while Fl.drink(d, 0.25) > 0 and sips < 10 do  -- not thirsty
			sips = sips + 1
		end
		local wasted = Fl.step(table.copy(d), 0, 1).deficit
		d.deficit = 3
		Fl.step(d, 0, 0.5)
		local half_hour, taken = d.stomach, 3 - d.deficit
		check("body fluids: a day at rest costs some 2 L, and without water death comes in some days; thirst, "
			.. "weakness, a crawl and death at 2, 5, 10 and 15% of the body's fluids; you drink, thirsty or not, a "
			.. "litre at a time, which passes on in an hour, what the body does not need lost",
			day > 1.5 and day < 2.5 and hours >= 72 and hours <= 168 and stages and sips == 4 and wasted == 0
			and math.abs(half_hour - 0.5) < 1e-6 and math.abs(taken - 0.5 + 0.5 * Fl.OTHER_MIN) < 1e-6,  -- less half an hour of the least urine
			("a day %.2f L, dead after %d h; stages %s; %d sips, unneeded left %.2f L short; half an hour on, "
				.. "%.2f L in the stomach, %.3f L taken up net"):format(day, hours, tostring(stages), sips, wasted,
				half_hour, taken))
	end

	-- Illness from what is swallowed (sa_body.illness): whether it comes is settled at
	-- the swallowing. An infection (water, raw food) shows about a game day later and
	-- lasts about a day, with diarrhoea and fever; food poisoning (spoiled food) shows
	-- within one to six hours and lasts half a day, vomiting as it begins and now and then
	-- after, with diarrhoea and no fever. One of each kind at a time, both at once; while
	-- one shows it costs water and wastes half the food; every illness has its cause; a
	-- state saved before there were kinds is an infection.
	do
		local Il = sa_body.illness
		local function always() return 0 end   -- always ill (random under any risk)
		local function never() return 1 end    -- never ill
		local function hours_until(s, test)  -- body hours of 1 h steps until test(s)
			local h = 0
			while not test(s) and h < 200 do
				Il.step(s, 1, never)
				h = h + 1
			end
			return h
		end
		local s = Il.fresh()
		local took = Il.swallow(s, "infection", 1 / 20, "still water", always)
		local ill_at_once = Il.ill(s)
		local again = Il.swallow(s, "infection", 1, "a fish, raw", always)  -- one of a kind at a time
		local onset = hours_until(s, function(x) return Il.ill(x, "infection") end)
		local note_ill = Il.note(s)
		local loss, fever, absorbed = Il.effects(s)
		local course = hours_until(s, function(x) return not Il.ill(x, "infection") end)
		local no_loss, no_fever, all_taken = Il.effects(Il.fresh())
		local missed = Il.swallow(Il.fresh(), "infection", 1 / 20, "still water", never)
		local no_risk = Il.swallow(Il.fresh(), "infection", 0, "boiled water", always)
		local spread = {}
		for i = 1, 200 do  -- the onset varies
			local r = Il.fresh()
			Il.swallow(r, "infection", 1, "a fish, raw", function() return (i - 0.5) / 200 end)
			spread[hours_until(r, function(x) return Il.ill(x, "infection") end)] = true
		end
		local varies = 0
		for _ in pairs(spread) do varies = varies + 1 end
		local said = Il.note(Il.fresh()) == nil
		local needs_cause = not pcall(Il.swallow, Il.fresh(), "infection", 1, "", always)
		local needs_kind = not pcall(Il.swallow, Il.fresh(), "plague", 1, "a rat", always)
		-- Food poisoning eaten while an infection shows: both run at once.
		local both = Il.fresh()
		Il.swallow(both, "infection", 1, "still water", always)
		hours_until(both, function(x) return Il.ill(x, "infection") end)
		Il.swallow(both, "poisoning", 1, "a fish, raw, spoiled", always)
		local events, vomits, began_poisoning, p_onset, at_once, first_vomit = {}, 0, nil, nil, false, nil
		for h = 1, 12 do
			for _, e in ipairs(Il.step(both, 1, always)) do  -- always: vomits each hour it can
				events[#events + 1] = e[1] .. " " .. e[2]
				if e[2] == "vomit" then
					vomits = vomits + 1
					first_vomit = first_vomit or h
				end
				if e[1] == "poisoning" and e[2] == "began" then began_poisoning, p_onset = true, h end
			end
			at_once = at_once or (Il.ill(both, "infection") and Il.ill(both, "poisoning"))
		end
		local p_loss, p_fever = 0, 0
		do
			local q = Il.fresh()
			Il.swallow(q, "poisoning", 1, "a fish, raw, spoiled", always)
			Il.step(q, 1, never)
			p_loss, p_fever = Il.effects(q)
		end
		local old = Il.migrate({cause = "still water", wait = 3, left = 20})
		local migrated = old.infection ~= nil and old.infection.cause == "still water" and old.infection.wait == 3
		check("illness: settled when swallowed; an infection shows about a game day later and lasts about a day, "
			.. "with diarrhoea and fever; food poisoning shows within 1 to 6 hours, vomiting as it begins and now "
			.. "and then after, with diarrhoea and no fever; one of each kind at a time, both at once; no cause or "
			.. "no such kind, no illness; an old saved state is an infection",
			took and not ill_at_once and not again and onset >= 18 and onset <= 31 and course >= 20 and course <= 29
			and note_ill ~= nil and said and loss > 0 and fever > 0 and absorbed < 1
			and no_loss == 0 and no_fever == 0 and all_taken == 1
			and not missed and not no_risk and varies > 5 and needs_cause and needs_kind
			and began_poisoning and p_onset == 1 and first_vomit == p_onset and vomits >= 2 and at_once and p_loss > 0 and p_fever == 0
			and migrated,
			("infection: took %s (at once %s, again %s), onset %d h, course %d h, note %s; ill %.3f L/h, fever %.1f, "
				.. "absorbed %.2f; well %.2f, %.1f, %.2f; missed %s, no risk %s, onsets %d, cause needed %s, kind "
				.. "needed %s; poisoning: began %s at hour %s, first vomit at hour %s, %d vomits, both at once %s, "
				.. "%.3f L/h, fever %.1f; "
				.. "migrated %s; events: %s")
				:format(tostring(took), tostring(ill_at_once), tostring(again), onset, course, tostring(note_ill),
					loss, fever, absorbed, no_loss, no_fever, all_taken, tostring(missed), tostring(no_risk),
					varies, tostring(needs_cause), tostring(needs_kind), tostring(began_poisoning),
					tostring(p_onset), tostring(first_vomit), vomits, tostring(at_once), p_loss, p_fever,
					tostring(migrated),
					table.concat(events, ", ")))
		-- Through the body: the diarrhoea's water on top of the usual, and the food
		-- half wasted; the fever makes a warm body shiver and sweat less.
		local Fl, E = sa_body.fluids, sa_body.effort
		local dry = Fl.step(Fl.fresh(), 46, 24)
		local runs = Fl.step(Fl.fresh(), 46, 24, Il.KINDS.infection.loss)
		local function fed_body(absorbed)
			local e = E.fresh()
			E.eat(e, 500, 0.1, 1)
			local before = e.reserve + e.fat + e.gut
			E.step(e, E.REST, 0, 0, 1, 600, false, false, absorbed)
			return before - (e.reserve + e.fat + e.gut), e.gut
		end
		local lost_well, gut_well = fed_body(nil)
		local lost_ill, gut_ill = fed_body(Il.KINDS.infection.absorbed)
		local passed = 500 * 4184 - gut_well  -- J that left the stomach in the step
		local wasted = lost_ill - lost_well   -- what the ill body did not take up
		-- The fever: three hours at rest, dressed in 1 clo. In mild air the body holds
		-- the warmer core the fever asks for; in cold air it cannot reach it, and only
		-- shivers a little more for trying (measured 2026-12-17, ROADMAP Phase 5).
		local function three_hours(heat, fever)
			local sit = {heat = heat, humidity = 50, y = 10, timeofday = 0.5, open_sky = false, exposure = 0,
				activity = "still", clothing = {clo = 1.0, core = 1.0, limbs = 1.0}, wet = 0, depth = 0}
			local env = sa_body.situation.env(sit, sa_body.P.area_head_neck / sa_body.P.area_core)
			env.fever = fever
			local st, out = sa_body.neutral_state(), nil
			for _ = 1, 180 do
				_, out = sa_body.step(st, env, 1)
			end
			return st.t_core, out.shivering, env.tdb
		end
		local mild_well = three_hours(95, 0)
		local mild_ill, _, mild_c = three_hours(95, Il.KINDS.infection.fever)
		local cold_well, shiver_well = three_hours(38, 0)
		local cold_ill, shiver_ill, cold_c = three_hours(38, Il.KINDS.infection.fever)
		check("illness through the body: the diarrhoea costs water besides the usual, half the food is wasted, "
			.. "and a fever holds a warmer core in mild air; in the cold the body cannot reach it and only "
			.. "shivers a little more",
			runs.deficit > dry.deficit + 1.4 and runs.deficit < dry.deficit + 1.6
			and passed > 0 and math.abs(wasted - passed * (1 - Il.KINDS.infection.absorbed)) < 1 and gut_ill == gut_well
			and mild_ill > mild_well + 1.0 and mild_ill < mild_well + Il.KINDS.infection.fever + 0.1
			and cold_ill > cold_well and cold_ill < cold_well + 0.8
			and shiver_ill > shiver_well and shiver_ill < shiver_well + 20,
			("a day: %.2f L well, %.2f L ill; of %.0f J that left the stomach, %.0f J wasted when ill (%.0f when "
				.. "well); three hours at %.0f C: core %.2f C well, %.2f C in fever; at %.0f C: %.2f and %.2f C, "
				.. "shivering %.0f and %.0f W"):format(dry.deficit, runs.deficit, passed, wasted, lost_well,
				mild_c, mild_well, mild_ill, cold_c, cold_well, cold_ill, shiver_well, shiver_ill))
	end

	-- Food that goes off (mods/sa_food, spoil.lua): fish and meat, raw or roasted, and
	-- whole animals, in three stages, by chance at a rate the air sets: a raw fish spoiled
	-- in a game day at 20 C on average, meat in two, roasted half as long again; a fifth as
	-- fast near 0 C, not at all frozen. Only the stage is kept, so like stages stack and a
	-- fresh one is a plain item; the name and picture say how far gone it is. Roasting and
	-- cutting up keep the stage. Eaten going off or spoiled, it may poison you, roasted or
	-- not; raw, it may also infect. Vomiting empties the stomach.
	do
		local Sp = sa_food
		local function raw_risk(name)  -- eaten raw, the risk of infection
			return Sp.FOODS[name] and Sp.FOODS[name].raw or 0
		end
		local rate20, rate_near0 = Sp.spoil_rate("sa_animals:fish", 20), Sp.spoil_rate("sa_animals:fish", 0.5)
		local rates = math.abs(rate20 - 2) < 1e-9 and Sp.spoil_rate("sa_animals:fish", 0) == 0
			and Sp.spoil_rate("sa_animals:fish", -5) == 0 and rate_near0 > rate20 / 6 and rate_near0 < rate20 / 4
			and math.abs(Sp.spoil_rate("sa_animals:fish_cooked", 20) - 2 / 1.5) < 1e-9
			and math.abs(Sp.spoil_rate("sa_animals:rabbit_meat", 20) - 1) < 1e-9
			and Sp.spoil_rate("sa_animals:pigeon", 20) > 0 and Sp.spoil_rate("sa_food:cattail_root", 20) == 0
			and math.abs(Sp.spoil_rate("sa_food:grubs", 20) - 1) < 1e-9
			and math.abs(Sp.spoil_rate("sa_food:worms", 20) - 1) < 1e-9
			and raw_risk("sa_food:grubs") > 0 and raw_risk("sa_food:worms") > 0
			and raw_risk("sa_food:grubs_cooked") == 0 and sa_fire.cooking["sa_food:grubs"] ~= nil
			and sa_fire.cooking["sa_food:worms"] == nil
			and math.abs(Sp.spoil_rate("sa_food:grubs_cooked", 20) - 1 / 1.5) < 1e-9
		-- An inventory of a fish, a roasted fish, an apple; looked at with chance always,
		-- never, and frozen.
		local list = {ItemStack("sa_animals:fish 3"), ItemStack("sa_animals:fish_cooked"), ItemStack("default:apple")}
		local inv = {get_list = function() return list end, set_stack = function(_, _, i, st) list[i] = st end}
		local function look(t, r) Sp.spoil_look(inv, "main", t, 0.01, function() return r end) end
		look(20, 1)
		local unmoved = Sp.stage(list[1]) == 0
		look(-5, 0)
		local frozen = Sp.stage(list[1]) == 0
		look(20, 0)
		local one = Sp.stage(list[1]) == 1 and Sp.stage(list[2]) == 1 and list[3]:get_meta():get_int("stage") == 0
			and list[1]:get_count() == 3
		look(20, 0)
		look(20, 0)
		local two = Sp.stage(list[1]) == 2 and Sp.stage(list[2]) == 2
		local says = list[1]:get_description():find("(spoiled)", 1, true) ~= nil
			and list[1]:get_meta():get_string("inventory_image"):find("sa_animals_fish_item.png", 1, true) ~= nil
		-- Like stages stack; a fresh one is a plain item; going off and fresh do not stack.
		local a = Sp.set_stage(ItemStack("sa_animals:fish"), 1)
		local merged = a:add_item(Sp.set_stage(ItemStack("sa_animals:fish"), 1)):is_empty() and a:get_count() == 2
		local fresh_plain = Sp.set_stage(Sp.set_stage(ItemStack("sa_animals:fish"), 2), 0):to_string()
			== ItemStack("sa_animals:fish"):to_string()
		local apart = not ItemStack("sa_animals:fish"):add_item(Sp.set_stage(ItemStack("sa_animals:fish"), 1)):is_empty()
		-- Roasting and cutting up keep the stage.
		local roasted = sa_fire.cooking["sa_animals:fish_gutted"].done(Sp.set_stage(ItemStack("sa_animals:fish_gutted"), 1))
		local roast_keeps = roasted:get_name() == "sa_animals:fish_cooked" and Sp.stage(roasted) == 1
		local meat = Sp.keep_stage(ItemStack("sa_animals:rabbit_meat 4"), {Sp.set_stage(ItemStack("sa_animals:rabbit"), 2)})
		local cut_keeps = Sp.stage(meat) == 2 and meat:get_count() == 4
		-- Eating: what the body is told it swallowed.
		local swallowed, swallow, eat_body = {}, sa_body.swallow, sa_body.eat
		sa_body.swallow = function(_, kind, risk, cause)
			swallowed[#swallowed + 1] = ("%s %.2f %s"):format(kind, risk, cause)
			return false
		end
		sa_body.eat = function() return true end
		local eater = {is_player = function() return true end, get_player_name = function() return "sa_check" end}
		local chat = minetest.chat_send_player
		minetest.chat_send_player = function() end
		sa_food.eat(Sp.set_stage(ItemStack("sa_animals:fish_gutted"), 1), eater)
		sa_food.eat(Sp.set_stage(ItemStack("sa_animals:fish_cooked"), 2), eater)
		sa_food.eat(ItemStack("sa_animals:fish_cooked"), eater)
		sa_body.swallow, sa_body.eat, minetest.chat_send_player = swallow, eat_body, chat
		local ate = table.concat(swallowed, " | ")
		-- Gutting a fish, cutting up a rabbit or a bird, with a blade at a crafting spot: the
		-- gutted fish or the meat, and offal, each as far gone as the animal was; a whole
		-- fish is not eaten or used as bait, offal is bait and not food.
		local gut_inv = minetest.create_detached_inventory("sa_check_gut", {})
		gut_inv:set_size("main", 8)
		gut_inv:add_item("main", "sa_start:knife")
		gut_inv:add_item("main", Sp.set_stage(ItemStack("sa_animals:fish 2"), 1))
		gut_inv:add_item("main", Sp.set_stage(ItemStack("sa_animals:rabbit"), 2))
		gut_inv:add_item("main", ItemStack("sa_animals:quail"))
		local function cut(from)  -- the crafting spot's recipe that uses `from`
			for _, r in ipairs(crafting.recipes.crafting_spot) do
				if r.items[1] == from then
					return crafting.perform_craft("sa_check", gut_inv, "main", "main", r)
				end
			end
			return false
		end
		local cuts = cut("sa_animals:fish") and cut("sa_animals:rabbit") and cut("sa_animals:quail")
		local got = {}  -- name count:stage, in order
		for _, st in ipairs(gut_inv:get_list("main")) do
			if not st:is_empty() then
				got[#got + 1] = ("%s %d:%d"):format(st:get_name(), st:get_count(), Sp.stage(st))
			end
		end
		table.sort(got)
		got = table.concat(got, ", ")
		local gutted = got == "sa_animals:bird_meat 1:0, sa_animals:fish 1:1, sa_animals:fish_gutted 1:1, "
			.. "sa_animals:offal 1:0, sa_animals:offal 1:1, sa_animals:offal 1:2, sa_animals:rabbit_meat 4:2, "
			.. "sa_start:knife 1:0"
		local fish_bait = sa_animals.traps.KINDS.fish_trap.bait
		local offal_rules = fish_bait["sa_animals:offal"] and not fish_bait["sa_animals:fish"]
			and sa_food.FOODS["sa_animals:offal"] == nil and sa_food.FOODS["sa_animals:fish"] == nil
			and Sp.spoil_rate("sa_animals:offal", 20) > Sp.spoil_rate("sa_animals:fish_gutted", 20)
		-- Vomiting empties the stomach.
		local b = {fluids = {stomach = 0.6, deficit = 0}, effort = {gut = 9e5, gut_kg = 0.3}}
		sa_body.vomit(b)
		local emptied = b.fluids.stomach == 0 and b.effort.gut == 0 and b.effort.gut_kg == 0
		check("food goes off: fish and meat, raw or roasted, whole animals, grubs and worms (raw, a risk; grubs "
			.. "roast, worms not), "
			.. "by chance at the air's rate (a raw fish in a day at 20 C, meat, grubs and worms in two, roasted half "
			.. "as long again, a fifth as fast near 0 C, frozen not "
			.. "at all); only the stage is kept, so like stages stack and fresh is a plain item; the name and picture "
			.. "say so; roasting and cutting up keep the stage; a fish is gutted and rabbits and birds cut up into "
			.. "meat and offal, which is bait, not food, as a whole fish is neither; eaten going off or spoiled it "
			.. "may poison, raw also infect; vomiting empties the stomach",
			rates and unmoved and frozen and one and two and says and merged and fresh_plain and apart
			and roast_keeps and cut_keeps and emptied and cuts and gutted and offal_rules
			and ate == "infection 0.10 a gutted fish, raw | poisoning 0.25 a gutted fish, raw, going off | poisoning "
				.. "0.75 a fish, roasted, spoiled",
			("rates %s (20 C %.2f, 0.5 C %.2f a day); unmoved %s, frozen %s, one stage %s, two %s, says %s; merged %s, "
				.. "fresh plain %s, apart %s; roast keeps %s, cut keeps %s; vomit empties %s; cut %s, offal rules %s, "
				.. "after cutting: %s; ate: %s")
				:format(tostring(rates), rate20, rate_near0, tostring(unmoved), tostring(frozen), tostring(one),
					tostring(two), tostring(says), tostring(merged), tostring(fresh_plain), tostring(apart),
					tostring(roast_keeps), tostring(cut_keeps), tostring(emptied), tostring(cuts),
					tostring(offal_rules), got, ate))
	end

	-- Food and fat (sa_body.effort): fasting from full at rest, fat and reserve are
	-- gone in 6.6 game days; energy is conserved
	-- through work, shivering, climbing, rest and eating; food eaten is taken up at
	-- 2.5 kcal a minute, into the reserve until it is full, then into fat; the
	-- stomach takes no more than it has room for.
	do
		local E, KCAL = sa_body.effort, 4184
		local f, hours = E.fresh(), 0
		while not E.starved(f) and hours < 24 * 30 do
			E.step(f, E.REST, 0, 0, 1, 3600, false, false)
			hours = hours + 1
		end
		local c = effort_with({reserve = 0.4 * E.RESERVE})
		local function store(s)
			return s.reserve + s.fat + s.gut
		end
		local before, spent = store(c), 0
		E.eat(c, 800, 0.2, 1)
		for i = 1, 600 do
			local work = i % 3 == 0 and 3 * E.REST or 0.8 * E.REST
			local shiver, climb = i % 5 == 0 and 150 or 0, i % 7 == 0 and E.climb(1, 0) or 0
			E.step(c, work, shiver, climb, 1, 60, i % 2 == 0, false)
			spent = spent + (work + shiver) * 60 + climb
		end
		local drift = store(c) - (before + 800 * KCAL - spent)
		local r = effort_with({reserve = 0.5 * E.RESERVE})
		local ate = E.eat(r, 1500, 0.3, 1)
		E.step(r, 0, 0, 0, 1, 3600, false, true)  -- nothing burnt, no refill (cold)
		local hour, fat_hour = (r.reserve - 0.5 * E.RESERVE) / KCAL, (r.fat - E.FAT) / KCAL
		for _ = 1, 10 do
			E.step(r, 0, 0, 0, 1, 3600, false, true)
		end
		local full, fat_gain = r.reserve / E.RESERVE, (r.fat - E.FAT) / KCAL
		local no_room = not E.eat(E.fresh(), 95, 0.182, 0.1)
		check("food and fat: fasting at rest, fat and reserve gone in 6.6 game days; energy conserved; food "
			.. "taken up at 2.5 kcal a minute, the reserve first, then fat; no eating without room",
			hours >= 158 and hours <= 160 and math.abs(drift) < 10 and ate and math.abs(hour - 150) < 1
			and math.abs(fat_hour) < 1e-6 and math.abs(full - 1) < 1e-9 and math.abs(fat_gain - 500) < 1
			and r.gut == 0 and r.gut_kg == 0 and no_room,
			("starved after %d h; drift %.3f J; first hour %.1f kcal to the reserve, %.3f to fat; then reserve "
				.. "%.0f%%, fat +%.1f kcal, stomach %.3f kg; no room %s"):format(hours, drift, hour, fat_hour,
				100 * full, fat_gain, r.gut_kg, tostring(no_room)))
	end

	-- Springs (sa_water.springs.flow), on made-up ground: a valley one square wide
	-- between high banks, falling from a spring at x = 0 to a hollow (x 6-8, ground
	-- at 2), over a rim (x 9, at 4) and down to the sea (x 15 on). The stream runs
	-- down; the hollow fills to the rim and no higher, and holds its water (no side
	-- of a pond square is lower than its water, unless it is the same pond); the water
	-- spills over the rim and runs on to the sea, where it stops. Where the made-up
	-- chunk ends (x 10 on), the water leaves for the next chunk at the height it
	-- reached, if nothing is known there.
	do
		local Sp = sa_water.springs
		local H = {[0] = 10, 9, 8, 7, 6, 5, 2, 2, 2, 4, 3, 3, 2, 2, 1}
		local function valley(x, z)
			if z ~= 0 or x < 0 then
				return "ground", 20
			elseif x >= 15 then
				return "water", 0
			end
			return "ground", H[x]
		end
		local list, exits = Sp.flow(valley, 0, 0, 100)
		local by = {}
		for _, w in ipairs(list) do
			by[w.x .. " " .. w.z] = w
		end
		local held = true
		for _, w in ipairs(list) do
			if w.y1 > w.y0 then
				for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
					local o = by[(w.x + d[1]) .. " " .. (w.z + d[2])]
					local k, y = valley(w.x + d[1], w.z + d[2])
					if not (o and o.y1 >= w.y1 or not o and k == "ground" and y >= w.y1) then
						held = false
					end
				end
			end
		end
		local pond = by["6 0"] and by["7 0"] and by["8 0"] and by["6 0"].y1 == 4 and by["8 0"].y1 == 4
		local spilt = by["9 0"] and by["14 0"] and by["14 0"].y1 == 1 and not by["15 0"] and #exits == 0
		local function cut(x, z)
			if x >= 10 then
				return "out"
			end
			return valley(x, z)
		end
		local _, left = Sp.flow(cut, 0, 0, 100)
		local edge = #left == 1 and left[1].x == 10 and left[1].z == 0 and left[1].level == 4
		-- Beyond the edge a bank is known (x 9 on, at 20): the water does not leave
		-- there, but fills the valley up to the spring's own height (10), no higher.
		local function banked(x, z)
			if x >= 9 then
				return "out", 20
			end
			return valley(x, z)
		end
		local lake, gone = Sp.flow(banked, 0, 0, 100)
		local top = 0
		for _, w in ipairs(lake) do
			top = math.max(top, w.y1)
		end
		local kept = #gone == 0 and top == 10
		-- Going on in the next chunk (x 11 on) from water at its level (x 10, at 3),
		-- the stream does not stop at the water it came from, but runs on to the sea.
		local function next_chunk(x, z)
			if x == 10 and z == 0 then
				return "water", 3
			end
			return valley(x, z)
		end
		local on = Sp.flow(next_chunk, 11, 0, 100, nil, 10, {x = 10, z = 0, y = 3})
		local went_on = #on == 4
		-- Reading the map (S.column), on a made-up chunk two columns wide (x 0-1) and
		-- what is known beyond it (x 2; x 3 not made): ground with a hole beneath is
		-- a sink; beyond the edge, made ground is "out" at its height, unmade has none.
		local id = minetest.get_content_id
		local area = VoxelArea:new({MinEdge = vector.new(0, 0, 0), MaxEdge = vector.new(3, 5, 0)})
		local data = {}
		local cols = {
			[0] = {"default:stone", "air", "default:dirt", "air", "air", "air"},
			{"default:stone", "default:stone", "default:dirt", "air", "air", "air"},
			{"default:stone", "default:stone", "air", "air", "air", "air"},
			{"ignore", "ignore", "ignore", "ignore", "ignore", "ignore"},
		}
		for x = 0, 3 do
			for y = 0, 5 do
				data[area:index(x, y, 0)] = id(cols[x][y + 1])
			end
		end
		local ctx = {data = data, area = area, minp = vector.new(0, 0, 0), maxp = vector.new(1, 5, 0)}
		local function col(x)
			local k, y = Sp.column(ctx, x, 0)
			return tostring(k) .. " " .. tostring(y)
		end
		local read = col(0) == "sink 2" and col(1) == "ground 2" and col(2) == "out 1" and col(3) == "out nil"
		check("springs: a stream runs downhill, fills a hollow to its rim and no higher, holds it, spills over the "
			.. "rim and runs on to the sea; at a chunk's edge it goes on into the next, unless the ground there is "
			.. "known to be higher, and there runs on; no pond rises above its spring; ground over a hole is a sink",
			pond and held and spilt and edge and kept and went_on and read,
			("%d squares of water; pond to the rim %s, held %s, on to the sea %s, left at the edge %s; against a "
				.. "bank %d left, water up to %d; on in the next chunk %d squares; map read %s, %s, %s, %s"):format(
				#list, tostring(pond), tostring(held), tostring(spilt), tostring(edge), #gone, top, #on, col(0), col(1),
				col(2), col(3)))
		-- Water plants in laid water (sa_food.water_plants.place): a made-up lake 200
		-- squares a side, a square deep (x 0-99), two (x 100-149), three (x 150-199),
		-- on grass, but on stone at x 0-9. Cattails stand only a square deep, rooted in
		-- soil, their top over the water; lilies a square or two deep; both in patches
		-- (of 20-square cells a square deep, some bare, some thick).
		-- Water laid over grass (a pond's) leaves it bare dirt (mods/sa_world).
		area = VoxelArea:new({MinEdge = vector.new(0, 0, 0), MaxEdge = vector.new(0, 3, 0)})
		data = {id("default:dirt"), id("default:dirt_with_grass"), id("air"), id("air")}
		ctx = {data = data, area = area, minp = area.MinEdge, maxp = area.MaxEdge}
		Sp.lay(ctx, {{x = 0, z = 0, y0 = 2, y1 = 2}})
		check("water laid over grass leaves it bare", data[area:index(0, 1, 0)] == id("default:dirt")
			and data[area:index(0, 2, 0)] == id("default:river_water_source"),
			("under the water %s"):format(minetest.get_name_from_content_id(data[area:index(0, 1, 0)])))
		local W = sa_food.water_plants
		area = VoxelArea:new({MinEdge = vector.new(0, -2, 0), MaxEdge = vector.new(199, 6, 199)})
		data = {}
		local p2, columns = {}, {}
		local C = {air = id("air"), grass = id("default:dirt_with_grass"), stone = id("default:stone"),
			water = id("default:river_water_source"), top = id("sa_food:cattail"), lily = id("flowers:waterlily_waving"),
			foot = id("sa_food:cattail_on_dirt"), lily_foot = id("sa_food:water_lily_on_dirt")}
		local function depth_at(x) return x < 100 and 1 or x < 150 and 2 or 3 end
		for x = 0, 199 do
			for z = 0, 199 do
				local d = depth_at(x)
				for y = -2, 6 do
					local i = area:index(x, y, z)
					data[i], p2[i] = y > 2 and C.air or y > 2 - d and C.water or (x < 10 and C.stone or C.grass), 0
				end
				columns[#columns + 1] = {x = x, z = z, y0 = 3 - d, y1 = 2}
			end
		end
		local grows = W.grows
		W.grows = function() return true end
		W.place({data = data, param2 = p2, area = area, minp = area.MinEdge, maxp = area.MaxEdge}, columns)
		W.grows = grows
		local tops, lilies, wrong, cells = {0, 0, 0}, {0, 0, 0}, 0, {}
		for x = 0, 199 do
			for z = 0, 199 do
				local d, above = depth_at(x), data[area:index(x, 3, z)]
				if above == C.top then
					tops[d] = tops[d] + 1
					local foot = area:index(x, 1, z)
					wrong = wrong + ((data[foot] == C.foot and p2[foot] == 16 and x >= 10) and 0 or 1)
					if x >= 10 then
						local c = math.floor(x / 20) * 10 + math.floor(z / 20)
						cells[c] = (cells[c] or 0) + 1
					end
				elseif above == C.lily then
					lilies[d] = lilies[d] + 1
					local foot = area:index(x, 2 - d, z)
					wrong = wrong + ((data[foot] == C.lily_foot and p2[foot] == 16 * d) and 0 or 1)
				end
			end
		end
		local bare, thick = 0, 0
		for cx = 0, 4 do
			for cz = 0, 9 do
				local n = cells[cx * 10 + cz] or 0
				bare, thick = bare + (n == 0 and 1 or 0), thick + (n >= 80 and 1 or 0)
			end
		end
		local where = W.grows("lily", "deciduous_forest") and not W.grows("lily", "grassland")
			and W.grows("cattail", "taiga") and not W.grows("cattail", "tundra") and not W.grows("cattail", "icesheet_ocean")
			and not W.grows("cattail", "desert_ocean") and not W.grows("cattail", "sandstone_desert")
			and W.grows("cattail", "desert", true) and W.grows("cattail", "cold_desert", true) and W.grows("cattail", "savanna_shore")
		check("in water laid, cattails stand a square deep, rooted in soil, lilies a square or two deep; both in patches; "
			.. "cattails but in the cold, and in the deserts only at springs; lilies in the broadleaf forest, savanna and "
			.. "rainforest",
			tops[1] > 0 and tops[2] == 0 and tops[3] == 0 and wrong == 0 and lilies[1] + lilies[2] > 0 and lilies[3] == 0
			and bare >= 5 and thick >= 5 and where,
			("cattails by depth %d, %d, %d (%d wrong); lilies %d, %d, %d; 20-square cells bare %d, a fifth or more %d; biomes %s")
				:format(tops[1], tops[2], tops[3], wrong, lilies[1], lilies[2], lilies[3], bare, thick, tostring(where)))
	end

	-- Hard work (sa_body.dig_work): chopping wood, digging earth (by hand, if the
	-- tool cannot), prying a boulder cost stamina, by the dig's time; gathering leaves,
	-- picking up a rock, taking up ash cost nothing besides (out of breath, a dig does
	-- nothing: fire_in_world). Steady hard work from fresh leaves you out of breath in
	-- about two minutes; digging alone never does.
	do
		local E, W = sa_body.effort, sa_body.situation
		local function digger(item)
			return {is_player = function() return true end, get_player_name = function() return "sa_check" end,
				get_wielded_item = function() return ItemStack(item) end}
		end
		local axe = digger("default:axe_steel")
		local function work(node, who)
			return sa_body.dig_work({name = node}, who or axe)
		end
		local chop_s = minetest.get_dig_params(minetest.registered_nodes["default:tree"].groups,
			ItemStack("default:axe_steel"):get_tool_capabilities()).time
		local hard = math.abs(work("default:tree") - sa_body.hard_work(chop_s)) < 1 and work("default:dirt") > 0
			and work("sa_craft:boulder") > 0 and work("default:dirt", digger("")) > 0
		local light = work("default:leaves") == 0 and work("default:grass_1") == 0 and work("sa_craft:rock") == 0
			and work("sa_fire:ash") == 0 and work("sa_craft:flint_nodule") == 0
		local function until_winded(watts)
			local st, t = E.fresh(), 0
			while st.stamina > 0 and t < 1200 do
				E.step(st, watts, 0, 0, 1, 72, false, false)
				t = t + 1
			end
			return t
		end
		local dig_w = W.MET.digging * E.MET_W
		local hard_t, light_t = until_winded(dig_w + sa_body.hard_work(1)), until_winded(dig_w)
		check("hard work (chopping, digging earth, a boulder, grinding) costs stamina by the dig's time, "
			.. "gathering and picking up nothing besides; steady hard work from fresh leaves you out of breath "
			.. "in about two minutes, digging alone never",
			hard and light and hard_t >= 90 and hard_t <= 180 and light_t == 1200,
			("tree %d J (%.1f s), dirt %d, boulder %d, dirt by hand %d; leaves %d, rock %d, ash %d; "
				.. "winded after %d s hard, %d s digging"):format(work("default:tree"), chop_s, work("default:dirt"),
				work("sa_craft:boulder"), work("default:dirt", digger("")), work("default:leaves"),
				work("sa_craft:rock"), work("sa_fire:ash"), hard_t, light_t))
	end

	-- The stone axe: its head a hard rock pecked with another rock (kept) at a
	-- grinding spot, not at the crafting spot, not from one rock, nor desert rock,
	-- into a blank; the blank ground at the spot by holding the dig key, a step of
	-- five seconds each dig, keeping what is done, 36 steps in all, the spot staying;
	-- ground through, a head with a keen edge; fitted to a haft with cord, a stone axe.
	inv:set_list("main", {"sa_craft:rock", "default:sand", "sa_craft:haft", "sa_craft:cord"})
	local one_rock = craft("grinding_spot", "sa_craft:axe_blank_stone")
	inv:set_list("main", {"sa_craft:desert_rock 2", "default:sand"})
	local soft_rock = craft("grinding_spot", "sa_craft:axe_blank_stone")
	inv:set_list("main", {"sa_craft:rock", "sa_craft:desert_rock", "default:sand", "sa_craft:haft", "sa_craft:cord"})
	local two_rocks = craft("grinding_spot", "sa_craft:axe_blank_stone")
	local slot
	for i, st in ipairs(inv:get_list("main")) do
		if st:get_name() == "sa_craft:axe_blank_stone" then
			slot = i
		end
	end
	local held = slot and inv:get_stack("main", slot) or ItemStack("")
	local unground = held:get_wear() == 65535
	local grinder = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
		get_wielded_item = function() return ItemStack(held) end, set_wielded_item = function(_, st) held = st end}
	local spot = minetest.registered_nodes["sa_craft:grinding_spot"]
	-- Each step is hard work (sa_body.exert); out of breath, a step does nothing.
	local exert, spent = sa_body.exert, 0
	sa_body.exert = function() return false end
	spot.on_dig(vector.new(0, 0, 0), {name = "sa_craft:grinding_spot"}, grinder)
	local breathless = held:get_wear() == 65535
	sa_body.exert = function(_, joules)
		spent = spent + joules
		return true
	end
	local steps, stays, keeps = 0, true, true
	while held:get_name() == "sa_craft:axe_blank_stone" and steps < 50 do
		local before = held:get_wear()
		stays = stays and spot.on_dig(vector.new(0, 0, 0), {name = "sa_craft:grinding_spot"}, grinder) == false
		steps = steps + 1
		keeps = keeps and (held:get_name() ~= "sa_craft:axe_blank_stone" or held:get_wear() < before)
	end
	sa_body.exert = exert
	local step_s = dig_time("sa_craft:grinding_spot", minetest.registered_items["sa_craft:axe_blank_stone"].tool_capabilities)
	local keen = held:get_name() == "sa_craft:axe_head_stone" and held:get_wear() == 0
	if slot then
		inv:set_stack("main", slot, held)
	end
	local fitted = craft_from("sa_craft:axe_stone", "sa_craft:axe_head_stone")
	check("a stone axe blank is pecked at a grinding spot from a hard rock with another (kept); held there with "
		.. "the dig key it is ground, five seconds a step, each step hard work (none out of breath), keeping "
		.. "what is done, 36 steps to a keen head; the hand still takes the spot up; fitted with a haft and "
		.. "cord the head is a stone axe",
		not one_rock and not soft_rock and two_rocks and unground and steps == 36 and stays and keeps and keen
		and breathless and math.abs(spent - 36 * sa_body.hard_work(5)) < 1
		and step_s == 5 and dig_time("sa_craft:grinding_spot") ~= nil and fitted
		and inv:contains_item("main", "sa_craft:axe_stone") and inv:contains_item("main", "sa_craft:desert_rock")
		and find_recipe("crafting_spot", "sa_craft:axe_head_stone") == nil
		and find_recipe("grinding_spot", "sa_craft:axe_head_stone") == nil
		and dig_time("default:stone", minetest.registered_items["sa_craft:axe_stone"].tool_capabilities) == nil,
		("one rock %s, desert rock %s, two rocks %s, unground %s, %d steps of %s s, %d J, breathless %s, "
			.. "spot stays %s, keeps %s, keen %s, fitted %s"):format(tostring(one_rock), tostring(soft_rock),
			tostring(two_rocks), tostring(unground), steps, tostring(step_s), spent, tostring(breathless),
			tostring(stays), tostring(keeps), tostring(keen), tostring(fitted)))
	do
		-- Any cord: grass cord before nylon, shoelaces last, whatever slots they are in
		-- (the user, 2026-12-03: fitting a stone axe took the laces with nylon cord at hand).
		local fit  -- fitting a head (not honing, which also gives a stone axe)
		for _, r in ipairs(crafting.recipes.crafting_spot) do
			if ItemStack(r.output):get_name() == "sa_craft:axe_stone" and r.items[1] == "sa_craft:axe_head_stone" then
				fit = r
			end
		end
		local function cord_taken(list)
			inv:set_list("main", list)
			for _, st in ipairs(fit and crafting.find_required_items(inv, "main", fit) or {}) do
				if minetest.get_item_group(st:get_name(), "cord") > 0 then
					return st:get_name()
				end
			end
		end
		local parts = {"sa_craft:axe_head_stone", "sa_craft:haft"}
		local all = cord_taken({"sa_start:shoelace 2", "sa_start:cord 4", "sa_craft:cord", parts[1], parts[2]})
		local no_grass = cord_taken({"sa_start:shoelace 2", parts[1], parts[2], "sa_start:cord 4"})
		local laces = cord_taken({"sa_start:shoelace 2", parts[1], parts[2]})
		check("a recipe takes grass cord before nylon, shoelaces last, whatever the slots",
			all == "sa_craft:cord" and no_grass == "sa_start:cord" and laces == "sa_start:shoelace",
			("all three: %s; nylon and laces: %s; laces: %s"):format(tostring(all), tostring(no_grass), tostring(laces)))
	end
	local function spot_recipe(output)
		for _, r in ipairs(crafting.recipes.crafting_spot) do
			if ItemStack(r.output):get_name() == output then
				return r
			end
		end
	end
	do
		-- Any tinder: banknotes last, whatever slots they are in (the user, 2026-12-04:
		-- shavings before money, "As with the cord").
		local stack_recipe = spot_recipe("sa_fire:fire_stack")
		local function tinder_taken(list)
			inv:set_list("main", list)
			local taken = {}
			for _, st in ipairs(stack_recipe and crafting.find_required_items(inv, "main", stack_recipe) or {}) do
				if minetest.get_item_group(st:get_name(), "tinder") > 0 then
					taken[#taken + 1] = st:to_string()
				end
			end
			return table.concat(taken, " ")
		end
		local plenty = tinder_taken({"sa_start:cash 3", "default:stick 4", "sa_fire:shavings 2"})
		local short = tinder_taken({"sa_start:cash 3", "default:stick 4", "sa_fire:shavings"})
		check("a fire stack takes shavings before banknotes, whatever the slots",
			plenty == "sa_fire:shavings 2" and short == "sa_fire:shavings sa_start:cash",
			("shavings for both: %s; for one: %s"):format(plenty, short))
	end
	do
		-- Stack sizes by bulk (mods/sa_world, stacks.lua).
		local sizes = {}
		for _, name in ipairs({"default:dirt", "default:sand", "default:clay", "default:gravel", "default:snowblock",
				"default:ice", "default:tree", "default:wood", "sa_world:slope_dirt", "sa_shelter:bedding",
				"sa_start:sleeping_pad", "default:leaves", "default:pine_needles", "default:snow", "default:grass_1",
				"default:sapling", "sa_craft:rock", "default:apple", "default:stick", "sa_craft:haft", "default:flint",
				"sa_craft:sharpening_stone", "default:iron_lump", "default:clay_lump", "sa_fire:shavings",
				"sa_start:cash", "sa_start:cord", "default:blueberries"}) do
			sizes[#sizes + 1] = ItemStack(name):get_stack_max()
		end
		local got = table.concat(sizes, " ")
		check("stacks by bulk, as in Exile: blocks (earth, sand, clay, gravel, snow, ice, logs, planks, slopes) and "
			.. "mats one to a slot; leaves, a layer of snow, plants, saplings, rocks, apples, sticks, hafts, flint, "
			.. "sharpening stones and lumps 8; small things 16",
			got == "1 1 1 1 1 1 1 1 1 1 1 8 8 8 8 8 8 8 8 8 8 8 8 8 16 16 16 16", got)
	end
	local steel_s = dig_time("default:tree", minetest.registered_items["default:axe_steel"].tool_capabilities)
	local stone_s = dig_time("default:tree", minetest.registered_items["sa_craft:axe_stone"].tool_capabilities)
	-- Minetest Game's steel axe takes 0.7 s a trunk; here half as long again.
	check("a steel axe fells a trunk in half as long again as in Minetest Game; a stone axe at about a third "
		.. "of its speed",
		math.abs(steel_s - 1.05) < 0.05 and stone_s > 2.5 * steel_s and stone_s < 4 * steel_s,
		("a trunk in %.2f s, steel %.2f s"):format(stone_s, steel_s))
	-- The hand axe: knapped (at the crafting spot) from a grey rock or flint with a
	-- rock kept, not from desert rock; it cuts brush in a third of the hand's time
	-- or less, and cannot fell a tree.
	inv:set_list("main", {"sa_craft:desert_rock 2"})
	local from_desert = false
	for _, r in ipairs(crafting.recipes.crafting_spot) do
		if r.output == "sa_craft:hand_axe" then
			from_desert = from_desert or crafting.perform_craft("sa_check", inv, "main", "main", r)
		end
	end
	inv:set_list("main", {"sa_craft:rock 2"})
	local from_rock = craft_from("sa_craft:hand_axe", "sa_craft:rock")
	inv:set_list("main", {"default:flint", "sa_craft:rock"})
	local from_flint = craft_from("sa_craft:hand_axe", "default:flint") and inv:contains_item("main", "sa_craft:rock")
	local hand_axe = minetest.registered_items["sa_craft:hand_axe"].tool_capabilities
	local brush_s, by_hand_s = dig_time("default:bush_stem", hand_axe),
		dig_time("default:bush_stem", minetest.registered_items[""].tool_capabilities)
	check("a hand axe is knapped from grey rock or flint, not desert rock; it cuts brush, not trees",
		not from_desert and from_rock and from_flint and brush_s and brush_s <= by_hand_s / 3
		and dig_time("default:tree", hand_axe) == nil and dig_time("default:acacia_bush_stem", hand_axe) == brush_s,
		("desert %s, rock %s, flint %s; brush %s s, by hand %s s"):format(tostring(from_desert), tostring(from_rock),
			tostring(from_flint), tostring(brush_s), tostring(by_hand_s)))
	-- A tool is a better hand: at whatever the hand gathers, any tool, a blunt edge
	-- too, beats a stick, and a stick beats the hand (an item that cannot dig a
	-- node is a bare hand there, as in the engine); a water bottle, no tool, is a
	-- hand; the stone axe cuts brush no slower than the hand axe. Soil wears an
	-- edge; brush does not.
	local function with(node, caps)
		return caps and dig_time(node, caps) or dig_time(node)
	end
	local function caps_of(item)
		return minetest.registered_items[item].tool_capabilities
	end
	local blunt = ItemStack("sa_start:knife")
	blunt:set_wear(65535)
	blunt = sa_craft.show_edge(blunt)
	local wrong = {}
	for _, node in ipairs({"default:dirt", "default:gravel", "default:grass_1", "default:leaves",
			"default:bush_stem", "sa_craft:boulder"}) do
		local by_hand, stick_t = dig_time(node), with(node, caps_of("default:stick"))
		if not (stick_t < by_hand) or with(node, caps_of("sa_start:plastic_bottle")) ~= by_hand
				or with(node, caps_of("sa_craft:axe_blank_stone")) ~= by_hand then
			wrong[#wrong + 1] = ("%s: hand %s, stick %s"):format(node, by_hand, stick_t)
		end
		for name, def in pairs(minetest.registered_items) do
			if name ~= "" and def.tool_capabilities and name ~= "default:stick" and not def._grinds_into
					and not (with(node, def.tool_capabilities) < stick_t) then
				wrong[#wrong + 1] = ("%s: %s %s, stick %s"):format(node, name, with(node, def.tool_capabilities), stick_t)
			end
		end
		if not (with(node, blunt:get_tool_capabilities()) < stick_t) then
			wrong[#wrong + 1] = node .. ": blunt knife"
		end
	end
	local knife = caps_of("sa_start:knife")
	local groups = function(node) return minetest.registered_nodes[node].groups end
	check("any tool, even blunt, gathers faster than a stick, a stick faster than the hand; a bottle, or a "
		.. "blank being ground, is a hand; soil wears an edge",
		#wrong == 0 and with("default:bush_stem", caps_of("sa_craft:axe_stone")) <= brush_s
		and minetest.get_dig_params(groups("default:dirt"), knife).wear > 0
		and minetest.get_dig_params(groups("default:bush_stem"), knife).wear == 0,
		table.concat(wrong, "; "))
	inv:set_size("main", 8)

	-- Wood and fire materials.
	-- Splitting: by any recipe for sticks; the first that works.
	local function splits(list)
		inv:set_list("main", list)
		for _, r in ipairs(crafting.recipes.crafting_spot) do
			if ItemStack(r.output):get_name() == "default:stick"
					and crafting.perform_craft("sa_check", inv, "main", "main", r) then
				return true
			end
		end
		return false
	end
	local axe_alone = splits({"default:tree", "default:axe_steel"})
	local stone_axe = splits({"default:pine_tree", "sa_craft:axe_stone"})
	local batoned = splits({"default:tree", "sa_start:knife", "default:stick"})
		and inv:contains_item("main", "default:stick 9")
	check("a log splits into sticks with an axe alone, or a sheath knife and a baton (kept); "
		.. "not a knife alone, nor a pocket knife",
		axe_alone and stone_axe and batoned and not splits({"default:tree", "sa_start:knife"})
		and not splits({"default:tree", "default:stick", "sa_start:pocket_knife"}),
		("axe %s, stone axe %s, knife and baton %s"):format(tostring(axe_alone), tostring(stone_axe),
			tostring(batoned)))
	inv:set_list("main", {"default:stick 2"})
	local no_blade = craft("crafting_spot", "sa_fire:shavings")
	inv:add_item("main", "sa_craft:flake")
	check("shavings are carved from a stick with a blade", not no_blade and craft("crafting_spot", "sa_fire:shavings")
		and inv:contains_item("main", "sa_fire:shavings"))
	inv:set_list("main", {"default:grass_1 2", "default:stick 4"})
	local green = craft("crafting_spot", "sa_fire:fire_stack")
	inv:set_list("main", {"default:dry_grass_1", "sa_fire:shavings", "default:stick 4"})
	check("a fire stack from dead grass or shavings and four sticks; green grass is not tinder",
		not green and craft("crafting_spot", "sa_fire:fire_stack")
		and inv:contains_item("main", "sa_fire:fire_stack") and not inv:contains_item("main", "default:stick"))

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
	local dress = {}
	for _, c in ipairs(sa_start.conditions) do
		dress[c.id] = c.clothing
	end
	local base = {heat = 5, humidity = 50, y = 0, timeofday = 0.5, open_sky = true, exposure = 1,
		activity = "still", clothing = dress.unprepared, wet = 0, depth = 0}
	local swim = table.copy(base)
	swim.depth, swim.wet = 3, 1
	local o_swim, o_dry = run_body(swim, 30), run_body(base, 30)
	check("half an hour in icy water chills far more than in the air beside it",
		o_swim.t_limbs < 32 and o_swim.t_limbs < o_dry.t_limbs - 2 and o_swim.q_water > 300,
		("limbs %.1f in water, %.1f in air"):format(o_swim.t_limbs, o_dry.t_limbs))
	local o_long = run_body(swim, 90)
	check("an hour and a half in it: limbs fail, then blackout", o_long.limbs_fail and o_long.blackout,
		("limbs %.1f, core %.1f"):format(o_long.t_limbs, o_long.t_core))
	do  -- Controls and skins solved together (2026-12-04): standing still on a
		-- clear night in grassland, partly dressed, shivering held steady from step
		-- to step; taking the controls from the last step's skins, it flipped
		-- between about 50 and 420 W.
		local night = {heat = 50, humidity = 50, y = 10, timeofday = 0.1, open_sky = true, exposure = 1,
			activity = "still", clothing = dress.partly, wet = 0, depth = 0}
		local s, env = M.neutral_state(), W.env(night, head)
		for _ = 1, 480 do
			M.step(s, env)
		end
		local lo, hi = math.huge, 0
		for _ = 1, 6 do
			local _, o = M.step(s, env, 0.126)  -- a real second at the game's clocks
			lo, hi = math.min(lo, o.shivering), math.max(hi, o.shivering)
		end
		check("shivering holds steady from step to step, not flipping", hi > 50 and hi - lo < 5,
			("shivering %.0f to %.0f W"):format(lo, hi))
	end
	local wading = table.copy(base)
	wading.depth = 1
	local w = W.cloth_water(0, wading, {cloth_dry = 0}, 1, M.P.area_core, M.P.area_limbs, head)
	local after = W.cloth_water(w, base, {cloth_dry = 300}, 60, M.P.area_core, M.P.area_limbs, head)
	check("wading wets the clothes in part; they dry in the air",
		w > 0 and w < W.holds(base.clothing) and after < w)

	-- Starting conditions: warmer clothes the better prepared, and in a soaked
	-- night in the taiga (midnight, -5 C, 1 m/s wind, standing) the better
	-- prepared stay warmer.
	local c = sa_start.conditions
	check("three starting conditions, more clothing the better prepared", #c == 3
		and c[1].clothing.clo > c[2].clothing.clo and c[2].clothing.clo > c[3].clothing.clo)
	local night = {heat = 25, humidity = 70, y = 0, timeofday = 0, open_sky = true, exposure = 1,
		activity = "still", wet = 1, depth = 0}
	local limbs = {}
	for i, cond in ipairs(c) do
		night.clothing = cond.clothing
		limbs[i] = run_body(night, 90).t_limbs
	end
	check("in a soaked night the better prepared stay warmer", limbs[1] > limbs[2] and limbs[2] > limbs[3],
		("limbs after 90 body minutes: %.1f, %.1f, %.1f"):format(limbs[1], limbs[2], limbs[3]))

	-- Stamina and reserve (effort.lua), on the game's clocks: one real second is
	-- `game_min` game minutes.
	local E = sa_body.effort
	local game_min = tonumber(minetest.settings:get("time_speed")) / 60
	local energy_s = game_min * tonumber(minetest.settings:get("stay_alive_energy_clock")) * 60
	local walk = W.MET.moving * E.MET_W
	local e = E.fresh()
	for _ = 1, 600 do E.step(e, walk, 0, 0, 1, energy_s) end
	local noon = E.tired(e)
	for _ = 1, 600 do E.step(e, walk, 0, 0, 1, energy_s) end
	check("walking on the level from 06:00 leaves you tired by 18:00, not by noon", not noon and E.tired(e),
		("reserve %.0f kcal"):format(e.reserve / 4184))
	local tired_at = e.reserve
	local upright = table.copy(e)
	for _ = 1, 800 do
		E.step(e, W.MET.lying * E.MET_W, 0, 0, 1, energy_s, true)
		E.step(upright, W.MET.still * E.MET_W, 0, 0, 1, energy_s, false)
	end
	check("eight hours lying down restore most of the reserve; standing, much less",
		e.reserve > 0.85 * E.RESERVE and tired_at < upright.reserve and upright.reserve < 0.6 * E.RESERVE,
		("lying %.0f%%, standing %.0f%%"):format(100 * e.reserve / E.RESERVE, 100 * upright.reserve / E.RESERVE))
	local shivering = effort_with({reserve = 0.5 * E.RESERVE})
	local past_shivering = table.copy(shivering)
	for _ = 1, 300 do
		E.step(shivering, W.MET.lying * E.MET_W, 2 * E.SHIVERING, 0, 1, energy_s, true, false)
		E.step(past_shivering, W.MET.lying * E.MET_W, 0, 0, 1, energy_s, true, true)
	end
	check("a cold body is not resting: lying down, shivering or hypothermic past shivering, the reserve does not refill",
		shivering.reserve < 0.5 * E.RESERVE and past_shivering.reserve <= 0.5 * E.RESERVE,
		("after three game hours, from 50%%: shivering %.0f%%, hypothermic %.0f%%"):format(
			100 * shivering.reserve / E.RESERVE, 100 * past_shivering.reserve / E.RESERVE))
	e = E.fresh()
	local blocks = 0
	while E.can_jump(e) and blocks < 200 do
		E.step(e, walk, 0, E.climb(1, 0), 1, energy_s)
		blocks = blocks + 1
	end
	for _ = 1, 120 do E.step(e, W.MET.still * E.MET_W, 0, 0, 1, energy_s) end
	check("climbing a block a second takes your stamina in under a minute; two minutes' rest gives it back",
		blocks > 10 and blocks < 60 and e.stamina > 0.6 * E.W0,
		("%d blocks; stamina after rest %.0f%%"):format(blocks, 100 * e.stamina / E.W0))

	-- Swimming, through M.advance as in play, at the game's 2 nodes a second (the
	-- user, 2026-12-02: about what walking uphill costs): stamina runs out within a
	-- minute, as climbing a block a second takes it, and floating does not; the reserve
	-- goes faster than walking; its heat goes to the water, so in icy water the
	-- swimmer's body is the floater's.
	local function swim_minute(depth, activity, nodes_s, pace, run_m_s)
		local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), clothing = dress.partly}
		local sit = {heat = 0, humidity = 50, y = 0, timeofday = 0.5, open_sky = true, exposure = 1,
			activity = activity, pace = pace, clothing = dress.partly, wet = depth > 0 and 1 or 0, depth = depth}
		local out, spent_at
		for s = 1, 60 do
			_, out = M.advance(b, sit, 1, game_min, E.run(run_m_s or 0), E.swim(nodes_s, pace))
			spent_at = spent_at or (not E.can_jump(b.effort) and s) or nil
		end
		return b.effort, out, spent_at
	end
	local e_swim, o_swim, swim_s = swim_minute(3, "swimming", 2)
	local e_float, o_float = swim_minute(3, "still", 0)
	local e_walk = swim_minute(0, "moving", 0)
	check("swimming runs stamina out within a minute, as climbing does, and the reserve faster than walking; "
		.. "floating does not; in icy water swimming warms no one",
		swim_s ~= nil and e_walk.stamina == E.W0 and e_float.stamina == E.W0
		and E.RESERVE - e_swim.reserve > E.RESERVE - e_walk.reserve
		and o_swim.t_core == o_float.t_core and o_swim.t_limbs == o_float.t_limbs,
		("stamina out after %s s swimming; in a real minute, reserve spent %.0f kcal swimming, %.0f walking"):format(
			tostring(swim_s), (E.RESERVE - e_swim.reserve) / 4184, (E.RESERVE - e_walk.reserve) / 4184))

	-- Paces (the user, 2026-12-02): without the Special key you swim at half the fast
	-- pace, which you can keep up, at about half the reserve (the user: "say 180" a
	-- real minute fast, "something like 90" slow); with it, on land, you run, at
	-- Luanti's walk (4 m/s) times W.RUN, which costs the reserve more for the distance
	-- than walking does and (the user, 2026-12-06) takes your stamina within about a
	-- minute, as walking uphill does.
	local e_slow, _, slow_s = swim_minute(3, "swimming", 2 * W.SLOW_SWIM, W.SLOW_SWIM)
	local e_run, _, run_s = swim_minute(0, "running", 0, nil, 4 * W.RUN)
	local function spent(e) return (E.RESERVE - e.reserve) / 4184 end
	local per_metre = spent(e_run) / W.RUN / spent(e_walk)
	check("the slow swim can be kept up and costs about half the fast; running costs the reserve more for "
		.. "the distance than walking, and takes your stamina within about a minute",
		slow_s == nil and spent(e_slow) < 0.6 * spent(e_swim) and spent(e_slow) > spent(e_float)
		and per_metre > 1.3 and per_metre < 2.5 and run_s ~= nil and run_s > 30,
		("in icy water, a real minute's reserve: fast %.0f kcal, slow %.0f, floating %.0f; on land, walking "
			.. "%.0f, running %.0f (%.1f times as much a metre); out of breath after %s s running"):format(
			spent(e_swim), spent(e_slow), spent(e_float), spent(e_walk), spent(e_run), per_metre, tostring(run_s)))

	-- A dry night in snow country, standing, through M.advance as in play: the
	-- unprepared shiver their reserve away, then on fat, until shivering is spent and
	-- fades (effort.lua, shivering endurance); their limbs fail before dawn, and they
	-- black out by morning (the user, 2026-12-09: such a night "should have a pretty good
	-- chance of dying"). The prepared shiver a little, which costs them a fifth of the
	-- reserve.
	local function stand_night(clothing)
		local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), clothing = clothing}
		local sit = {heat = 0, humidity = 50, y = 0, open_sky = true, exposure = 1, activity = "still",
			clothing = clothing, wet = 0, depth = 0}
		local out, low, at = nil, 1, {}
		for t = 1, 1600 do  -- from 18:00 to 10:00
			sit.timeofday = (18 / 24 + t * game_min / 1440) % 1
			_, out = M.advance(b, sit, 1, game_min, 0)
			low = math.min(low, b.effort.reserve / E.RESERVE)
			for _, k in ipairs({"limbs_fail", "blackout"}) do
				at[k] = at[k] or out[k] and (18 + t * game_min / 60) % 24
			end
			if out.blackout then break end
		end
		return out, low, at
	end
	local _, low_u, at_u = stand_night(dress.unprepared)
	local o_p, low_p, at_p = stand_night(dress.prepared)
	check("a dry night in snow country kills the unprepared: the reserve gone, shivering spent, limbs failing before "
		.. "dawn, then blackout; the prepared keep more than half their reserve",
		low_u < 0.05 and at_u.limbs_fail and at_u.limbs_fail < 7 and at_u.blackout ~= nil
		and not at_p.limbs_fail and low_p > 0.5,
		("unprepared: lowest reserve %.0f%%, limbs fail at %s h, blackout at %s h; prepared: limbs %.1f, lowest "
			.. "reserve %.0f%%"):format(100 * low_u, tostring(at_u.limbs_fail), tostring(at_u.blackout), o_p.t_limbs,
			100 * low_p))
	-- Shivering endurance (effort.lua): 37 h at 200 W, 3 h at 65% of the most; at the most,
	-- spent within the hour; then it fades 17% an hour; not shivering, it comes back.
	do
		local s = effort_with({})
		local hard = 0
		while (s.shiver_spent or 0) == 0 and hard < 3600 do
			E.shiver_step(s, E.SHIVER_MAX, 60)
			hard = hard + 60
		end
		for _ = 1, 60 do E.shiver_step(s, E.SHIVER_MAX, 60) end
		local an_hour_on = E.shiver_cap(s)
		E.shiver_step(s, 0, 2 * 3600)
		local rested = E.shiver_cap(s)
		local mild = effort_with({})
		E.shiver_step(mild, 150, 24 * 3600)
		check("shivering endurance: long when moderate, short when hard; spent, it fades, and rest restores it",
			math.abs(E.endurance(E.F_200) - 37) < 1e-6 and math.abs(E.endurance(0.65) - 3) < 1e-6 and hard < 1800
			and math.abs(an_hour_on - math.exp(-0.17)) < 0.01 and rested > an_hour_on and mild.shiver_load < 1
			and E.shiver_cap(mild) == 1,
			("at the most spent in %d min; an hour on, %.2f left; after 2 h of rest %.2f; a day at 150 W, %.2f of "
				.. "endurance"):format(hard / 60, an_hour_on, rested, mild.shiver_load))
	end
	-- Cold and tired, slow, but a block can still be climbed (a jump rising over 0.85 m: the
	-- feet need 0.8, player.lua); not with failing limbs,
	-- without stamina, or lying (the user's morning in a cave, 2026-12-09).
	do
		local spent = effort_with({reserve = 0})
		local stiff = {t_limbs = 29.6, t_core = 36.8, limbs_fail = false}
		local speed, jump = M.movement(stiff, spent, false, false, false)
		local _, failed = M.movement({t_limbs = 27.5, t_core = 36.8, limbs_fail = true}, effort_with({}), false, false, false)
		local _, breathless = M.movement(stiff, effort_with({stamina = 0}), false, false, false)
		local _, abed = M.movement(stiff, effort_with({}), true, false, false)
		check("cold and tired you move slowly but climb a block, unless your limbs fail or you are out of breath",
			speed < 0.3 and jump == M.JUMP and 6.5 ^ 2 * jump ^ 2 / (2 * 2 * 9.81) > 0.85 and failed == 0 and breathless == 0 and abed == 0,
			("speed %.2f, jump %s; limbs failed %s, out of breath %s, lying %s"):format(speed, jump, failed, breathless, abed))
	end
	-- Too hot: walking at 20 C out of the sun in the winter kit, you overheat within half a
	-- game day and, going on, get heatstroke; with the jacket and gloves off when you begin
	-- to, the core comes back down, walking on. Heat exhaustion slows you.
	do
		local lo, hi = 0, 130  -- the biome heat that gives air at 20 C
		for _ = 1, 30 do
			local mid = (lo + hi) / 2
			if W.mean_air(mid, 0) < 20 then lo = mid else hi = mid end
		end
		local function item(ids)
			local list = {}
			for i, id in ipairs(ids) do list[i] = "sa_clothing:" .. id end
			return sa_clothing.outfit(list)
		end
		local light = item({"turtleneck", "ski_trousers", "sports_shoes"})
		local function walk(undress)
			local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), clothing = dress.prepared}
			local at, out = {}, nil
			for t = 1, 200 do  -- steps of 10 real seconds, 20 game hours
				local sit = {heat = lo, humidity = 50, y = 0, timeofday = 0.5, open_sky = false, exposure = 0.3,
					activity = "moving", clothing = b.clothing, wet = 0, depth = 0}
				_, out = M.advance(b, sit, 10, 10 * game_min, 0)
				at[out.hot] = at[out.hot] or t * 10 * game_min / 60
				if undress and out.hot > 0 then b.clothing = light end
			end
			return at, out
		end
		local on, off, cooled = walk(false), walk(true)
		local function speed(t_core)
			return (M.movement({t_limbs = 36, t_core = t_core, limbs_fail = false}, E.fresh(), false, false, false))
		end
		check("walking in the winter kit at 20 C you overheat, then get heatstroke; with the jacket and gloves "
			.. "off in time you cool, walking on; the heat slows you",
			on[1] and on[1] > 3 and on[1] < 12 and on[3] and on[3] > on[1] + 3 and not off[2] and cooled.t_core < 38
			and speed(37.5) == 1 and speed(39.75) == 0.75 and speed(40.5) == 0.5,
			("overheating after %s game h, heatstroke %s; jacket off, exhausted %s, core %.1f at the end; speed "
				.. "%.2f, %.2f, %.2f"):format(tostring(on[1]), tostring(on[3]), tostring(off[2]), cooled.t_core,
				speed(37.5), speed(39.75), speed(40.5)))
	end
	-- Heat and fuel agree, on game time: what the body burns, walking, running or climbing,
	-- is what it makes as heat (until 2026-12-22 climbing warmed five times as much).
	do
		local function run_on(climb)
			local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), clothing = dress.partly}
			local sit = {heat = 50, humidity = 50, y = 0, timeofday = 0.5, open_sky = false, exposure = 0,
				activity = "moving", clothing = dress.partly, wet = 0, depth = 0}
			local fuel, heat = b.effort.fat + b.effort.reserve, 0
			for _ = 1, 30 do
				local _, out = M.advance(b, sit, 1, game_min, climb)
				heat = heat + (out.metabolic + out.shivering) * game_min * 60
			end
			return fuel - b.effort.fat - b.effort.reserve, heat
		end
		local walk_fuel, walk_heat = run_on(0)
		local climb_fuel, climb_heat = run_on(E.climb(1, 0))
		check("the heat a body makes is the fuel it burns, walking or climbing",
			math.abs(walk_heat / walk_fuel - 1) < 0.001 and math.abs(climb_heat / climb_fuel - 1) < 0.001
			and climb_fuel > 1.2 * walk_fuel,
			("walking %.0f kcal burnt, %.0f of heat; climbing %.0f, %.0f"):format(walk_fuel / 4184, walk_heat / 4184,
				climb_fuel / 4184, climb_heat / 4184))
	end
	-- Soaked clothes dry on game time, from the body's heat (the user, 2026-12-09):
	-- partly dressed, under a roof in mild air, more than half dry in six game hours
	-- (on the heat clock, a fifth of that); a fire a metre off dries them faster.
	do
		local function drying(irradiance)
			local cl = dress.partly
			local full = W.holds(cl)
			local b = {state = M.neutral_state(), water = full, effort = E.fresh(), clothing = cl}
			local sit = {heat = 50, humidity = 50, y = 0, open_sky = false, exposure = 0.5, activity = "still",
				clothing = cl, wet = 1, depth = 0, irradiance = irradiance, timeofday = 0.5}
			for _ = 1, math.floor(6 * 60 / game_min) do
				sit.wet = b.water / full
				M.advance(b, sit, 1, game_min, 0)
			end
			return b.water / full
		end
		local left, by_fire = drying(0), drying(360)
		check("soaked clothes dry from the body's heat within hours of game time, faster by a fire",
			left < 0.5 and by_fire < left - 0.05, ("after six game hours %.0f%% of the water left; a fire a metre off, %.0f%%"):format(
				100 * left, 100 * by_fire))
	end
	-- Water through M.advance, as in play: half a warm game day standing costs the body
	-- fluids, and digging through it more (sweat).
	do
		local function half_day(activity)
			local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), fluids = sa_body.fluids.fresh(),
				clothing = dress.partly}
			local sit = {heat = 70, humidity = 50, y = 0, open_sky = true, exposure = 1, activity = activity,
				clothing = dress.partly, wet = 0, depth = 0, timeofday = 0.5}
			for _ = 1, math.floor(720 / game_min) do
				M.advance(b, sit, 1, game_min, 0)
			end
			return b.fluids.deficit
		end
		local still, digging = half_day("still"), half_day("digging")
		check("half a warm game day costs water, more when working", still > 0.5 and digging > still + 0.5,
			("standing %.2f L, digging %.2f L"):format(still, digging))
	end
	-- The order of needs (the user, 2026-12-21: "air to breathe, temperature control,
	-- water, food"), through M.advance, with neither food nor water, under a roof out of
	-- the wind, in a jumper and jeans, sleeping eight hours and walking `walk`, else
	-- standing. In comfortable air, walking four, thirst kills in 2 to 3 game days and
	-- hunger in 5 to 7; thirst comes first too on a quiet day, a hard one, and in the cold.
	do
		local SECONDS = 40  -- real, a step
		local minutes = SECONDS * game_min
		local function dies(air, walk)
			local lo, hi = 0, 130  -- the biome heat that gives this air
			for _ = 1, 30 do
				local mid = (lo + hi) / 2
				if W.mean_air(mid, 0) < air then lo = mid else hi = mid end
			end
			local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), fluids = sa_body.fluids.fresh(),
				clothing = dress.partly}
			local sit = {heat = lo, humidity = 50, y = 0, open_sky = false, exposure = 0,
				clothing = dress.partly, wet = 0, depth = 0, timeofday = 0.5, r_bed = 0.3}
			local thirst, hunger, shiver, t = nil, nil, 0, 0
			while not (thirst and hunger) and t < 20 * 1440 do
				local h = (t / 60) % 24
				sit.activity = (h >= 22 or h < 6) and "lying" or (h >= 8 and h < 8 + walk) and "moving" or "still"
				local _, out = M.advance(b, sit, SECONDS, minutes, 0)
				t, shiver = t + minutes, math.max(shiver, out.shivering)
				thirst = thirst or sa_body.fluids.dead(b.fluids) and t / 1440
				hunger = hunger or E.starved(b.effort) and t / 1440
			end
			return thirst or math.huge, hunger or math.huge, shiver
		end
		local thirst, hunger, shiver = dies(22, 4)
		local said, ordered = {}, true
		for _, case in ipairs({{22, 0}, {22, 8}, {8, 0}, {8, 8}}) do
			local th, hu = dies(case[1], case[2])
			ordered = ordered and th < hu
			said[#said + 1] = ("%d C, %d h: %.1f, %.1f"):format(case[1], case[2], th, hu)
		end
		check("with neither food nor water, comfortable, thirst kills in 2 to 3 game days and hunger in 5 to 7; "
			.. "thirst first too on quiet and hard days and in the cold",
			shiver < 1 and thirst >= 2 and thirst <= 3 and hunger >= 5 and hunger <= 7 and ordered,
			("thirst %.2f, hunger %.2f days, shivering %.0f W; %s"):format(thirst, hunger, shiver,
				table.concat(said, "; ")))
	end
	-- A dry grassland night, unprepared, lying on bedding, through M.advance: a clear
	-- sky costs more of the reserve than an overcast one; a roof keeps the sky off
	-- (with the air as open around, as under trees, just as overcast).
	local function grass_night(place)
		local b = {state = M.neutral_state(), water = 0, effort = E.fresh(), clothing = dress.unprepared}
		local sit = {heat = 50, humidity = 50, y = 0, activity = "lying", r_bed = 0.3,
			clothing = dress.unprepared, wet = 0, depth = 0}
		for k, v in pairs(place) do
			sit[k] = v
		end
		for t = 1, 1400 do  -- from 18:00 to 08:00
			sit.timeofday = (18 / 24 + t * game_min / 1440) % 1
			M.advance(b, sit, 1, game_min, 0)
		end
		return b.effort.reserve / E.RESERVE
	end
	local r_clear = grass_night({open_sky = true, exposure = 1, cover = 0})
	local r_overcast = grass_night({open_sky = true, exposure = 1, cover = 1})
	local r_roof = grass_night({open_sky = false, exposure = 1, cover = 0})
	check("a clear night in the open costs the reserve more than an overcast one; a roof keeps the sky off",
		r_clear < r_overcast - 0.05 and math.abs(r_roof - r_overcast) < 0.02,
		("reserve at 08:00: clear %.0f%%, overcast %.0f%%, under a roof %.0f%%"):format(
			100 * r_clear, 100 * r_overcast, 100 * r_roof))
	-- Standing in icy water until blackout, through M.advance as in play: once
	-- the body shivers, the reserve never rises, not even when the cold has
	-- stopped the shivering.
	local soak = {state = M.neutral_state(), water = 0, effort = effort_with({reserve = 0.3 * E.RESERVE}),
		clothing = dress.partly}
	local in_water = {heat = 0, humidity = 50, y = 0, timeofday = 0.5, open_sky = true, exposure = 1,
		activity = "still", clothing = dress.partly, wet = 1, depth = 3}
	local rose, out_w, t_w, cold = false, nil, 0, false
	repeat
		local before = soak.effort.reserve
		_, out_w = M.advance(soak, in_water, 1, game_min, 0)
		rose = rose or cold and soak.effort.reserve > before
		cold = cold or out_w.shivering > E.SHIVERING
		t_w = t_w + 1
	until out_w.blackout or t_w > 3000
	check("standing in icy water until blackout, the reserve never rises once you shiver, nor past shivering",
		out_w.blackout and not rose, ("core %.1f after %d s, reserve %.0f kcal, rose %s"):format(
			out_w.t_core, t_w, soak.effort.reserve / 4184, tostring(rose)))

	-- Lying down (sa_shelter): on bare ground the body loses heat to it, on bedding
	-- far less; and through M.advance, resting lying down refills the reserve.
	local function lie_out(r_bed)
		local sit = table.copy(night)
		sit.wet, sit.activity, sit.r_bed, sit.clothing = 0, "lying", r_bed, dress.partly
		return run_body(sit, 60)
	end
	local bare, bed = lie_out(0), lie_out(sa_shelter.R_BED)
	check("lying on bare ground draws heat; bedding keeps most of it", bare.q_ground > 3 * bed.q_ground
		and bare.q_ground > 50, ("ground %.0f W bare, %.0f W on bedding"):format(bare.q_ground, bed.q_ground))
	local function rest(activity)
		local b = {state = M.neutral_state(), water = 0, effort = effort_with({reserve = 0.3 * E.RESERVE}),
			clothing = dress.prepared}
		local sit = {heat = 60, humidity = 50, y = 0, timeofday = 0.5, open_sky = true, exposure = 1,
			activity = activity, r_bed = sa_shelter.R_BED, clothing = dress.prepared, wet = 0, depth = 0}
		for _ = 1, 300 do M.advance(b, sit, 1, game_min, 0) end
		return b.effort.reserve / E.RESERVE
	end
	local r_lying, r_standing = rest("lying"), rest("still")
	check("resting lying down refills the reserve faster than standing", r_lying > r_standing + 0.1,
		("after three game hours: lying %.0f%%, standing %.0f%%"):format(100 * r_lying, 100 * r_standing))
	local bedding = minetest.create_detached_inventory("sa_check_bed", {})
	bedding:set_size("main", 8)
	bedding:set_list("main", {"default:leaves 5", "default:grass_1 3"})
	local bed_recipe = find_recipe("crafting_spot", "sa_shelter:bedding")
	check("bedding from eight leaves and grasses",
		bed_recipe and crafting.perform_craft("sa_check_bed", bedding, "main", "main", bed_recipe)
		and bedding:contains_item("main", "sa_shelter:bedding"))
	check("walls keep the wind off", W.wind(0, 1) == 1 and W.wind(0, 0.25) < 0.3 and W.wind(0, 0) == 0.2)

	-- Rain (sa_body/weather.lua): it rains about one hour in ten. The noise is
	-- Minetest Game's cloud density noise (mods/mtg/weather/init.lua), sampled here
	-- with its own parameters over some 300 real hours.
	local clouds = minetest.get_perlin({offset = 0.5, scale = 0.5, spread = {x = 600, y = 600, z = 600},
		seed = 813, octaves = 1, persist = 0, lacunarity = 2})
	local wet_s, all_s = 0, 0
	for t = 0, 1080000, 30 do
		all_s = all_s + 1
		if W.rain(clouds:get_2d({x = t, y = 0}), 70, 10) > 0 then
			wet_s = wet_s + 1
		end
	end
	check("it rains about one hour in ten", wet_s / all_s > 0.06 and wet_s / all_s < 0.16,
		("raining %.0f%% of the time"):format(100 * wet_s / all_s))
	local clear_s = 0
	for t = 0, 1080000, 30 do
		if W.cover(clouds:get_2d({x = t, y = 0}), 70) == 0 then
			clear_s = clear_s + 1
		end
	end
	check("the sky is clear about three hours in five, overcast where it rains, thin-clouded where it is dry",
		clear_s / all_s > 0.5 and clear_s / all_s < 0.7 and W.cover(0.95, 70) == 1
		and W.cover(0.8, 10) <= W.cloud_max(10) and W.cloud_max(10) < 0.5,
		("clear %.0f%% of the time"):format(100 * clear_s / all_s))

	do
		-- The night sky (situation.lua, W.sky): a clear one lies 5 to 30 K below the air
		-- (Lienhard), clouds bring it up to the air's temperature; it draws heat from a
		-- body only under open sky and at night; an enclosed space keeps the mean air.
		local outside = {}
		for _, a in ipairs({{-10, 50}, {4, 80}, {4, 50}, {20, 90}, {25, 30}}) do
			local d = a[1] - W.sky(a[1], a[2], 0.1, 0)
			if d < 5 or d > 30 then
				outside[#outside + 1] = ("%d C, %d%%: %.1f K"):format(a[1], a[2], d)
			end
		end
		local half = W.sky(4, 80, 0.1, 0.5)
		check("a clear night sky lies 5 to 30 K below the air; clouds bring it up to the air",
			#outside == 0 and math.abs(W.sky(4, 80, 0.1, 1) - 4) < 1e-6 and half > W.sky(4, 80, 0.1, 0) and half < 4,
			table.concat(outside, "; "))
		local function sky_tr(t, open, cover, activity)
			local env = W.env({heat = 50, humidity = 50, y = 0, timeofday = t, open_sky = open, exposure = 1,
				activity = activity or "lying", clothing = dress.unprepared, wet = 0, depth = 0, cover = cover})
			return env.tdb - env.tr, env
		end
		local clear_night, env_n = sky_tr(0.1, true, 0)
		local standing = sky_tr(0.1, true, 0, "still")
		check("the sky draws heat at night under open sky, not under a roof, by day or under overcast; "
			.. "lying more than standing",
			clear_night > 5 and standing > 3 and standing < clear_night and math.abs(sky_tr(0.1, false, 0)) < 1e-6
			and math.abs(sky_tr(0.5, true, 0)) < 1e-6 and math.abs(sky_tr(0.1, true, 1)) < 1e-6
			and math.abs(env_n.tr_sky - env_n.tr) < 1e-6,
			("clear night, lying: radiant %.1f K below the air; standing %.1f"):format(clear_night, standing))
		check("the daily swing reaches the open air in full, a lean-to most of the way, an enclosed space not",
			W.air(50, 0, 3 / 24, 1) == W.mean_air(50, 0) - 5 and W.air(50, 0, 3 / 24, 0) == W.mean_air(50, 0)
			and W.air(50, 0, 3 / 24, 0.75) < W.mean_air(50, 0) - 3)

		-- Paces: out of breath you cannot hurry; on land backward and sideways are slower.
		check("out of breath, the Special key neither runs nor swims fast",
			W.pace({aux1 = true}, false, true) == 1 and W.pace({aux1 = true}, true, true) == W.SLOW_SWIM
			and W.pace({aux1 = true}, false, false) == W.RUN and W.pace({aux1 = true}, true, false) == 1)
		check("backward is slower than forward, sideways slower still; a forward diagonal is forward",
			W.heading({up = true}) == 1 and W.heading({up = true, left = true}) == 1
			and W.heading({down = true}) == W.BACKWARD and W.heading({down = true, right = true}) == W.BACKWARD
			and W.heading({left = true}) == W.SIDEWAYS and W.SIDEWAYS < W.BACKWARD and W.BACKWARD < 1)
	end
	local calm, windy = W.rain_on_body(4, 1, false), W.rain_on_body(4, 5, false)
	check("rain wets more in wind and lying in the open; a poncho keeps most out", windy > 2 * calm
		and W.rain_on_body(4, 1, true) > calm and W.rain_on_body(4, 1, false, 0.9) < 0.15 * calm
		and select(2, W.rain(0.95, 70, -2)) == true and W.rain(0.95, 10, 10) == 0,
		("moderate rain: %.0f g/h in 1 m/s wind, %.0f g/h in 5 m/s"):format(calm, windy))
	local rained = table.copy(base)
	rained.rain = calm
	local hour_rain = W.cloth_water(0, rained, {cloth_dry = 0}, 60, M.P.area_core, M.P.area_limbs, head)
	check("an hour of moderate rain wets the clothes; under a roof it does not",
		hour_rain > 0.2 * W.holds(base.clothing)
		and W.cloth_water(0, base, {cloth_dry = 0}, 60, M.P.area_core, M.P.area_limbs, head) == 0,
		("%.0f g of %.0f"):format(hour_rain, W.holds(base.clothing)))
	check("the prepared wear a poncho", (sa_start.conditions[1].clothing.shell or 0) > 0.5
		and not sa_start.conditions[3].clothing.shell)

	-- No saplings: nothing drops one.
	local sapling_drops = {}
	for name, def in pairs(minetest.registered_nodes) do
		local drop = def.drop
		local entries = type(drop) == "table" and drop.items or {{items = {type(drop) == "string" and drop or name}}}
		for _, entry in ipairs(entries) do
			for _, item in ipairs(entry.items) do
				if minetest.get_item_group(ItemStack(item):get_name(), "sapling") > 0 and
						(def.groups.sapling or 0) == 0 then
					sapling_drops[#sapling_drops + 1] = name
				end
			end
		end
	end
	check("leaves and bushes drop no saplings", #sapling_drops == 0, table.concat(sapling_drops, ", "))

	-- Slopes are made only from blocks dug as themselves; moss and stony
	-- permafrost dig as permafrost (and a rock), slopes of them too.
	local slope_bases, odd = {}, {}
	local list = crafting.recipes.crafting_spot
	local lever_at, first_slope, last_other = nil, nil, 0
	for i, r in ipairs(list) do
		local out = ItemStack(r.output):get_name()
		if minetest.get_item_group(out, "natural_slope") > 0 then
			local base = ItemStack(r.items[1]):get_name()
			slope_bases[base] = true
			local d = minetest.get_node_drops(base, "")
			if not (#d == 1 and d[1] == base) then odd[#odd + 1] = base end
			first_slope = first_slope or i
		else
			last_other = i
			if out == "sa_craft:lever" then lever_at = i end
		end
	end
	local function dropped(node)
		return table.concat(minetest.get_node_drops(node, ""), " ")
	end
	check("slopes only from blocks dug as themselves: dirt, not grass, moss or clay",
		#odd == 0 and slope_bases["default:dirt"] and slope_bases["default:permafrost"]
		and not slope_bases["default:dirt_with_grass"] and not slope_bases["default:permafrost_with_moss"]
		and not slope_bases["default:clay"], table.concat(odd, ", "))
	check("moss and stony permafrost dig as permafrost (and a rock), and so do their slopes",
		dropped("default:permafrost_with_moss") == "default:permafrost"
		and dropped("default:permafrost_with_stones") == "default:permafrost sa_craft:rock"
		and dropped("sa_world:slope_permafrost_with_moss") == "default:permafrost"
		and dropped("sa_world:slope_permafrost_with_stones") == "default:permafrost sa_craft:rock",
		dropped("sa_world:slope_permafrost_with_stones"))
	check("in the crafting list the lever comes right before the slopes, which come last",
		lever_at ~= nil and first_slope == lever_at + 1 and last_other == lever_at,
		("lever %s, first slope %s, last other %d of %d"):format(tostring(lever_at), tostring(first_slope),
			last_other, #list))

	-- The field guide: it covers everything that can be made (slopes by one of
	-- them), names only real things, shows each thing's recipes as the recipes
	-- have them, and the prepared carry it.
	local covered, unknown = {}, {}
	for _, chapter in ipairs(sa_guide.chapters) do
		for _, e in ipairs(chapter.entries) do
			for _, name in ipairs(e.items or {e.item}) do
				covered[name] = true
				if not minetest.registered_items[name] then unknown[#unknown + 1] = name end
			end
		end
	end
	local missing = {}
	for _, recipes in pairs(crafting.recipes) do
		for _, r in ipairs(recipes) do
			local out = ItemStack(r.output):get_name()
			if not covered[out] and minetest.get_item_group(out, "natural_slope") == 0 then
				missing[out] = true
			end
		end
	end
	local missing_list = {}
	for name in pairs(missing) do missing_list[#missing_list + 1] = name end
	check("the field guide covers everything that can be made, and names only real things",
		#missing_list == 0 and #unknown == 0,
		"missing " .. table.concat(missing_list, ", ") .. "; unknown " .. table.concat(unknown, ", "))
	local fire_page = sa_guide.page(2)
	check("the guide shows how things are made from the recipes: the hand drill's sticks and blade",
		fire_page:find("<b>At a crafting spot:</b> 2 × Stick; kept: a blade (", 1, true) ~= nil
		and fire_page:find("4 × Stick, cord (", 1, true) ~= nil and not fire_page:find("\27", 1, true),
		fire_page:sub(1, 300))
	local kit = table.concat(sa_start.conditions[1].kit, " ")
	inv:set_list("main", {"default:stick 4", "sa_start:cord", "sa_start:knife"})
	local nylon_drill = craft("crafting_spot", "sa_fire:bow_drill") and inv:contains_item("main", "sa_fire:bow_drill")
	local laced = minetest.get_item_group("sa_start:shoelace", "cord") > 0
	for _, c in ipairs(sa_start.conditions) do
		laced = laced and table.concat(c.kit, " "):find("sa_start:shoelace 2", 1, true) ~= nil
	end
	check("the prepared carry the field guide, a tarp, a sleeping pad and cord; nylon cord strings a bow drill; "
		.. "everyone has two shoelaces, which are cord",
		kit:find("sa_guide:field_guide", 1, true) and kit:find("sa_start:tarp", 1, true)
		and kit:find("sa_start:sleeping_pad", 1, true) and kit:find("sa_start:cord", 1, true) and nylon_drill
		and laced, kit)
	-- Everyone has a phone (the prepared charged theirs), banknotes, which are
	-- tinder, and a lighter; the prepared also carry a lantern.
	local phones, cash = {}, true
	for _, c in ipairs(sa_start.conditions) do
		local found
		for _, item in ipairs(c.kit) do
			if ItemStack(item):get_name() == "sa_start:phone" then
				found = sa_light.charge(ItemStack(item))
			end
		end
		phones[#phones + 1] = found and ("%.2f"):format(found) or "none"
		cash = cash and table.concat(c.kit, " "):find("sa_start:cash", 1, true) ~= nil
			and table.concat(c.kit, " "):find("sa_start:lighter", 1, true) ~= nil
	end
	check("everyone has a phone, charged the more the better prepared, banknotes, which are tinder, and a "
		.. "lighter; the prepared have a lantern",
		table.concat(phones, " ") == "1.00 0.60 0.25" and cash and minetest.get_item_group("sa_start:cash", "tinder") > 0
		and kit:find("sa_start:lantern", 1, true),
		"phones " .. table.concat(phones, " "))
	local shrub = minetest.get_node_drops("default:dry_shrub", "")
	check("a dry shrub gives itself, which is tinder, and a stick",
		table.concat(shrub, " ") == "default:dry_shrub default:stick"
		and minetest.get_item_group("default:dry_shrub", "tinder") > 0, table.concat(shrub, ", "))
	local spot_props = minetest.registered_entities["sa_body:lying_spot"].initial_properties
	check("the lying body hangs from a spot that is drawn and turns (an upright sprite)",
		spot_props.visual == "upright_sprite" and spot_props.is_visible ~= false, spot_props.visual)

	-- Reach: standing in the middle of a square, the eyes reach the floor of a hole
	-- one deep at the middle of each of the eight squares around, not a floor two
	-- deep, nor the ground three squares away; no item reaches further than the hand,
	-- but the spear, by its length.
	local reach = minetest.registered_items[""].range
	local eye = player_api.registered_models["character.b3d"].eye_height
	local far = {}
	for name, def in pairs(minetest.registered_items) do
		if def.range and def.range > reach + (def._length or 0) then far[#far + 1] = name end
	end
	check("the hand reaches into a hole one deep in the eight squares around, not deeper or further; "
		.. "nothing reaches further, but a spear by its length",
		minetest.registered_items["sa_animals:spear"].range == reach + 1.2 and math.sqrt(1 + 1 + (eye + 1) ^ 2) <= reach + 1e-9 and math.sqrt(1 + (eye + 2) ^ 2) > reach
		and math.sqrt(3 ^ 2 + eye ^ 2) > reach and #far == 0,
		("reach %.2f m from the eyes; %s"):format(reach, table.concat(far, ", ")))

	-- The per-player loop, with a stand-in player: no body before a life begins;
	-- choosing a condition dresses it and hands over the kit; it writes the HUD,
	-- and slows a player whose limbs have cooled.
	local meta, hud, physics, fake_keys = {}, nil, nil, {}
	local pinv = minetest.create_detached_inventory("sa_check_player", {})
	pinv:set_size("main", 32)
	local fake = {
		is_player = function() return true end,
		get_player_name = function() return "sa_check" end,
		get_inventory = function() return pinv end,
		get_pos = function() return vector.new(0, 10, 0) end,
		get_velocity = function() return vector.new(0, 0, 0) end,
		get_player_control = function() return fake_keys end,
		get_meta = function()
			return {get_string = function(_, k) return meta[k] or "" end,
				set_string = function(_, k, v) meta[k] = v end}
		end,
		hud_add = function() return 1 end,
		hud_change = function(_, _, _, text) hud = text end,
		set_physics_override = function(_, o) physics = o end,
		get_physics_override = function() return physics or {} end,
		get_hp = function() return 20 end,
		set_hp = function() end,
	}
	M.show_numbers(fake, true)
	local ok, err = pcall(function()
		M.join_player(fake)
		M.step_player(fake, 1)
	end)
	check("no body runs before a life begins", ok and hud == nil and not M.in_life(fake), err)
	ok, err = pcall(function()
		sa_start.begin(fake, "prepared")
		M.step_player(fake, 1)
	end)
	check("choosing a condition dresses the body and hands over the kit", ok and M.in_life(fake)
		and pinv:contains_item("main", "default:axe_steel") and pinv:contains_item("main", "sa_start:knife")
		and pinv:contains_item("main", "sa_start:trail_food 4")
		and pinv:contains_item("main", "sa_craft:sharpening_stone"), err)
	check("the per-player loop runs and writes the HUD, with the net heat signed", ok and type(hud) == "string"
		and hud:find("Core") and hud:find("Net [%+%-]%d+ W") and physics and physics.speed == 1, ok and hud or err)
	M.show_numbers(fake, false)
	M.step_player(fake, 1)
	check("without the numbers the display says only what is felt", hud:find("^You feel comfortable")
		and not hud:find("%d"), hud)
	M.show_numbers(fake, true)
	clothes_checks(fake, pinv, dress)
	felt_checks()
	do  -- Eating (mods/sa_food): the use key eats one portion, which digests (the HUD
		-- shows fat and what is digesting); it shares the stomach's litre with water,
		-- so a full stomach takes no apple. With fat and reserve gone, you die of hunger.
		local left = minetest.registered_items["sa_start:trail_food"].on_use(ItemStack("sa_start:trail_food 4"),
			fake)
		M.step_player(fake, 1)
		local shown = hud:find("fat %d+ kcal") ~= nil and hud:find("eaten, digesting") ~= nil
		local drunk = M.drink(fake, 1)
		local apple = minetest.registered_items["default:apple"].on_use(ItemStack("default:apple"), fake)
		check("food is eaten a portion at a time and digests, shown on the HUD; it shares the stomach's litre "
			.. "with water",
			left and left:get_count() == 3 and shown and math.abs(drunk - (1 - 0.5 / 4.62)) < 0.002 and apple == nil,
			("left %s, shown %s, then drank %.3f L, apple %s"):format(left and left:to_string() or "nil",
				tostring(shown), drunk, tostring(apple)))
		local E = sa_body.effort
		meta.sa_body = minetest.serialize({state = M.neutral_state(), water = 0, clothing = dress.unprepared,
			effort = effort_with({reserve = 0, fat = 0})})
		local set_hp, cause = fake.set_hp, nil
		fake.set_hp = function(_, _, reason) cause = reason and reason.cause end
		M.join_player(fake)
		M.step_player(fake, 1)
		fake.set_hp = set_hp
		check("with fat and reserve gone, you die of hunger", cause == "sa_body:hunger" and E.starved(
			effort_with({reserve = 0, fat = 0})) and hud:find("starving") ~= nil, tostring(cause) .. "; " .. hud)
	end
	local cold = M.neutral_state()
	cold.t_limbs = 29
	meta.sa_body = minetest.serialize({state = cold, water = 0, clothing = dress.unprepared})
	ok, err = pcall(function()
		M.join_player(fake)
		M.step_player(fake, 1)
	end)
	check("cold limbs slow the player", ok and physics and physics.speed < 0.5,
		ok and ("speed " .. tostring(physics and physics.speed)) or err)
	meta.sa_body = minetest.serialize({state = M.neutral_state(), water = 0, clothing = dress.unprepared,
		effort = {stamina = 0, reserve = 0}})
	ok, err = pcall(function()
		M.join_player(fake)
		M.step_player(fake, 1)
	end)
	check("out of breath you cannot jump; exhausted you are slow", ok and physics and physics.jump == 0
		and physics.speed < 0.5 and hud:find("out of breath") and hud:find("exhausted"),
		ok and ("jump %s, speed %s"):format(tostring(physics and physics.jump), tostring(physics and physics.speed)) or err)
	local spent = not M.exert(fake, 4000)
	-- The pace as play sets it, each step: out of breath, E walks.
	local function pace_with(keys)
		fake_keys = keys
		M.track(fake)
		M.track(fake)
		M.set_pace(fake)
		fake_keys = {}
		return physics and physics.speed_walk, physics and physics.speed_crouch
	end
	local winded_e = pace_with({aux1 = true, up = true})
	meta.sa_body = minetest.serialize({state = M.neutral_state(), water = 0, clothing = dress.unprepared})
	M.join_player(fake)
	local fresh = M.exert(fake, 4000)
	M.step_player(fake, 1)
	check("hard work in a moment costs stamina, and needs it", spent and fresh and hud:find("Stamina 9%d%%"),
		hud)
	local fresh_e = pace_with({aux1 = true, up = true})
	local back_e = pace_with({aux1 = true, down = true})
	local back, back_sneak = pace_with({down = true, sneak = true})
	check("in play, out of breath E only walks, with breath it runs; backward slower, running or sneaking",
		winded_e == 1 and fresh_e == W.RUN and math.abs(back_e - W.RUN * W.BACKWARD) < 1e-9
		and back == W.BACKWARD and back_sneak == W.BACKWARD,
		("E: winded %s, fresh %s, backward %s; sneaking backward %s"):format(tostring(winded_e), tostring(fresh_e),
			tostring(back_e), tostring(back_sneak)))

	-- Slopes (sa_world): soft ground has them, they drop what the full block
	-- drops, and their step is one the player walks up without jumping.
	local function slope_drop(name)
		local r = naturalslopeslib.get_replacement(name)
		return r and minetest.registered_nodes[r.straight] and drops(r.straight)
	end
	local step = player_api.registered_models["character.b3d"].stepheight
	local box = minetest.registered_nodes[naturalslopeslib.get_replacement("default:dirt").straight].collision_box
	local rise = 0
	for _, b in ipairs(box.fixed) do
		rise = math.max(rise, b[2] + 0.5)  -- the highest bottom of a part is the step
	end
	check("soft ground has slopes, which drop as the full block", (slope_drop("default:dirt_with_grass") or {})["default:dirt"]
		and (slope_drop("default:gravel") or {})["default:gravel"] and (slope_drop("default:sand") or {})["default:sand"])
	check("a slope is a step the player walks up without jumping", rise > 0 and rise <= step,
		("step %.2f, player steps %.2f"):format(rise, step))
	local clamped = {}
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.natural_slope or 0) > 0 then
			for _, tile in ipairs(def.tiles or {}) do
				if type(tile) == "table" and tile.tileable_vertical == false then
					clamped[#clamped + 1] = name
				end
			end
		end
	end
	check("slope textures tile, so their half-height faces do not streak", #clamped == 0,
		table.concat(clamped, ", "))

	-- Fire-lighters.
	check("the starting kit's old flint and steel is the fire's flint and steel",
		minetest.registered_aliases["sa_start:flint_and_steel"] == "sa_fire:flint_and_steel")
	inv:set_list("main", {"default:stick 2"})
	local no_blade_drill = craft("crafting_spot", "sa_fire:hand_drill")
	inv:set_list("main", {"default:stick 6", "sa_craft:flake"})
	local hand = craft("crafting_spot", "sa_fire:hand_drill")
	local no_cord = craft("crafting_spot", "sa_fire:bow_drill")
	inv:add_item("main", "default:stick 2")
	inv:add_item("main", "sa_craft:cord")
	check("fire drills from sticks with a blade; the bow drill needs cord",
		not no_blade_drill and hand and not no_cord and craft("crafting_spot", "sa_fire:bow_drill")
		and inv:contains_item("main", "sa_fire:hand_drill") and inv:contains_item("main", "sa_fire:bow_drill"))
end

-- Fire in the world, high in the air of the generated area: flint and steel
-- lights a fire stack and nothing else; the fire burns its fuel on the heat clock;
-- a log keeps it most of a game night; its heat reaches a body nearby unless a
-- wall is in the way, and warms it.
local function fire_in_world()
	do  -- Drinking (mods/sa_water): by hand at a river or the sea (all water fresh for
		-- now); a bottle, full at the start and saying so, drunk a sip at a time, filled
		-- at water, not placed.
		local river, sea = vector.new(9, 41, 3), vector.new(11, 41, 3)
		minetest.set_node(river, {name = "default:river_water_source"})
		minetest.set_node(sea, {name = "default:water_source"})
		local drinker = {is_player = function() return true end, get_player_name = function() return "sa_check" end}
		local drink, drunk = sa_body.drink, {}
		sa_body.drink = function(_, litres)
			drunk[#drunk + 1] = tostring(litres)
			return litres
		end
		local function at(p)
			return {type = "node", under = p, above = vector.offset(p, 0, 1, 0)}
		end
		local hand = minetest.registered_items[""]
		hand.on_place(ItemStack(""), drinker, at(river))
		hand.on_place(ItemStack(""), drinker, at(sea))
		local bottle_def = minetest.registered_items["sa_start:plastic_bottle"]
		local bottle = ItemStack("sa_start:plastic_bottle")
		local full, says = sa_water.contents(bottle), bottle:get_description()
		for _ = 1, 5 do
			bottle = bottle_def.on_use(bottle, drinker) or bottle
		end
		local emptied = sa_water.contents(bottle)
		bottle = bottle_def.on_place(bottle, drinker, at(river)) or bottle
		local refilled = sa_water.contents(bottle)
		bottle = bottle_def.on_use(bottle, drinker) or bottle
		local shows = bottle:get_description():find("(0.8 L of water)", 1, true) ~= nil and bottle:get_meta():get_string("count_meta") == "0.8"
		local at_sea = sa_water.contents(bottle_def.on_place(ItemStack(bottle), drinker, at(sea)))
		local placed = bottle_def.on_place(ItemStack(bottle), drinker, at(vector.offset(river, 0, -1, 0)))
		sa_body.drink = drink
		minetest.remove_node(river)
		minetest.remove_node(sea)
		local got = table.concat(drunk, ", ")
		check("you drink by hand at a river and the sea; a bottle starts full and says so, gives a sip at a time "
			.. "until empty, fills at any water, shows about how much is in it; it is not placed",
			hand.liquids_pointable and full == 1 and says:find("(1.0 L of water)", 1, true) ~= nil and emptied == 0 and shows
			and refilled == 1 and at_sea == 1 and placed == nil
			and got == "0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25",
			("drunk: %s; bottle %.2f (%s), emptied %.2f, refilled %.2f, at sea %.2f, placed %s; a sip from full shows %s")
				:format(got, full, says, emptied, refilled, at_sea, tostring(placed), tostring(shows)))
	end
	do  -- Untreated water risks illness (mods/sa_water, sa_body.illness; Phase 5): still
		-- water worse than a stream's, a muddy edge worse than sand or stone; what the
		-- bottle holds keeps the risk of the water it was filled at, and boiling takes it
		-- away. Drinking tells the body what it swallowed.
		local stone = vector.new(13, 41, 3)
		local function water_at(p, name, beside)
			minetest.set_node(p, {name = name})
			minetest.set_node(vector.offset(p, 0, -1, 0), {name = beside or "default:stone"})
		end
		local still, stream, muddy = vector.offset(stone, 0, 0, 2), vector.offset(stone, 2, 0, 2),
			vector.offset(stone, 4, 0, 2)
		water_at(still, "default:water_source")
		water_at(stream, "default:river_water_source")
		water_at(muddy, "default:water_source", "default:dirt")
		local r_still, what_still = sa_water.risk(still)
		local r_stream = sa_water.risk(stream)
		local r_muddy, what_muddy = sa_water.risk(muddy)
		-- Drinking by hand passes the water's risk and its name to the body.
		local swallowed = {}
		local swallow = sa_body.swallow
		sa_body.swallow = function(_, kind, risk, cause)
			swallowed[#swallowed + 1] = ("%s %.4f %s"):format(kind, risk, cause)
			return true
		end
		local drink = sa_body.drink
		sa_body.drink = function(_, litres) return litres end
		local drinker = {is_player = function() return true end, get_player_name = function() return "sa_check" end}
		local function at(p)
			return {type = "node", under = p, above = vector.offset(p, 0, 1, 0)}
		end
		minetest.registered_items[""].on_place(ItemStack(""), drinker, at(still))
		-- A bottle filled at the stream carries the stream's risk; boiled, none.
		local bottle_def = minetest.registered_items["vessels:steel_bottle"]
		local bottle = bottle_def.on_place(ItemStack("vessels:steel_bottle"), drinker, at(stream))
		local carried = bottle:get_meta():get_float("risk")
		bottle_def.on_use(ItemStack(bottle), drinker)
		local boiled = sa_water.boil(ItemStack(bottle))
		local boiled_risk = boiled:get_meta():get_float("risk")
		local says_boiled = boiled:get_description():find("boiled", 1, true) ~= nil
		bottle_def.on_use(ItemStack(boiled), drinker)
		sa_body.swallow, sa_body.drink = swallow, drink
		for _, p in ipairs({still, stream, muddy}) do
			minetest.remove_node(p)
			minetest.remove_node(vector.offset(p, 0, -1, 0))
		end
		local said = table.concat(swallowed, " | ")
		check("untreated water risks illness: still water worse than a stream's, a muddy edge worse; a bottle "
			.. "carries the risk of the water it was filled at, and boiling takes it away",
			math.abs(r_still - 1 / 50) < 1e-9 and math.abs(r_stream - 1 / 200) < 1e-9
			and math.abs(r_muddy - 2 / 50) < 1e-9 and what_still == "still water"
			and what_muddy:find("muddy") ~= nil and math.abs(carried - 1 / 200) < 1e-9 and boiled_risk == 0
			and says_boiled and said == "infection 0.0200 still water | infection 0.0050 stream water",
			("still %.4f (%s), stream %.4f, muddy %.4f (%s); bottle carries %.4f, boiled %.4f (says so %s); "
				.. "swallowed: %s"):format(r_still, what_still, r_stream, r_muddy, what_muddy, carried,
				boiled_risk, tostring(says_boiled), said))
	end
	do  -- Cooking on a fire (mods/sa_fire, sa_food, sa_water), done as a player does it:
		-- the place key at a burning fire with the thing in hand (a bottle through its own
		-- on_place, which overrides the engine's and must pass the click on) sets it on
		-- top of the fire, one at a time; part of a bottle of water boils, an empty or a
		-- plastic one is refused. It sits above the flames, pointable, and says what it is
		-- doing: water heating, boiling (steam), boiled, boiling away from when it boils
		-- until it is dry; food cooking, nearly done (steam, from three quarters of its
		-- time), done (steam, looks roasted), and left on to three times its time, burnt
		-- (black, no steam), which is not food. Punching it, or
		-- the place key on it, takes it off. A fire that burns out or is put out lets go
		-- of it. Roasted food feeds as raw and risks nothing.
		local ground = vector.new(15, 40, 3)
		minetest.set_node(vector.offset(ground, 0, -1, 0), {name = "default:stone"})  -- so the earth cannot fall
		minetest.set_node(ground, {name = "default:dirt"})
		local fire = vector.offset(ground, 0, 1, 0)
		local function light_fire(fuel)
			minetest.set_node(fire, {name = "sa_fire:fire"})
			minetest.get_meta(fire):set_float("fuel", fuel)
			minetest.registered_nodes["sa_fire:fire"].on_construct(fire)
		end
		light_fire(50)  -- wood enough that it does not burn out while cooking
		local said, took, smoke = {}, {}, {}
		local chat, spawner = minetest.chat_send_player, minetest.add_particlespawner
		minetest.chat_send_player = function(_, text) said[#said + 1] = text end
		minetest.add_particlespawner = function(def)
			smoke[#smoke + 1] = def.texture
			return 0
		end
		local cook = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
			get_player_control = function() return {} end,
			get_inventory = function()
				return {add_item = function(_, _, stack) took[#took + 1] = stack:to_string() return ItemStack() end}
			end}
		local at_fire = {type = "node", under = fire, above = vector.offset(fire, 0, 1, 0)}
		local function place(stack)  -- the place key at the fire, with `stack` in hand
			local def = minetest.registered_items[stack:get_name()]
			return (def.on_place or minetest.item_place)(stack, cook, at_fire)
		end
		local function on_top()  -- what sits on top of the fire, drawn
			for _, obj in ipairs(minetest.get_objects_inside_radius(vector.offset(fire, 0, 0.65, 0), 0.3)) do
				local e = obj:get_luaentity()
				if e and e.name == "sa_fire:over_fire" then
					return e
				end
			end
		end
		local function says()  -- on one line, for the report
			local e = on_top()
			return e and (e.object:get_properties().infotext:gsub("\n", " ")) or ""
		end
		local function cooking()
			return minetest.get_meta(fire):get_string("cooking")
		end
		local function signs(f)  -- particle textures spawned while f runs
			smoke = {}
			f()
			return table.concat(smoke, " ")
		end
		-- Water: part of a bottle goes on, sits on top, steams once it boils, says so.
		local part = ItemStack("vessels:steel_bottle")
		part:get_meta():set_float("litres", 0.6)
		place(part)
		local e = on_top()
		local sits_on_top = e ~= nil and e.object:get_pos().y >= fire.y + 0.5
			and e.object:get_properties().pointable == true
		local heating_says = says()
		-- 0.6 L comes to the boil after 3 body minutes and is boiled after some 4.1; a real
		-- second is some 0.126 body minutes (a 40-minute day, the heat clock 0.21).
		local while_heating = signs(function() sa_fire.burn(fire, 5) end)    -- 0.6 min
		local while_boiling = signs(function() sa_fire.burn(fire, 20) end)   -- 3.2 min
		local boiling_says = says()
		sa_fire.burn(fire, 20)                                               -- 5.7 min
		local boiled_says = says()
		e = on_top()
		if e then e.on_punch(e, cook) end  -- punched: taken off, into the hand
		local taken_bottle = took[#took] and ItemStack(took[#took]) or ItemStack()
		local left_litres = sa_water.contents(taken_bottle)  -- 0.6 less 2.7 minutes' boiling
		local bottle_taken = taken_bottle:get_meta():get_int("boiled") == 1 and left_litres < 0.55
			and left_litres > 0.45 and cooking() == "" and on_top() == nil
		-- An empty bottle and a plastic one are refused; a full one goes on.
		local empty = ItemStack("vessels:steel_bottle")
		empty:get_meta():set_float("litres", 0)
		place(empty)
		local empty_refused = cooking() == ""
		place(ItemStack("sa_start:plastic_bottle"))
		local plastic_refused = cooking() == ""
		place(ItemStack("vessels:steel_bottle"))
		local full_on = cooking():find("vessels:steel_bottle", 1, true) ~= nil
		-- Left on: a litre boils after 5 minutes and is dry some 30 later (37.8 here).
		sa_fire.burn(fire, 300)
		local dry_says = says()
		local when_dry = signs(function() sa_fire.burn(fire, 5) end)
		e = on_top()
		if e then e.on_rightclick(e, cook) end  -- the place key on it takes it too
		local full_taken = cooking() == "" and took[#took] ~= nil and sa_water.contents(ItemStack(took[#took])) == 0
		-- A whole fish is refused (gut it first); one already on from an older world, which
		-- no longer cooks, is let go.
		place(ItemStack("sa_animals:fish"))
		local whole_refused = cooking() == ""
		do
			local m = minetest.get_meta(fire)
			m:set_string("cooking", "sa_animals:fish")
			m:set_string("kind", "sa_animals:fish")
			m:set_float("need", 15)
			m:set_float("cooked", 14.9)
		end
		sa_fire.burn(fire, 5)
		local off_fire, whole_dropped = cooking() == "", false
		for _, obj in ipairs(minetest.get_objects_inside_radius(fire, 1.5)) do
			local ent = obj:get_luaentity()
			if ent and ent.name == "__builtin:item" and ent.itemstring == "sa_animals:fish" then
				whole_dropped = true
				obj:remove()
			end
		end
		local whole_let_go = off_fire and whole_dropped
		-- Food: a gutted fish goes on, one at a time, smokes while it roasts, is roasted.
		local left = place(ItemStack("sa_animals:fish_gutted 2"))
		local fish_on = cooking()
		local took_one = left:get_count() == 1
		place(ItemStack("sa_animals:rabbit_meat"))
		local one_at_a_time = cooking() == fish_on
		local while_roasting = signs(function() sa_fire.burn(fire, 60) end)  -- 7.6 of its 15 minutes
		local half_done, cooking_says = cooking(), says()
		local when_nearly = signs(function() sa_fire.burn(fire, 40) end)     -- 12.6: nearly done
		local nearly_says = says()
		local when_done = signs(function()
			sa_fire.burn(fire, 30)                                           -- 16.4
		end)
		local done, done_says = cooking(), says()
		e = on_top()
		local looks_roasted = e ~= nil and e.object:get_properties().textures[1] == "sa_animals:fish_cooked"
		if e then e.on_punch(e, cook) end
		local fish_taken = took[#took] and ItemStack(took[#took]):get_name() == "sa_animals:fish_cooked"
		-- Another, left on: done at 15 minutes, still done at 40, burnt by 45 (three times).
		place(ItemStack("sa_animals:fish_gutted"))
		sa_fire.burn(fire, 317)                                              -- 39.9
		local still_done = cooking()
		local while_burning = signs(function() sa_fire.burn(fire, 50) end)   -- 46.2
		local burnt, burnt_says = cooking(), says()
		e = on_top()
		local looks_burnt = e ~= nil and e.object:get_properties().textures[1] == "sa_animals:fish_gutted_burnt"
		if e then e.on_punch(e, cook) end
		local burnt_taken = took[#took] and ItemStack(took[#took]):get_name() == "sa_animals:fish_gutted_burnt"
		local burnt_not_food = sa_food.FOODS["sa_animals:fish_gutted_burnt"] == nil
		local raw, roast = sa_food.FOODS["sa_animals:fish_gutted"], sa_food.FOODS["sa_animals:fish_cooked"]
		-- A fire that burns out drops what was on it; one put out with earth lets go too.
		light_fire(0.01)
		place(ItemStack("sa_animals:fish_gutted"))
		local on_before_burnout = cooking() ~= ""
		sa_fire.burn(fire, 600)
		local burnt_out = minetest.get_node(fire).name ~= "sa_fire:fire" and cooking() == ""
		local dropped = false
		for _, obj in ipairs(minetest.get_objects_inside_radius(fire, 1.5)) do
			local ent = obj:get_luaentity()
			if ent and ent.name == "__builtin:item" and ent.itemstring
					and ent.itemstring:find("sa_animals:fish", 1, true) then
				dropped = true
				obj:remove()
			end
		end
		light_fire(50)
		place(ItemStack("sa_animals:fish_gutted"))
		local on_before_out = cooking() ~= ""
		minetest.registered_nodes["sa_fire:fire"].on_punch(fire, minetest.get_node(fire), {
			is_player = function() return true end,
			get_player_name = function() return "sa_check" end,
			get_wielded_item = function() return ItemStack("default:dirt") end,
			set_hp = function() end, get_hp = function() return 20 end,
		})
		local out_let_go = minetest.get_node(fire).name == "sa_fire:fire_out" and cooking() == ""
		for _, obj in ipairs(minetest.get_objects_inside_radius(fire, 1.5)) do
			local ent = obj:get_luaentity()
			if ent and (ent.name == "__builtin:item" or ent.name == "sa_fire:over_fire") then
				obj:remove()
			end
		end
		minetest.chat_send_player, minetest.add_particlespawner = chat, spawner
		minetest.remove_node(fire)
		minetest.remove_node(ground)
		minetest.remove_node(vector.offset(ground, 0, -1, 0))
		local steam = "default_item_smoke.png^[brighten"
		check("cooking on a fire, as a player does it: the place key sets the thing on top of the fire, part of a "
			.. "bottle as well as a full one, an empty or plastic bottle refused, one thing at a time; it sits "
			.. "above the flames, pointable, and says what it is doing; water steams once it boils, food smokes "
			.. "while it roasts and then looks roasted; punching it or the place key on it takes it off; a fire "
			.. "burning out or put out lets go of it; roasted food feeds as raw and risks nothing",
			sits_on_top and heating_says:find("heating", 1, true) ~= nil and while_heating == ""
			and while_boiling == steam and boiling_says:find("boiling", 1, true) ~= nil
			and boiled_says:find("boiled", 1, true) ~= nil and bottle_taken
			and empty_refused and plastic_refused and full_on and full_taken
			and dry_says:find("boiled dry", 1, true) ~= nil and when_dry == ""
			and still_done:find("sa_animals:fish_cooked", 1, true) ~= nil
			and burnt:find("sa_animals:fish_gutted_burnt", 1, true) ~= nil and burnt_says:find("burnt", 1, true) ~= nil
			and whole_refused and whole_let_go
			and while_burning == "" and looks_burnt and burnt_taken
			and burnt_not_food
			and fish_on:find("sa_animals:fish", 1, true) ~= nil and took_one and one_at_a_time
			and while_roasting == "" and half_done == fish_on and cooking_says:find("cooking", 1, true) ~= nil
			and when_nearly == steam and nearly_says:find("nearly done", 1, true) ~= nil
			and when_done == steam and done:find("sa_animals:fish_cooked", 1, true) ~= nil
			and done_says:find("done", 1, true) ~= nil and looks_roasted and fish_taken
			and roast ~= nil and roast.per_100g == raw.per_100g and roast.kg == raw.kg and raw.raw > 0
			and roast.raw == nil and on_before_burnout and burnt_out and dropped and on_before_out and out_let_go,
			("on top %s; bottle says %q / %q / %q, signs heating %q, boiling %q, taken boiled %s (%.2f L); dry: %q, "
				.. "signs %q; burnt: still done at 40 min %s, then %s, says %q, smoke %q, looks %s, taken %s, not food %s; "
				.. "empty refused %s, "
				.. "plastic %s, full on %s and taken %s; fish on %s (one taken from the stack %s, one at a time %s), "
				.. "signs %q, nearly %q (%q), done %q, says %q / %q, looks roasted %s, taken %s; burn out %s/%s/%s, put out %s/%s; "
				.. "said: %s"):format(tostring(sits_on_top), heating_says, boiling_says, boiled_says, while_heating,
				while_boiling, tostring(bottle_taken), left_litres, dry_says, when_dry, still_done, burnt, burnt_says,
				while_burning, tostring(looks_burnt), tostring(burnt_taken), tostring(burnt_not_food),
				tostring(empty_refused), tostring(plastic_refused),
				tostring(full_on), tostring(full_taken), fish_on, tostring(took_one), tostring(one_at_a_time),
				while_roasting, when_nearly, nearly_says, when_done, cooking_says, done_says, tostring(looks_roasted),
				tostring(fish_taken),
				tostring(on_before_burnout), tostring(burnt_out), tostring(dropped), tostring(on_before_out),
				tostring(out_let_go), table.concat(said, " | ")))
	end
	do  -- What falls when what holds it up goes (mods/sa_world, falling.lua): a fire on
		-- earth, earth, a log placed or felled; not a standing trunk nor leaves a player
		-- placed. A fire put out in the air drops.
		local function at(x, y)
			return vector.new(-30 + x, 44 + y, -30)
		end
		local function falling_here(p)  -- the falling node that left p, if any (removed)
			local name
			for _, obj in ipairs(minetest.get_objects_inside_radius(p, 1.5)) do
				local ent = obj:get_luaentity()
				if ent and ent.name == "__builtin:falling_node" then
					name = ent.node and ent.node.name
					obj:remove()
				end
			end
			return name
		end
		local cases = {
			{"default:dirt", nil, true}, {"sa_fire:fire", nil, true}, {"default:tree", {cut = 1}, true},
			{"default:tree", {green = 1}, true}, {"default:tree", nil, false},
			{"default:leaves", nil, false, 1},
		}
		local got, ok = {}, true
		for i, c in ipairs(cases) do
			local ground, p = at(i * 2, 0), at(i * 2, 1)
			minetest.set_node(ground, {name = "default:stone"})
			minetest.set_node(p, {name = c[1], param2 = c[4] or 0})
			for k, v in pairs(c[2] or {}) do
				minetest.get_meta(p):set_int(k, v)
			end
			minetest.remove_node(ground)
			minetest.check_for_falling(ground)
			local fell = minetest.get_node(p).name == "air" and falling_here(p) == c[1]
			ok = ok and fell == c[3]
			got[#got + 1] = c[1]:gsub("default:", "") .. (c[2] and next(c[2]) or "") .. " " .. tostring(fell)
			minetest.remove_node(p)
		end
		minetest.set_node(at(14, 1), {name = "sa_fire:fire"})
		minetest.get_meta(at(14, 1)):set_float("fuel", 1)
		sa_fire.put_out(at(14, 1))
		local out_dropped = minetest.get_node(at(14, 1)).name == "air"
		for _, obj in ipairs(minetest.get_objects_inside_radius(at(14, 1), 2)) do
			if obj:get_luaentity() and obj:get_luaentity().name == "__builtin:item" then
				obj:remove()
			end
		end
		check("earth, a fire, a log placed or felled fall when what is under them goes; a standing trunk and "
			.. "leaves a player placed stay; a fire put out in the air drops", ok and out_dropped,
			table.concat(got, ", ") .. "; put out in the air: " .. tostring(out_dropped))
		-- Treading (sa_world.tread): sand two deep over a hole, as the map leaves it,
		-- stands until a body stands on it; then both give way. Sand on stone holds.
		local top, under, held = at(16, 1), at(16, 0), at(18, 1)
		minetest.set_node(under, {name = "default:sand"})
		minetest.set_node(top, {name = "default:sand"})
		minetest.set_node(at(18, 0), {name = "default:stone"})
		minetest.set_node(held, {name = "default:sand"})
		local stood = minetest.get_node(top).name == "default:sand" and minetest.get_node(under).name == "default:sand"
		sa_world.tread(vector.offset(top, 0, 0.5, 0))
		sa_world.tread(vector.offset(held, 0, 0.5, 0))
		local gave = minetest.get_node(top).name == "air" and minetest.get_node(under).name == "air"
		local holds = minetest.get_node(held).name == "default:sand"
		falling_here(top)
		falling_here(under)
		minetest.remove_node(held)
		minetest.remove_node(at(18, 0))
		check("unsupported sand stands until it is stood on, then gives way; sand on stone holds",
			stood and gave and holds,
			("stood %s, gave way %s, on stone %s"):format(tostring(stood), tostring(gave), tostring(holds)))
	end
	do  -- Wet earth (mods/sa_world, wet.lua): dirt touching water digs wet, dirt away from
		-- it dry; set down, wet earth stays wet; it puts out a fire it touches, a fire
		-- stack on it cannot be lit, and a fire smothered with it is left wet.
		local water, by, dry = vector.new(-30, 44, -26), vector.new(-29, 44, -26), vector.new(-26, 44, -26)
		for _, p in ipairs({water, by, dry}) do  -- earth falls: ground under it all
			minetest.set_node(vector.offset(p, 0, -1, 0), {name = "default:stone"})
		end
		minetest.set_node(water, {name = "default:water_source"})
		minetest.set_node(by, {name = "default:dirt"})
		minetest.set_node(dry, {name = "default:dirt"})
		local dirt = minetest.registered_nodes["default:dirt"]
		local function dug(p)
			local drops = {ItemStack("default:dirt")}
			dirt.preserve_metadata(p, minetest.get_node(p), minetest.get_meta(p):to_table().fields, drops)
			return drops[1]
		end
		local wet_item, dry_item = dug(by), dug(dry)
		minetest.remove_node(water)
		minetest.remove_node(by)
		dirt.after_place_node(dry, nil, wet_item)  -- wet earth set down away from water
		local stays = sa_world.wet_earth(dry)
		local above = vector.offset(dry, 0, 1, 0)
		local on_wet = sa_fire.wet(above)
		local f_wet = sa_fire.flammability(dry, minetest.get_node(dry))
		minetest.set_node(above, {name = "sa_fire:fire"})
		minetest.get_meta(above):set_float("fuel", 2)
		local puncher = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
			get_wielded_item = function() return ItemStack(wet_item) end}
		minetest.registered_nodes["sa_fire:fire"].on_punch(above, minetest.get_node(above), puncher)
		local smothered_wet = minetest.get_node(above).name == "sa_fire:fire_out"
			and minetest.get_meta(above):get_int("wet_until") > minetest.get_gametime()
		minetest.remove_node(above)
		minetest.remove_node(dry)
		for _, p in ipairs({water, by, dry}) do
			minetest.remove_node(vector.offset(p, 0, -1, 0))
		end
		local f_dry = sa_fire.flammability(dry, {name = "default:dirt"})
		check("earth touching water digs wet (and says so) and stays wet when set down; on it a fire cannot be "
			.. "lit, touching it a fire goes out; smothered with it a fire is left wet; dry earth does nothing",
			wet_item:get_meta():get_int("wet") == 1
			and minetest.get_translated_string("en", wet_item:get_description()) == "Wet Dirt"
			and dry_item:get_meta():get_int("wet") == 0 and stays and on_wet and f_wet < 0 and f_dry == 0
			and smothered_wet,
			("wet item %s, dry item %d, stays %s, fire on it wet %s, flammability %.3f (dry %.3f), smothered wet %s")
				:format(minetest.get_translated_string("en", wet_item:get_description()),
				dry_item:get_meta():get_int("wet"), tostring(stays),
				tostring(on_wet), f_wet, f_dry, tostring(smothered_wet)))
	end
	do  -- Green wood as an item (mods/sa_fire): a felled log or a living trunk digs green,
		-- a dead lying log dead; set down, green wood is green; fed to a fire smaller than
		-- itself, a green log puts it out.
		local log = vector.new(-24, 44, -22)
		local tree = minetest.registered_nodes["default:tree"]
		local function dug(param2, green)
			minetest.set_node(log, {name = "default:tree", param2 = param2})
			if green then
				minetest.get_meta(log):set_int("green", 1)
			end
			local drops = {ItemStack("default:tree")}
			tree.preserve_metadata(log, minetest.get_node(log), minetest.get_meta(log):to_table().fields, drops)
			minetest.remove_node(log)
			return drops[1]
		end
		local felled, living, dead = dug(12, true), dug(0, false), dug(12, false)
		minetest.set_node(log, {name = "default:tree"})
		tree.after_place_node(log, nil, felled)
		local f_placed = sa_fire.flammability(log, minetest.get_node(log))
		minetest.remove_node(log)
		local fire = vector.new(-24, 44, -20)
		minetest.set_node(vector.offset(fire, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(fire, {name = "sa_fire:fire"})
		minetest.get_meta(fire):set_float("fuel", 0.2)
		minetest.registered_nodes["sa_fire:fire"].on_rightclick(fire, minetest.get_node(fire), nil, ItemStack(felled))
		local smothered = minetest.get_node(fire).name == "sa_fire:fire_out"
		minetest.remove_node(fire)
		minetest.remove_node(vector.offset(fire, 0, -1, 0))
		check("a felled log or a living trunk digs as green wood, a dead lying log as dead; set down, green "
			.. "wood burns as green; fed to a smaller fire, a green log smothers it",
			felled:get_meta():get_int("green") == 1 and living:get_meta():get_int("green") == 1
			and dead:get_meta():get_int("green") == 0 and felled:get_description():find("green") ~= nil
			and math.abs(f_placed - 1 / 20) < 1e-9 and smothered,
			("felled %d, living %d, dead %d (%s); placed green burns at %.3f; smothered %s"):format(
				felled:get_meta():get_int("green"), living:get_meta():get_int("green"), dead:get_meta():get_int("green"),
				minetest.get_translated_string("en", felled:get_description()), f_placed, tostring(smothered)))
	end
	do  -- Out of breath, a dig of hard work does nothing (sa_body.dig_work).
		local at = vector.new(6, 41, 3)
		minetest.set_node(at, {name = "default:tree"})
		local axe = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
			get_wielded_item = function() return ItemStack("default:axe_steel") end}
		local exert = sa_body.exert
		sa_body.exert = function() return false end
		-- (a dig let through would go on with the stand-in, and may fail with it)
		local ok, dug = pcall(minetest.node_dig, at, {name = "default:tree"}, axe)
		local refused = ok and dug == false and minetest.get_node(at).name == "default:tree"
		sa_body.exert = exert
		minetest.remove_node(at)
		check("out of breath, a chop does nothing", refused, ("returned %s %s"):format(tostring(ok), tostring(dug)))
	end
	do  -- The lighter (sa_start): it lights a fire stack, nine tries in ten, but not
		-- while it is wet itself, whatever you wear. A lamp in hand (mods/sa_light) lights the square
		-- at the head and follows it; its battery runs down on game time (the phone's in
		-- eight game hours), in its wear, not its meta, so the client does not lower and
		-- raise it in hand at every step; flat, or put away, it gives no light; two are
		-- not mended into one. A lantern set down shines there, goes dark when its
		-- battery is flat, and taken up keeps its charge.
		local user = {get_player_name = function() return "sa_check" end, is_player = function() return true end}
		local function on(p)
			return {type = "node", under = p, above = vector.offset(p, 0, 1, 0)}
		end
		local lit_at, wet_at = vector.new(-6, 40, 6), vector.new(-8, 40, 6)
		for _, p in ipairs({lit_at, wet_at}) do
			minetest.set_node(vector.offset(p, 0, -1, 0), {name = "default:stone"})
			minetest.set_node(p, {name = "sa_fire:fire_stack"})
		end
		local flick = minetest.registered_items["sa_start:lighter"].on_use
		local dripping = ItemStack("sa_start:lighter")
		dripping:get_meta():set_int("wet_until", minetest.get_gametime() + 60)
		for _ = 1, 30 do
			flick(ItemStack(dripping), user, on(wet_at))
		end
		local flicks = 0
		repeat
			flicks = flicks + 1
			flick(ItemStack("sa_start:lighter"), user, on(lit_at))
		until minetest.get_node(lit_at).name ~= "sa_fire:fire_stack" or flicks >= 30
		local lit, wet_unlit = minetest.get_node(lit_at).name == "sa_fire:fire",
			minetest.get_node(wet_at).name == "sa_fire:fire_stack"
		for _, p in ipairs({lit_at, wet_at}) do
			minetest.remove_node(p)
			minetest.remove_node(vector.offset(p, 0, -1, 0))
		end
		check("a lighter lights a fire stack, but not while it is wet", lit and wet_unlit,
			("%d flicks: lit %s; wet, unlit %s"):format(flicks, tostring(lit), tostring(wet_unlit)))

		local hour = 3600 / (tonumber(minetest.settings:get("time_speed")) or 72)  -- real seconds
		local function glowing(p)
			return minetest.get_item_group(minetest.get_node(vector.round(vector.offset(p, 0, 1.5, 0))).name,
				"sa_glow") > 0
		end
		local who, here, there = "sa_check_light", vector.new(-6, 44, 10), vector.new(-4, 44, 10)
		local phone = sa_light.hold(who, here, ItemStack("sa_start:phone"), 0.1)
		local shines = glowing(here)
		local full = sa_light.charge(phone)
		phone = sa_light.hold(who, there, phone, hour)
		local follows = glowing(there) and not glowing(here)
		local an_hour = full - sa_light.charge(phone)
		sa_light.hold(who, there, ItemStack(""), 0.1)
		local away_dark = not glowing(there)
		phone = sa_light.hold(who, there, phone, 8 * hour)
		local flat = sa_light.charge(phone) == 0 and not glowing(there)
		local still = next(phone:get_meta():to_table().fields) == nil
		local mended = minetest.get_craft_result({method = "normal", width = 2, items = {phone, phone}}).item
		local base = vector.new(-10, 43, 10)
		minetest.set_node(base, {name = "default:stone"})
		local lamp_at = vector.offset(base, 0, 1, 0)
		minetest.registered_items["sa_start:lantern"].on_place(ItemStack(sa_light.charged("sa_start:lantern", 0.5)),
			nil, on(base))
		local set_down = minetest.get_node(lamp_at).name == "sa_start:lantern_lit"
			and minetest.registered_nodes["sa_start:lantern_lit"].light_source > 0
			and math.abs(minetest.get_meta(lamp_at):get_float("charge") - 0.5) < 1e-6
		local lamp_def = minetest.registered_nodes["sa_start:lantern_lit"]
		lamp_def.on_timer(lamp_at, 6 * hour)  -- a quarter of its 24 hours
		local quarter = math.abs(minetest.get_meta(lamp_at):get_float("charge") - 0.25) < 1e-3
			and minetest.get_node(lamp_at).name == "sa_start:lantern_lit"
		local drops = {ItemStack("sa_start:lantern")}
		lamp_def.preserve_metadata(lamp_at, minetest.get_node(lamp_at), minetest.get_meta(lamp_at):to_table().fields,
			drops)
		local kept = math.abs(sa_light.charge(drops[1]) - 0.25) < 1e-3
		lamp_def.on_timer(lamp_at, 7 * hour)
		local dark = minetest.get_node(lamp_at).name == "sa_start:lantern_dark"
		minetest.remove_node(lamp_at)
		minetest.remove_node(base)
		check("a lamp in hand lights the square at your head and follows you; its battery runs down on game time "
			.. "(the phone's in eight hours), its meta untouched; put away or flat, no light; two are not mended "
			.. "into one; a lantern set down shines there, runs down, goes dark when flat, and taken up keeps its "
			.. "charge",
			shines and follows and math.abs(an_hour - 1 / 8) < 1e-3 and away_dark and flat and still
			and mended:is_empty() and set_down and quarter and kept and dark,
			("shines %s, follows %s, an hour %.3f, away dark %s, flat %s, meta untouched %s, mended %q; lantern set "
				.. "down %s, a quarter %s, kept %s, dark %s"):format(tostring(shines), tostring(follows), an_hour,
				tostring(away_dark), tostring(flat), tostring(still), mended:to_string(), tostring(set_down),
				tostring(quarter), tostring(kept), tostring(dark)))
	end

	local stack, wood = vector.new(0, 40, 0), vector.new(3, 40, 0)
	minetest.set_node(vector.new(0, 39, 0), {name = "default:stone"})  -- ground under the fire
	minetest.set_node(stack, {name = "sa_fire:fire_stack"})
	minetest.set_node(wood, {name = "default:tree"})
	local steel = ItemStack("sa_fire:flint_and_steel")
	local on_use = minetest.registered_items["sa_fire:flint_and_steel"].on_use
	local strikes = 0
	repeat
		strikes = strikes + 1
		on_use(steel, nil, {type = "node", under = stack, above = vector.offset(stack, 0, 1, 0)})
	until minetest.get_node(stack).name ~= "sa_fire:fire_stack" or strikes >= 100
	for _ = 1, 100 do
		on_use(steel, nil, {type = "node", under = wood, above = vector.offset(wood, 0, 1, 0)})
	end
	check("flint and steel lights a fire stack, and never a log", minetest.get_node(stack).name == "sa_fire:fire"
		and minetest.get_node(wood).name == "default:tree", ("%d strikes"):format(strikes))

	do  -- Dry grass lights where it grows (the user, 2026-12-04): a fire of tinder
		-- alone, which burns out in seconds unless fed; a stick keeps it going.
		local h_per_s = tonumber(minetest.settings:get("time_speed")) / 60
			* tonumber(minetest.settings:get("stay_alive_heat_clock")) / 60
		local function lit_grass(at)
			minetest.set_node(vector.offset(at, 0, -2, 0), {name = "default:stone"})  -- earth falls
			minetest.set_node(vector.offset(at, 0, -1, 0), {name = "default:dirt"})
			minetest.set_node(at, {name = "default:dry_grass_3"})
			local n = 0
			repeat
				n = n + 1
				on_use(steel, nil, {type = "node", under = at, above = vector.offset(at, 0, 1, 0)})
			until minetest.get_node(at).name ~= "default:dry_grass_3" or n >= 100
			return minetest.get_node(at).name == "sa_fire:fire" and minetest.get_meta(at):get_float("fuel")
		end
		local alone, fed = vector.new(0, 40, 6), vector.new(0, 40, 9)
		local fuel = lit_grass(alone)
		local lasts = fuel and fuel / sa_fire.RATE / h_per_s or 0
		sa_fire.burn(alone, lasts * 1.05)
		local fed_fuel = lit_grass(fed)
		minetest.registered_nodes["sa_fire:fire"].on_rightclick(fed, minetest.get_node(fed), nil,
			ItemStack("default:stick"))
		sa_fire.burn(fed, lasts * 1.05)
		check("dry grass lights where it grows, burns out in seconds alone, and goes on fed a stick",
			fuel and fuel < 0.1 and lasts < 20 and minetest.get_node(alone).name == "sa_fire:ash"
			and fed_fuel and minetest.get_node(fed).name == "sa_fire:fire",
			("tinder fire %s kg, lasts %.0f real s; alone %s, fed %s"):format(tostring(fuel), lasts,
				minetest.get_node(alone).name, minetest.get_node(fed).name))
		for _, p in ipairs({alone, fed}) do
			for dy = 0, 2 do
				minetest.remove_node(vector.offset(p, 0, -dy, 0))
			end
		end
	end

	local drill_at = vector.new(-3, 40, 0)
	minetest.set_node(drill_at, {name = "sa_fire:fire_stack"})
	local drill_use = minetest.registered_items["sa_fire:hand_drill"].on_use
	local tries = 0
	repeat
		tries = tries + 1
		drill_use(ItemStack("sa_fire:hand_drill"), nil, {type = "node", under = drill_at,
			above = vector.offset(drill_at, 0, 1, 0)})
	until minetest.get_node(drill_at).name ~= "sa_fire:fire_stack" or tries >= 400
	local lit_in_time = minetest.get_node(drill_at).name == "sa_fire:fire"
	-- Wear: none at anything but a fire stack, none without the stamina for a try;
	-- 120 tries at fire stacks wear it out.
	local drill = ItemStack("sa_fire:hand_drill")
	local at_stack = {type = "node", under = drill_at, above = vector.offset(drill_at, 0, 1, 0)}
	local idle = true
	for _ = 1, 50 do
		idle = idle and drill_use(drill, nil, {type = "node", under = wood, above = vector.offset(wood, 0, 1, 0)}) == nil
	end
	minetest.set_node(drill_at, {name = "sa_fire:fire_stack"})
	local exert = sa_body.exert
	sa_body.exert = function() return false end
	local winded = drill_use(ItemStack(drill), {get_player_name = function() return "sa_check" end}, at_stack)
	sa_body.exert = exert
	idle = idle and winded == nil and minetest.get_node(drill_at).name == "sa_fire:fire_stack"
	local uses = 0
	repeat
		uses = uses + 1
		drill = drill_use(drill, nil, at_stack)
		minetest.set_node(drill_at, {name = "sa_fire:fire_stack"})
	until drill:is_empty() or uses >= 200
	-- The notch's heat: gone after ten idle minutes.
	minetest.set_node(drill_at, {name = "sa_fire:fire_stack"})
	for _ = 1, 4 do
		drill_use(ItemStack("sa_fire:hand_drill"), nil, {type = "node", under = drill_at,
			above = vector.offset(drill_at, 0, 1, 0)})
	end
	local warm = minetest.get_meta(drill_at):get_float("heat")
	minetest.get_meta(drill_at):set_int("heat_t", minetest.get_gametime() - 600)
	drill_use(ItemStack("sa_fire:hand_drill"), nil, {type = "node", under = drill_at,
		above = vector.offset(drill_at, 0, 1, 0)})
	local cooled = minetest.get_meta(drill_at):get_float("heat")
	check("a hand drill builds heat try by try, an ember after 6 to 18 quick tries; the notch cools when left",
		tries >= 6 and tries <= 18 and warm > 0.2 and cooled < 1.5 / 9 + 0.01,
		("%d tries; heat %.2f after 4, %.2f after a pause and one more"):format(tries, warm, cooled))
	-- Practice: someone with 400 tries behind them makes an ember in one or two,
	-- and each try counts.
	local practice = minetest.get_meta(vector.new(-6, 40, 0))
	local key = "practice:sa_fire:hand_drill"
	practice:set_int(key, 400)
	local adept = {get_player_name = function() return "sa_check" end, get_meta = function() return practice end}
	sa_body.exert = function() return true end
	minetest.set_node(drill_at, {name = "sa_fire:fire_stack"})
	local adept_tries = 0
	repeat
		adept_tries = adept_tries + 1
		drill_use(ItemStack("sa_fire:hand_drill"), adept, at_stack)
	until minetest.get_node(drill_at).name ~= "sa_fire:fire_stack" or adept_tries >= 50
	sa_body.exert = exert
	check("with practice (400 tries) a hand drill makes an ember in one or two tries; each try counts",
		adept_tries <= 2 and practice:get_int(key) == 400 + adept_tries,
		("%d tries; practice %d"):format(adept_tries, practice:get_int(key)))
	minetest.remove_node(vector.new(-6, 40, 0))
	check("a hand drill wears only in tries at a fire stack, 120 of them",
		lit_in_time and idle and uses == 120, ("worn out after %d"):format(uses))
	minetest.remove_node(drill_at)

	local body_h_per_s = tonumber(minetest.settings:get("time_speed")) / 60
		* tonumber(minetest.settings:get("stay_alive_heat_clock")) / 60
	local stack_s = minetest.get_meta(stack):get_float("fuel") / sa_fire.RATE / body_h_per_s
	sa_fire.burn(stack, stack_s * 0.9)
	local burning = minetest.get_node(stack).name == "sa_fire:fire"
	sa_fire.burn(stack, stack_s * 0.2)
	check("a fire burns its fuel on the heat clock and leaves ash", burning
		and minetest.get_node(stack).name == "sa_fire:ash",
		("stack lasts %.0f real s"):format(stack_s))

	minetest.set_node(stack, {name = "sa_fire:fire_stack"})
	sa_fire.light(stack)
	local before = minetest.get_meta(stack):get_float("fuel")
	local left = minetest.registered_nodes["sa_fire:fire"].on_rightclick(stack, minetest.get_node(stack), nil,
		ItemStack("default:tree"))
	local clock = tonumber(minetest.settings:get("stay_alive_heat_clock"))
	local log_h = (minetest.get_meta(stack):get_float("fuel") - before) / sa_fire.RATE / clock
	-- (Luanti's night is darkest from about 19:30 to 04:30, nine game hours.)
	check("a log keeps a fire most of a game night", left:is_empty() and log_h > 5 and log_h < 10,
		("%.1f game hours"):format(log_h))

	local e_near = sa_body.irradiance(vector.new(1, 39.5, 0))   -- standing one node from it
	minetest.set_node(vector.new(1, 40, 0), {name = "default:stone"})
	minetest.set_node(vector.new(1, 41, 0), {name = "default:stone"})
	local e_wall = sa_body.irradiance(vector.new(2, 39.5, 0))
	local sit = {heat = 25, humidity = 50, y = 0, timeofday = 0, open_sky = true, exposure = 1, activity = "still",
		clothing = sa_start.conditions[3].clothing, wet = 0, depth = 0, irradiance = e_near}
	local env = sa_body.situation.env(sit, 0.2)
	check("a fire's heat reaches a body nearby, not through a wall, and warms it",
		e_near > 100 and e_wall == 0 and env.tr > env.tdb + 5,
		("%.0f W/m2 beside it, %.0f behind a wall; radiant %.1f C in air at %.1f C"):format(
			e_near, e_wall, env.tr, env.tdb))
	-- Reflectors (FM 21-76, p. 46; Fears, sec. 54): a block against the fire's far
	-- side, and blocks at the body's back, give back part of its heat. (The stone
	-- above, against the first fire, gives nothing through itself: e_wall.)
	local fire2, feet = vector.new(40, 40, 0), vector.new(42, 39.5, 0)  -- two squares apart
	local reflector, backing = {vector.new(39, 40, 0)}, {vector.new(43, 40, 0), vector.new(43, 41, 0)}
	minetest.set_node(vector.offset(fire2, 0, -1, 0), {name = "default:stone"})
	minetest.set_node(fire2, {name = "sa_fire:fire"})
	local function with(blocks)
		for _, p in ipairs(blocks) do minetest.set_node(p, {name = "default:stone"}) end
		local e = sa_body.irradiance(feet)
		for _, p in ipairs(blocks) do minetest.remove_node(p) end
		return e
	end
	local e_open, e_refl, e_back = with({}), with(reflector), with(backing)
	minetest.remove_node(fire2)
	minetest.remove_node(vector.offset(fire2, 0, -1, 0))
	local refl, back = e_refl / e_open - 1, e_back / e_open - 1
	check("a block against the fire's far side gives back about a fifth of its heat to a body two squares "
		.. "off, and blocks at the body's back about as much again",
		refl > 0.1 and refl < 0.35 and back > 0.1 and back < 0.35,
		("%.0f W/m2 in the open; reflector +%.0f%%, backing +%.0f%%"):format(e_open, 100 * refl, 100 * back))

	-- Lying by a fire one square off (a mat cannot lie nearer: it would catch; the
	-- user, 2026-12-02), along it: a block behind the fire, a wall at your back, a
	-- roof two squares up, walls at the head and the feet.
	local fire3, lie = vector.new(62, 40, 0), vector.new(60, 39.5, 0.5)  -- on bare ground, along z
	local around = {
		reflector = {vector.new(63, 40, 0)},
		back = {vector.new(59, 40, 0), vector.new(59, 40, 1)},
		roof = {vector.new(59, 42, 0), vector.new(60, 42, 0), vector.new(61, 42, 0),
			vector.new(59, 42, 1), vector.new(60, 42, 1), vector.new(61, 42, 1)},
		ends = {vector.new(60, 40, -1), vector.new(60, 40, 2)},
	}
	for x = 58, 64 do for z = -2, 3 do for y = 39, 43 do  -- clear ground, and air above it
		minetest.set_node(vector.new(x, y, z), {name = y == 39 and "default:stone" or "air"})
	end end end
	minetest.set_node(fire3, {name = "sa_fire:fire"})
	local function lying_with(blocks)
		for _, p in ipairs(blocks) do minetest.set_node(p, {name = "default:stone"}) end
		local e = sa_body.irradiance(lie, true)
		for _, p in ipairs(blocks) do minetest.remove_node(p) end
		return e
	end
	local e_lying, gains, all = lying_with({}), {}, {}
	for _, k in ipairs({"reflector", "back", "roof", "ends"}) do
		gains[k] = lying_with(around[k]) / e_lying - 1
		for _, p in ipairs(around[k]) do all[#all + 1] = p end
	end
	local e_all = lying_with(all)
	minetest.remove_node(fire3)
	for x = 58, 64 do for z = -2, 3 do minetest.remove_node(vector.new(x, 39, z)) end end
	check("lying a square from a fire, each wall gives back some heat, all together about half as much again: "
		.. "behind the fire, at your back, a roof, the head and feet",
		gains.reflector > 0.1 and gains.reflector < 0.35 and gains.back > 0.05 and gains.back < 0.3
		and gains.roof > 0.03 and gains.roof < 0.2 and gains.ends > 0.02 and gains.ends < 0.15
		and e_all / e_lying > 1.3 and e_all / e_lying < 1.8,
		("%.0f W/m2 with no walls; reflector +%.0f%%, back +%.0f%%, roof +%.0f%%, head and feet +%.0f%%; "
			.. "all, +%.0f%%"):format(e_lying, 100 * gains.reflector, 100 * gains.back, 100 * gains.roof,
			100 * gains.ends, 100 * (e_all / e_lying - 1)))

	local _, by_fire = sa_body.step(sa_body.neutral_state(), env)
	env.tr = env.tdb
	local _, no_fire = sa_body.step(sa_body.neutral_state(), env)
	local nominal = sa_body.situation.F_P * e_near * sa_body.P.area
	check("the fire's heat shown is the body's own radiation exchange: none without a fire, and less than "
		.. "f_p E over the whole skin, since only part of the body radiates",
		no_fire.q_radiant == 0 and by_fire.q_radiant > 0 and by_fire.q_radiant < nominal,
		("%.0f W taken in, %.0f W nominal"):format(by_fire.q_radiant, nominal))

	-- Putting it out (Birkby, p. 93; Exile): no tool digs a fire; a stick does not
	-- put it out, a bare hand is burned, earth puts it out and it keeps its wood;
	-- it is relit with that wood, and carried with it when dug.
	local fire_def = minetest.registered_nodes["sa_fire:fire"]
	local dug = {}
	for _, tool in ipairs({"", "default:axe_steel", "default:shovel_steel", "default:stick"}) do
		if minetest.get_dig_params(fire_def.groups, ItemStack(tool):get_tool_capabilities()).diggable then
			dug[#dug + 1] = tool
		end
	end
	local hp = 20
	local function hit(item)
		fire_def.on_punch(stack, minetest.get_node(stack), {is_player = function() return true end,
			get_wielded_item = function() return ItemStack(item) end,
			get_hp = function() return hp end, set_hp = function(_, v) hp = v end})
		return minetest.get_node(stack).name
	end
	local fuel = minetest.get_meta(stack):get_float("fuel")
	local stick, bare, dirt = hit("default:stick"), hit(""), hit("default:sand")
	local kept = minetest.get_meta(stack):get_float("fuel")
	local carried = {ItemStack("sa_fire:fire_out")}
	minetest.registered_nodes["sa_fire:fire_out"].preserve_metadata(stack, minetest.get_node(stack),
		minetest.get_meta(stack):to_table().fields, carried)
	local strikes2 = 0
	repeat
		strikes2 = strikes2 + 1
		on_use(steel, nil, {type = "node", under = stack, above = vector.offset(stack, 0, 1, 0)})
	until minetest.get_node(stack).name ~= "sa_fire:fire_out" or strikes2 >= 100
	check("only earth puts a fire out; it keeps its wood, is relit with it and carried with it",
		#dug == 0 and stick == "sa_fire:fire" and bare == "sa_fire:fire" and hp == 19
		and dirt == "sa_fire:fire_out" and math.abs(kept - fuel) < 1e-6
		and math.abs(carried[1]:get_meta():get_float("fuel") - fuel) < 1e-3
		and minetest.get_node(stack).name == "sa_fire:fire"
		and math.abs(minetest.get_meta(stack):get_float("fuel") - fuel) < 1e-6,
		("dug by: %s; stick %s, hand %s (hp %d), sand %s; %.2f kg kept"):format(
			table.concat(dug, ", "), stick, bare, hp, dirt, kept))

	-- A carried fire put out is placed with its wood, or fed to a fire as wood.
	local ground, spot = vector.new(6, 39, 0), vector.new(6, 40, 0)
	minetest.set_node(ground, {name = "default:stone"})
	local _, placed_at = minetest.item_place_node(ItemStack(carried[1]), nil,
		{type = "node", under = ground, above = spot})
	local placed = placed_at and minetest.get_node(spot).name == "sa_fire:fire_out"
		and math.abs(minetest.get_meta(spot):get_float("fuel") - fuel) < 1e-3
	local fed_before = minetest.get_meta(stack):get_float("fuel")
	local left_over = fire_def.on_rightclick(stack, minetest.get_node(stack), nil, ItemStack(carried[1]))
	local fed = minetest.get_meta(stack):get_float("fuel") - fed_before
	local before_stick = minetest.get_meta(stack):get_float("fuel")
	local sticks_left = minetest.registered_items["default:stick"].on_place(ItemStack("default:stick 2"),
		{get_player_name = function() return "sa_check" end, get_player_control = function() return {} end},
		{type = "node", under = stack, above = vector.offset(stack, 0, 1, 0)})
	local stick_fed = minetest.get_meta(stack):get_float("fuel") - before_stick
	check("the place key with a stick feeds a fire",
		sticks_left:get_count() == 1 and math.abs(stick_fed - 0.2) < 1e-6, ("fed %.2f kg"):format(stick_fed))
	check("a fire put out and carried is placed with its wood, or fed to a fire as wood",
		placed and left_over:is_empty() and math.abs(fed - fuel) < 1e-3,
		("placed %s, fed %.2f kg of %.2f"):format(tostring(placed), fed, fuel))
	minetest.remove_node(spot)
	minetest.remove_node(ground)
end

-- Fire spread, wet and dry (sa_fire), high in the air of the generated area.
local function spread_in_world()
	local base = vector.new(20, 40, 30)
	local function at(dx, dy, dz)
		return vector.offset(base, dx, dy, dz)
	end
	local function chance(p)
		return sa_fire.flammability(p, minetest.get_node(p))
	end
	-- Kinds: tinder, then dead wood (a fallen log, a cut one), then pine, then a
	-- live broadleaf tree.
	minetest.set_node(at(0, 0, 6), {name = "default:dry_grass_3"})
	minetest.set_node(at(2, 0, 6), {name = "default:tree", param2 = 4})
	minetest.set_node(at(4, 0, 6), {name = "default:pine_tree"})
	minetest.set_node(at(6, 0, 6), {name = "default:tree"})
	minetest.set_node(at(8, 0, 6), {name = "default:tree"})
	minetest.get_meta(at(8, 0, 6)):set_int("cut", 1)
	local tinder, fallen, pine, live, cut = chance(at(0, 0, 6)), chance(at(2, 0, 6)), chance(at(4, 0, 6)),
		chance(at(6, 0, 6)), chance(at(8, 0, 6))
	minetest.set_node(at(10, 0, 6), {name = "sa_shelter:bedding"})
	minetest.set_node(at(12, 0, 6), {name = "default:leaves"})
	local mat, leaves = chance(at(10, 0, 6)), chance(at(12, 0, 6))
	check("what catches: tinder first, then dead wood (fallen or cut), then pine, then a live tree; "
		.. "a mat of leaves and grass as they do",
		tinder == 1 and tinder > fallen and fallen == cut and fallen > pine and pine > live and live > 0
		and mat == leaves and mat < fallen,
		("flammability: tinder %.2f, dead %.2f, pine %.2f, live %.2f, mat %.2f"):format(tinder, fallen, pine, live,
			mat))

	-- Contact: with the same draw, dead wood across a face of the fire's square
	-- catches first, across an edge next, across a corner last (in 5 s it escapes
	-- with chance 0.92, 0.96 and 0.98).
	local hub = at(0, 0, 20)
	local touching = {face = vector.offset(hub, 1, 0, 0), edge = vector.offset(hub, -1, 0, 1),
		corner = vector.offset(hub, 1, -1, -1)}
	local random0, caught_at = math.random, {}
	for _, draw in ipairs({0.93, 0.97, 0.99}) do
		minetest.set_node(vector.offset(hub, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(hub, {name = "sa_fire:fire"})
		minetest.get_meta(hub):set_float("fuel", 2)
		for _, p in pairs(touching) do
			minetest.set_node(p, {name = "default:wood"})
		end
		math.random = function() return draw end
		sa_fire.burn(hub, 5)
		math.random = random0
		for how, p in pairs(touching) do
			if not caught_at[how] and minetest.get_node(p).name == "sa_fire:fire" then
				caught_at[how] = draw
			end
		end
	end
	for _, p in pairs(touching) do
		minetest.remove_node(p)
	end
	minetest.remove_node(hub)
	check("fire passes a face most readily, an edge less, a corner least",
		caught_at.face == 0.93 and caught_at.edge == 0.97 and caught_at.corner == 0.99,
		("caught at draws: face %s, edge %s, corner %s"):format(tostring(caught_at.face), tostring(caught_at.edge),
			tostring(caught_at.corner)))

	-- The scale's ends and middle: with the draw least likely to act, tinder across
	-- a corner catches at once and water across a corner puts the fire out at once,
	-- wet; with the draw most likely to, stone all round does nothing, and snow
	-- beside it melts away and puts it out, as ice under it does, melting to water,
	-- into which the fire put out drops (mods/sa_world, falling.lua).
	local function around(list, draw)
		minetest.set_node(vector.offset(hub, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(hub, {name = "sa_fire:fire"})
		minetest.get_meta(hub):set_float("fuel", 2)
		for _, n in ipairs(list) do
			minetest.set_node(vector.add(hub, n[1]), {name = n[2]})
		end
		math.random = function() return draw end
		sa_fire.burn(hub, 5)
		math.random = random0
		local got = {minetest.get_node(hub).name}
		for i, n in ipairs(list) do
			got[i + 1] = minetest.get_node(vector.add(hub, n[1])).name
			minetest.remove_node(vector.add(hub, n[1]))
		end
		local wet = minetest.get_meta(hub):get_int("wet_until") > minetest.get_gametime()
		minetest.remove_node(hub)
		minetest.remove_node(vector.offset(hub, 0, -1, 0))
		for _, obj in ipairs(minetest.get_objects_inside_radius(hub, 2)) do  -- what dropped
			if obj:get_luaentity() and obj:get_luaentity().name == "__builtin:item" then
				obj:remove()
			end
		end
		return got, wet
	end
	local corner, side, under = vector.new(1, 1, -1), vector.new(1, 0, 0), vector.new(0, -1, 0)
	local tinder_c = around({{corner, "default:dry_grass_3"}}, 0)
	local water_c, water_wet = around({{corner, "default:water_source"}}, 0)
	local stone_c = around({{side, "default:stone"}, {vector.new(0, 1, 0), "default:stone"}}, 0.9999)
	local snow_c, snow_wet = around({{side, "default:snow"}}, 0.9999)
	local ice_c = around({{under, "default:ice"}}, 0.9999)
	check("flammability from -1 to 1: tinder catches at once even across a corner, water puts a fire out at "
		.. "once; stone does nothing; snow melts away and ice melts to water, putting the fire out",
		tinder_c[1] == "sa_fire:fire" and tinder_c[2] == "sa_fire:fire"
		and water_c[1] == "sa_fire:fire_out" and water_wet and water_c[2] == "default:water_source"
		and stone_c[1] == "sa_fire:fire" and stone_c[2] == "default:stone"
		and sa_fire.flammability(hub, {name = "default:stone"}) == 0
		and snow_c[1] == "sa_fire:fire_out" and snow_wet and snow_c[2] == "air"
		and ice_c[1] == "air" and ice_c[2] == "default:water_source",
		("tinder: %s/%s; water: %s/%s; stone: %s; snow: %s/%s; ice: %s/%s"):format(tinder_c[1], tinder_c[2],
			water_c[1], water_c[2], stone_c[1], snow_c[1], snow_c[2], ice_c[1], ice_c[2]))

	-- Spread: with every chance taken, a fire lights the dry grass beside it, not
	-- the stone; in rain, in the open, the grass is wet and does not catch.
	local random, rain_near = math.random, sa_body.rain_near
	math.random = function() return 0.9999 end
	local function fire_with(fuel, p)
		minetest.set_node(vector.offset(p, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(p, {name = "sa_fire:fire"})
		minetest.get_meta(p):set_float("fuel", fuel)
	end
	fire_with(2, base)
	minetest.set_node(at(1, 0, 0), {name = "default:dry_grass_3"})
	minetest.set_node(at(-1, 0, 0), {name = "default:stone"})
	sa_fire.burn(base, 5)
	local caught, stone = minetest.get_node(at(1, 0, 0)).name, minetest.get_node(at(-1, 0, 0)).name
	sa_body.rain_near = function() return {mm_h = 4} end
	minetest.set_node(at(0, 0, 1), {name = "default:dry_grass_3"})
	sa_fire.burn(base, 5)
	local wet_grass = minetest.get_node(at(0, 0, 1)).name
	math.random = random
	check("a fire spreads to dry grass beside it, not to stone, nor to grass wet with rain",
		caught == "sa_fire:fire" and stone == "default:stone" and wet_grass == "default:dry_grass_3",
		("grass %s, stone %s, wet grass %s"):format(caught, stone, wet_grass))

	-- Rain (still falling): a small open fire goes out, wet, and will not light;
	-- a stack under a roof lights; dried, the wet fire lights again.
	local steel = ItemStack("sa_fire:flint_and_steel")
	local strike = minetest.registered_items["sa_fire:flint_and_steel"].on_use
	local function strikes_to_light(p)
		for i = 1, 60 do
			strike(steel, nil, {type = "node", under = p, above = vector.offset(p, 0, 1, 0)})
			if minetest.get_node(p).name == "sa_fire:fire" then
				return i
			end
		end
	end
	local small = at(0, 0, 10)
	fire_with(0.2, small)
	sa_fire.burn(small, 5)
	local drowned = minetest.get_node(small).name
	local wet_until = minetest.get_meta(small):get_int("wet_until")
	local lit_wet = strikes_to_light(small)
	local covered = at(4, 0, 10)
	minetest.set_node(vector.offset(covered, 0, -1, 0), {name = "default:stone"})
	minetest.set_node(vector.offset(covered, 0, 2, 0), {name = "default:stone"})
	minetest.set_node(covered, {name = "sa_fire:fire_stack"})
	local lit_covered = strikes_to_light(covered)
	sa_body.rain_near = rain_near
	minetest.get_meta(small):set_int("wet_until", 0)
	local lit_dry = strikes_to_light(small)
	check("rain puts out a small open fire, which stays wet and will not light; under a roof a stack "
		.. "lights in rain; dry, the fire lights again",
		drowned == "sa_fire:fire_out" and wet_until > minetest.get_gametime() and lit_wet == nil
		and lit_covered ~= nil and lit_dry ~= nil,
		("%s, wet for %d s; lit wet %s, covered %s, dried %s"):format(drowned,
			wet_until - minetest.get_gametime(), tostring(lit_wet), tostring(lit_covered), tostring(lit_dry)))

	-- What you carry stays dry, whatever your clothes: a stack set down lights;
	-- one that got wet where it lay, picked up, stays wet: set down again it will
	-- not light, nor catch.
	local placer = {is_player = function() return true end, get_player_name = function() return "sa_check" end}
	local place_stack = minetest.registered_nodes["sa_fire:fire_stack"].after_place_node
	local function set_stack(p, item)
		minetest.set_node(vector.offset(p, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(vector.offset(p, 0, 2, 0), {name = "default:stone"})  -- a roof: no rain
		minetest.set_node(p, {name = "sa_fire:fire_stack"})
		place_stack(p, placer, item or ItemStack("sa_fire:fire_stack"))
	end
	local dry_at, soaked_at = at(8, 0, 10), at(12, 0, 10)
	set_stack(dry_at)
	set_stack(soaked_at)
	local lit_dry_stack = strikes_to_light(dry_at)
	minetest.get_meta(soaked_at):set_int("wet_until", minetest.get_gametime() + 600)  -- wet where it lay
	local stack_item = ItemStack("sa_fire:fire_stack")
	minetest.registered_nodes["sa_fire:fire_stack"].preserve_metadata(soaked_at, minetest.get_node(soaked_at),
		minetest.get_meta(soaked_at):to_table().fields, {stack_item})
	local again = at(16, 0, 10)
	set_stack(again, stack_item)
	local lit_again = strikes_to_light(again)
	local beside_fire = sa_fire.flammability(again, minetest.get_node(again))
	check("what you carry stays dry: a stack set down lights; one picked up wet stays wet, and will not light "
		.. "or catch",
		lit_dry_stack ~= nil and lit_again == nil and beside_fire == 0
		and stack_item:get_description():find("wet", 1, true) ~= nil,
		("set down %s, carried wet %s; flammability %s"):format(tostring(lit_dry_stack), tostring(lit_again),
			tostring(beside_fire)))
	for _, p in ipairs({dry_at, soaked_at, again}) do
		for _, q in ipairs({p, vector.offset(p, 0, -1, 0), vector.offset(p, 0, 2, 0)}) do
			minetest.remove_node(q)
		end
	end

	-- Taken up where it lay wet in rain, a stack stays wet, after rain for what is left of
	-- the time (DRY_H, 600 s); taken up dry, dry. Beside a burning fire, a wet thing dries
	-- six times as fast across a face, half that across an edge.
	local now = minetest.get_gametime()
	local open = at(20, 0, 10)
	minetest.set_node(vector.offset(open, 0, -1, 0), {name = "default:stone"})
	minetest.set_node(open, {name = "sa_fire:fire_stack"})
	local function picked(weather)
		sa_body.rain_near = function() return weather end
		local item = ItemStack("sa_fire:fire_stack")
		minetest.registered_nodes["sa_fire:fire_stack"].preserve_metadata(open, minetest.get_node(open), {}, {item})
		return item:get_meta():get_int("wet_until")
	end
	local in_rain, after_rain, taken_dry = picked({mm_h = 4}), picked({mm_h = 0, last = now - 300}), picked(nil)
	sa_body.rain_near = rain_near
	minetest.remove_node(open)
	local fire_at, face, edge = at(24, 0, 10), at(25, 0, 10), at(25, 0, 11)
	fire_with(5, fire_at)
	for _, p in ipairs({face, edge}) do
		minetest.set_node(vector.offset(p, 0, -1, 0), {name = "default:stone"})
		minetest.set_node(p, {name = "sa_fire:fire_out"})
		minetest.get_meta(p):set_int("wet_until", now + 600)
	end
	sa_fire.burn(fire_at, 10)
	local face_dried, edge_dried = now + 600 - minetest.get_meta(face):get_int("wet_until"),
		now + 600 - minetest.get_meta(edge):get_int("wet_until")
	check("what is taken up wet in rain stays wet, after rain for the time left; beside a fire wet things dry faster",
		in_rain - now == 600 and after_rain - now == 300 and taken_dry == 0
		and math.abs(face_dried - 50) <= 1 and math.abs(edge_dried - 25) <= 1,
		("wet for %d s in rain, %d after it, %d dry; in 10 s beside a fire %d s dried across a face, %d across an edge")
			:format(in_rain - now, after_rain - now, taken_dry, face_dried, edge_dried))
	for _, p in ipairs({fire_at, face, edge}) do
		minetest.remove_node(p)
		minetest.remove_node(vector.offset(p, 0, -1, 0))
	end

	-- Wet wood: fed to a smaller fire it smothers it; a bigger fire takes it.
	local soggy = ItemStack("sa_fire:fire_out")
	soggy:get_meta():set_float("fuel", 3)
	soggy:get_meta():set_int("wet_until", minetest.get_gametime() + 600)
	local feed = minetest.registered_nodes["sa_fire:fire"].on_rightclick
	local weak, strong = at(0, 0, 14), at(4, 0, 14)
	fire_with(1, weak)
	fire_with(5, strong)
	feed(weak, minetest.get_node(weak), nil, ItemStack(soggy))
	feed(strong, minetest.get_node(strong), nil, ItemStack(soggy))
	check("wet wood smothers a smaller fire; a bigger fire takes it",
		minetest.get_node(weak).name == "sa_fire:fire_out" and minetest.get_node(strong).name == "sa_fire:fire"
		and minetest.get_meta(strong):get_float("fuel") == 8)
	for _, p in ipairs(minetest.find_nodes_in_area(at(-2, -1, -2), at(10, 3, 16),
			{"sa_fire:fire", "sa_fire:fire_out", "sa_fire:ash"})) do
		minetest.remove_node(p)
	end
end

-- A lean-to's walls, high in the air: leaves on three sides keep off three
-- quarters of the wind.
local function shelter_in_world()
	local spot = vector.new(10, 45.5, 10)
	local open = sa_body.exposure(spot, false)
	for _, w in ipairs({{11, 10}, {9, 10}, {10, 11}}) do
		for y = 46, 47 do
			minetest.set_node(vector.new(w[1], y, w[2]), {name = "default:leaves"})
		end
	end
	local walled = sa_body.exposure(spot, false)
	check("leaves on three sides keep off three quarters of the wind", open == 1 and walled == 0.25,
		("open %.2f, walled %.2f"):format(open, walled))

	-- The tarp: pitched facing east, a lean-to over two squares, the pointed one
	-- and the one to its right; under it the sky is shut and the wind from behind
	-- is kept off; dug, it comes down whole,
	-- one tarp; with no room, nothing is pitched. A sleeping pad lies warmer than
	-- leaves.
	for x = 28, 34 do
		for z = 26, 32 do
			minetest.set_node(vector.new(x, 44, z), {name = "default:stone"})
		end
	end
	local origin, body = vector.new(30, 45, 30), vector.new(30, 44.5, 30)
	local placer = {get_player_name = function() return "sa_check" end, is_player = function() return true end,
		get_look_dir = function() return vector.new(1, -0.3, 0) end, get_player_control = function() return {} end}
	local pitch = minetest.registered_items["sa_start:tarp"].on_place
	local sky_before, wind_before = sa_body.open_sky(body), sa_body.exposure(body, true)
	local left = pitch(ItemStack("sa_start:tarp"), placer,
		{type = "node", under = vector.offset(origin, 0, -1, 0), above = origin})
	local squares = sa_start.tarp_squares(origin, vector.new(1, 0, 0))
	local pitched = left:is_empty() and vector.equals(squares[2], vector.new(30, 46, 29))
	for _, p in ipairs(squares) do
		pitched = pitched and minetest.get_node(p).name == "sa_start:tarp_sheet"
	end
	local sky = sa_body.open_sky(body)
	local wind = sa_body.exposure(body, true)
	minetest.remove_node(squares[3])
	local down = true
	for _, p in ipairs(squares) do
		down = down and minetest.get_node(p).name == "air"
	end
	minetest.set_node(vector.new(30, 46, 29), {name = "default:stone"})
	local kept = pitch(ItemStack("sa_start:tarp"), placer,
		{type = "node", under = vector.offset(origin, 0, -1, 0), above = origin})
	local none = minetest.get_node(squares[1]).name == "air"
	minetest.remove_node(vector.new(30, 46, 29))
	local drops = minetest.get_node_drops("sa_start:tarp_sheet", "")
	local pad_r
	local lie = sa_body.lie
	sa_body.lie = function(_, _, r) pad_r = r end
	minetest.set_node(origin, {name = "sa_start:sleeping_pad", param2 = 1})
	minetest.registered_nodes["sa_start:sleeping_pad"].on_rightclick(origin, minetest.get_node(origin), placer,
		ItemStack(""))
	sa_body.lie = lie
	minetest.remove_node(origin)
	check("a tarp pitches as a lean-to: no sky beneath, no wind from behind; it comes down whole; "
		.. "it needs room; a sleeping pad lies warmer than leaves",
		sky_before and wind_before == 1 and pitched and not sky and wind == 0.75
		and down and kept:get_count() == 1 and none and #drops == 1 and drops[1] == "sa_start:tarp"
		and pad_r > sa_shelter.R_BED,
		("sky %s/%s, wind %s/%s, pitched %s, down %s, kept %d, pad %s"):format(tostring(sky_before),
			tostring(sky), wind_before, wind, tostring(pitched), tostring(down),
			kept:get_count(), tostring(pad_r)))

	-- A grinding spot goes only on rock.
	local grind_place = minetest.registered_items["sa_craft:grinding_spot"].on_place
	local function grind_on(node)
		local below, at = vector.new(14, 44, 14), vector.new(14, 45, 14)
		minetest.set_node(vector.new(14, 43, 14), {name = "default:stone"})  -- ground for a boulder
		minetest.set_node(below, {name = node})
		grind_place(ItemStack("sa_craft:grinding_spot"), nil, {type = "node", under = below, above = at})
		local placed = minetest.get_node(at).name == "sa_craft:grinding_spot"
		minetest.remove_node(at)
		minetest.remove_node(below)
		minetest.remove_node(vector.new(14, 43, 14))
		return placed
	end
	local on = {stone = grind_on("default:stone"), boulder = grind_on("sa_craft:boulder"),
		sandstone = grind_on("default:sandstone"), dirt = grind_on("default:dirt")}
	check("a grinding spot goes on stone, a boulder or sandstone, not on soil",
		on.stone and on.boulder and on.sandstone and not on.dirt, minetest.serialize(on))

	-- A lever turns a slope about its axis (punch) and tips it over (place key),
	-- and wears.
	local ramp = vector.new(12, 45, 12)
	minetest.set_node(vector.offset(ramp, 0, -1, 0), {name = "default:stone"})  -- earth falls
	minetest.set_node(ramp, {name = "sa_world:slope_dirt", param2 = 0})
	local lever_def = minetest.registered_items["sa_craft:lever"]
	local at_ramp = {type = "node", under = ramp, above = vector.offset(ramp, 0, 1, 0)}
	local user = {get_player_name = function() return "sa_check" end,
		get_player_control = function() return {} end}
	local worn = lever_def.on_use(ItemStack("sa_craft:lever"), user, at_ramp)
	local turned = minetest.get_node(ramp).param2
	lever_def.on_place(ItemStack("sa_craft:lever"), user, at_ramp)
	local tipped = minetest.get_node(ramp).param2
	check("a lever turns a slope, tips it over, and wears", turned == 1 and tipped >= 4
		and worn:get_wear() > 0, ("param2 0 -> %d -> %d"):format(turned, tipped))
	minetest.remove_node(ramp)
	minetest.remove_node(vector.offset(ramp, 0, -1, 0))

	-- Bedding: placed facing east (param2 1), the head half lies beyond the foot;
	-- the body lies on the mat's surface, in its middle, head east, as Minetest
	-- Game's beds; either half goes with the other; with no room, none is placed.
	for x = 20, 22 do
		minetest.set_node(vector.new(x, 44, 20), {name = "default:dirt"})
	end
	local foot, head = vector.new(20, 45, 20), vector.new(21, 45, 20)
	local def = minetest.registered_nodes["sa_shelter:bedding"]
	minetest.set_node(foot, {name = "sa_shelter:bedding", param2 = 1})
	def.after_place_node(foot, nil)
	local laid = minetest.get_node(head)
	local at, yaw = sa_shelter.rest_at(foot, minetest.get_node(foot))
	local facing = vector.round(minetest.yaw_to_dir(yaw))
	local at2 = sa_shelter.rest_at(head, laid)
	local surface = foot.y + def.node_box.fixed[5]
	local lay = {}
	local lie = sa_body.lie
	sa_body.lie = function(_, pos, r_bed) lay[#lay + 1] = {pos = pos, r_bed = r_bed} end
	local hand = minetest.registered_items[""].on_place
	local placer = {get_player_control = function() return {} end}
	hand(ItemStack(""), placer, {type = "node", under = head, above = vector.offset(head, 0, 1, 0)})
	hand(ItemStack(""), placer, {type = "node", under = vector.new(22, 44, 20), above = vector.new(22, 45, 20)})
	sa_body.lie = lie
	minetest.registered_items["sa_craft:lever"].on_use(ItemStack("sa_craft:lever"),
		{get_player_name = function() return "sa_check" end}, {type = "node", under = foot,
		above = vector.offset(foot, 0, 1, 0)})
	local mat_kept = minetest.get_node(foot).param2 == 1
	local by_hand = #lay == 2 and vector.equals(lay[1].pos, at) and lay[1].r_bed == sa_shelter.R_BED
		and vector.equals(lay[2].pos, vector.new(22, 44.5, 20)) and lay[2].r_bed == 0
	-- Lying on it, fire under either half hurts; with none, nothing does.
	local hurt_none = sa_body.hurt_lying(at, yaw)
	minetest.set_node(head, {name = "sa_fire:fire"})
	local hurt_head = sa_body.hurt_lying(at, yaw)
	local foot_left = minetest.get_node(foot).name == "sa_shelter:bedding"
	minetest.set_node(head, {name = "sa_shelter:bedding_head", param2 = 1})
	minetest.set_node(foot, {name = "sa_fire:fire"})
	local hurt_foot = sa_body.hurt_lying(at, yaw)
	local head_left = minetest.get_node(head).name == "sa_shelter:bedding_head"
	minetest.set_node(foot, {name = "sa_shelter:bedding", param2 = 1})
	check("a burning half of a mat leaves the other; fire under either half hurts one lying on it",
		foot_left and head_left and hurt_none == 0 and hurt_head > 0 and hurt_foot > 0,
		("hurt %d, %d, %d"):format(hurt_none, hurt_head, hurt_foot))
	minetest.remove_node(head)
	local gone = minetest.get_node(foot).name == "air"
	minetest.set_node(head, {name = "default:dirt"})
	minetest.set_node(foot, {name = "sa_shelter:bedding", param2 = 1})
	local kept = def.after_place_node(foot, nil)
	check("bedding is two squares long; the body lies on it, facing the foot; it goes whole; it needs room",
		laid.name == "sa_shelter:bedding_head" and laid.param2 == 1
		and vector.equals(at, vector.new(20.5, surface, 20)) and vector.equals(at2, at)
		and vector.equals(facing, vector.subtract(foot, head)) and by_hand and gone and mat_kept
		and kept == true and minetest.get_node(foot).name == "air",
		("head %s, body at %s, yaw %.2f"):format(laid.name, minetest.pos_to_string(at), yaw))
end

-- Out of your depth (the water two nodes deep or more), the jump key keeps your head
-- up; without stamina, or with failing limbs, you sink. Waist deep you do not.
-- Through the per-player loop, with a stand-in player in a pool.
local function water_in_world()
	local E, meta, physics, at, keys = sa_body.effort, {}, nil, nil, {}
	local pack = minetest.create_detached_inventory("sa_check_swimmer", {})
	pack:set_size("main", 4)
	local function carry()  -- what the lighter and the jeans carried say they are
		return pack:get_stack("main", 2):get_description(), pack:get_stack("main", 3):get_description()
	end
	pack:set_stack("main", 2, "sa_start:lighter")
	pack:set_stack("main", 3, "sa_clothing:jeans")
	local swimmer = {
		get_inventory = function() return pack end,
		get_player_name = function() return "sa_check_swimmer" end,
		get_pos = function() return at end,
		get_velocity = function() return vector.new(0, 0, 0) end,
		get_player_control = function() return keys end,
		get_meta = function()
			return {get_string = function(_, k) return meta[k] or "" end,
				set_string = function(_, k, v) meta[k] = v end}
		end,
		hud_add = function() return 1 end,
		hud_change = function() end,
		set_physics_override = function(_, o) physics = o end,
		get_physics_override = function() return physics or {} end,
		get_hp = function() return 20 end,
		set_hp = function() end,
	}
	-- A pool four deep and three long, open above; one a node deep, with air beside.
	local deep, shallow = vector.new(-40, 30, -40), vector.new(-44, 30, -40)
	local placed = {}
	local function put(p, name)
		minetest.set_node(p, {name = name})
		placed[#placed + 1] = p
	end
	for y = -1, 4 do
		for x = 0, 2 do
			put(vector.offset(deep, x, y, 0), y < 0 and "default:stone" or y < 4 and "default:water_source" or "air")
		end
		for z = 0, 2 do
			put(vector.offset(shallow, 0, y, -z), y > 0 and "air"
				or y == 0 and z == 0 and "default:water_source" or "default:stone")
		end
	end
	local clothing = sa_start.conditions[3].clothing
	local function speed(feet, stamina, t_limbs)
		local st = sa_body.neutral_state()
		st.t_limbs = t_limbs or st.t_limbs
		meta.sa_body = minetest.serialize({state = st, water = 0, clothing = clothing,
			effort = {stamina = stamina, reserve = E.RESERVE}})
		at = feet
		sa_body.join_player(swimmer)
		sa_body.step_player(swimmer, 1)
		return physics.speed
	end
	local afloat = vector.offset(deep, 0, 0.8, 0)    -- water under the feet and over the head
	local bobbing = vector.offset(deep, 0, 3.8, 0)   -- the feet above the surface (jump held)
	local wading = vector.offset(shallow, 0, -0.5, 0)  -- on the bottom, the water at the waist
	speed(wading, E.W0)
	local waded = carry()
	local fresh, spent = speed(afloat, E.W0), speed(afloat, 0)
	local swum, jeans = carry()
	check("deep water wets the lighter you carry, wading does not; clothes carried stay dry",
		waded == "Lighter" and swum == "Lighter (wet)" and jeans == "Jeans", waded .. ", " .. swum .. ", " .. jeans)
	local numb, waist, bobbed = speed(afloat, E.W0, 27), speed(wading, 0), speed(bobbing, 0)
	check("out of your depth, even bobbing above the surface, without stamina or with failing limbs you sink; "
		.. "waist deep you do not",
		fresh > 0 and spent == 0 and numb == 0 and bobbed == 0 and waist > 0,
		("speed afloat %.2f, out of breath %.2f, limbs failing %.2f, bobbing out of breath %.2f; "
			.. "waist deep, out of breath %.2f"):format(fresh, spent, numb, bobbed, waist))
	speed(afloat, E.W0)  -- breath back: what follows swims with it

	-- Moves, through the tracker as in play: two nodes along and one up.
	local function events(from, along, up)
		at = from
		sa_body.track(swimmer)
		sa_body.track(swimmer)
		sa_body.take_events("sa_check_swimmer")
		at = along
		sa_body.track(swimmer)
		at = up
		sa_body.track(swimmer)
		return sa_body.take_events("sa_check_swimmer")
	end
	keys = {aux1 = true}
	local w_climb, w_swim = events(vector.offset(deep, 0, 3.2, 0), vector.offset(deep, 2, 3.2, 0),
		vector.offset(deep, 2, 4.2, 0))
	local l_climb, l_swim = events(vector.offset(shallow, 0, 1.5, 0), vector.offset(shallow, 0, 1.5, -2),
		vector.offset(shallow, 0, 2.5, -2))
	keys = {}
	local _, w_slow = events(vector.offset(deep, 0, 3.2, 0), vector.offset(deep, 2, 3.2, 0),
		vector.offset(deep, 2, 4.2, 0))
	local l_walk = events(vector.offset(shallow, 0, 1.5, 0), vector.offset(shallow, 0, 1.5, -2),
		vector.offset(shallow, 0, 2.5, -2))
	local function near(a, b) return math.abs(a - b) < 1 end
	check("in water, moving costs as swimming, a quarter as much a metre at the slow pace, and rising as "
		.. "climbing (a push up to keep your head above water costs what a jump does), as effort only; "
		.. "on land the same moves cost the climb, and running the run's metres besides",
		near(w_climb, 0) and near(w_swim, E.swim(2) + E.climb(1, 0)) and near(w_slow, E.swim(2) / 4 + E.climb(1, 0))
		and near(l_climb, E.climb(1, 0) + E.run(2)) and near(l_swim, 0) and near(l_walk, E.climb(1, 0)),
		("in water %.0f J climbing, %.0f J swimming fast, %.0f slow; on land running %.0f J climbing, %.0f J "
			.. "swimming; walking %.0f J"):format(w_climb, w_swim, w_slow, l_climb, l_swim, l_walk))

	-- The pace the keys set, as in play: Luanti's walking speed, which in water is
	-- the swimming speed.
	local function pace(feet, k)
		at, keys = feet, k
		sa_body.track(swimmer)
		sa_body.set_pace(swimmer)
		return physics.speed_walk
	end
	local slow, fast = pace(afloat, {}), pace(afloat, {aux1 = true})
	local walk, run = pace(vector.offset(shallow, 0, 1.5, -2), {}), pace(vector.offset(shallow, 0, 1.5, -2), {aux1 = true})
	local creep = pace(vector.offset(shallow, 0, 1.5, -2), {aux1 = true, sneak = true})
	keys = {}
	check("the Special key hurries: a fast swim (without it, half as fast), a run on land, not while sneaking",
		slow == 0.5 and fast == 1 and walk == 1 and run > 1.4 and creep == 1,
		("swimming %s, with the key %s; on land %s, with the key %s, sneaking too %s"):format(
			slow, fast, walk, run, creep))
	for _, p in ipairs(placed) do
		minetest.remove_node(p)
	end
end

-- Generated land (fixed seed, tools/check_game.sh): slopes and loose rocks are there.
-- Felling (sa_world/felling.lua): a tree that grew, cut through, topples away from
-- the one who cut it, as seen from the stump: green logs along the ground, its
-- branches beside them, its leaves lying at the crown end, piled two high, the rest
-- dropping as leaves, none lost; snow on it and marks scratched on it do not stay
-- in the air; a placed column does not fall; cut halfway, the top falls, and a leaf
-- by the stump with it, and the stump stands; a trunk beside it, standing on its own
-- base, is another tree and stays, with the leaves nearer to it than to the one that
-- falls; a low wall takes the log on top, a wall higher than the falling trunk
-- stops it, and the rest drop as logs.
local function felling_in_world()
	local base = vector.new(-60, 40, -60)
	local function at(dx, dy, dz)
		return vector.offset(base, dx, dy, dz)
	end
	for x = -4, 10 do
		for z = -2, 32 do
			minetest.set_node(at(x, -1, z), {name = "default:stone"})
			for y = 0, 7 do
				minetest.set_node(at(x, y, z), {name = "air"})
			end
		end
	end
	local function column(dx, dz, height, placed)
		for y = 0, height - 1 do
			minetest.set_node(at(dx, y, dz), {name = "default:tree"})
			if placed then
				minetest.get_meta(at(dx, y, dz)):set_int("cut", 1)
			end
		end
	end
	local stands  -- the feller stands two nodes west of each cut, so trees fall east (+x)
	local feller = {get_pos = function() return stands end, is_player = function() return true end}
	local function cut(p)
		stands = vector.offset(p, -2, 0, 0)
		local node = minetest.get_node(p)
		local meta = minetest.get_meta(p):to_table()
		minetest.remove_node(p)
		minetest.registered_nodes[node.name].after_dig_node(p, node, meta, feller)
	end
	local function name(p)
		return minetest.get_node(p).name
	end
	local function dropped(p, r, item)  -- counts and clears items lying about
		local n = 0
		for _, obj in ipairs(minetest.get_objects_inside_radius(p, r)) do
			local ent = obj:get_luaentity()
			if ent and ent.name == "__builtin:item" then
				local st = ItemStack(ent.itemstring)
				if st:get_name() == item then
					n = n + st:get_count()
				end
				obj:remove()
			end
		end
		return n
	end
	local function logs_dropped(p, r)
		return dropped(p, r, "default:tree")
	end
	local function laid(dz, from, to)
		for x = from, to do
			local p = at(x, 0, dz)
			local node = minetest.get_node(p)
			if node.name ~= "default:tree" or node.param2 ~= 12 or minetest.get_meta(p):get_int("green") ~= 1 then
				return false
			end
		end
		return true
	end
	-- A: a tree of five, with leaves.
	column(0, 0, 5)
	for _, d in ipairs({{1, 4, 0}, {-1, 4, 0}, {0, 4, 1}, {0, 4, -1}, {0, 5, 0}}) do
		minetest.set_node(at(d[1], d[2], d[3]), {name = "default:leaves"})
	end
	minetest.set_node(at(0, 6, 0), {name = "default:snow"})  -- snow on the crown
	minetest.set_node(at(-1, 2, 0), {name = "sa_craft:scr_tree",  -- a mark scratched on the trunk
		param2 = minetest.dir_to_wallmounted(vector.new(1, 0, 0))})
	cut(at(0, 0, 0))
	local hanging = name(at(0, 6, 0)) ~= "air" or name(at(-1, 2, 0)) ~= "air"
	for _, obj in ipairs(minetest.get_objects_inside_radius(at(0, 6, 0), 3)) do  -- the snow, falling
		local ent = obj:get_luaentity()
		if ent and ent.name == "__builtin:falling_node" then
			obj:remove()
		end
	end
	local standing = name(at(0, 1, 0)) ~= "air" or name(at(0, 4, 0)) ~= "air"
	local leaves = #minetest.find_nodes_in_area(at(-1, 3, -1), at(1, 5, 1), {"default:leaves"})
	local green = sa_fire.flammability(at(1, 0, 0), minetest.get_node(at(1, 0, 0)))
	minetest.set_node(at(8, 0, 0), {name = "default:tree", param2 = 12})
	local dead = sa_fire.flammability(at(8, 0, 0), minetest.get_node(at(8, 0, 0)))
	-- Seen from the stump the leaves are at heights 4 (three across, one before and one
	-- behind the trunk) and 5: they land 4 and 5 out, one on the last log, one beside
	-- it each way, one beyond; the fifth (two on one square, over a log) drops.
	local FALLEN = sa_world.fallen_leaves["default:leaves"]
	local fallen = name(at(4, 1, 0)) == FALLEN and name(at(4, 0, 1)) == FALLEN
		and name(at(4, 0, -1)) == FALLEN and name(at(5, 0, 0)) == FALLEN
	local leaf_items = dropped(at(4, 0, 0), 8, "default:leaves")
	local logs_a = laid(0, 1, 4)
	-- Fallen leaves fall when what holds them up goes (as after a dig); leaves on a
	-- standing tree do not; gathered, fallen leaves are leaves.
	minetest.remove_node(at(4, 0, 0))
	minetest.check_for_falling(at(4, 0, 0))
	minetest.set_node(at(8, 3, 0), {name = "default:leaves"})
	minetest.check_for_falling(at(8, 2, 0))
	local drops_as = minetest.get_node_drops(FALLEN)
	local falls = name(at(4, 1, 0)) == "air" and name(at(8, 3, 0)) == "default:leaves"
		and #drops_as > 0 and ItemStack(drops_as[1]):get_name() ~= FALLEN
	minetest.remove_node(at(8, 3, 0))
	for _, obj in ipairs(minetest.get_objects_inside_radius(at(4, 1, 0), 3)) do
		local ent = obj:get_luaentity()
		if ent and ent.name == "__builtin:falling_node" then
			obj:remove()
		end
	end
	local a = not standing and logs_a and leaves == 0 and green < dead and fallen and leaf_items == 1
		and not hanging and falls
	-- B: a placed column.
	column(0, 6, 5, true)
	cut(at(0, 0, 6))
	local b = name(at(0, 1, 6)) == "default:tree" and name(at(1, 0, 6)) == "air"
	-- C: cut halfway.
	column(0, 12, 5)
	minetest.set_node(at(1, 1, 13), {name = "default:leaves"})  -- nearest the stump, which holds no leaves
	cut(at(0, 2, 12))
	local c = name(at(0, 1, 12)) == "default:tree" and name(at(0, 3, 12)) == "air" and laid(12, 1, 2)
		and name(at(3, 0, 12)) == "air" and name(at(1, 1, 13)) == "air"
		and name(at(1, 0, 13)) == sa_world.fallen_leaves["default:leaves"]
	dropped(at(1, 0, 12), 6, "default:leaves")
	-- D: two trunks side by side, four high: each stands on its own base.
	column(0, 18, 4)
	column(0, 19, 4)
	minetest.set_node(at(0, 4, 17), {name = "default:leaves"})  -- nearer the trunk that falls
	minetest.set_node(at(0, 4, 20), {name = "default:leaves"})  -- nearer the one that stands
	cut(at(0, 0, 18))
	local d = name(at(0, 1, 18)) == "air" and laid(18, 1, 3) and name(at(0, 0, 19)) == "default:tree"
		and name(at(0, 3, 19)) == "default:tree" and logs_dropped(at(2, 0, 18.5), 6) == 0
		and name(at(0, 4, 17)) == "air" and name(at(0, 4, 20)) == "default:leaves"
	dropped(at(2, 0, 18), 8, "default:leaves")
	-- E: a low wall takes a log on top; a wall higher than the falling trunk stops it.
	column(0, 22, 5)
	minetest.set_node(at(2, 0, 22), {name = "default:stone"})
	cut(at(0, 0, 22))
	local e_low = laid(22, 1, 1) and minetest.get_node(at(2, 1, 22)).name == "default:tree"
		and logs_dropped(at(2, 0, 22), 6) == 0
	column(0, 25, 5)
	for y = 0, 4 do
		minetest.set_node(at(3, y, 25), {name = "default:stone"})
	end
	cut(at(0, 0, 25))
	local e = e_low and laid(25, 1, 2) and name(at(4, 0, 25)) == "air"
	local e_dropped = logs_dropped(at(2, 0, 25), 6)
	-- F: branches lie beside the trunk: a trunk four high, branching at the top to
	-- either side, one block out each way across the fall.
	column(0, 30, 4)
	minetest.set_node(at(1, 4, 31), {name = "default:tree"})
	minetest.set_node(at(-1, 4, 29), {name = "default:tree"})
	cut(at(0, 0, 30))
	local function log_at(p)
		return name(p) == "default:tree" and minetest.get_meta(p):get_int("green") == 1
	end
	local f = laid(30, 1, 3) and log_at(at(4, 0, 31)) and log_at(at(4, 0, 29))
		and name(at(1, 4, 31)) == "air" and logs_dropped(at(2, 0, 30), 6) == 0
	check("a tree cut through topples away from the cutter as seen from the stump: green logs, branches "
		.. "beside them, leaves at the crown end, none lost; placed wood stands; cut halfway, the top falls; a "
		.. "trunk beside it is another tree; a low wall takes a log on top, a high one stops the logs and the "
		.. "rest drop",
		a and b and c and d and e and e_dropped == 2 and f,
		("A %s (standing %s, leaves left %d, fallen %s, falls unheld %s, leaf items %d, flammability green %.3f, dead %.3f); "
			.. "B %s; C %s; D %s; E low %s, high %s, %d dropped; F %s"):format(tostring(a), tostring(standing),
			leaves, tostring(fallen), tostring(falls), leaf_items, green, dead, tostring(b), tostring(c), tostring(d),
			tostring(e_low), tostring(e), e_dropped, tostring(f)))
	for x = -4, 10 do
		for z = -2, 32 do
			for y = -1, 7 do
				minetest.remove_node(at(x, y, z))
			end
		end
	end
	-- A trunk on fire (mods/sa_fire): when the fire beside it catches its base block,
	-- the tree above falls at once, as a cut one does, one way or another (here east,
	-- away from the fire: the draw that makes the fire catch also picks the way).
	for x = -1, 7 do
		for z = 11, 19 do
			minetest.set_node(at(x, -1, z), {name = "default:stone"})
		end
	end
	column(3, 15, 4)
	minetest.set_node(at(2, 0, 15), {name = "sa_fire:fire"})
	minetest.get_meta(at(2, 0, 15)):set_float("fuel", 2)
	local random = math.random
	math.random = function() return 0.9999 end  -- it catches
	sa_fire.burn(at(2, 0, 15), 5)
	math.random = random
	local lying = #minetest.find_nodes_in_area(at(-1, 0, 11), at(7, 0, 19), {"default:tree"})
	local upright = #minetest.find_nodes_in_area(at(3, 1, 15), at(3, 3, 15), {"default:tree"})
	check("a tree falls as soon as its trunk's base block is on fire", lying == 3 and upright == 0
		and name(at(3, 0, 15)) == "sa_fire:fire", ("%d logs lying, %d upright, base %s"):format(lying, upright,
		name(at(3, 0, 15))))
	for x = -1, 7 do
		for z = 11, 19 do
			for y = -1, 3 do
				minetest.remove_node(at(x, y, z))
			end
		end
	end
end

-- Wild fruit (mods/sa_food): of 200 small trees, each with four apples about its top,
-- about one in ten keeps them, each all or none; an apple set down stays; a picked
-- apple does not grow back.
local function food_in_world()
	local base, trees = vector.new(-70, 43, -70), {}  -- inside the land generated for the checks
	for i = 0, 199 do
		local t = vector.offset(base, (i % 20) * 7, 0, math.floor(i / 20) * 7)
		minetest.set_node(vector.offset(t, 0, -1, 0), {name = "default:stone"})
		for y = 0, 3 do
			minetest.set_node(vector.offset(t, 0, y, 0), {name = "default:tree"})
		end
		local apples = {vector.offset(t, 1, 3, 0), vector.offset(t, -1, 3, 0), vector.offset(t, 0, 3, 2),
			vector.offset(t, 0, 2, -1)}
		for _, a in ipairs(apples) do
			minetest.set_node(a, {name = "default:apple"})
		end
		trees[#trees + 1] = apples
	end
	local set_down = vector.offset(base, -5, 0, -5)
	minetest.set_node(set_down, {name = "default:apple", param2 = 1})
	sa_food.thin(vector.offset(base, -6, -1, -6), vector.offset(base, 140, 4, 70))
	local bearing, partial = 0, 0
	for _, apples in ipairs(trees) do
		local kept = 0
		for _, a in ipairs(apples) do
			kept = kept + (minetest.get_node(a).name == "default:apple" and 1 or 0)
		end
		bearing = bearing + (kept == 4 and 1 or 0)
		partial = partial + ((kept > 0 and kept < 4) and 1 or 0)
	end
	local picked = trees[1][1]
	minetest.set_node(picked, {name = "air"})
	minetest.registered_nodes["default:apple"].after_dig_node(picked, {name = "default:apple", param2 = 0})
	local regrows = minetest.get_node(picked).name ~= "air"
	check("wild fruit is rare: about one tree in ten keeps its apples, all or none; an apple set down stays; "
		.. "a picked apple does not grow back",
		bearing >= 10 and bearing <= 32 and partial == 0 and minetest.get_node(set_down).name == "default:apple"
		and not regrows, ("%d of 200 trees bear, %d partly; picked leaves %s"):format(bearing, partial,
			minetest.get_node(picked).name))
	for i = 0, 199 do
		local t = vector.offset(base, (i % 20) * 7, 0, math.floor(i / 20) * 7)
		for _, p in ipairs(minetest.find_nodes_in_area(vector.offset(t, -1, -1, -1), vector.offset(t, 1, 3, 2),
				{"default:tree", "default:apple", "default:leaves", "default:stone"})) do
			minetest.remove_node(p)
		end
	end
	minetest.remove_node(set_down)

	do  -- Grubs and worms (mods/sa_food): digging a rotting log (lying, not just
		-- felled, not set down) finds grubs, the earth under one worms and grubs, by
		-- chance, in warm enough ground only; a green log gives none. Mushrooms are not
		-- eaten.
		local inv = minetest.create_detached_inventory("sa_check_food", {})
		inv:set_size("main", 8)
		local digger = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
			get_inventory = function() return inv end}
		local log, earth = vector.offset(base, -3, 0, -3), vector.offset(base, -3, -1, -3)
		local tree = minetest.registered_nodes["default:tree"]
		local random, warm = math.random, sa_food.WARM
		math.random = function() return 0 end  -- every chance comes up
		local function dig_log(fields)
			inv:set_list("main", {})
			tree.after_dig_node(log, {name = "default:tree", param2 = 4}, {fields = fields}, digger)
			return inv:contains_item("main", "sa_food:grubs")
		end
		sa_food.WARM = -100
		local rotten, green, placed = dig_log({}), dig_log({green = "1"}), dig_log({cut = "1"})
		minetest.set_node(earth, {name = "default:dirt"})
		minetest.set_node(log, {name = "default:tree", param2 = 4})
		inv:set_list("main", {})
		minetest.registered_nodes["default:dirt"].after_dig_node(earth, {name = "default:dirt"}, {fields = {}}, digger)
		local under = inv:contains_item("main", "sa_food:worms") and inv:contains_item("main", "sa_food:grubs")
		-- The log taken first: the earth it lay on keeps its worms.
		minetest.set_node(earth, {name = "default:dirt"})
		minetest.set_node(log, {name = "default:tree", param2 = 4})
		minetest.remove_node(log)
		tree.after_dig_node(log, {name = "default:tree", param2 = 4}, {fields = {}}, digger)
		inv:set_list("main", {})
		minetest.registered_nodes["default:dirt"].after_dig_node(earth, {name = "default:dirt"},
			minetest.get_meta(earth):to_table(), digger)
		local lay = inv:contains_item("main", "sa_food:worms")
		sa_food.WARM = 100
		local cold = dig_log({})
		sa_food.WARM, math.random = warm, random
		minetest.remove_node(log)
		minetest.remove_node(earth)
		local eat, eaten = sa_body.eat, false
		sa_body.eat = function() eaten = true return true end
		minetest.registered_items["flowers:mushroom_brown"].on_use(ItemStack("flowers:mushroom_brown"), digger)
		minetest.registered_items["flowers:mushroom_red"].on_use(ItemStack("flowers:mushroom_red"), digger)
		local mushroom_eaten = eaten
		minetest.registered_items["sa_food:grubs"].on_use(ItemStack("sa_food:grubs"), digger)
		sa_body.eat = eat
		check("a rotting log hides grubs, the earth under it worms, also once the log is taken; not a green or placed log, not in cold "
			.. "ground; grubs are eaten, mushrooms not",
			rotten and not green and not placed and under and lay and not cold and eaten and not mushroom_eaten,
			("rotting %s, green %s, placed %s, under %s, where it lay %s, cold %s, grubs eaten %s, mushroom eaten %s"
				):format(tostring(rotten), tostring(green), tostring(placed), tostring(under), tostring(lay),
				tostring(cold), tostring(eaten), tostring(mushroom_eaten)))
	end
	do  -- Wild plants (mods/sa_food): a water lily dug gives its rhizome; a cattail,
		-- dug at its top, its rhizome, leaves and fluff, and its foot is bare bottom again;
		-- the map's generator places both; dandelions, kelp and the rhizomes are eaten,
		-- raw, for what they are worth.
		local drops = {}
		for _, name in ipairs({"flowers:waterlily", "flowers:waterlily_waving"}) do
			drops[#drops + 1] = table.concat(minetest.get_node_drops(name, ""), " ")
		end
		local inv = minetest.create_detached_inventory("sa_check_plants", {})
		inv:set_size("main", 8)
		local digger = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
			get_inventory = function() return inv end}
		local foot = vector.offset(base, -8, -1, -8)
		minetest.set_node(foot, {name = "sa_food:cattail_on_dirt", param2 = 16})
		minetest.set_node(vector.offset(foot, 0, 1, 0), {name = "default:river_water_source"})
		minetest.set_node(vector.offset(foot, 0, 2, 0), {name = "sa_food:cattail"})
		minetest.registered_nodes["sa_food:cattail"].on_dig(vector.offset(foot, 0, 2, 0), minetest.get_node(vector.offset(foot, 0, 2, 0)), digger)
		local pulled = inv:contains_item("main", "sa_food:cattail_root") and inv:contains_item("main", "sa_food:cattail_leaves")
			and inv:contains_item("main", "sa_food:cattail_fluff") and minetest.get_node(foot).name == "default:dirt"
			and minetest.get_node(vector.offset(foot, 0, 2, 0)).name == "air"
		minetest.set_node(vector.offset(foot, 0, 1, 0), {name = "air"})
		-- A water lily, rooted in the bottom with its pad on the water, is dug only by one
		-- standing in the water, as earth is, by its pad or its foot: the rhizome, the
		-- bottom bare.
		local pond, shore = vector.offset(base, -10, -1, -10), vector.offset(base, -12, 0, -10)
		local bed, lily = vector.offset(pond, 0, -1, 0), vector.offset(pond, 0, 1, 0)
		local function plant_lily()
			minetest.set_node(bed, {name = "sa_food:water_lily_on_dirt", param2 = 16})
			minetest.set_node(pond, {name = "default:river_water_source"})
			minetest.set_node(lily, {name = "flowers:waterlily_waving"})
		end
		minetest.set_node(shore, {name = "air"})
		local said, chat, exert = nil, minetest.chat_send_player, sa_body.exert
		minetest.chat_send_player = function(_, text) said = text end
		sa_body.exert = function() return true end
		local lily_inv = minetest.create_detached_inventory("sa_check_lily", {})
		lily_inv:set_size("main", 4)
		local function wader(at) return {is_player = function() return true end, get_player_name = function() return "sa_check" end,
			get_pos = function() return at end, get_wielded_item = function() return ItemStack("") end,
			get_inventory = function() return lily_inv end} end
		local in_pond, on_shore = wader(vector.offset(pond, 0, -0.4, 0)), wader(vector.offset(shore, 0, -0.5, 0))
		local function dug_by(at, who)
			lily_inv:set_list("main", {})
			local name = minetest.get_node(at).name
			if name ~= "flowers:waterlily_waving" and name ~= "sa_food:water_lily_on_dirt" then
				return false  -- nothing of the lily there to dig
			end
			local ok = minetest.registered_nodes[name].on_dig(at, minetest.get_node(at), who or in_pond)
			return ok and lily_inv:contains_item("main", "sa_food:water_lily_root") and minetest.get_node(bed).name == "default:dirt"
				and minetest.get_node(lily).name == "air"
		end
		-- From the bank the pad is torn off, nothing more; the stalk is then dug from the water.
		plant_lily()
		local from_bank = dug_by(lily, on_shore)
		local torn = not from_bank and minetest.get_node(lily).name == "air"
			and minetest.get_node(bed).name == "sa_food:water_lily_on_dirt" and said ~= nil and lily_inv:is_empty("main")
		local stalk = dug_by(bed)
		plant_lily()
		local by_pad = dug_by(lily)
		plant_lily()
		local by_foot = dug_by(bed)
		minetest.chat_send_player, sa_body.exert = chat, exert
		minetest.remove_node(pond)
		local as_earth = minetest.get_item_group("flowers:waterlily_waving", "crumbly") == 2
			and minetest.get_item_group("flowers:waterlily_waving", "snappy") == 0
			and minetest.get_item_group("sa_food:water_lily_on_dirt", "crumbly") == 2
		check("a water lily, rooted in the bottom, is dug only from in the water, as earth is, by its pad or its foot; "
			.. "from the bank its pad is torn off, and its stalk stays to be dug",
			torn and stalk and by_pad and by_foot and as_earth,
			("from the bank pad torn off, stalk left %s, then dug from the water %s; in the water by the pad %s, by the foot %s; "
				.. "dug as earth %s"):format(tostring(torn), tostring(stalk), tostring(by_pad), tostring(by_foot), tostring(as_earth)))
		local decos = {}
		for _, d in pairs(minetest.registered_decorations) do
			if d.name and d.name:find("^sa_food:") and d.noise_params then
				decos[#decos + 1] = d.name
			end
		end
		table.sort(decos)
		local eat, got = sa_body.eat, {}
		sa_body.eat = function(_, kcal) got[#got + 1] = kcal return true end
		local who = {is_player = function() return true end, get_player_name = function() return "sa_check" end}
		for _, name in ipairs({"flowers:dandelion_yellow", "flowers:dandelion_white", "sa_food:water_lily_root",
				"sa_food:cattail_root", "default:sand_with_kelp"}) do
			minetest.registered_items[name].on_use(ItemStack(name), who)
		end
		sa_body.eat = eat
		local kcal = {22.5, 22.5, 240, 60, 86}
		local right = #got == #kcal
		for k, v in ipairs(kcal) do
			right = right and math.abs((got[k] or 0) - v) < 0.01
		end
		check("a water lily dug gives its rhizome, a cattail its rhizome, leaves and fluff, leaving the bottom bare; both are "
			.. "placed as the map is made; eaten: a dandelion some 20 kcal, a water lily rhizome 240, a cattail's 60, kelp 86",
			drops[1] == "sa_food:water_lily_root" and drops[2] == "sa_food:water_lily_root" and pulled and right
			and table.concat(decos, " ") == "sa_food:cattail_dirt_1 sa_food:cattail_sand_1 sa_food:lily_dirt_1 sa_food:lily_dirt_2 "
				.. "sa_food:lily_sand_1 sa_food:lily_sand_2",
			("drops %s, %s; pulled %s; decorations %s; eaten %s kcal"):format(drops[1], drops[2], tostring(pulled),
				table.concat(decos, " "), table.concat(got, ", ")))
	end
end

-- How many animals there are (mods/sa_animals/numbers.lua): left alone, a block's
-- number varies about its capacity, as Poisson does; hunted out, it comes back as
-- 1 - e^(-t / TURNOVER), hardly at all in a day; over a stretch of time it does not
-- matter how often it was worked out.
local function animal_numbers()
	local N = sa_animals.numbers
	local pcg = PcgRandom(11)
	local function random() return pcg:next(0, 999999) / 1e6 end
	local runs = 4000
	local function mean(draw)
		local sum, squares = 0, 0
		for _ = 1, runs do
			local n = draw()
			sum, squares = sum + n, squares + n * n
		end
		return sum / runs, squares / runs - (sum / runs) ^ 2
	end
	local wild, spread = mean(function() return N.later(0, 5, math.huge, random) end)
	local kept = mean(function() return N.later(5, 5, 60, random) end)
	local day = mean(function() return N.later(0, 5, 1, random) end)
	local weeks = mean(function() return N.later(0, 5, N.TURNOVER, random) end)
	local often = mean(function()
		local n = 0
		for _ = 1, 10 do n = N.later(n, 5, N.TURNOVER / 10, random) end
		return n
	end)
	local function near(a, b) return math.abs(a - b) < 0.2 end
	check("animals: left alone their number varies about the capacity; hunted out, hardly any come back in a day, "
		.. "most in weeks, however often it is worked out; in no time nothing changes",
		near(wild, 5) and math.abs(spread - 5) < 0.6 and near(kept, 5) and day < 0.5 and day > 0.2
		and near(weeks, 5 * (1 - math.exp(-1))) and near(often, 5 * (1 - math.exp(-1)))
		and N.later(3, 5, 0, random) == 3 and N.later(0, 0, math.huge, random) == 0,
		("capacity 5: wild %.2f (variance %.2f), after 60 days %.2f; hunted out, after a day %.2f, after %d days %.2f, "
			.. "in ten steps %.2f"):format(wild, spread, kept, day, N.TURNOVER, weeks, often))
end

-- Fish (mods/sa_animals): they live at the bank of still water two deep, lit by day
-- (not in a puddle, nor in a cave). They are made from their block's number when a
-- player is near, out of sight; one caught is one fewer; dropped as the player goes,
-- as many come back; fished out, they come back with time. A fish takes fright at a
-- player near, but not at one creeping until close; a stick (the digging stick)
-- catches a fish at rest one time in four, the hand one in twenty; a catch gives a
-- fish item and the fish is gone; a miss frightens it; the fish is food. For testing
-- the hunt there are ten times as many, less shy, counted apart.
local function fish_in_world()
	local A, N = sa_animals, sa_animals.numbers
	minetest.settings:set_bool("stay_alive_test_hunting", false)
	local near_walk = A.alarmed(vector.new(0, 0, 0), vector.new(4, 0, 0), false)
	local near_creep = A.alarmed(vector.new(0, 0, 0), vector.new(2.5, 0, 0), true)
	-- A pond three deep, within one map block; its 24 squares along the bank are places.
	local pond_min, pond_max = vector.new(-78, 40, 20), vector.new(-72, 42, 26)
	for x = pond_min.x - 1, pond_max.x + 1 do
		for z = pond_min.z - 1, pond_max.z + 1 do
			for y = pond_min.y - 1, pond_max.y + 2 do
				local inside = x >= pond_min.x and x <= pond_max.x and z >= pond_min.z and z <= pond_max.z
					and y >= pond_min.y and y <= pond_max.y
				minetest.set_node(vector.new(x, y, z), {name = inside and "default:river_water_source"
					or (y > pond_max.y and "air" or "default:stone")})
			end
		end
	end
	for x = -60, -55 do  -- a puddle one square deep, on stone
		for z = 20, 25 do
			minetest.set_node(vector.new(x, 43, z), {name = "default:stone"})
			minetest.set_node(vector.new(x, 44, z), {name = "default:river_water_source"})
			minetest.set_node(vector.new(x, 45, z), {name = "air"})
		end
	end
	for x = -46, -40 do  -- a cave: a pool two deep, air over it, rock all about
		for z = 20, 26 do
			for y = 40, 45 do
				local rock = x == -46 or x == -40 or z == 20 or z == 26 or y == 40 or y >= 44
				minetest.set_node(vector.new(x, y, z), {name = rock and "default:stone"
					or y == 43 and "air" or "default:river_water_source"})
			end
		end
	end
	-- A fish in the puddle's corner, meaning to swim out of it, or along it.
	local function swims(way)
		local obj = minetest.add_entity(vector.new(-60, 44, 20), "sa_animals:fish")
		local ent = obj:get_luaentity()
		ent.dtime, ent._way, ent._leg_ends = 0.1, way, math.huge
		for _ = 1, 10 do
			ent.logic(ent)
		end
		local to, speed = vector.round(mobkit.pos_translate2d(obj:get_pos(), obj:get_yaw(), 1)), vector.length(obj:get_velocity())
		obj:remove()
		return speed > 0.9 and to.x >= -60 and to.z >= 20
	end
	local east, west = -math.pi / 2, math.pi / 2
	local out, along = swims(west), swims(east)
	check("fish swim in shallow water too, and turn at its edge", out and along, ("out %s, along %s"):format(tostring(out), tostring(along)))
	-- Depth, in the pond (three deep, y 40-42): fleeing, the bottom; at ease, any square;
	-- at the bottom, heading east over a shelf a square deep (x -72), a fish rises.
	local fled, least, most = 40, math.huge, -math.huge
	for _ = 1, 20 do
		local d = A.fish_depth(vector.new(-75, 41, 23), true)
		fled = d ~= 40 and d or fled
	end
	for _ = 1, 60 do
		local d = A.fish_depth(vector.new(-75, 41, 23), false)
		least, most = math.min(least, d), math.max(most, d)
	end
	local shelf = {vector.new(-72, 40, 23), vector.new(-72, 41, 23)}
	minetest.bulk_set_node(shelf, {name = "default:stone"})
	local obj = minetest.add_entity(vector.new(-73, 40, 23), "sa_animals:fish")
	local ent = obj:get_luaentity()
	ent.dtime, ent._way, ent._leg_ends, ent._depth = 0.1, east, math.huge, 40
	ent.logic(ent)
	local rising = obj:get_velocity()
	obj:remove()
	minetest.bulk_set_node(shelf, {name = "default:river_water_source"})
	check("fish swim at a depth: fleeing, the bottom; at ease, any; over a shelf, they rise to it",
		fled == 40 and least == 40 and most == 42 and rising.y > 0.5 and rising.x > 0.5,
		("fleeing %d, at ease %d to %d; at the shelf rising %.1f, east %.1f"):format(fled, least, most, rising.y, rising.x))
	local places = A.fish_places(vector.subtract(pond_min, 2), vector.add(pond_max, 2))
	local dry = A.fish_places(vector.new(-60, 43, 20), vector.new(-55, 45, 25))
	local cave = A.fish_places(vector.new(-46, 40, 20), vector.new(-40, 45, 26))
	local at_bank = #places == 24
	for _, q in ipairs(places) do
		at_bank = at_bank and (q.x == pond_min.x or q.x == pond_max.x or q.z == pond_min.z or q.z == pond_max.z)
			and q.y == math.floor(q.y) and minetest.get_node(vector.offset(q, 0, 1, 0)).name == "air"  -- in the top square's middle
	end

	-- The pond's fish, with players standing 34 m off, or 5.
	local find, day = N.kinds["sa_animals:fish"], 100
	local key = N.key("sa_animals:fish", vector.new(-5, 2, 1))
	local far, close = {vector.new(-38, 43, 23)}, {vector.new(-70, 43, 23)}
	local function fish()
		local list = {}
		for _, ent in pairs(minetest.luaentities) do
			if ent._block == key and ent.object:get_pos() then list[#list + 1] = ent end
		end
		return list
	end
	local function leave()
		for _, ent in ipairs(fish()) do ent.object:remove() end
	end
	N.kinds["sa_animals:fish"] = function(minp, maxp)  -- one to a place
		local list = find(minp, maxp)
		return list, #list
	end
	N.step(far, day)
	local wild, made = N.get(key), #fish()
	if made > 0 then
		A.take(fish()[1])
	end
	local fewer = N.get(key)
	leave()
	N.set(key, 3, day)
	N.step(close, day)
	local in_sight = #fish()
	N.step(far, day)
	local back = #fish()
	N.step(far, day)
	local still_back = #fish()
	local _, home = N.place(key)  -- the block's animals share a home, one of its places
	local homed = home ~= nil and still_back > 0
	for _, ent in ipairs(fish()) do
		homed = homed and vector.equals(ent._home, home)
	end
	local of_places = false
	for _, q in ipairs(places) do
		of_places = of_places or (home and vector.equals(q, home))
	end
	N.set(key, 1, day)
	N.step(close, day)
	local over_seen = #fish()
	N.step(far, day)
	local over_unseen = #fish()
	leave()
	N.set(key, 0, day)
	N.step(far, day)
	local none = #fish()
	N.step(far, day + 1000)
	local returned = #fish()
	local kept = home ~= nil and vector.equals(select(2, N.place(key)), home)
	leave()
	local own = N.get(key)
	minetest.settings:set_bool("stay_alive_test_hunting", true)
	local apart = N.get(key) == nil
	N.kinds["sa_animals:fish"] = function(minp, maxp)  -- four to a block
		return find(minp, maxp), 4
	end
	N.step(far, day + 2000)
	local many = N.get(key)
	local tame = not A.alarmed(vector.zero(), vector.new(4, 0, 0), false) and A.alarmed(vector.zero(), vector.new(1, 0, 0), false)
		and A.rabbit.mood(10, false) == "freeze" and A.rabbit.mood(3, false) == "bolt"
	minetest.settings:set_bool("stay_alive_test_hunting", false)
	-- Some 40 (Poisson): over 10 fails by chance once in some 60 million runs (over 20,
	-- once in 2,700, did once, 2026-12-10); unscaled (some 4) it would pass in 0.3%.
	check("testing the hunt: ten times the animals, less shy, counted apart", apart and many > 10 and tame and N.get(key) == own,
		("apart %s, %s where 4 would be, tame %s, own %s then %s"):format(tostring(apart), tostring(many), tostring(tame),
			tostring(own), tostring(N.get(key))))
	leave()
	N.kinds["sa_animals:fish"] = find
	check("fish: they live at the bank of water two deep, in the middle of the top square, not in a puddle or a cave; a block's number is made near a "
		.. "player, out of sight, and no more; one caught is one fewer; they come back as the player does, and, "
		.. "fished out, with time; a block's fish keep one home, one of its places",
		at_bank and #dry == 0 and #cave == 0 and wild ~= nil and wild > 5 and made == wild and fewer == wild - 1
		and in_sight == 0 and back == 3 and still_back == 3 and over_seen == 3 and over_unseen == 1 and none == 0
		and returned > 5 and homed and of_places and kept,
		("%d places in the pond (at its bank %s), %d in a puddle, %d in a cave; number %s, made %d, one caught %s; of 3, in "
			.. "sight %d made, out of sight %d, then %d; of 1, left in sight %d, out of sight %d; of 0, %d, long after %d; "
			.. "home %s, one of the places %s, kept %s"):format(#places, tostring(at_bank), #dry, #cave, tostring(wild), made, tostring(fewer), in_sight, back,
			still_back, over_seen, over_unseen, none, returned, tostring(homed), tostring(of_places), tostring(kept)))
	local inv = minetest.create_detached_inventory("sa_check_fish", {})
	inv:set_size("main", 8)
	local wield = ItemStack("sa_craft:digging_stick")
	local fisher = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
		get_inventory = function() return inv end, get_wielded_item = function() return ItemStack(wield) end,
		set_wielded_item = function(_, st) wield = st end, get_pos = function() return vector.new(-75, 43, 23) end}
	local random = math.random
	local function thrust(roll, item)
		wield = ItemStack(item)
		local obj = minetest.add_entity(vector.new(-75, 41.5, 23), "sa_animals:fish")
		local ent = obj and obj:get_luaentity()
		if not ent then
			return nil
		end
		math.random = function() return roll end
		ent.on_punch(ent, fisher)
		math.random = random
		local gone = obj:get_pos() == nil
		if not gone then
			obj:remove()
		end
		return gone, ent._fleeing ~= nil
	end
	inv:set_list("main", {})
	local speared = thrust(0.2, "sa_craft:digging_stick")
	local got = inv:contains_item("main", "sa_animals:fish")
	local worn = wield:get_wear() > 0
	local missed, frightened = thrust(0.3, "sa_craft:digging_stick")
	local by_spear = thrust(0.4, "sa_animals:spear")
	local spear_miss = thrust(0.6, "sa_animals:spear")
	local by_hand = thrust(0.04, "")
	local hand_miss = thrust(0.06, "")
	check("fish: frightened by a player near, not by one creeping until "
		.. "close; a spear catches one at rest one time in two, a stick one in four, the hand one in twenty; a miss "
		.. "frightens it; a whole fish is not food, a gutted one is",
		near_walk and not near_creep and speared and got and worn and missed == false
		and frightened and by_spear and spear_miss == false and by_hand and hand_miss == false
		and sa_food.FOODS["sa_animals:fish"] == nil and sa_food.FOODS["sa_animals:fish_gutted"] ~= nil,
		("alarmed walking %s, creeping %s; speared %s, got %s, worn %s; "
			.. "miss %s frightened %s; by hand %s, hand miss %s"):format(
			tostring(near_walk), tostring(near_creep), tostring(speared), tostring(got), tostring(worn),
			tostring(missed), tostring(frightened), tostring(by_hand), tostring(hand_miss)))
	for _, ent in pairs(minetest.luaentities) do
		if ent._scare and ent.object:get_pos() then ent.object:remove() end
	end
end

-- Rabbits (mods/sa_animals): they freeze at a player far off and bolt from one nearer,
-- sooner if not creeping; they live on turf lit by day. The spear's punch thrusts at
-- animals and does nothing to the ground, however far it reaches. Thrown, a stick
-- sweeps wide and a spear only its point; a wall or water stops them; what is hit lies
-- there dead, with the stick; a throw that misses frightens what is near. A spear flies
-- point first, and stands in earth, not stone, until it is pulled out or the earth is
-- dug. A bolting rabbit runs straight away, then at a right angle. A rabbit cut up is
-- food.
local function hunting_in_world()
	local R = sa_animals.rabbit
	local moods = {R.mood(40, false) or "graze", R.mood(20, false), R.mood(10, false), R.mood(10, true), R.mood(6, true)}
	-- A stage in the open: a floor, a wall at its end, and beside it a patch of turf and
	-- one shut in a box of rock.
	local base = vector.new(-78, 43, 36)
	for x = 0, 18 do
		for z = -1, 9 do
			for y = 0, 3 do
				local wall = y > 0 and x == 14 and z <= 1
				local box = y > 0 and x <= 4 and z >= 5 and not (y <= 2 and x >= 1 and x <= 3 and z >= 6 and z <= 8)
				local turf = y == 0 and z >= 6 and z <= 8 and (x >= 1 and x <= 3 or x >= 8 and x <= 10)
				minetest.set_node(vector.offset(base, x, y, z), {name = (wall or box) and "default:stone"
					or turf and "default:dirt_with_grass" or y == 0 and "default:stone" or "air"})
			end
		end
	end
	-- A plant on the turf; snow on the stage's rock, and on earth beside the turf.
	minetest.set_node(vector.offset(base, 9, 1, 7), {name = "default:grass_1"})
	minetest.set_node(vector.offset(base, 6, 1, 8), {name = "default:snow"})
	minetest.set_node(vector.offset(base, 6, 0, 6), {name = "default:dirt"})
	minetest.set_node(vector.offset(base, 6, 1, 6), {name = "default:snow"})
	local open, capacity = R.places(vector.offset(base, 5, 0, 5), vector.offset(base, 12, 1, 9))
	local shut = R.places(vector.offset(base, 0, 0, 5), vector.offset(base, 4, 1, 9))
	local on_turf = #open == 10 and math.abs(capacity - 2 * (9 + 1 / 3) / 10000) < 1e-9 and #shut == 0

	local hunter = {get_pos = function() return vector.offset(base, 0, 0.5, 0) end,
		get_player_name = function() return "sa_check" end, get_look_dir = function() return vector.new(1, 0, 0) end,
		get_properties = function() return {eye_height = 1.5} end, get_velocity = vector.zero}
	local worn  -- of what lay about last
	local function lying()  -- what lies about, taken up
		local list = {}
		for _, ent in pairs(minetest.luaentities) do
			if ent.name == "__builtin:item" and ent.object:get_pos()
				and vector.distance(ent.object:get_pos(), vector.offset(base, 9, 1, 0)) < 12 then
				list[#list + 1] = ItemStack(ent.itemstring):get_name()
				worn = ItemStack(ent.itemstring):get_wear()
				ent.object:remove()
			end
		end
		table.sort(list)
		return table.concat(list, " ")
	end
	lying()
	-- Throw `item` along the stage past a rabbit at `x` along and `z` across, its flight
	-- taken in two steps: to x = 10, and to x = 18, past the wall.
	local function fling(item, x, z)
		local rabbit = minetest.add_entity(vector.offset(base, x, 0.5, z), "sa_animals:rabbit")
		local obj = sa_animals.weapons.fly(vector.offset(base, 1, 0.7, 0), item, vector.new(18, 0, 0), hunter)
		local ent, prey = obj:get_luaentity(), rabbit:get_luaentity()
		ent:on_step(0.1)
		obj:set_pos(vector.offset(base, 10, 0.7, 0))
		ent:on_step(0.1)
		if obj:get_pos() then
			obj:set_pos(vector.offset(base, 18, 0.7, 0))
			ent:on_step(0.1)
		end
		local result = {dead = rabbit:get_pos() == nil, scared = prey._fleeing ~= nil, flying = obj:get_pos() ~= nil, left = lying()}
		rabbit:remove()
		obj:remove()
		return result
	end
	local STICK, SPEAR = "sa_animals:throwing_stick", "sa_animals:spear"
	local hit, wide, past = fling(STICK, 6, 0), fling(STICK, 6, 0.45), fling(STICK, 12, 0.9)
	local point, point_wide = fling(SPEAR, 6, 0), fling(SPEAR, 6, 0.45)
	local walled = fling(STICK, 16, 0)
	local stone_wear = {stick = worn, spear = fling(SPEAR, 16, 0) and worn}
	local flight = hit.dead and hit.left == "sa_animals:rabbit " .. STICK and wide.dead and not past.dead and past.scared
		and past.left == STICK and not past.flying and point.dead and not point_wide.dead and not walled.dead
		and walled.left == STICK

	local def = minetest.registered_items[STICK]
	local rest = def.on_place(ItemStack(STICK), hunter, {type = "nothing"})
	local thrown
	for _, ent in pairs(minetest.luaentities) do
		if ent.name == "sa_animals:thrown" and ent.object:get_pos() then
			thrown = ent.object:get_velocity().x
			ent.object:remove()
		end
	end
	local punched = 0
	local ref = {punch = function() punched = punched + 1 end}
	local use = minetest.registered_items[SPEAR].on_use
	use(ItemStack(SPEAR), hunter, {type = "node", under = base, above = base})
	use(ItemStack(SPEAR), hunter, {type = "nothing"})
	local idle = punched
	use(ItemStack(SPEAR), hunter, {type = "object", ref = ref})
	local made = {}
	for _, recipe in ipairs(crafting.recipes.crafting_spot) do
		made[ItemStack(recipe.output):get_name()] = true
	end
	check("rabbits freeze, then bolt, and live on open turf; a thrown stick sweeps wide, a spear only its point, a wall "
		.. "stops them, and a miss frightens; the spear thrusts only at animals; they are made by hand, and rabbit is food",
		table.concat(moods, " ") == "graze freeze bolt freeze bolt" and on_turf and flight and rest:is_empty()
		and thrown == sa_animals.weapons.SPEED and idle == 0 and punched == 1 and made[SPEAR] and made[STICK]
		and made["sa_animals:rabbit_meat"] and sa_food.FOODS["sa_animals:rabbit_meat"] ~= nil,
		("%s; turf %d places (%.4f), shut in %d; stick: on the line %s (%s), 0.45 m off %s, 0.9 m off %s (scared %s, %s); "
			.. "spear: on the line %s, 0.45 m off %s; behind a wall %s (%s); thrown %s left %s; thrusts %d, %d"):format(
			table.concat(moods, " "), #open, capacity, #shut, tostring(hit.dead), hit.left, tostring(wide.dead),
			tostring(past.dead), tostring(past.scared), past.left, tostring(point.dead), tostring(point_wide.dead),
			tostring(walled.dead), walled.left, tostring(thrown), rest:to_string(), idle, punched))

	local W = sa_animals.weapons
	local straight = true
	for _, v in ipairs({vector.new(18, 0, 0), vector.new(0, 0, -18), vector.new(-9, 6, 12), vector.new(5, -14, 3)}) do
		local point_to = vector.rotate(vector.normalize(vector.new(1, 1, 0)), W.rotation(v))
		straight = straight and vector.distance(point_to, vector.normalize(v)) < 1e-6
	end
	for y = 1, 3 do
		minetest.set_node(vector.offset(base, 14, y, 0), {name = "default:dirt"})
	end
	local function at_earth(item)  -- thrown at a wall of earth
		local obj = W.fly(vector.offset(base, 10, 1.7, 0), item, vector.new(18, 0, 0), hunter)
		obj:get_luaentity():on_step(0.1)
		obj:set_pos(vector.offset(base, 18, 1.7, 0))
		obj:get_luaentity():on_step(0.1)
		return obj
	end
	local stands = at_earth(SPEAR)
	local pos = stands:get_pos()
	local in_earth = pos ~= nil and math.abs(pos.x - (base.x + 13.5 - 0.5)) < 0.1 and vector.length(stands:get_velocity()) == 0
		and stands:get_properties().pointable
	local inv = minetest.create_detached_inventory("sa_check_spear", {})
	inv:set_size("main", 1)
	if in_earth then
		local again = minetest.add_entity(pos, "sa_animals:thrown", stands:get_luaentity():get_staticdata())
		in_earth = again:get_luaentity()._stuck ~= nil and again:get_properties().pointable
		again:remove()
		stands:get_luaentity():on_punch({is_player = function() return true end, get_inventory = function() return inv end})
	end
	local pulled = inv:contains_item("main", SPEAR) and stands:get_pos() == nil
	local fallen = at_earth(SPEAR)
	local stick_left = at_earth(STICK):get_pos() == nil and lying()
	local earth_wear = worn
	minetest.remove_node(vector.offset(base, 14, 2, 0))
	if fallen:get_pos() then
		fallen:get_luaentity():on_step(1.1)
	end
	local fell = fallen:get_pos() == nil and lying()
	-- A rabbit sees the hunter at once: its brain run for half a second, with a hunter 10
	-- m off, or 20.
	local function seen(distance)
		local obj = minetest.add_entity(vector.offset(base, 6, 0.5, 0), "sa_animals:rabbit")
		local ent = obj:get_luaentity()
		local players = minetest.get_connected_players
		minetest.get_connected_players = function()
			return {{get_pos = function() return vector.offset(base, 6 - distance, 0.5, 0) end,
				get_player_control = function() return {sneak = false} end, get_player_name = function() return "sa_check" end}}
		end
		ent.dtime = 0.1
		for _ = 1, 5 do
			ent.logic(ent)
			ent.time_total = ent.time_total + 0.1
		end
		minetest.get_connected_players = players
		local result = ent._fleeing and "bolts" or ent._frozen and "freezes" or "grazes"
		obj:remove()
		return result
	end
	-- Animals turn the short way, from any heading to any other.
	local short_way = true
	local turner = minetest.add_entity(vector.offset(base, 6, 0.5, 0), "sa_animals:rabbit")
	for from = 0, 345, 15 do
		for to = -345, 345, 15 do
			local ent = turner:get_luaentity()
			local function left()
				return math.abs((math.rad(to) - turner:get_yaw() + math.pi) % (2 * math.pi) - math.pi)
			end
			turner:set_yaw(math.rad(from))
			local before = left()
			ent.dtime = 0.1
			sa_animals.turn(ent, math.rad(to), 2)
			if before < 3.1 and math.abs(math.max(before - 0.2, 0) - left()) > 1e-3 then short_way = false end
		end
	end
	turner:remove()
	local saw = seen(10) .. " " .. seen(20) .. " " .. seen(40)
	-- The share of many headings drawn within `by` of `yaw`.
	local function share(draw, yaw, by)
		local n = 0
		for _ = 1, 4000 do
			if math.abs((draw() - yaw + math.pi) % (2 * math.pi) - math.pi) < by then n = n + 1 end
		end
		return n / 4000
	end
	local function near(x, y, by) return math.abs(x - y) < by end
	local QUARTER = math.pi / 2
	local away_first = true
	for _, how in ipairs({{1, 20}, {2, 5}}) do  -- nearly always away, now and then not
		local function draw() return R.heading(1, how[1], how[2]) end
		away_first = away_first and near(share(draw, 1, QUARTER), 0.97, 0.02) and share(draw, 1, 0.3) > 0.7
	end
	local function dodge() return R.heading(1, 2, 20) end
	local turned = near(share(dodge, 1 + QUARTER, 0.3), 0.39, 0.05) and near(share(dodge, 1 - QUARTER, 0.3), 0.39, 0.05)
	check("a spear flies point first, and stands in earth, not stone, until pulled out or the earth is dug; a stick falls; a bolting "
		.. "rabbit runs straight away, then at a right angle; it sees a hunter at once, and turns the short way",
		saw == "bolts freezes grazes" and short_way and straight and in_earth and pulled and fell == SPEAR
		and stick_left == STICK and point_wide.left == SPEAR and away_first and turned,
		("point first %s, in earth %s, pulled out %s, earth dug: %s; stick: %s; away %s, turned %s; at 10, 20 and 40 m it %s; turns the short way %s"):format(tostring(straight),
			tostring(in_earth), tostring(pulled), tostring(fell), tostring(stick_left), tostring(away_first), tostring(turned), saw, tostring(short_way)))

	check("stone wears what is thrown at it more than earth does", near(earth_wear, 65535 / 50, 2)
		and near(stone_wear.stick, 65535 / 10, 2) and near(stone_wear.spear, 65535 / 10, 2),
		("earth %d, stone %d (stick), %d (spear)"):format(earth_wear, stone_wear.stick, stone_wear.spear))

	-- At ease: home to the east (yaw -pi/2).
	local function roam(distance)
		return function()
			return (sa_animals.roam({_home = vector.new(distance, 9, 0), object = {get_pos = vector.zero}}))
		end
	end
	local homeward = {share(roam(0), 0, QUARTER), share(roam(16), -QUARTER, QUARTER), share(roam(160), -QUARTER, QUARTER)}
	local short, long, least, most = 0, 0, 99, 0
	for _ = 1, 4000 do
		local _, metres = sa_animals.roam({_home = vector.zero(), object = {get_pos = vector.zero}})
		least, most = math.min(least, metres), math.max(most, metres)
		short, long = short + (metres < 2 and 1 or 0), long + (metres > 10 and 1 or 0)
	end
	local homes = true
	for _, name in ipairs({"sa_animals:rabbit", "sa_animals:fish"}) do
		local obj = minetest.add_entity(vector.offset(base, 6, 0.5, 0), name)
		homes = homes and vector.distance(obj:get_luaentity()._home, vector.offset(base, 6, 0.5, 0)) < 0.01
		obj:remove()
	end
	local way = sa_animals.way(1, function(yaw) return math.abs(yaw - 1) > 0.9 end)
	local no_way = sa_animals.way(1, function() return false end)
	local other_side = sa_animals.way(1, function(yaw) return math.abs(yaw - 1) > 0.9 end, -1)
	check("animals roam about a home, where they were put: any way there, the more surely homeward the further off, in legs mostly "
		.. "short and now and then long; they take the nearest clear way",
		near(homeward[1], 0.5, 0.05) and near(homeward[2], 0.8, 0.04) and homeward[3] > 0.94 and near(short / 4000, 0.5, 0.05)
		and near(long / 4000, 0.1, 0.03) and least >= 1 and most == 20 and homes and way == 2 and no_way == nil and other_side == 0,
		("homeward %.2f at home, %.2f at 16 m, %.2f at 160; legs %.2f under 2 m, %.2f over 10, from %.1f to %.1f; homes %s; way %s, %s, %s")
			:format(homeward[1], homeward[2], homeward[3], short / 4000, long / 4000, least, most, tostring(homes), tostring(way), tostring(no_way),
			tostring(other_side)))

	-- A fish under water is safe from what is thrown.
	local fish = minetest.add_entity(vector.new(-75, 41.5, 23), "sa_animals:fish")
	local obj = W.fly(vector.new(-75, 45, 23), SPEAR, vector.new(0, -18, 0), hunter)
	local ent = obj:get_luaentity()
	ent:on_step(0.1)
	obj:set_pos(vector.new(-75, 41, 23))
	ent:on_step(0.1)
	check("water stops what is thrown", fish:get_pos() ~= nil and obj:get_pos() == nil,
		("fish alive %s, spear still flying %s"):format(tostring(fish:get_pos() ~= nil), tostring(obj:get_pos() ~= nil)))
	for _, e in pairs(minetest.luaentities) do
		if (e._scare or e.name == "__builtin:item") and e.object:get_pos() then e.object:remove() end
	end
end

local function traps_in_world()
	local A, N, T = sa_animals, sa_animals.numbers, sa_animals.traps
	minetest.settings:set_bool("stay_alive_test_hunting", false)
	local function near(x, y, by) return math.abs(x - y) <= by end

	-- The visits curve against the roaming itself: an animal going at 1 m/s about a home at
	-- the origin, its place taken every quarter metre; the share of time in rings about home.
	local at, rings = vector.zero(), {0, 0, 0}
	local self = {_home = vector.zero(), object = {get_pos = function() return at end}}
	local RINGS = {{0, 3}, {7, 9}, {15, 17}}
	local samples = 0
	for _ = 1, 60000 do
		local yaw, metres = A.roam(self)
		local step = vector.multiply(minetest.yaw_to_dir(yaw), 0.25)
		for _ = 1, math.floor(metres * 4) do
			at = vector.add(at, step)
			local d = math.sqrt(at.x * at.x + at.z * at.z)
			for i, ring in ipairs(RINGS) do
				if d >= ring[1] and d < ring[2] then rings[i] = rings[i] + 1 end
			end
			samples = samples + 1
		end
	end
	local fits, shown = true, {}
	for i, ring in ipairs(RINGS) do
		local density = rings[i] / samples / (math.pi * (ring[2] ^ 2 - ring[1] ^ 2))
		local model = A.visits((ring[1] + ring[2]) / 2, 1) * math.pi / 4
		fits = fits and near(density / model, 1, 0.15)
		shown[#shown + 1] = ("%.2f"):format(density / model)
	end
	check("the visits of a roaming animal to a square follow its roaming (within 15%)", fits,
		"simulated over curve, at 1.5, 8 and 16 m: " .. table.concat(shown, ", "))

	-- A stage: stone, a pool of still water on sand, and a snare on the stone.
	local base = vector.new(-78, 43, 60)
	for x = 0, 12 do
		for z = 0, 6 do
			for y = 0, 3 do
				local pool = x >= 6 and x <= 10 and z >= 1 and z <= 4
				minetest.set_node(vector.offset(base, x, y, z), {name = y == 0 and (pool and "default:sand" or "default:stone")
					or (y == 1 and pool and "default:river_water_source") or "air"})
			end
		end
	end
	local snare_at = vector.offset(base, 2, 1, 2)
	minetest.set_node(snare_at, {name = "sa_animals:snare"})
	minetest.registered_nodes["sa_animals:snare"].after_place_node(snare_at)
	local snare = T.list[minetest.hash_node_position(snare_at)]
	local RABBIT, FISH = "sa_animals:rabbit", "sa_animals:fish"
	local function stand_in(name)
		return {name = name, object = {remove = function() end}}
	end
	-- Rabbits coming into the snare, one at a time, the snare emptied after each.
	local function tries(rec, name, square, bait, n)  -- the share caught; of those, the share that ate the bait
		local got, ate = 0, 0
		for _ = 1, n do
			rec.caught, rec.bait = nil, bait
			if T.enter(stand_in(name), square) then
				got, ate = got + 1, ate + (rec.bait and 0 or 1)
			end
		end
		rec.caught, rec.bait = nil, nil
		return got / n, ate / math.max(got, 1)
	end
	local snared = tries(snare, RABBIT, snare_at, nil, 2000)
	local snared_baited, snare_ate = tries(snare, RABBIT, snare_at, "default:apple", 2000)
	local fish_in_snare = tries(snare, FISH, snare_at, nil, 200)
	local beside = tries(snare, RABBIT, vector.offset(snare_at, 1, 0, 0), nil, 200)
	snare.caught = RABBIT
	local full = T.enter(stand_in(RABBIT), snare_at)
	snare.caught = nil
	local eaten = true
	for _ = 1, 20 do
		snare.caught, snare.bait = nil, "default:apple"
		if not T.enter(stand_in(RABBIT), snare_at) then eaten = eaten and snare.bait == nil end
	end
	snare.caught, snare.bait = nil, nil

	-- The fish trap: set on the sand under the water, not on stone, nor on sand in the air.
	local inv = minetest.create_detached_inventory("sa_check_traps", {})
	inv:set_size("main", 8)
	local said = {}
	local player = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
		get_inventory = function() return inv end, get_pos = function() return base end,
		get_player_control = function() return {} end}
	local chat = minetest.chat_send_player
	minetest.chat_send_player = function(_, text) said[#said + 1] = text end
	local trap_item = minetest.registered_items["sa_animals:fish_trap"]
	local function set_on(pos)
		return trap_item.on_place(ItemStack("sa_animals:fish_trap"), player, {type = "node", under = pos, above = vector.offset(pos, 0, 1, 0)})
	end
	local bottom = vector.offset(base, 7, 0, 2)
	local on_stone = set_on(vector.offset(base, 1, 0, 1)):get_count()
	local dry_sand = vector.offset(base, 1, 0, 5)
	minetest.set_node(dry_sand, {name = "default:sand"})
	on_stone = on_stone + set_on(dry_sand):get_count()
	local placed = set_on(bottom):is_empty() and minetest.get_node(bottom).name == "sa_animals:fish_trap_on_sand"
	local basket = T.list[minetest.hash_node_position(vector.offset(bottom, 0, 1, 0))]
	local water = vector.offset(bottom, 0, 1, 0)
	local plain = tries(basket, FISH, vector.offset(water, 0, 1, 0), nil, 2000)
	local baited, basket_ate = tries(basket, FISH, vector.offset(water, 0, 1, 0), "sa_food:worms", 2000)
	local rabbit_in_basket = tries(basket, RABBIT, water, nil, 200)
	check("a trap takes only what comes into it, and only by chance: a snare a rabbit in four, or with bait in two, a fish trap a fish in "
		.. "twenty, or with bait in two; what is not caught eats the bait, and what is caught, a rabbit as likely not, a fish "
		.. "mostly; a full trap takes nothing; a fish trap stands on the bottom of still water",
		near(snared, 1 / 4, 0.04) and near(snared_baited, 1 / 2, 0.04) and fish_in_snare == 0 and beside == 0 and not full and eaten and on_stone == 2
		and placed and basket ~= nil and near(plain, 1 / 20, 0.015) and near(baited, 1 / 2, 0.04) and rabbit_in_basket == 0
		and near(snare_ate, 1 / 2, 0.06) and near(basket_ate, 9 / 10, 0.04),
		("snare %.3f, baited %.3f (fish %.2f, beside %.2f, full %s, bait eaten %s); fish trap on stone %d left, on sand %s, %.3f, "
			.. "baited %.3f, rabbits %.2f; bait eaten by the caught: snare %.2f, fish trap %.2f"):format(snared, snared_baited,
			fish_in_snare, beside, tostring(full), tostring(eaten), on_stone, tostring(placed), plain, baited, rabbit_in_basket,
			snare_ate, basket_ate))

	-- Bait draws the animals whose home is near, of its kind: from 10 m, three legs in four
	-- lead toward it (sa_animals.roam: sure 10 / 26).
	snare.bait = "default:apple"
	local home_near, home_far = vector.offset(snare_at, 10, 0, 0), vector.offset(snare_at, 20, 0, 0)
	local lured = T.lure(RABBIT, home_near) and vector.equals(T.lure(RABBIT, home_near), snare_at)
		and T.lure(RABBIT, home_far) == nil and T.lure(FISH, home_near) == nil
	local roams = {_home = home_near, name = RABBIT, object = {get_pos = function() return home_near end}}
	local toward = 0
	for _ = 1, 200 do
		local yaw = A.roam(roams)
		if math.cos(yaw - minetest.dir_to_yaw(vector.direction(home_near, snare_at))) > 0 then toward = toward + 1 end
	end
	snare.caught = RABBIT
	local not_when_full = T.lure(RABBIT, home_near) == nil
	snare.caught, snare.bait = nil, nil

	-- Away from players: a block of one rabbit, its home 4 m from the snare, over a day.
	-- The blocks about it are emptied for these trials (and restored after): earlier
	-- checks leave rabbits' numbers there from the land, and now and then one drew a
	-- rabbit, which a trial caught (2026-12-10).
	local block = vector.floor(vector.divide(snare_at, 16))
	local key, fish_key = N.key(RABBIT, block), N.key(FISH, block)
	local emptied = {}
	for x = -2, 2 do
		for y = -1, 1 do
			for z = -2, 2 do
				local k = N.key(RABBIT, vector.offset(block, x, y, z))
				local cap, home = N.place(k)
				local n, since = N.get(k)
				if home and n and k ~= key then  -- (a block without both is not counted)
					emptied[#emptied + 1] = {k, cap, home, n, since}
					N.set_place(k, 0, home)
					N.set(k, 0, since)
				end
			end
		end
	end
	N.set_place(key, 1, vector.offset(snare_at, 4, 0, 0))
	N.set_place(fish_key, 5, snare_at)
	local seconds = 86400 / tonumber(minetest.settings:get("time_speed"))
	local function away(bait, days, n)
		local got, ate, fewer = 0, 0, true
		for _ = 1, n do
			N.set(key, 1, 100)
			N.set(fish_key, 5, 100)
			snare.caught, snare.bait, snare.day = nil, bait, 100
			T.away(snare, 100 + days)
			if snare.caught then
				got = got + 1
				fewer = fewer and N.get(key) == 0 and snare.from == key and snare.caught == RABBIT
			elseif bait and not snare.bait then
				ate = ate + 1
			end
		end
		snare.caught, snare.bait = nil, nil
		return got / n, ate / n, fewer
	end
	local expected = 1 - math.exp(-A.visits(4, A.rabbit.PACE) * seconds / 4)
	local plain_day, _, fewer = away(nil, 1, 2000)
	local baited_day, ate = away("default:apple", 1, 2000)
	local none = away(nil, 0, 200)
	for _, e in ipairs(emptied) do
		N.set_place(e[1], e[2], e[3])
		N.set(e[1], e[4], e[5])
	end
	local days = T.animal_days(2, 2, 0, 10, 20) == 20 and near(T.animal_days(0, 1, 0, 0, 14), 14 * math.exp(-1), 1e-9)
		and T.animal_days(3, 1, 5, 0, 5) == 15
	check("bait draws animals whose home is near; away from players a trap catches as often as animals come to it, "
		.. "and takes one from the numbers",
		lured and toward > 130 and not_when_full and near(plain_day, expected, 0.04) and fewer and baited_day > plain_day + 0.05
		and near(ate, 0.35, 0.1) and none == 0 and days,
		("lured %s, toward %d of 200, full %s; a day: %.3f caught (expected %.3f), one fewer %s; baited %.3f, bait eaten %.2f; "
			.. "no time %.2f; animal-days %s"):format(tostring(lured), toward, tostring(not_when_full), plain_day, expected,
			tostring(fewer), baited_day, ate, none, tostring(days)))

	-- A fishing line: set on still water, pointing at its surface, not on stone nor where a
	-- trap is (and a fish trap not under it); it takes a fish only with bait, near players or
	-- away, and what it takes has the bait; its float goes under while it holds one; the place
	-- key with bait baits it, with an empty hand takes the fish; digging takes it up.
	local line_item = minetest.registered_items["sa_animals:fishing_line"]
	local function cast(pos)
		return line_item.on_place(ItemStack("sa_animals:fishing_line"), player,
			{type = "node", under = pos, above = vector.offset(pos, 0, 1, 0)})
	end
	local line_water = vector.offset(base, 9, 1, 3)
	local float_at = vector.offset(line_water, 0, 1, 0)
	local refused = cast(vector.offset(base, 1, 0, 1)):get_count() + cast(water):get_count()
	local cast_on = cast(line_water):is_empty() and minetest.get_node(float_at).name == "sa_animals:float"
	refused = refused + set_on(vector.offset(line_water, 0, -1, 0)):get_count()
	local line = T.list[minetest.hash_node_position(line_water)]
	local line_plain = tries(line, FISH, line_water, nil, 500)
	local line_baited, line_ate = tries(line, FISH, line_water, "sa_food:worms", 2000)
	local rabbit_on_line = tries(line, RABBIT, line_water, "sa_food:worms", 200)
	local float_click = minetest.registered_nodes["sa_animals:float"].on_rightclick
	local meat = float_click(float_at, nil, player, ItemStack("sa_animals:bird_meat 2"))
	local meat_bait = line.bait == "sa_animals:bird_meat" and meat:get_count() == 1
	local random = math.random
	math.random = function() return 0 end
	T.enter(stand_in(FISH), line_water)
	math.random = random
	local under = minetest.get_node(float_at).name == "sa_animals:float_under"
	minetest.registered_nodes["sa_animals:float_under"].on_rightclick(float_at, nil, player, ItemStack())
	local landed = inv:remove_item("main", "sa_animals:fish"):get_count() == 1
		and minetest.get_node(float_at).name == "sa_animals:float" and line.caught == nil
	local function line_away(bait, n)
		local got = 0
		for _ = 1, n do
			N.set(fish_key, 5, 100)
			line.caught, line.bait, line.day = nil, bait, 100
			T.away(line, 101)
			got = got + (line.caught and 1 or 0)
		end
		line.caught, line.bait = nil, nil
		return got / n
	end
	local line_plain_day, line_baited_day = line_away(nil, 500), line_away("sa_food:worms", 500)
	line.bait = "sa_food:worms"
	minetest.registered_nodes["sa_animals:float"].on_dig(float_at, minetest.get_node(float_at), player)
	local line_up = minetest.get_node(float_at).name == "air" and inv:contains_item("main", "sa_animals:fishing_line")
		and inv:contains_item("main", "sa_food:worms") and T.list[minetest.hash_node_position(line_water)] == nil
	inv:set_list("main", {})
	check("a fishing line is set on still water where no trap is; it takes a fish only with bait (one in two), near or away, "
		.. "and the fish has the bait; its float goes under while it holds one; it is baited, emptied and taken up by hand",
		refused == 3 and cast_on and line ~= nil and line_plain == 0 and near(line_baited, 1 / 2, 0.04) and line_ate == 1
		and rabbit_on_line == 0 and meat_bait and under and landed and line_plain_day == 0 and line_baited_day > 0.3 and line_up,
		("refused %d of 3, set %s; near: unbaited %.3f, baited %.3f (bait eaten by the caught %.2f), rabbits %.2f; bird meat "
			.. "bait %s; float under %s, fish taken %s; away a day: unbaited %.3f, baited %.3f; taken up %s"):format(refused,
			tostring(cast_on), line_plain, line_baited, line_ate, rabbit_on_line, tostring(meat_bait), tostring(under),
			tostring(landed), line_plain_day, line_baited_day, tostring(line_up)))

	-- The place key takes the catch, or finds that it slipped the noose (back among its own);
	-- digging takes up the trap with its bait, and leaves the bottom as it was.
	local click = minetest.registered_nodes["sa_animals:snare"].on_rightclick
	N.set(key, 0, 100)
	snare.caught, snare.from, snare.caught_day = RABBIT, key, minetest.get_day_count() + minetest.get_timeofday() - 10
	click(snare_at, nil, player, ItemStack())
	local slipped = inv:is_empty("main") and N.get(key) == 1 and snare.caught == nil
	snare.caught, snare.caught_day = RABBIT, minetest.get_day_count() + minetest.get_timeofday()
	click(snare_at, nil, player, ItemStack())
	local taken = inv:remove_item("main", "sa_animals:rabbit"):get_count() == 1
	local stack = click(snare_at, nil, player, ItemStack("default:apple 2"))
	local bait_set = snare.bait == "default:apple" and stack:get_count() == 1
		and said[#said] == "You bait the snare with apple."
	basket.bait = "sa_food:worms"
	minetest.registered_nodes["sa_animals:fish_trap_on_sand"].on_dig(bottom, minetest.get_node(bottom), player)
	local lifted = minetest.get_node(bottom).name == "default:sand" and inv:contains_item("main", "sa_animals:fish_trap")
		and inv:contains_item("main", "sa_food:worms") and T.list[minetest.hash_node_position(water)] == nil
	-- A rabbit fleeing east toward the pool from its edge goes along the edge, not in, to
	-- the side it faces; walled in north and south, it swims; in water it swims for land,
	-- or, with none in reach, home.
	local function flee_east(at, facing, liquid)
		local runner = minetest.add_entity(vector.offset(base, at.x, at.y, at.z), RABBIT)
		local r_ent = runner:get_luaentity()
		runner:set_yaw(facing)
		r_ent.dtime, r_ent._fleeing, r_ent._leg, r_ent._leg_ends, r_ent._run = 0.1, math.huge, 1, math.huge, -math.pi / 2
		r_ent._from = {get_pos = function() return vector.offset(base, 0, 0.5, at.z) end}
		r_ent._home, r_ent.isinliquid = vector.offset(base, 2, 0.5, at.z), liquid
		r_ent.logic(r_ent)
		local v = runner:get_velocity()
		runner:remove()
		return v
	end
	local R = sa_animals.rabbit
	local left = flee_east(vector.new(5, 0.5, 2), -math.pi / 2 + 0.3)
	local right = flee_east(vector.new(5, 0.5, 2), -math.pi / 2 - 0.3)
	local walls = {}
	for _, z in ipairs({1, 3}) do
		for y = 1, 2 do
			walls[#walls + 1] = vector.offset(base, 5, y, z)
		end
	end
	minetest.bulk_set_node(walls, {name = "default:stone"})
	local cornered = flee_east(vector.new(5, 0.5, 2), -math.pi / 2)
	minetest.bulk_set_node(walls, {name = "air"})
	local swimming = flee_east(vector.new(8, 1.2, 2.5), -math.pi / 2, "default:river_water_source")
	local REACH = R.REACH
	R.REACH = 1
	local lost = flee_east(vector.new(8, 1.2, 2.5), -math.pi / 2, "default:river_water_source")
	R.REACH = REACH
	check("a rabbit fleeing toward water goes along its edge, to the side it faces; cornered, it swims; in water, slowly, "
		.. "for land, else home",
		left.x < 0.01 and left.z > 9 and right.x < 0.01 and right.z < -9
		and near(cornered.x, R.RUN, 0.01) and near(swimming.x, R.SWIM, 0.01) and near(lost.x, -R.SWIM, 0.01),
		("velocity east, north: facing left %.1f, %.1f; right %.1f, %.1f; cornered %.1f, %.1f; swimming %.1f, %.1f; "
			.. "no land in reach %.1f, %.1f"):format(left.x, left.z, right.x, right.z, cornered.x, cornered.z, swimming.x,
			swimming.z, lost.x, lost.z))
	-- One in water longer than R.WET_S is taken away, its block's number unchanged (so it
	-- is made again elsewhere); one as long out of water is not.
	local wet_key = N.key(RABBIT, vector.new(-50, 50, -50))
	N.set(wet_key, 3, 100)
	local function soaked(liquid)
		local obj = minetest.add_entity(vector.offset(base, 8, 1.2, 2.5), RABBIT)
		local ent = obj:get_luaentity()
		ent.dtime, ent.isinliquid, ent._wet, ent._block = 0.5, liquid, R.WET_S, wet_key
		ent.logic(ent)
		local gone = obj:get_pos() == nil
		obj:remove()
		return gone
	end
	local stuck, ashore = soaked("default:river_water_source"), soaked(nil)
	check("a rabbit stuck in water is taken away and made again elsewhere; not one on land",
		stuck and not ashore and N.get(wet_key) == 3,
		("in water gone %s, on land gone %s, number %s"):format(tostring(stuck), tostring(ashore), tostring(N.get(wet_key))))
	minetest.chat_send_player = chat
	-- A rabbit's own step brings it into the snare (made sure to catch); jostling back into
	-- the square it has just left is no new visit.
	snare.caught, snare.bait = nil, nil
	local SNARE = T.KINDS.snare.catch
	T.KINDS.snare.catch = {1, 1}
	local obj = minetest.add_entity(vector.offset(snare_at, 0, -0.5, 0), RABBIT)
	local ent = obj:get_luaentity()
	ent.dtime = 0.1
	ent.logic(ent)
	local stepped_in = obj:get_pos() == nil and snare.caught == RABBIT
	obj:remove()
	T.KINDS.snare.catch = SNARE
	snare.caught = nil
	local enter, entered = T.enter, 0
	T.enter = function() entered = entered + 1 return false end
	local walker = {}
	for _, x in ipairs({0, 1, 0, 2, 0}) do
		A.moved(walker, vector.offset(base, x, 1, 0))
	end
	T.enter = enter
	check("a rabbit that steps into a snare is caught; stepping straight back into the square it left is no new visit",
		stepped_in and entered == 3, ("caught %s; of five squares, three back and forth, %d visits"):format(tostring(stepped_in), entered))
	minetest.remove_node(snare_at)
	local gone = T.list[minetest.hash_node_position(snare_at)] == nil
	check("the place key takes a catch or finds it slipped free, and baits; digging takes up a trap with its bait",
		slipped and taken and bait_set and lifted and gone,
		("slipped %s, taken %s, baited %s, lifted %s, gone %s; said: %s"):format(tostring(slipped), tostring(taken),
			tostring(bait_set), tostring(lifted), tostring(gone), table.concat(said, " | ")))
end

-- Birds (mods/sa_animals/bird.lua), of three kinds, on a stage of their own: stone at
-- y 43 (x 50-60, z -50 to -40), a trunk with leaves over it, a strip of grass, a pool
-- walled in stone. Each kind flies off from a player at its own distance, nearer if
-- creeping; roosting, only from one close who does not creep. A pigeon may come down in
-- a tree, a quail only on the ground, a duck only on water. Their places: treetops,
-- open grass, water at the bank. By day a pigeon flies down from its roost or a tree to
-- feed, by night to its roost; frightened, a bird flies off away from the danger, a
-- duck finding no water out of sight; its wings beat in flight. A duck swims on the
-- water, not onto land. At its roost a bird is taken by hand one try in two.
local function birds_in_world()
	local A, B = sa_animals, sa_animals.bird
	local K = B.KINDS
	local base = vector.new(50, 43, -50)
	for x = 0, 10 do
		for z = 0, 10 do
			for y = -1, 12 do
				local p = vector.offset(base, x, y, z)
				local floor = (x >= 7 and x <= 9 and z >= 7 and z <= 9) and "default:river_water_source"
					or (x <= 3 and z >= 7) and "default:dirt_with_grass" or "default:stone"
				minetest.set_node(p, {name = y == -1 and "default:stone" or y == 0 and floor or "air"})
			end
		end
	end
	local trunk = vector.offset(base, 2, 1, 2)
	for y = 0, 2 do
		minetest.set_node(vector.offset(trunk, 0, y, 0), {name = "default:tree"})
	end
	local top = vector.offset(trunk, 0, 3, 0)
	minetest.set_node(top, {name = "default:leaves"})
	local covered = vector.offset(base, 5, 4, 2)
	minetest.set_node(covered, {name = "default:leaves"})
	minetest.set_node(vector.offset(covered, 0, 1, 0), {name = "default:stone"})
	local flush = B.flushes("pigeon", 10, false) and not B.flushes("pigeon", 10, true) and B.flushes("pigeon", 5, true)
		and not B.flushes("quail", 5, false) and B.flushes("quail", 2.5, false) and not B.flushes("quail", 2, true)
		and B.flushes("duck", 15, false) and not B.flushes("duck", 15, true)
		and B.flushes("quail", 1.5, false, true) and not B.flushes("duck", 1.5, true, true) and not B.flushes("pigeon", 3, false, true)
	local night = B.night(0.1) and not B.night(0.5) and B.night(0.9)
	local y = base.y + 4
	local landing = B.land(K.pigeon, trunk.x, y, trunk.z, true).y == top.y + 0.5
		and B.land(K.pigeon, trunk.x, y, trunk.z, false).y == base.y + 0.5 and B.land(K.quail, trunk.x, y, trunk.z, true).y == base.y + 0.5
		and B.land(K.duck, base.x + 8, y, base.z + 8, true).y == base.y + 0.35 and B.land(K.duck, base.x + 5, y, base.z + 5, true) == nil
		and B.land(K.quail, base.x + 8, y, base.z + 8, true) == nil and B.land(K.duck, trunk.x, y, trunk.z, true) == nil
	local light, patch = minetest.get_natural_light, B.patch
	minetest.get_natural_light, B.patch = function() return 15 end, function() return 1 end
	local minp, maxp = vector.offset(base, 0, -1, 0), vector.offset(base, 10, 12, 10)
	local roosts, grass, banks = K.pigeon.places(minp, maxp), K.quail.places(minp, maxp), K.duck.places(minp, maxp)
	minetest.get_natural_light, B.patch = light, patch
	local placed = #roosts == 1 and vector.equals(roosts[1], vector.offset(top, 0, 0.5, 0)) and #grass == 16 and #banks == 8
	check("each kind of bird flies off from a player at its own distance, nearer one creeping, and from a roost only one "
		.. "close and not creeping; a pigeon may come down in a tree, a quail on the ground only, a duck on water only; "
		.. "their places are treetops, open grass, water at the bank",
		flush and night and landing and placed,
		("flushing %s, night %s, landing %s; places: treetops %d, grass %d, bank %d"):format(tostring(flush), tostring(night),
			tostring(landing), #roosts, #grass, #banks))

	-- Their day and night, and fright.
	local tod = minetest.get_timeofday
	local function bird_at(kind, pos, roosting, home)
		local obj = minetest.add_entity(pos, "sa_animals:" .. kind)
		local ent = obj:get_luaentity()
		ent.dtime, ent._home, ent._roosting = 0.1, home or vector.offset(top, 0, 0.5, 0), roosting
		return obj, ent
	end
	minetest.get_timeofday = function() return 0.5 end
	local obj, ent = bird_at("pigeon", vector.offset(top, 0, 0.5, 0), true)
	local random = math.random
	math.random = function() return 0 end  -- down 3 m to the north (+z), on the stage
	ent.logic(ent)
	math.random = random
	local down = ent._flight ~= nil and ent._flight.to.y == base.y + 0.5 and not ent._roosting
		and vector.distance(ent._flight.to, ent._home) < 12 and obj:get_properties().physical == false
	ent.logic(ent)
	local beating = obj:get_properties().mesh ~= "sa_animals_bird.obj"
	ent.time_total = ent._flight and ent._flight.ends + 1 or 0
	ent.logic(ent)
	local landed = ent._flight == nil and obj:get_properties().physical == true and obj:get_properties().mesh == "sa_animals_bird.obj"
		and vector.distance(obj:get_pos(), vector.new(obj:get_pos().x, base.y + 0.5, obj:get_pos().z)) < 0.01
	obj:remove()
	obj, ent = bird_at("pigeon", vector.offset(covered, 0, 0.5, 0), false)
	math.random = function() return 0 end  -- (as above: down on the stage)
	ent.logic(ent)
	math.random = random
	local out_of_tree = ent._flight ~= nil and ent._flight.to.y == base.y + 0.5
	obj:remove()
	local quail_home = vector.offset(base, 1, 0.5, 8)
	obj, ent = bird_at("quail", quail_home, true, quail_home)
	ent.logic(ent)
	local quail_stays = ent._flight == nil and not ent._roosting
	obj:remove()
	minetest.get_timeofday = function() return 0.9 end
	obj, ent = bird_at("pigeon", vector.offset(base, 6, 1, 6), false)
	ent.logic(ent)
	local up = ent._flight ~= nil and vector.equals(ent._flight.to, ent._home)
	obj:remove()
	minetest.get_timeofday = function() return 0.5 end
	obj, ent = bird_at("pigeon", vector.offset(base, 3, 1, 5), false)
	local danger = vector.offset(base, 3, 1, 3)  -- south of it: it flies off northward
	local land = B.land
	B.land = function(_, x, _, z) return vector.new(x, base.y + 0.5, z) end  -- (beyond the stage)
	math.random = function() return 0.5 end  -- the draw's middle: straight away (now and then it flees astray)
	ent:_scare({get_pos = function() return danger end})
	local away = ent._flight ~= nil and ent._flight.to.z > base.z + 5 + 10 and ent._fleeing ~= nil
	local f, start = ent._flight, vector.offset(base, 3, 0, 5)
	local shape = f ~= nil and f.path[1].y == base.y + 1 + K.pigeon.climb and f.path[2].y == f.path[1].y
		and math.abs(vector.distance(vector.new(f.path[1].x, 0, f.path[1].z), vector.new(start.x, 0, start.z)) - B.RISE) < 0.01
		and math.abs(vector.distance(vector.new(f.path[2].x, 0, f.path[2].z), vector.new(f.to.x, 0, f.to.z)) - B.RISE) < 0.01
	away = away and shape
	obj:remove()
	B.land = function() return nil end
	obj, ent = bird_at("duck", vector.offset(base, 8, 0.35, 8), false)
	ent:_scare({get_pos = function() return vector.offset(base, 8, 1, 6) end})
	math.random, B.land = random, land
	local gone = ent._flight ~= nil and ent._flight.gone == true
	ent.time_total = ent._flight and ent._flight.ends + 1 or 0
	ent.logic(ent)
	gone = gone and obj:get_pos() == nil
	minetest.get_timeofday = tod
	local east, west = minetest.dir_to_yaw(vector.new(1, 0, 0)), minetest.dir_to_yaw(vector.new(-1, 0, 0))
	local at = vector.offset(base, 7, 0.35, 8)
	local swims = B.clear(K.duck, at, east) and not B.clear(K.duck, at, west) and not B.clear(K.quail, at, east)
	check("a roosting pigeon flies down to feed by day, wings beating, and lands; out of a tree by day it flies down; at "
		.. "night it flies to its roost; a quail at its roost by day stays on the ground; frightened, a bird flies off away "
		.. "from the danger, steeply up, level, and down at the end, a duck finding no water out of sight; a duck swims on "
		.. "the water, not onto land",
		down and beating and landed and out_of_tree and quail_stays and up and away and gone and swims,
		("by day down %s, wings beating %s, landed %s, out of a tree %s, quail stays %s; at night to roost %s; away from "
			.. "danger %s; duck gone %s; swims %s"):format(tostring(down), tostring(beating), tostring(landed),
			tostring(out_of_tree), tostring(quail_stays), tostring(up), tostring(away), tostring(gone), tostring(swims)))

	-- In patches, by kind; ducks fewer in the deserts, none on the ice. Heavy rain sends a
	-- pigeon to roost and a rabbit home, not a duck. A duck is held afloat. The flock
	-- goes up together.
	local held, both, cells = 0, 0, 400
	for i = 1, cells do
		local at = vector.new(i * B.PATCH, 0, (i % 7) * B.PATCH)
		local a, b = B.patch("pigeon", at), B.patch("duck", at)
		held, both = held + (a > 0 and 1 or 0), both + (a > 0 and b > 0 and 1 or 0)
		if a ~= 0 and a ~= B.FLOCK then
			held = -1000
		end
	end
	local patches = held >= 60 and held <= 140 and both < 60
	local shares = B.duck_share("desert_ocean") == 1 / 4 and B.duck_share("cold_desert") == 1 / 4
		and B.duck_share("icesheet_ocean") == 0 and B.duck_share("deciduous_forest_shore") == 1
	local sheltering = A.sheltering
	A.sheltering = function() return true end
	minetest.get_timeofday = function() return 0.5 end
	obj, ent = bird_at("pigeon", vector.offset(base, 6, 1, 6), false)
	ent.logic(ent)
	local rain_roost = ent._flight ~= nil and vector.equals(ent._flight.to, ent._home)
	obj:remove()
	local pool = vector.offset(base, 8, B.AFLOAT, 8)
	obj, ent = bird_at("duck", pool, true, pool)
	ent.logic(ent)
	local duck_out = not ent._roosting and ent._flight == nil
	obj:remove()
	local rabbit = minetest.add_entity(vector.offset(base, 6, 1, 4), "sa_animals:rabbit")
	local r = rabbit:get_luaentity()
	r.dtime, r.time_total, r._home = 0.1, 1, vector.offset(base, 2, 1, 4)
	r.logic(r)
	local rabbit_home = rabbit:get_velocity().x < -0.1 and math.abs(rabbit:get_velocity().z) < 0.2
	rabbit:remove()
	A.sheltering = sheltering
	obj, ent = bird_at("duck", vector.offset(pool, 0, 0.3, 0), false, pool)
	ent._until = 1e9  -- (resting, not going a leg)
	ent.logic(ent)
	local sinks = obj:get_velocity().y < -0.5
	obj:set_pos(vector.offset(pool, 0, -0.2, 0))
	ent.logic(ent)
	local rises = obj:get_velocity().y > 0.3
	obj:remove()
	local afloat = sinks and rises
	local o1, e1 = bird_at("pigeon", vector.offset(base, 4, 1, 5), false)
	local o2, e2 = bird_at("pigeon", vector.offset(base, 6, 1, 5), false)
	local o3, e3 = bird_at("quail", vector.offset(base, 5, 1, 6), false)
	land = B.land
	B.land = function(_, x, _, z) return vector.new(x, base.y + 0.5, z) end
	e1:_scare({get_pos = function() return vector.offset(base, 4, 1, 1) end})
	B.land = land
	local together = e2._fleeing ~= nil and e2._flight ~= nil and e3._fleeing == nil
	o1:remove()
	o2:remove()
	o3:remove()
	minetest.get_timeofday = tod
	check("birds lie in patches, by kind; ducks are fewer in the deserts, none on the ice; heavy rain sends a pigeon to roost "
		.. "and a rabbit home, not a duck; a duck is held afloat; a frightened bird puts up those of its kind near it",
		patches and shares and rain_roost and duck_out and rabbit_home and afloat and together,
		("patches %s (held %d of %d, with ducks too %d), shares %s; in rain pigeon to roost %s, duck out %s, rabbit home "
			.. "%s; afloat %s; together %s"):format(tostring(patches), held, cells, both, tostring(shares), tostring(rain_roost),
			tostring(duck_out), tostring(rabbit_home), tostring(afloat), tostring(together)))

	-- Taken at its roost by hand, one try in two; on the ground by hand, rarely.
	local inv = minetest.create_detached_inventory("sa_check_birds", {})
	inv:set_size("main", 4)
	local catcher = {is_player = function() return true end, get_player_name = function() return "sa_check" end,
		get_wielded_item = function() return ItemStack("") end, set_wielded_item = function() end,
		get_inventory = function() return inv end, get_pos = function() return base end}
	local chat = minetest.chat_send_player
	random = math.random
	math.random = function() return 0.4 end
	minetest.chat_send_player = function() end
	obj, ent = bird_at("pigeon", vector.offset(top, 0, 0.5, 0), true)
	ent._block = A.numbers.key("sa_animals:pigeon", vector.new(50, 50, 50))
	A.numbers.set(ent._block, 2, 100)
	ent.on_punch(ent, catcher)
	local roost_taken = obj:get_pos() == nil and inv:contains_item("main", "sa_animals:pigeon")
		and A.numbers.get(ent._block) == 1
	obj:remove()
	inv:set_list("main", {})
	obj, ent = bird_at("pigeon", vector.offset(base, 6, 1, 6), false)
	ent.on_punch(ent, catcher)
	local ground_missed = inv:is_empty("main")
	obj:remove()
	math.random, minetest.chat_send_player = random, chat
	check("a bird at its roost by night is taken by hand one try in two; on the ground the hand seldom takes one",
		roost_taken and ground_missed and A.CATCH.hand.roost == 1 / 2,
		("at the roost %s, on the ground missed %s"):format(tostring(roost_taken), tostring(ground_missed)))
end

local function generated(finish)
	local minp, maxp = vector.new(-80, -16, -80), vector.new(79, 47, 79)
	minetest.emerge_area(minp, maxp, function(_, _, remaining)
		if remaining > 0 then
			return
		end
		local slopes = #minetest.find_nodes_in_area(minp, maxp, {"group:natural_slope"})
		local rocks = #minetest.find_nodes_in_area(minp, maxp, {"sa_craft:rock", "sa_craft:rock_2",
			"sa_craft:rock_3", "sa_craft:flint_nodule", "sa_craft:flint_nodule_2", "sa_craft:flint_nodule_3"})
		check("generated land has slopes and loose stones", slopes > 0 and rocks > 0,
			("%d slopes, %d loose stones"):format(slopes, rocks))
		-- Rocks and boulders on soil or sand lie mostly beside bare rock: stone or
		-- gravel (its slopes too, made after) in the eight squares around, at their
		-- level or the one below; far from it, now and then. Counted per surface square.
		local function bare_rock(name)
			return name == "default:stone" or name == "default:desert_stone" or name:find("gravel") ~= nil
		end
		local function beside_rock(p)  -- p: where a rock lies, or would
			for _, d in ipairs({{-1, -1}, {-1, 0}, {-1, 1}, {0, -1}, {0, 1}, {1, -1}, {1, 0}, {1, 1}}) do
				for dy = -1, 0 do
					if bare_rock(minetest.get_node(vector.offset(p, d[1], dy, d[2])).name) then
						return true
					end
				end
			end
			return false
		end
		local loose = {}
		for _, name in ipairs({"sa_craft:rock", "sa_craft:rock_2", "sa_craft:rock_3", "sa_craft:desert_rock",
				"sa_craft:desert_rock_2", "sa_craft:desert_rock_3", "sa_craft:boulder", "sa_craft:desert_boulder"}) do
			loose[name] = true
		end
		local squares, lying = {near = 0, far = 0}, {near = 0, far = 0}
		for _, q in ipairs(minetest.find_nodes_in_area(minp, maxp, {"group:soil", "group:sand"})) do
			local above = vector.offset(q, 0, 1, 0)
			local up = minetest.get_node(above).name
			if up == "air" or loose[up] then
				local where = beside_rock(above) and "near" or "far"
				squares[where] = squares[where] + 1
				if loose[up] then
					lying[where] = lying[where] + 1
				end
			end
		end
		local near_d = lying.near / math.max(squares.near, 1)
		local far_d = lying.far / math.max(squares.far, 1)
		check("rocks and boulders on soil or sand lie mostly beside bare rock",
			lying.near > 0 and near_d > 4 * far_d,
			("beside rock %d on %d squares, elsewhere %d on %d"):format(lying.near, squares.near, lying.far, squares.far))
		-- Springs: river water above the sea (Minetest Game's rivers run at sea level),
		-- each square of it on ground or water, none hanging over a hole.
		local sea = tonumber(minetest.get_mapgen_setting("water_level")) or 1
		local spring_water = minetest.find_nodes_in_area(vector.new(minp.x, sea + 2, minp.z), maxp,
			{"default:river_water_source"})
		local hanging = 0
		for _, p in ipairs(spring_water) do
			local below = minetest.registered_nodes[minetest.get_node(vector.offset(p, 0, -1, 0)).name]
			if not (below and (below.walkable or (below.groups.water or 0) > 0)) then
				hanging = hanging + 1
			end
		end
		-- Water plants, in the springs' water (above the sea) and the sea's: cattails rooted
		-- under a square of water, their top in the air over it; lilies on the water.
		local planted, at_sea, astray = 0, 0, 0
		for _, c in ipairs(minetest.find_nodes_in_area(vector.new(minp.x, sea - 1, minp.z), maxp,
				{"sa_food:cattail", "flowers:waterlily_waving"})) do
			local under = minetest.get_node(vector.offset(c, 0, -1, 0)).name
			local rooted = false  -- its foot a square or two down, as high as the water
			for d = 1, 2 do
				local f = minetest.get_node(vector.offset(c, 0, -d - 1, 0))
				rooted = rooted or (f.name:find(minetest.get_node(c).name == "sa_food:cattail" and "^sa_food:cattail_on_"
					or "^sa_food:water_lily_on_") ~= nil and f.param2 == 16 * d)
			end
			local ok = minetest.get_item_group(under, "water") > 0 and minetest.get_node(vector.offset(c, 0, 1, 0)).name == "air"
				and rooted
			if not ok then
				astray = astray + 1
			elseif c.y > sea + 2 then
				planted = planted + 1
			else
				at_sea = at_sea + 1
			end
		end
		-- every foot under water as deep as it is high, and its top over that;
		for _, f in ipairs(minetest.find_nodes_in_area(minp, maxp, {"sa_food:cattail_on_dirt", "sa_food:cattail_on_sand",
				"sa_food:water_lily_on_dirt", "sa_food:water_lily_on_sand"})) do
			local node = minetest.get_node(f)
			local depth = math.floor(node.param2 / 16)
			local fine = depth >= 1 and minetest.get_node(vector.offset(f, 0, depth + 1, 0)).name
				== (node.name:find("^sa_food:cattail_on_") and "sa_food:cattail" or "flowers:waterlily_waving")
			for d = 1, depth do
				fine = fine and minetest.get_item_group(minetest.get_node(vector.offset(f, 0, d, 0)).name, "water") > 0
			end
			astray = astray + (fine and 0 or 1)
		end
		-- and no grass, litter, snow or moss under standing water (flowing water's thin edge
		-- runs over land).
		local tops, grassy = {}, 0
		for id in pairs(sa_world.BARE) do
			tops[#tops + 1] = minetest.get_name_from_content_id(id)
		end
		for y0 = minp.y, maxp.y, 16 do
			for _, p in ipairs(minetest.find_nodes_in_area(vector.new(minp.x, y0, minp.z),
					vector.new(maxp.x, math.min(y0 + 15, maxp.y), maxp.z), tops)) do
				local over = minetest.registered_nodes[minetest.get_node(vector.offset(p, 0, 1, 0)).name]
				if over and (over.groups.water or 0) > 0 and over.liquidtype == "source" then
					grassy = grassy + 1
				end
			end
		end
		check("springs run in generated land, their water on ground or water; cattails and lilies in it and in the sea; "
			.. "soil under water is bare",
			#spring_water > 0 and hanging == 0 and planted > 0 and at_sea > 0 and astray == 0 and grassy == 0,
			("%d squares of spring water, %d over a hole; water plants: %d in it, %d at sea, %d astray; %d tops under water")
				:format(#spring_water, hanging, planted, at_sea, astray, grassy))
		fire_in_world()
		spread_in_world()
		shelter_in_world()
		water_in_world()
		laid_checks()
		clothes_by_fire()
		felling_in_world()
		food_in_world()
		animal_numbers()
		fish_in_world()
		hunting_in_world()
		traps_in_world()
		birds_in_world()
		finish()
	end)
end

local function finish()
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

minetest.after(0, function()
	run()
	generated(finish)
end)
