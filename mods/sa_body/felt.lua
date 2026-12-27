-- Stay Alive: what a body feels, in words (the user, 2026-12-22: "simply something like:
-- Temp: feels comfortable/cool/warm/cold/hot (sweating, shivering ...)"; water "what is
-- felt, starting from mild thirst"; stamina not "a percentage but again 'signs and
-- symptoms'"). This is what a player goes by; the numbers behind it are shown only on
-- request (/numbers).
--
-- Pure Lua, no engine calls. Each sign comes while there is still time to act on it:
-- before the slowness, the weakness or the collapse it warns of (mods/sa_check).

return function(E, F, I)
	local T = {}

	-- Warmth is felt in the skin. In the model the mean skin is some 34 C at ease (standing
	-- at 20 C in a jumper and jeans), 31 to 33 where shivering begins, over 36.5 walking in
	-- clothes far too warm. The bounds are game choices from those runs.
	T.COLD, T.COOL, T.WARM, T.HOT = 31, 33, 35.3, 36.5
	T.SHIVERING_HARD = 150  -- W; at most some 430
	-- Water leaving by skin and breath, g/h: some 30 standing at ease, 105 walking at 10 C
	-- and 210 at 20 C in a jumper and jeans; walking in the winter kit over 140 whatever
	-- the air, hours before it is too hot.
	T.SWEATING, T.SWEATING_HARD = 120, 230
	-- A core of "35 to 32 degrees C": "sluggish thinking, irrational reasoning, and a false
	-- feeling of warmth may occur" (FM 3-05.70, 2002, 15-25). Here from where the model's
	-- shivering begins to fade (model.lua, shiver_fade_hi).
	T.FALSE_WARMTH = 33

	function T.warmth(out)
		if out.t_core < T.FALSE_WARMTH then
			return {"warm", "drowsy, thinking slowly"}
		end
		local skin, words = out.t_skin, {}
		local shivering = out.shivering > E.SHIVERING
		if out.hot >= 1 then
			words[1] = "far too hot"
		elseif shivering and out.shivering > T.SHIVERING_HARD or out.t_core < 35 then
			words[1] = "very cold"
		elseif shivering or skin < T.COLD then
			words[1] = "cold"
		else
			words[1] = skin < T.COOL and "cool" or skin < T.WARM and "comfortable" or skin < T.HOT and "warm" or "hot"
		end
		if shivering then
			words[#words + 1] = out.shivering > T.SHIVERING_HARD and "shivering hard" or "shivering"
		end
		-- (Under thick clothes little of the sweat leaves, but hot skin is wet with it.)
		if out.water_loss > T.SWEATING or skin > T.HOT then
			words[#words + 1] = out.water_loss > T.SWEATING_HARD and "sweating hard" or "sweating"
		end
		if out.hot >= 2 then
			words[#words + 1] = "weak and dizzy"
		end
		return words
	end

	-- Cold hands and feet warn of the stiffness that slows you below 32 C (player.lua).
	function T.limbs(out)
		return out.limbs_fail and "arms and legs will not obey" or out.t_limbs < 32 and "stiff and clumsy"
			or out.t_limbs < 33.5 and "hands and feet numb" or nil
	end

	function T.effort(e)
		local share = e.stamina / E.W0
		return not E.can_jump(e) and "out of breath" or share < 0.25 and "gasping"
			or share < 0.6 and "breathing hard" or nil
	end

	-- Tiredness is the reserve: below E.TIRED it slows you.
	function T.tired(e)
		local share = e.reserve / E.RESERVE
		return share < 0.05 and "exhausted" or share < E.TIRED and "tired" or share < 2 * E.TIRED and "tiring" or nil
	end

	-- Hunger: none while there is food in the stomach; then by the fat used up. A resting
	-- day uses about a fifth of it.
	function T.hunger(e)
		local share = e.fat / E.FAT
		if share <= 0 then
			return "starving"
		elseif e.gut > 0 then
			return nil
		end
		return share < 0.2 and "famished" or share < 0.5 and "very hungry" or share < 0.8 and "hungry"
			or share < 0.95 and "a little hungry" or nil
	end

	function T.wet(share)
		return share > 0.66 and "soaked" or share > 0.2 and "wet" or share > 0.02 and "damp" or nil
	end

	-- The lines to show: how warm you feel, always, and of the rest what there is to feel.
	-- `wet`: the clothes' wetness, 0-1; `bare`: whether nothing is worn but underwear.
	function T.lines(out, e, fl, ill, wet, bare)
		local lines = {"You feel " .. table.concat(T.warmth(out), ", ")}
		local function add(label, words)
			if words then
				lines[#lines + 1] = label .. words
			end
		end
		add("Limbs: ", T.limbs(out))
		add(bare and "Your skin is " or "Your clothes are ", T.wet(wet))
		add("Thirst: ", fl and F.note(fl))
		add("Hunger: ", T.hunger(e))
		add("Breath: ", T.effort(e))
		add("Strength: ", T.tired(e))
		add("Ill: ", ill and I.note(ill))
		return lines
	end

	return T
end
