-- Stay Alive: the insulation of what is worn, from each garment's on each part of the
-- body (garments.lua). Pure Lua, no engine calls. The same sum as in
-- tools/derive_clothing.py, which says where the figures come from: layers add on each
-- part; heat flows through the parts side by side; a segment's insulation is the one
-- that lets as much heat through in the body model's form.

local D = ...

-- JOS-3's clothing area factor.
local function area_factor(i)
	return i < 0.5 and 1 + 0.2 * i or 1.05 + 0.1 * i
end

local function combined(local_clo, from, to)
	local area, k = 0, 0
	for p = from, to do
		local i = local_clo[p]
		area = area + D.area[p]
		k = k + D.area[p] / (0.155 * i + D.r_air / area_factor(i))
	end
	local target, lo, hi = area / k, 0, 20
	for _ = 1, 50 do
		local mid = (lo + hi) / 2
		if 0.155 * mid + D.r_air / (1 + 0.15 * mid) < target then
			lo = mid
		else
			hi = mid
		end
	end
	return (lo + hi) / 2
end

-- {clo (all of it), core, limbs} of underwear and the garments named.
local function insulation(names)
	local sum = table.copy(D.underwear)
	for _, name in ipairs(names) do
		for p, clo in ipairs(D.garments[name] or {}) do
			sum[p] = sum[p] + clo
		end
	end
	return {clo = combined(sum, 1, #sum), core = combined(sum, 1, D.core_parts),
		limbs = combined(sum, D.core_parts + 1, #sum)}
end

-- How much cloth a garment is, for its share of the water the clothes hold: clo m2.
local function bulk(name)
	local b = 0
	for p, clo in ipairs(D.garments[name] or {}) do
		b = b + clo * D.area[p]
	end
	return b
end

return insulation, bulk
