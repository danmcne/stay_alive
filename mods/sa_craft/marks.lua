-- Marks scratched on stone, wood or earth, to leave signs for yourself: Exile's
-- scratcher and its symbols (tech/grafitti.lua; textures by Dokimi, CC BY-SA 3.0),
-- on Exile's grafitti API (mods/grafitti).
--
-- Use: the scratcher's place key (right-click) opens the symbols; punching a
-- surface scratches the chosen one; punching a mark rubs it out.

local symbols = {"del", "1", "2", "3", "4", "5", "up", "down", "left", "right", "n", "u",
	"tree", "mountain", "water", "cave", "fruit", "wing", "spider", "fish", "ring",
	"fire", "kiln", "mortar", "boat"}
for _, s in ipairs(symbols) do
	grafitti.register_grafitti("sa_craft:scr_" .. s, {image = "tech_paint_scr_" .. s .. ".png"})
end
grafitti.palette_build("sa_craft:scratching")

grafitti.register_brush("sa_craft:scratcher", {
	description = "Scratcher",
	inventory_image = "tech_paint_scratcher.png",
	wield_image = "tech_paint_scratcher.png^[transformR270",
	palette = "sa_craft:scratching",
})

-- A flint flake retouched to a point with a rock: a graver. Game choice.
crafting.register_recipe({
	type = "crafting_spot",
	output = "sa_craft:scratcher",
	items = {"sa_craft:flake"},
	tools = {"group:hammer"},
	always_known = true,
})
