-- Stay Alive: illness from what is swallowed (ROADMAP, Phase 5).
--
-- Pure Lua, no engine calls: mods/sa_body/player.lua runs it for each player, and
-- mods/sa_check tests it directly. Untreated water and raw food carry a risk; whether
-- it makes you ill is settled when you swallow it (the user, 2026-12-17), and the
-- illness shows only after about a game day, the time it takes to pass through
-- ("basically as long as 'digestion' takes"; "one game day is good, though we could
-- add a bit of spread"), and lasts about a day ("it needs to be about a day"). These
-- are game choices: dysentery, for one, brings "fever 1-2d after exposure" and "lasts
-- ~5-7d" (Oxford Handbook of Clinical Medicine, 10th ed., 2017, p. 431).
--
-- One illness for now: diarrhoea with fever. "Dysentery. Severe, prolonged diarrhea
-- with bloody stools, fever, and weakness" (FM 21-76, 1992, p. 61). It acts through
-- the body the game already has: the water the diarrhoea costs, a fever (the core's
-- set point raised, so that the body warms itself to it, shivering in the cold), and
-- food passing through half wasted. The weakness follows from the water lost.
--
-- The state is {cause, wait, left}: what made you ill, the body hours until it shows,
-- and the body hours it has still to run; empty when well. One illness at a time: what
-- is swallowed while one is coming or under way adds nothing (game choice). It runs on
-- the reserve's clock, body time as game time, as the body's water does.

local I = {}

I.ONSET = {18, 30}     -- body hours from swallowing to the first signs (game choice)
I.COURSE = {20, 28}    -- body hours it lasts (game choice)
I.LOSS = 1.5 / 24      -- L per body hour lost besides the usual (game choice)
I.FEVER = 1.5          -- C the core's set point is raised (game choice; 38.3 C)
I.ABSORBED = 0.5       -- share of the food passing on that is taken up (game choice)

function I.fresh()
	return {}
end

-- Swallowing something with `risk` (a chance, 0 to 1) of making you ill, as `cause`
-- says what it was. `random()` gives 0 to 1. Returns whether it will make you ill.
function I.swallow(s, risk, cause, random)
	assert(type(cause) == "string" and cause ~= "", "an illness needs its cause")
	if s.cause or risk <= 0 or random() >= risk then
		return false
	end
	local function between(r)
		return r[1] + (r[2] - r[1]) * random()
	end
	s.cause, s.wait, s.left = cause, between(I.ONSET), between(I.COURSE)
	return true
end

-- Whether it shows now.
function I.ill(s)
	return s.cause ~= nil and s.wait <= 0
end

-- Advance by `body_h` body hours. Returns "began" or "ended" when it does.
function I.step(s, body_h)
	if not s.cause then
		return nil
	end
	if s.wait > 0 then
		s.wait = s.wait - body_h
		return s.wait <= 0 and "began" or nil
	end
	s.left = s.left - body_h
	if s.left <= 0 then
		s.cause, s.wait, s.left = nil, nil, nil
		return "ended"
	end
end

-- What it does now: water lost besides the usual (L per body hour), the fever (C
-- added to the core's set point), and the share of food taken up.
function I.effects(s)
	if I.ill(s) then
		return I.LOSS, I.FEVER, I.ABSORBED
	end
	return 0, 0, 1
end

-- What the display says, or nil.
function I.note(s)
	return I.ill(s) and "diarrhoea, fever" or nil
end

return I
