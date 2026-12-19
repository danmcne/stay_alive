-- Stay Alive: wild animals (ROADMAP, Phase 4, "The plan for food"). Few, small,
-- shy and fast (the user, 2026-12-05), on mobkit (mods/mobkit, TheTermos, MIT, as
-- shipped with Exile). How many there are, and how they come back where they have been
-- hunted out: numbers.lua. The animals: fish.lua, rabbit.lua. What they are hunted
-- with: weapons.lua.
--
-- An animal is an entity with, in its definition, `_name` (in messages), `_item` (what
-- it gives) and `_scare(self, player)`; while it flees, `self._fleeing` is set. Its
-- home (`self._home`, sa_animals.activate) is where it was put.

local path = minetest.get_modpath("sa_animals")

sa_animals = {}
sa_animals.numbers = dofile(path .. "/numbers.lua")

-- For testing the hunt (the setting stay_alive_test_hunting, minetest.conf): ten times
-- the animals, and much less shy: they let a player four times as near, and are
-- frightened for a quarter of the time. Their numbers are kept apart (numbers.lua), so
-- that the game's own are as they were when it is turned off.
function sa_animals.testing()
	return minetest.settings:get_bool("stay_alive_test_hunting", false)
end
function sa_animals.shyness()
	return sa_animals.testing() and 1 / 4 or 1
end

-- Turn an animal toward `yaw` the short way, at `rate` radians a second. (mobkit's
-- turn2yaw takes the long way from some headings, so that what fled ran at you.)
function sa_animals.turn(self, yaw, rate)
	local now, most = self.object:get_yaw(), rate * self.dtime
	local by = (yaw - now + math.pi) % (2 * math.pi) - math.pi
	self.object:set_yaw(now + math.max(-most, math.min(most, by)))
end

-- How animals move: in legs. The heading of each is drawn about the way the animal
-- means to go: mostly near it, now and then far off it (the wrapped Cauchy distribution,
-- `sure` from 0, any way alike, to 1, always that way). Fleeing, some one leg in thirty
-- takes it toward the danger (the user, 2026-12-08: "okay if animals flee the wrong way
-- once in a while").
sa_animals.FLEEING = 0.9
function sa_animals.about(yaw, sure)
	return yaw + 2 * math.atan((1 - sure) / (1 + sure) * math.tan(math.pi * (math.random() - 0.5)))
end

-- At ease, a Levy flight about its home (the user, the same day): legs of LEG[1] m or
-- more, seldom long (half go on past 2 m, a tenth past 10), up to LEG[2], in any
-- direction at home and the more surely homeward the further off (HOME m off, four legs
-- in five). So it is mostly within some 10 m of home, seldom beyond 30, and when chased off comes
-- back. Returns a leg's heading and length. Game choices.
sa_animals.LEG, sa_animals.HOME = {1, 20}, 16
function sa_animals.roam(self)
	local home = vector.subtract(sa_animals.traps.lure(self.name, self._home) or self._home, self.object:get_pos())
	home.y = 0
	local distance = vector.length(home)
	return sa_animals.about(minetest.dir_to_yaw(home), distance / (distance + sa_animals.HOME)),
		math.min(sa_animals.LEG[1] / (1 - math.random()), sa_animals.LEG[2])
end

-- How often such an animal, going at `pace` m/s on average, comes into a given square
-- `d` m from its home: visits a second. Found by simulating the roaming (each leg a
-- straight run; the square's perimeter, 4 m, over pi, by the Cauchy-Crofton formula, times
-- the density of where it is), fitted within an eighth out to 26 m. It holds while the
-- roaming above is unchanged: mods/sa_check simulates it again.
function sa_animals.visits(d, pace)
	return pace * 4 / math.pi * math.exp(-(math.sqrt(d * d + 5.5 ^ 2) - 5.5) / 4.9) / 320
end

-- Whether an animal at `pos` keeps out of heavy rain (or snow), by the rain's class
-- (sa_body): those that do go home and keep still there (the user, 2026-12-11: "at
-- least in heavy rain, they should roost or stay home ... ducks and fish basically
-- unaffected").
function sa_animals.sheltering(pos)
	local w = sa_body.rain_near(pos)
	return w ~= nil and sa_body.situation.rain_class(w.mm_h or 0) == "heavy"
end

-- An animal has moved: if into a new square, a trap there may take it (traps.lua).
-- Stepping back into the square it has just left, as it jostles at an edge, is no new
-- visit. Returns whether it was caught.
function sa_animals.moved(self, pos)
	local square = vector.round(vector.offset(pos, 0, 0.1, 0))
	if self._square and vector.equals(square, self._square) then
		return false
	end
	local back = self._left and vector.equals(square, self._left)
	self._left, self._square = self._square, square
	return not back and sa_animals.traps.enter(self, square)
end

-- An animal's on_activate.
function sa_animals.activate(self, ...)
	mobkit.actfunc(self, ...)
	self._home = self.object:get_pos()
end

-- The nearest way to `yaw` that is clear, by `clear(yaw)`, if any; of two as near, first
-- the one turning to the side `side` (1, the default, or -1).
local TURNS = {0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.4, -2.4, math.pi}
function sa_animals.way(yaw, clear, side)
	side = side or 1
	for _, turn in ipairs(TURNS) do
		if clear(yaw + side * turn) then
			return yaw + side * turn
		end
	end
end

-- Catching, a try at each punch, by the group of what is in the hand: a spear; a stick
-- (club: the digging stick, the throwing stick), which stuns a fish rather than spears
-- it (the user, 2026-12-06); or anything else, as the hand. At rest or fleeing; game
-- choices. A bird at its roost by night is taken by hand as readily as by weapon: "You
-- can take pigeons ... from their roost at night by hand" (FM 21-76, p. 115), one try
-- in two (game choice); one in the air is fleeing. A miss frightens it. A blow wears
-- the weapon a hundredth (game choice).
sa_animals.CATCH = {
	spear = {calm = 1 / 2, fleeing = 1 / 8, roost = 1 / 2},
	club = {calm = 1 / 4, fleeing = 1 / 16, roost = 1 / 2},
	hand = {calm = 1 / 20, fleeing = 0, roost = 1 / 2},
}

-- The animal is dead: one fewer in its place. It goes to `player`, if given, or lies
-- where it was.
function sa_animals.take(self, player)
	sa_animals.numbers.lose(self)
	local pos, left = self.object:get_pos(), ItemStack(self._item)
	self.object:remove()
	if player then
		left = player:get_inventory():add_item("main", left)
	end
	if not left:is_empty() then
		minetest.add_item(pos, left)
	end
end

-- An animal's on_punch.
function sa_animals.punched(self, puncher)
	if not (puncher and puncher:is_player()) then
		return true
	end
	local stack, name = puncher:get_wielded_item(), puncher:get_player_name()
	local weapon = "hand"
	for _, group in ipairs({"spear", "club"}) do
		if minetest.get_item_group(stack:get_name(), group) > 0 then
			weapon = group
			break
		end
	end
	if weapon ~= "hand" then
		stack:add_wear(math.ceil(65535 / 100))
		puncher:set_wielded_item(stack)
	end
	local state = self._roosting and "roost" or ((self._fleeing or self._flight) and "fleeing" or "calm")
	if math.random() < sa_animals.CATCH[weapon][state] then
		minetest.chat_send_player(name, ("You catch a %s."):format(self._name))
		sa_animals.take(self, puncher)
	else
		minetest.chat_send_player(name, "You miss.")
		self:_scare(puncher)
	end
	return true
end

-- Offal: what is left when an animal is gutted or cut up (fish, rabbits, birds), only
-- for bait (the user, 2026-12-19: "just consider meat and offal"; the manuals keep heart
-- and liver too, and use "the entrails and feet for bait", FM 21-76, 1992, p. 178). Not
-- food. It goes off fastest, spoiled in half a game day at 20 C (game choice), and as
-- bait serves at any stage.
minetest.register_craftitem("sa_animals:offal", {
	description = "Offal",
	inventory_image = "sa_animals_offal.png",
})
sa_food.perishable("sa_animals:offal", 0.5)

dofile(path .. "/fish.lua")
dofile(path .. "/rabbit.lua")
dofile(path .. "/bird.lua")
dofile(path .. "/weapons.lua")
dofile(path .. "/traps.lua")
