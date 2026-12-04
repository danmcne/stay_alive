-- Stay Alive: wet earth (the user, 2026-12-03: sand, dirt, clay and the like in
-- contact with water should be wet, "and therefore some degree of negative
-- flammability"; drying deferred: it takes weeks or months, ROADMAP).
--
-- Earth (crumbly and not rock, nor ash) is wet where a face of it touches water, or
-- under water. Dug, it gives wet earth (item meta `wet`, "Wet Dirt"), which does not
-- stack with dry; set down, it stays wet (node meta `wet`), and it does not dry. What
-- wet earth does to a fire is mods/sa_fire's.

local FACES = {vector.new(1, 0, 0), vector.new(-1, 0, 0), vector.new(0, 1, 0), vector.new(0, -1, 0),
	vector.new(0, 0, 1), vector.new(0, 0, -1)}

local function earth(name)
	local def = minetest.registered_nodes[name]
	local g = def and def.groups or {}
	return (g.crumbly or 0) > 0 and (g.cracky or 0) == 0 and (g.free_hand or 0) == 0
		and ((g.snowy or 0) == 0 or (g.soil or 0) > 0)
end

-- Whether the earth at pos is wet (false for anything else).
function sa_world.wet_earth(pos, node)
	node = node or minetest.get_node(pos)
	if not earth(node.name) then
		return false
	end
	if minetest.get_meta(pos):get_int("wet") == 1 then
		return true
	end
	for _, d in ipairs(FACES) do
		if minetest.get_item_group(minetest.get_node(vector.add(pos, d)).name, "water") > 0 then
			return true
		end
	end
	return false
end

local function wetted(stack)
	stack:get_meta():set_int("wet", 1)
	stack:get_meta():set_string("description", "Wet " .. stack:get_definition().description)
	return stack
end

minetest.register_on_mods_loaded(function()
	sa_world.override_nodes(earth, function(_, def)
		local preserve, after = def.preserve_metadata, def.after_place_node
		return {
			-- Dug wet, the earth among what it gives is wet.
			preserve_metadata = function(pos, oldnode, oldmeta, drops)
				if preserve then
					preserve(pos, oldnode, oldmeta, drops)
				end
				if oldmeta.wet == "1" or sa_world.wet_earth(pos, oldnode) then
					for _, stack in ipairs(drops) do
						if earth(stack:get_name()) then
							wetted(stack)
						end
					end
				end
			end,
			after_place_node = function(pos, placer, itemstack, pointed)
				if itemstack:get_meta():get_int("wet") == 1 then
					minetest.get_meta(pos):set_int("wet", 1)
				end
				if after then
					return after(pos, placer, itemstack, pointed)
				end
			end,
		}
	end)
end)
