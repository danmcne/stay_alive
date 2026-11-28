-- Stay Alive: rules over Minetest Game's world.
--
-- Runs once every mod has loaded, so that it covers whatever they registered.

minetest.register_on_mods_loaded(function()
	-- No crafting-grid recipes. What can be made is made by the crafting mod
	-- (mods/crafting), at a crafting spot, with the materials it really takes.
	-- Clearing by output removes every method (shaped, shapeless, cooking).
	for name in pairs(minetest.registered_items) do
		if name ~= "" and minetest.get_all_craft_recipes(name) then
			minetest.clear_craft({output = name})
		end
	end

	-- Tree trunks need a tool. Minetest Game lets the bare hand break them
	-- (group oddly_breakable_by_hand); here no one can.
	local trunks = {}
	for name, def in pairs(minetest.registered_nodes) do
		if (def.groups.tree or 0) > 0 then
			trunks[#trunks + 1] = name
		end
	end
	for _, name in ipairs(trunks) do
		local groups = table.copy(minetest.registered_nodes[name].groups)
		groups.oddly_breakable_by_hand = nil
		minetest.override_item(name, {groups = groups})
	end
end)
