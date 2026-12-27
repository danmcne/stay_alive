-- Stay Alive: starting conditions. Each life begins with a choice of what you
-- brought (README, "Starting conditions"): the clothes you wear (mods/sa_clothing),
-- which the body model uses from the first second, and your kit. Tool speeds and the
-- amount of food are game choices.

-- Kit not otherwise in the game.
minetest.register_tool("sa_start:knife", {
	description = "Sheath Knife",
	inventory_image = "sa_start_knife.png",
	groups = {blade = 1, split = 1},  -- full tang: it can be batoned (Canterbury, ch. 2)
	tool_capabilities = {  -- game choices; a flint flake cuts grass in 0.25 s
		full_punch_interval = 0.8,
		max_drop_level = 0,
		groupcaps = {snappy = {times = {[2] = 0.6, [3] = 0.15}, uses = 60, maxlevel = 1}},
		damage_groups = {fleshy = 3},
	},
})

minetest.register_tool("sa_start:pocket_knife", {
	description = "Pocket Knife",
	inventory_image = "sa_start_pocket_knife.png",
	groups = {blade = 1},
	tool_capabilities = {  -- game choices
		full_punch_interval = 1.0,
		max_drop_level = 0,
		groupcaps = {snappy = {times = {[2] = 0.9, [3] = 0.2}, uses = 40, maxlevel = 1}},
		damage_groups = {fleshy = 2},
	},
})

-- Knives dull with use and are honed on a sharpening stone (mods/sa_craft/edges.lua):
-- some 180 cuts dull the sheath knife, 120 the pocket knife (game choices).
sa_craft.edge("sa_start:knife", {})
sa_craft.edge("sa_start:pocket_knife", {})

-- Nylon cord, as hikers carry: cord (group cord) as grass cord is, for lashing and
-- a bow drill. Grass cord's picture, coloured. Where a recipe takes any cord, grass
-- cord, which can be made again, is used before nylon, and shoelaces last
-- (`_spend_order`, mods/crafting; the user, 2026-12-03: the laces went first).
minetest.register_craftitem("sa_start:cord", {
	description = "Nylon Cord",
	inventory_image = "sa_craft_cord.png^[multiply:#e0603a",
	groups = {cord = 1},
	_spend_order = 1,
})

-- Fish hooks: FM 21-76's survival kit has "Fish and snare line" and "Fishhooks" (p. 15).
-- A hook for a fishing line (mods/sa_animals), as a whittled gorge is.
minetest.register_craftitem("sa_start:fish_hook", {
	description = "Fish Hook\n(a hook for a fishing line)",
	inventory_image = "sa_start_fish_hook.png",
	groups = {hook = 1},
})

-- Shoelaces: everyone's shoes are laced, and laces serve as cord ("ropes, vines,
-- bootlaces, or comparable material", FM 21-76, 1992, p. 189). Taken out, the
-- shoes stay on, looser; that has no effect here.
minetest.register_craftitem("sa_start:shoelace", {
	description = "Shoelace\n(from your shoes, which stay on: cord for a lashing or a bow drill)",
	inventory_image = "sa_craft_cord.png^[colorize:#f0f0f0:190",
	groups = {cord = 1},
	_spend_order = 2,
})

-- Sleeping pad: closed-cell foam, carried rolled, laid as a mat a body long
-- (sa_shelter); under a body about R 2 (0.35 m2 K/W, game choice in the range of
-- such pads), a little more than a mat of leaves, and there at once, dry or wet.
-- Textures drawn for Stay Alive.
sa_shelter.register_mat("sa_start:sleeping_pad", {
	description = "Sleeping Pad\n(closed-cell foam: lay it down and lie on it)",
	what = "A sleeping pad",
	r = 0.35,
	surface = -0.48,  -- 2 cm thick
	tiles = {"sa_start_sleeping_pad.png"},
	image = "sa_start_sleeping_pad_item.png",
	groups = {flammable = 1, cloth = 1},  -- not cloth, but no more wood than cloth is (sa_fire)
	sounds = default.node_sound_defaults(),
})

-- Tarp, pitched as a lean-to: "two trees or two poles 2 to 3 meters apart ...
-- Ensure that the back of your lean-to will be into the wind ... Spread the
-- poncho and anchor it to the ground" (FM 21-76, 1992, pp. 39-40, the poncho
-- lean-to). Placed on the ground facing you, it covers two squares, the one
-- pointed at and the one to its right, a body's length: the sheet runs from 2 m
-- up over their front edge down to the ground a square behind them (the manual
-- ties it about waist high; here higher, so that a mat fits beneath). It keeps
-- off rain from above and wind from behind; leaves or brush at the sides keep off
-- more ("place some brush ... at the sides", p. 40). Taken down whole. It does
-- not burn here (game choice). Textures and mesh drawn for Stay Alive.
local SHEET = "sa_start:tarp_sheet"
local STEPS = {}  -- the sheet's collision, four thin steps along the diagonal
for i = 0, 3 do
	local z0 = -0.5 + 0.25 * i
	local y = 0.375 - 0.25 * i
	STEPS[#STEPS + 1] = {-0.5, y - 0.125, z0, 0.5, y + 0.125, z0 + 0.25}
end

-- The four squares of a tarp pitched at origin facing dir (away from the one who
-- pitched it): above the two it covers, then the two behind them.
local function tarp_squares(origin, dir)
	local right = vector.new(dir.z, 0, -dir.x)
	local a, b = origin, vector.add(origin, right)
	return {vector.offset(a, 0, 1, 0), vector.offset(b, 0, 1, 0), vector.add(a, dir), vector.add(b, dir)}
end

local taking_down = false
minetest.register_node(SHEET, {
	description = "Tarp",
	drawtype = "mesh",
	mesh = "sa_start_tarp.obj",
	tiles = {{name = "sa_start_tarp.png", backface_culling = false}},
	paramtype = "light",
	paramtype2 = "facedir",
	sunlight_propagates = false,  -- no open sky beneath: no rain
	walkable = true,              -- a wall to the wind (sa_body.exposure)
	collision_box = {type = "fixed", fixed = STEPS},
	selection_box = {type = "fixed", fixed = STEPS},
	groups = {dig_immediate = 3, not_in_creative_inventory = 1},
	drop = "sa_start:tarp",
	on_rotate = false,
	on_destruct = function(pos)  -- the rest comes down with it
		if taking_down then
			return
		end
		taking_down = true
		local origin = minetest.string_to_pos(minetest.get_meta(pos):get_string("origin"))
		if origin then
			for _, p in ipairs(tarp_squares(origin, minetest.facedir_to_dir(minetest.get_node(pos).param2))) do
				if not vector.equals(p, pos) and minetest.get_node(p).name == SHEET then
					minetest.remove_node(p)
				end
			end
		end
		taking_down = false
	end,
})

local function pitch(itemstack, placer, pointed_thing)
	local acted = placer and sa_craft.node_action(itemstack, placer, pointed_thing)
	if acted then
		return acted
	end
	if not placer or pointed_thing.type ~= "node" or pointed_thing.above.y <= pointed_thing.under.y then
		return itemstack
	end
	local name = placer:get_player_name()
	local param2 = minetest.dir_to_facedir(placer:get_look_dir())
	local dir = minetest.facedir_to_dir(param2)
	local origin = pointed_thing.above
	local squares = tarp_squares(origin, dir)
	local covered = {origin, vector.offset(squares[2], 0, -1, 0)}
	local function def(p)
		return minetest.registered_nodes[minetest.get_node(p).name] or {}
	end
	local ok = true
	for _, p in ipairs(squares) do
		ok = ok and def(p).buildable_to and not minetest.is_protected(p, name)
	end
	for _, p in ipairs({covered[1], covered[2], squares[3], squares[4]}) do
		ok = ok and def(vector.offset(p, 0, -1, 0)).walkable
	end
	for _, p in ipairs(covered) do
		ok = ok and not def(p).walkable
	end
	if not ok then
		minetest.chat_send_player(name, "A tarp needs two squares of level ground, room above them, "
			.. "and level ground behind them.")
		return itemstack
	end
	for _, p in ipairs(squares) do
		minetest.set_node(p, {name = SHEET, param2 = param2})
		minetest.get_meta(p):set_string("origin", minetest.pos_to_string(origin))
	end
	if not minetest.is_creative_enabled(name) then
		itemstack:take_item()
	end
	return itemstack
end

minetest.register_craftitem("sa_start:tarp", {
	description = "Tarp\n(place it on the ground: a lean-to over two squares, open towards you)",
	inventory_image = "sa_start_tarp_item.png",
	stack_max = 1,
	on_place = pitch,
})

-- A litre bottle, full at the start, filled and drunk from at rivers (mods/sa_water).
-- Texture from Minetest Game's vessels mod.
minetest.register_craftitem("sa_start:plastic_bottle", {
	description = "Plastic Water Bottle",
	inventory_image = "vessels_glass_bottle.png^[multiply:#c8e4ff",
	stack_max = 1,
})

-- A butane lighter: "For ease of use, it is hard to beat flicking the BIC! ... The
-- rule of thumb for a lighter or other open-flame device is five seconds to ignite
-- tinder" (Canterbury, Bushcraft 101, 2014, "Lighters"); FM 21-76 puts one in the
-- survival kit (1992, p. 15). Nine tries in ten light the stack, and it lights some
-- 200 (game choices). "If the lighter itself is below 32°F, it will not light.
-- Keeping one close to the body in a pocket is the best way to avoid this issue":
-- carried, it is in a pocket. "If for some reason the lighter gets wet, it will not
-- light until it is dry again" (same): out of your depth it gets wet, carried in a
-- pocket, and so it does lying in the rain; it dries by itself in six game hours, as
-- tinder does (game choice), whatever you wear. Left on the bank it stays dry.
local LIGHTER_DRY_H = 6
local function wet_lighter(stack)
	local meta, now = stack:get_meta(), minetest.get_gametime()
	local dry_s = LIGHTER_DRY_H * 3600 / (tonumber(minetest.settings:get("time_speed")) or 72)
	if meta:get_int("wet_until") > now + dry_s - 30 then
		return false  -- as wet as can be: leave it, a held item bobs when its meta changes
	end
	meta:set_int("wet_until", now + dry_s)
	meta:set_string("description", "Lighter (wet)")
	return true
end
-- Its name says it is dry again. Returns whether it changed.
local function dry_lighter(stack)
	local meta = stack:get_meta()
	if meta:get_string("description") == "" or meta:get_int("wet_until") > minetest.get_gametime() then
		return false
	end
	meta:set_string("description", "")
	meta:set_string("wet_until", "")
	return true
end
local function each_lighter(player, change)
	local inv = player:get_inventory()
	for i, stack in ipairs(inv:get_list("main") or {}) do
		if stack:get_name() == "sa_start:lighter" and change(stack) then
			inv:set_stack("main", i, stack)
		end
	end
end
table.insert(sa_body.on_deep, function(player)
	each_lighter(player, wet_lighter)
end)
local function look_at_lighters()
	for _, player in ipairs(minetest.get_connected_players()) do
		each_lighter(player, dry_lighter)
	end
	minetest.after(10, look_at_lighters)
end
minetest.after(10, look_at_lighters)

sa_fire.lighter("sa_start:lighter", {
	description = "Lighter",
	image = "sa_start_lighter.png",
	sound = "fire_flint_and_steel",
	chance = 0.9, effort = 0, uses = 200,
	fails = function(stack)
		if stack:get_meta():get_int("wet_until") > minetest.get_gametime() then
			return "The lighter is wet. It will not light until it dries."
		end
	end,
})
sa_world.register_laid("sa_start:lighter", {
	image = "sa_start_lighter.png",
	weather = function(stack, pos)
		if sa_fire.rain_on(pos) > 0 then
			wet_lighter(stack)
		else
			dry_lighter(stack)
		end
	end,
})

-- Banknotes: paper money "is well-known worldwide" (FM 21-76, p. 220), but with no
-- one to pay, it is tinder: thin, dry cotton paper (game choice; the manuals' tinder
-- lists name cotton cloth, charred, not paper: FM 3-05.70, 2002, para. 7-10). Where
-- a recipe takes any tinder, banknotes go last, after tinder that can be found or
-- made again, shavings and grass (`_spend_order`, mods/crafting; the user,
-- 2026-12-04: "As with the cord").
minetest.register_craftitem("sa_start:cash", {
	description = "Banknotes\n(cotton paper: tinder)",
	inventory_image = "sa_start_cash.png",
	groups = {tinder = 1, flammable = 1},
	_spend_order = 1,
})

-- A mobile phone, with no signal here: "for most people, thanks to modern
-- communications such as cell phones ... it is merely a sobering two- or three-hour
-- adventure" (Fears, The Scouting Guide to Survival, 2018, introduction); this is
-- the other kind. Its flashlight shines while in hand: some eight game hours from
-- full (game choice: a phone's battery runs its lamp most of a night). The use key
-- shows the time and the battery. Texture drawn for Stay Alive.
sa_light.register_lamp("sa_start:phone", {
	description = "Mobile Phone",
	image = "sa_start_phone.png",
	light = 9, hours = 8,  -- game choices
	on_use = function(stack, user)
		if user then
			local t = minetest.get_timeofday() * 24
			minetest.chat_send_player(user:get_player_name(), ("No signal. %02d:%02d, battery %d%%."):format(
				math.floor(t), math.floor(t % 1 * 60), math.floor(sa_light.charge(stack) * 100 + 0.5)))
		end
	end,
})

-- An LED camping lantern on batteries: in hand it lights the way, set down the
-- camp; some 24 game hours of light from full (game choices). Textures drawn for
-- Stay Alive.
sa_light.register_lamp("sa_start:lantern", {
	description = "Lantern",
	image = "sa_start_lantern.png",
	light = 12, hours = 24,
	node = {
		drawtype = "nodebox",
		node_box = {type = "fixed", fixed = {
			{-0.1875, -0.5, -0.1875, 0.1875, -0.375, 0.1875},     -- base
			{-0.125, -0.375, -0.125, 0.125, 0.0625, 0.125},       -- globe
			{-0.1875, 0.0625, -0.1875, 0.1875, 0.1875, 0.1875},   -- cap
		}},
		tiles = {"sa_start_lantern_top.png", "sa_start_lantern_top.png", "sa_start_lantern_side.png"},
		sounds = default.node_sound_metal_defaults(),
	},
	tiles_dark = {"sa_start_lantern_top.png", "sa_start_lantern_top.png",
		"sa_start_lantern_side.png^[multiply:#8a8a8a"},
})

minetest.register_craftitem("sa_start:trail_food", {
	description = "Trail Food",  -- its energy added by mods/sa_food
	inventory_image = "sa_start_trail_food.png",
})

-- The three conditions, best prepared first. Everyone has a phone, a little cash
-- and a lighter (the user, 2026-12-03, among things one might have; 2026-12-04, the
-- lighter for the less prepared too: with the banknotes, a fire the first night
-- without an edge). The prepared charged the phone, the others less so (game
-- choices); the prepared keep their lighter as a second way to fire (FM 21-76,
-- p. 15; Fears keeps one "for backup", sec. 4) and carry a lantern.
local conditions = {
	{id = "prepared", title = "Prepared",
		wear = {"turtleneck", "down_jacket", "ski_trousers", "gloves", "sports_shoes", "poncho"},
		worn = "a turtleneck, a hooded down jacket, ski trousers, gloves and hiking shoes, with a poncho over them",
		kit = {"default:axe_steel", "sa_start:knife", "sa_craft:sharpening_stone", "sa_fire:flint_and_steel",
			"sa_start:lighter", "sa_start:tarp", "sa_start:sleeping_pad", "sa_start:cord 4", "sa_start:fish_hook 4", "sa_start:lantern",
			"vessels:steel_bottle", "sa_start:trail_food 4", "sa_guide:field_guide", "sa_start:phone",
			"sa_start:cash 3", "sa_start:shoelace 2"},
		carried = "a steel axe, a sheath knife, a sharpening stone, flint and steel, a lighter, a tarp, a "
			.. "sleeping pad, cord, fish hooks, a lantern, a steel water bottle, a day's food (2,000 kcal), a field guide, "
			.. "your phone (charged), some banknotes and your shoelaces"},
	{id = "partly", title = "Partly prepared", wear = {"tshirt", "long_shirt", "jumper", "jeans", "trainers"},
		worn = "a T-shirt, a long-sleeved shirt, a jumper, jeans and trainers",
		kit = {"sa_start:pocket_knife", "sa_start:lighter", "sa_start:plastic_bottle",
			sa_light.charged("sa_start:phone", 0.6), "sa_start:cash 3", "sa_start:shoelace 2"},
		carried = "a pocket knife, a lighter, a plastic water bottle, your phone (60% charged), some banknotes "
			.. "and your shoelaces"},
	{id = "unprepared", title = "Unprepared", wear = {"tshirt", "jeans", "trainers"},
		worn = "a T-shirt, jeans and trainers",
		kit = {"sa_start:lighter", sa_light.charged("sa_start:phone", 0.25), "sa_start:cash 3",
			"sa_start:shoelace 2"},
		carried = "a lighter, your phone (a quarter charged), some banknotes and your shoelaces"},
}

for _, c in ipairs(conditions) do
	for i, id in ipairs(c.wear) do c.wear[i] = "sa_clothing:" .. id end
	c.clothing = sa_clothing.outfit(c.wear)
end

sa_start = {conditions = conditions, tarp_squares = tarp_squares}

local function describe(c)
	return ("You wear %s. You carry %s."):format(c.worn, c.carried)
end

-- Begin a life in condition `id`: dress the body and hand over the kit.
function sa_start.begin(player, id)
	local c
	for _, x in ipairs(conditions) do
		if x.id == id then c = x end
	end
	sa_body.begin_life(player, sa_clothing.wear(player, c.wear))
	local inv = player:get_inventory()
	for _, item in ipairs(c.kit) do
		local left = inv:add_item("main", item)
		if not left:is_empty() then
			minetest.add_item(player:get_pos(), left)
		end
	end
	minetest.chat_send_player(player:get_player_name(), c.title .. ". " .. describe(c))
end

local FORM = "sa_start:choose"

local function formspec()
	local fs = {"formspec_version[4]", "size[12,9.6]", "allow_close[false]",
		"label[0.5,0.7;You are alone in the woods. What did you bring?]"}
	local y = 1.3
	for _, c in ipairs(conditions) do
		fs[#fs + 1] = ("button[0.5,%.1f;3.2,1;%s;%s]"):format(y, c.id, c.title)
		fs[#fs + 1] = ("textarea[4,%.1f;7.5,1.8;;;%s]"):format(y, minetest.formspec_escape(describe(c)))
		y = y + 2.1
	end
	fs[#fs + 1] = ("textarea[0.5,%.1f;11,1.6;;;%s]"):format(y, minetest.formspec_escape(
		"Drink at water by hand, or fill a bottle there. The use key eats food."))
	return table.concat(fs)
end

-- Ask at the start of each life: on joining without one, and on respawning.
local function offer(player)
	local name = player:get_player_name()
	minetest.after(0.5, function()
		local p = minetest.get_player_by_name(name)
		if p and p:get_hp() > 0 and not sa_body.in_life(p) then
			minetest.show_formspec(name, FORM, formspec())
		end
	end)
end
minetest.register_on_joinplayer(offer)
minetest.register_on_respawnplayer(function(player)
	offer(player)
end)

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= FORM then
		return
	end
	if sa_body.in_life(player) then
		return true
	end
	for _, c in ipairs(conditions) do
		if fields[c.id] then
			sa_start.begin(player, c.id)
			minetest.close_formspec(player:get_player_name(), FORM)
			return true
		end
	end
	if fields.quit then  -- closed without a choice, where allow_close is not honoured
		offer(player)
	end
	return true
end)
