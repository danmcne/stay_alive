-- Stay Alive: edged tools (the user, 2026-11-29). An edge dulls with use and is
-- honed back on a sharpening stone; a tool used badly, an axe on rock, is nicked
-- and becomes a nicked tool, whose nicks are ground out with sand on the stone; a
-- haft breaks now and then, leaving the head, and a new haft is carved and fitted.
--
-- "To keep your ax sharp, hone it regularly with a sharpening stone ... For filing
-- to remove nicks lean the axhead against a log" (Hillcourt, Official Boy Scout
-- Handbook, 1986, p. 83). "Most whetstones are made from granite and other
-- materials harder than knife metal" (Birkby, The Boy Scout Handbook, 1990,
-- p. 67). "Always replace broken or split handles on tools" (BSA, Home Repairs
-- merit badge, 2012, p. 14).
--
-- The wear bar is the edge, not the tool's life: steel dulls rather than breaks,
-- and a dull edge cuts slowly, a blunt one taking three times as long, though
-- never slower than a hand the tool helps (sa_craft.better_hand). Honing costs
-- nothing here. Rates and chances are game choices.

local FULL = 65535
local DULL = 2            -- a blunt edge's extra cutting time, in multiples
local HAFT_ON_ROCK = 1 / 10
local STONE = "sa_craft:sharpening_stone"

local edges = {}          -- by tool name: how it is nicked, what its head is

-- Set a stack's cutting speed and description from its edge.
local function show_edge(stack)
	local def = stack:get_definition()
	local meta = stack:get_meta()
	local dull = stack:get_wear() / FULL
	if def.tool_capabilities then
		local caps = table.copy(def.tool_capabilities)
		for _, cap in pairs(caps.groupcaps or {}) do
			for level, t in pairs(cap.times) do
				cap.times[level] = t * (1 + DULL * dull)
			end
		end
		meta:set_tool_capabilities(sa_craft.better_hand(def, caps))
	else
		meta:set_tool_capabilities(nil)  -- a head cuts nothing
	end
	meta:set_string("description", ("%s\nEdge %d%%"):format(def.description,
		math.floor(100 * (1 - dull) + 0.5)))
	return stack
end
sa_craft.show_edge = show_edge

-- What a strike does to an edge, by what it struck (the user, 2026-12-03). Loose
-- stones and flint come up in the free hand, and so do the things the game makes
-- (mats, a tarp, a fire stack or one put out, ash, the crafting and grinding spots;
-- group free_hand, or anything that breaks at a touch): nothing. Wood, leaves,
-- grass, snow and the like are clean cuts: the tool's own wear (none on snow), and a
-- haft's chance a chop. Soil, sand and gravel (crumbly, not snow) are gritty: they
-- blunt (the tool's own wear on them, sa_craft.better_hand). Rock, ice, frozen ground and boulders (cracky) are hard: they blunt
-- by HARD_WEAR besides, nick an axe, and break a haft at HAFT_ON_ROCK. The first
-- GRACE gritty or hard strikes in a row, within GRACE_S seconds of each other, cost
-- nothing: a misclick. Returns the kind ("free", "grace", "clean", "gritty",
-- "hard") and the wear to add; the count is kept in the stack's meta.
local GRACE, GRACE_S = 2, 30
local HARD_WEAR = math.floor(FULL / 15)  -- as soil wears an edge (game choice)
function sa_craft.strike(stack, node, dp)
	local function g(group)
		return minetest.get_item_group(node.name, group)
	end
	local kind = (g("dig_immediate") > 0 or g("free_hand") > 0) and "free" or g("cracky") > 0 and "hard"
		or (g("crumbly") > 0 and (g("snowy") == 0 or g("soil") > 0)) and "gritty" or "clean"
	if kind == "free" then
		return kind, 0
	end
	local meta = stack:get_meta()
	if kind == "clean" then
		meta:set_string("sa_craft:hard", "")
		meta:set_string("sa_craft:hard_t", "")
	else
		local now = minetest.get_gametime()
		local n = now - meta:get_int("sa_craft:hard_t") > GRACE_S and 0 or meta:get_int("sa_craft:hard")
		meta:set_int("sa_craft:hard", n + 1)
		meta:set_int("sa_craft:hard_t", now)
		if n + 1 <= GRACE then
			return "grace", 0
		end
	end
	if kind == "clean" and g("crumbly") > 0 then
		return kind, 0  -- snow: soft, whatever the tool's wear on earth
	end
	return kind, dp.wear + (kind == "hard" and HARD_WEAR or 0)
end

-- A stone tool (a flint blade, a hand axe) is struck as an edge is, and wears out.
function sa_craft.wears_out(name)
	minetest.override_item(name, {
		after_use = function(stack, user, node, dp)
			if not dp.diggable or (user and minetest.is_creative_enabled(user:get_player_name())) then
				return
			end
			local kind, wear = sa_craft.strike(stack, node, dp)
			if kind == "free" then
				return
			end
			stack:add_wear(wear)
			if stack:is_empty() and user then
				minetest.sound_play("default_tool_breaks", {to_player = user:get_player_name(), gain = 0.5}, true)
			end
			return stack
		end,
	})
end

-- Make tool `name` edged. e (all optional): nicked, the tool it becomes when it
-- strikes something hard; repairs, for a nicked tool, the sound tool its nicks are
-- ground back to (with sand); head, what is left when its haft breaks, at chance
-- haft a strike (HAFT_ON_ROCK a hard one).
function sa_craft.edge(name, e)
	edges[name] = e
	minetest.override_item(name, {
		after_use = function(stack, user, node, dp)
			if not dp.diggable or (user and minetest.is_creative_enabled(user:get_player_name())) then
				return
			end
			local kind, wear = sa_craft.strike(stack, node, dp)
			if kind == "free" then
				return
			end
			stack:set_wear(math.min(stack:get_wear() + wear, FULL))
			if kind == "hard" and e.nicked then
				stack:set_name(e.nicked)
			end
			local now = edges[stack:get_name()]
			if now.head and kind ~= "grace" and math.random() < (kind == "hard" and HAFT_ON_ROCK or now.haft) then
				stack:set_name(now.head)
				if user then
					minetest.sound_play("default_tool_breaks", {to_player = user:get_player_name(), gain = 0.5}, true)
					minetest.chat_send_player(user:get_player_name(),
						"The haft breaks. Carve a new one and fit it at a crafting spot.")
				end
			end
			return show_edge(stack)
		end,
	})
	-- Honing, or grinding out nicks with sand; either way the edge comes out keen.
	crafting.register_recipe({
		type = "crafting_spot",
		output = e.repairs or name,
		items = e.repairs and {name, "group:sand"} or {name},
		tools = {STONE},
		always_known = true,
	})
end

-- A head, and fitting it with a new haft (and anything else it takes): it keeps
-- its edge.
local function head(name, desc, image, tool, fitting)
	minetest.register_tool(name, {description = desc, inventory_image = image,
		groups = {axe_head = 1, not_in_creative_inventory = 1}})
	local items = {name, "sa_craft:haft"}
	for _, item in ipairs(fitting or {}) do
		items[#items + 1] = item
	end
	crafting.register_recipe({
		type = "crafting_spot",
		output = tool,
		items = items,
		always_known = true,
		after_craft = function(output, taken)
			for _, stack in ipairs(taken) do
				if stack:get_name() == name then
					output:set_wear(stack:get_wear())
				end
			end
			return show_edge(output)
		end,
	})
end

-- The sharpening stone: three rocks rubbed flat against one another with sand
-- between, at a grinding spot, each grinding the others, as surface plates are
-- made; each comes out a flat stone. Texture drawn for Stay Alive.
minetest.register_craftitem(STONE, {
	description = "Sharpening Stone\n(hones an edge; with sand, grinds out nicks)",
	inventory_image = "sa_craft_sharpening_stone.png",
})
crafting.register_recipe({
	type = "grinding_spot",
	output = STONE .. " 3",
	items = {"group:rock 3", "group:sand"},
	always_known = true,
})

-- A haft: a straight piece of wood carved to fit a head. Texture from Minetest
-- Game's steel axe (CC BY-SA 3.0), as are the axe heads'.
minetest.register_craftitem("sa_craft:haft", {
	description = "Haft",
	inventory_image = "sa_craft_haft.png",
})
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_craft:haft",
	items = {"default:stick"},
	tools = {"group:blade"},
	always_known = true,
})

-- The steel axe: dulls with use; on rock it is nicked, and a nicked axe cuts
-- wood at half speed (nicks catch and tear). A haft lasts some 500 cuts.
local AXE = "default:axe_steel"
local nicked_caps = table.copy(minetest.registered_items[AXE].tool_capabilities)
for level, t in pairs(nicked_caps.groupcaps.choppy.times) do
	nicked_caps.groupcaps.choppy.times[level] = 2 * t
end
local nicked_groups = table.copy(minetest.registered_items[AXE].groups)
nicked_groups.not_in_creative_inventory = 1
minetest.register_tool("sa_craft:axe_steel_nicked", {
	description = "Steel Axe (nicked)\n(grind the nicks out with sand on a sharpening stone)",
	inventory_image = "sa_craft_axe_steel_nicked.png",
	groups = nicked_groups,
	tool_capabilities = nicked_caps,
	sound = minetest.registered_items[AXE].sound,
})
sa_craft.edge(AXE, {nicked = "sa_craft:axe_steel_nicked", head = "sa_craft:axe_head_steel", haft = 1 / 500})
sa_craft.edge("sa_craft:axe_steel_nicked", {nicked = "sa_craft:axe_steel_nicked", repairs = AXE,
	head = "sa_craft:axe_head_steel_nicked", haft = 1 / 500})
head("sa_craft:axe_head_steel", "Steel Axe Head", "sa_craft_axe_head_steel.png", AXE)
head("sa_craft:axe_head_steel_nicked", "Steel Axe Head (nicked)", "sa_craft_axe_head_steel_nicked.png",
	"sa_craft:axe_steel_nicked")

-- The stone axe: "find a stone that has a shape that will allow you to lash it
-- securely ... fashion a groove or channel into the stone by 'pecking,'
-- repeatedly rapping the club stone with a smaller hard stone ... A straight-
-- grained hardwood is best ... lash the stone to the handle" (FM 3-05.70, 2002,
-- paras. 12-5, 12-6, of a weighted club); stone "will not hold a fine edge" but
-- is "a good chopping tool" (para. 12-11 note). The head is a hard rock (the
-- grey rock, as granite or basalt; not desert rock, nor sandstone), pecked with
-- another rock (kept) and ground with sand at a grinding spot, as Exile grinds
-- its stone tools; it is fitted to a haft with cord at a crafting spot. It chops
-- at a third of the steel axe's speed (whose times the engine halves, two levels
-- above wood: so a stone axe's times are 1.5 times the steel axe's) and dulls
-- faster; it cannot break rock; its
-- lashing gives way some one cut in 200. Swung on its haft, it cuts brush a
-- little faster than a hand axe (game choice).
local stone_chop = {}
for level, t in pairs(minetest.registered_items[AXE].tool_capabilities.groupcaps.choppy.times) do
	stone_chop[level] = 1.5 * t
end
minetest.register_tool("sa_craft:axe_stone", {
	description = "Stone Axe",
	inventory_image = "sa_craft_axe_stone.png",
	groups = {axe = 1},
	tool_capabilities = {
		full_punch_interval = 1.2,
		max_drop_level = 0,
		groupcaps = {choppy = {times = stone_chop, uses = 10, maxlevel = 1},
			brush = {times = {[1] = 0.8}, uses = 30, maxlevel = 1}},
		damage_groups = {fleshy = 3},
	},
	sound = {breaks = "default_tool_breaks"},
})
sa_craft.edge("sa_craft:axe_stone", {head = "sa_craft:axe_head_stone", haft = 1 / 200})
head("sa_craft:axe_head_stone", "Stone Axe Head", "sa_craft_axe_head_stone.png", "sa_craft:axe_stone",
	{"group:cord"})
-- Pecked to shape at the grinding spot, the head is a blank, still to be ground:
-- held to the spot with the dig key, three minutes of digging (36 steps of five
-- seconds; game choice, some two game hours), a bit at a time if you like (the
-- user, 2026-12-03); ground through, it is a head with a keen edge.
minetest.register_tool("sa_craft:axe_blank_stone", {
	description = "Stone Axe Blank\n(hold the dig key on a grinding spot to grind it)",
	inventory_image = "sa_craft_axe_head_stone.png^[multiply:#a8a8a8",
	groups = {not_in_creative_inventory = 1},
	tool_capabilities = sa_craft.GRIND_CAPS,
	_grinds_into = "sa_craft:axe_head_stone",
	_grind_steps = 36,
	_on_ground = show_edge,
})
crafting.register_recipe({
	type = "grinding_spot",
	output = "sa_craft:axe_blank_stone",
	items = {"sa_craft:rock", "group:sand"},
	tools = {"group:hammer"},
	always_known = true,
	after_craft = function(output)
		output:set_wear(65535)
		return sa_craft.show_ground(output)
	end,
})

-- The knapped stone tools are struck as edges are, and wear out (the user,
-- 2026-12-03: what applies to the axe applies to knives and choppers).
sa_craft.wears_out("sa_craft:flake")
sa_craft.wears_out("sa_craft:hand_axe")
