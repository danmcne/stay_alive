-- Stay Alive: the body's water (ROADMAP, Phase 4).
--
-- Pure Lua, no engine calls: mods/sa_body/player.lua runs it for each player, and
-- mods/sa_check tests it directly. The state is {deficit, stomach}, litres: the
-- body fluids lost and not yet made up, and what has been drunk and is not yet
-- taken up. It runs on the reserve's clock (body time as game time), so a game day
-- costs a day's water.

local F = {}

-- "More than three-fourths of your body is composed of fluids" (FM 21-76, 1992,
-- p. 53): three quarters of the body's weight, in litres.
F.SHARE = 0.75
-- The share of them the game's body can draw on, as its fat is less than a man's
-- (effort.lua, FAST_DAYS): what is lost and drunk keeps its real litres, and the
-- stages below come sooner. Set so that a day of eight hours' sleep, four of walking
-- and the rest standing, in comfortable air, kills by thirst in 2 to 3 game days (the
-- user, 2026-12-21); mods/sa_check runs that body.
F.STORE = 0.6
-- The stages of loss, as shares of the body fluids (FM 21-76, pp. 16-17): you are
-- "already 2 percent dehydrated by the time you crave fluids"; "a 5 percent loss of
-- body fluids results in thirst, irritability, nausea, and weakness"; 10 percent,
-- "dizziness, headache, inability to walk"; "a loss greater than 15 percent of body
-- fluids may result in death" (here it does).
F.THIRSTY, F.WEAK, F.LAME, F.DEATH = 0.02, 0.05, 0.10, 0.15
-- Lost besides sweat, skin and breath (which the heat model gives): urine and
-- faeces, less the water the body's burning of food makes. At 20 C and "average
-- daily exertion ... the average adult loses and therefore requires 2 to 3 liters
-- of water daily" (FM 21-76, p. 16); the heat model loses some 1.1 L a day at rest
-- there and 3.5 L walking all day, so a day of some of each is about 1.9 L, and
-- 1.0 L a day besides makes it 2.9 (game choice within the range). As the body
-- dries the kidneys keep back what they can, down to the half litre a day that
-- FM 21-76 gives as the least to keep up (p. 17), reached at thirst (game choice).
F.OTHER, F.OTHER_MIN = 1.0 / 24, 0.5 / 24  -- L per body hour
-- "Most people cannot comfortably drink more than 1 liter of water at a time"
-- (FM 21-76, p. 17): the stomach holds a litre, and passes it on at a litre an hour
-- (game choice); what the body does not need then goes as urine. "Even when not
-- thirsty, drink small amounts of water at regular intervals" (same page): you can
-- drink whenever the stomach has room. A sip is a quarter litre (game choice).
F.STOMACH, F.EMPTYING, F.SIP = 1.0, 1.0, 0.25

function F.setup(P)
	F.FLUIDS = F.STORE * F.SHARE * P.weight
	return F
end

function F.fresh()
	return {deficit = 0, stomach = 0}
end

-- The deficit as a share of the body fluids.
function F.share(f)
	return f.deficit / F.FLUIDS
end

-- Advance by `body_h` body hours, losing `loss` g/h through sweat, skin and breath
-- (the heat model's water_loss), and `extra` L/h besides (illness.lua; default 0).
function F.step(f, loss, body_h, extra)
	local taken = math.min(f.stomach, F.EMPTYING * body_h)
	f.stomach = f.stomach - taken
	local other = F.OTHER - (F.OTHER - F.OTHER_MIN) * math.min(F.share(f) / F.THIRSTY, 1)
	f.deficit = math.max(f.deficit + (loss / 1000 + other + (extra or 0)) * body_h - taken, 0)
	return f
end

-- Drink up to `litres`, as much as the stomach has room for. Returns the litres drunk.
function F.drink(f, litres)
	local drunk = math.max(math.min(litres, F.STOMACH - f.stomach), 0)
	f.stomach = f.stomach + drunk
	return drunk
end

-- Speed, as a share of full: whole until weakness, falling to a fifth at the
-- inability to walk (game choices), and none beyond it but a crawl.
function F.speed(f)
	local s = F.share(f)
	if s <= F.WEAK then
		return 1
	end
	return math.max(1 - 0.8 * (s - F.WEAK) / (F.LAME - F.WEAK), 0.2)
end

function F.can_jump(f)
	return F.share(f) < F.LAME
end

function F.dead(f)
	return F.share(f) >= F.DEATH
end

-- The thirst felt, or nil. The manual puts the first craving at 2 percent; a mild thirst
-- comes sooner, at 1 (the user, 2026-12-22: "We need mild thirst to show up earlier"), and
-- "very thirsty" before the weakness that slows you (game choices).
F.MILD, F.VERY = 0.01, 0.035
function F.note(f)
	local s = F.share(f)
	return s >= F.LAME and "dizzy with thirst, can hardly walk" or s >= F.WEAK and "parched and weak"
		or s >= F.VERY and "very thirsty" or s >= F.THIRSTY and "thirsty" or s >= F.MILD and "mild" or nil
end

return F
