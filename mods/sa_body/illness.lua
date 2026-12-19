-- Stay Alive: illness from what is swallowed (ROADMAP, Phase 5).
--
-- Pure Lua, no engine calls: mods/sa_body/player.lua runs it for each player, and
-- mods/sa_check tests it directly. Whether something swallowed makes you ill is settled
-- when you swallow it (the user, 2026-12-17: "Whether it will or not should be
-- calculated upon ingestion"), and it shows some time after. It acts through the body
-- the game already has: the water diarrhoea costs, a fever (the core's set point
-- raised, so the body warms itself to it), food passing through half wasted, and
-- vomiting, which empties the stomach of what is in it.
--
-- Two kinds, which can run at once (one of each at a time: what is swallowed while one
-- of that kind is coming or under way adds nothing; game choice):
--   infection, from untreated water and raw food: shows about a game day later, "as long
--     as 'digestion' takes" (the user: "one game day is good, though we could add a bit
--     of spread"), and lasts about a day ("it needs to be about a day"); diarrhoea and
--     fever ("Dysentery. Severe, prolonged diarrhea with bloody stools, fever, and
--     weakness", FM 21-76, 1992, p. 61). Real dysentery shows "1-2d after exposure" and
--     "lasts ~5-7d" (Oxford Handbook of Clinical Medicine, 10th ed., 2017, p. 431).
--   poisoning, from spoiled food: "Eating spoiled or rotten fish may cause diarrhea,
--     nausea, cramps, vomiting ... These symptoms appear suddenly, one to six hours
--     after eating" (FM 21-76, p. 95); half a day (game choice); vomiting when it
--     begins and every three body hours or so after (game choice), with diarrhoea, no
--     fever.
--
-- The state is {[kind] = {cause, wait, left}}: what made you ill, the body hours until
-- it shows, and the body hours it has still to run. It runs on the reserve's clock,
-- body time as game time, as the body's water does.

local I = {}

local LOSS = 1.5 / 24  -- L per body hour lost to diarrhoea besides the usual (game choice)

I.KINDS = {
	infection = {onset = {18, 30}, course = {20, 28}, loss = LOSS, fever = 1.5, absorbed = 0.5,
		note = "diarrhoea, fever"},
	poisoning = {onset = {1, 6}, course = {8, 16}, loss = LOSS, fever = 0, absorbed = 0.5, vomit = 1 / 3,
		note = "nausea, vomiting, diarrhoea"},
}

function I.fresh()
	return {}
end

-- A state saved before there were kinds ({cause, wait, left}) is an infection.
function I.migrate(s)
	if type(s) ~= "table" then
		return I.fresh()
	end
	if s.cause then
		return {infection = {cause = s.cause, wait = s.wait, left = s.left}}
	end
	return s
end

-- Swallowing something with `risk` (a chance, 0 to 1) of making you ill with `kind`,
-- as `cause` says what it was. `random()` gives 0 to 1. Returns whether it will.
function I.swallow(s, kind, risk, cause, random)
	local k = I.KINDS[kind]
	assert(k, "no such illness: " .. tostring(kind))
	assert(type(cause) == "string" and cause ~= "", "an illness needs its cause")
	if s[kind] or risk <= 0 or random() >= risk then
		return false
	end
	local function between(r)
		return r[1] + (r[2] - r[1]) * random()
	end
	s[kind] = {cause = cause, wait = between(k.onset), left = between(k.course)}
	return true
end

-- Whether `kind` shows now (any kind, if none given).
function I.ill(s, kind)
	if kind then
		return s[kind] ~= nil and s[kind].wait <= 0
	end
	for name in pairs(I.KINDS) do
		if I.ill(s, name) then
			return true
		end
	end
	return false
end

-- Advance by `body_h` body hours. Returns what happened: a list of {kind, "began"},
-- {kind, "ended"} and {kind, "vomit"} (on beginning, and by chance after).
function I.step(s, body_h, random)
	local events = {}
	for kind, k in pairs(I.KINDS) do
		local r = s[kind]
		if r then
			if r.wait > 0 then
				r.wait = r.wait - body_h
				if r.wait <= 0 then
					events[#events + 1] = {kind, "began"}
					if k.vomit then
						events[#events + 1] = {kind, "vomit"}
					end
				end
			else
				r.left = r.left - body_h
				if r.left <= 0 then
					s[kind] = nil
					events[#events + 1] = {kind, "ended"}
				elseif k.vomit and random() < 1 - math.exp(-k.vomit * body_h) then
					events[#events + 1] = {kind, "vomit"}
				end
			end
		end
	end
	return events
end

-- What it does now, all kinds together: water lost besides the usual (L per body hour),
-- the fever (C added to the core's set point), and the share of food taken up.
function I.effects(s)
	local loss, fever, absorbed = 0, 0, 1
	for kind, k in pairs(I.KINDS) do
		if I.ill(s, kind) then
			loss, fever, absorbed = loss + k.loss, math.max(fever, k.fever), math.min(absorbed, k.absorbed)
		end
	end
	return loss, fever, absorbed
end

-- What the display says, or nil.
function I.note(s)
	local notes = {}
	for _, kind in ipairs({"infection", "poisoning"}) do
		if I.ill(s, kind) then
			notes[#notes + 1] = I.KINDS[kind].note
		end
	end
	return #notes > 0 and table.concat(notes, "; ") or nil
end

return I
