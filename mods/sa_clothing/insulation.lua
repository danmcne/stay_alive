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

-- How much cloth there is, for the water it holds: clo on each part, averaged over the
-- skin. (Of garments worn together it is the sum of each one's, as `clo`, what they keep
-- in, is not: a jacket on bare legs keeps in little of the heat.)
local function cloth(local_clo)
	local b, area = 0, 0
	for p, a in ipairs(D.area) do
		b, area = b + (local_clo[p] or 0) * a, area + a
	end
	return b / area
end

-- {clo (all of it), core, limbs, cloth} of underwear and the garments named.
local function insulation(names)
	local sum = table.copy(D.underwear)
	for _, name in ipairs(names) do
		for p, clo in ipairs(D.garments[name] or {}) do
			sum[p] = sum[p] + clo
		end
	end
	return {clo = combined(sum, 1, #sum), core = combined(sum, 1, D.core_parts),
		limbs = combined(sum, D.core_parts + 1, #sum), cloth = cloth(sum)}
end

-- How much cloth a garment is.
local function bulk(name)
	return cloth(D.garments[name] or {})
end

-- The skin a garment covers, m2; the poncho, which has no measured insulation, a square
-- metre and a half (game choice).
local function cover(name)
	local a = 0
	for p, clo in ipairs(D.garments[name] or {}) do
		a = a + (clo > 0 and D.area[p] or 0)
	end
	return a > 0 and a or 1.5
end

return insulation, bulk, cover
