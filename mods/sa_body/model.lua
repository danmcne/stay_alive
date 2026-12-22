-- Stay Alive: the body model.
--
-- Pure Lua (5.1 / LuaJIT), with no engine calls, so it runs and is tested
-- outside Luanti (tools/validate_body.py, tools/test_body.py).
--
-- Two segments, each a node that stores heat:
--   core   head, neck and trunk: its temperature decides blacking out;
--   limbs  arms and legs: their temperature decides whether you can move.
-- Each segment has a skin, which stores no heat: its temperature is solved so
-- that the heat reaching it from inside equals the heat leaving it. Heat leaves
-- each skin through a chain of resistances to whatever that part of the body
-- touches: air (convection, radiation, evaporation), water, or ground. Clothing
-- is insulation in that chain, per segment; it stores no heat.
--
-- Anatomy and tissue values come from JOS-3, added up into the two segments by
-- tools/derive_params.py (params.lua). The control laws (skin blood flow,
-- sweating, shivering), skin blood flow itself and the heat exchange with air
-- are Gagge, Fobelets and Berglund (1986) as in ASHRAE 55. The survival values in S give their sources.
--
-- Time is body time: one real-world minute of physiology per minute of dt.
-- How fast body time runs against game time is set per stock elsewhere.
--
-- Units: degrees C, W, J/K, L/h, m2, met (58.2 W/m2), clo (0.155 m2 K/W).

local M = {}

local MET = 58.2              -- W/m2 per met
local SBC = 5.6697e-8         -- Stefan-Boltzmann constant
local CB = 1.163              -- heat carried by blood, W/K per L/h (1 kcal/(L K))
local LATENT = 0.68           -- latent heat of sweat, W h per g
local T_CORE_N = 36.8         -- set points (Gagge et al. 1986)
local T_SKIN_N = 33.7
local BLOOD_N = 6.3           -- Gagge's skin blood flow, L/(m2 h): neutral,
local BLOOD_MIN = 0.5         -- minimum and maximum
local BLOOD_MAX = 90

-- Survival values. Each gives its source or says it is a game choice.
local S = {
  -- Convective coefficient in still water, W/(m2 K): 43-54 for nude subjects
  -- (Boutelier et al. 1977, J. Appl. Physiol., abstract).
  h_water = 50,
  -- Insulation lost by soaked clothing: about 80% (wet robe and jacket on a
  -- thermal manikin, Int. J. Clothing Sci. Technol. 2017); a partly wet mid
  -- layer lost 9-16% (Broede et al. 2008). Linear in wetness: game choice.
  wet_loss = 0.8,
  -- Under water, clothing is filled with water that moves through it, so it
  -- keeps less insulation than wet clothing in air. Game choice: the share it
  -- keeps, set so that water is clearly worse than wind on soaked clothes and
  -- core cooling stays near the laboratory figure (tools/validate_body.py).
  imm_keep = 0.15,  -- chosen from 0.2, 0.15, 0.1, 0.05: the one value that met all checks
  -- Peak shivering 4.9 +- 0.8 times resting metabolism (Eyolfson et al. 2001);
  -- the cap is on shivering above a resting 1 met.
  shiver_max_met = 4.9 - 1,
  -- Shivering stops in stage II hypothermia, core 32-28 C (Swiss staging,
  -- Durrer et al. 2003); the fade over 33-32 C is a game choice.
  shiver_fade_hi = 33, shiver_fade_lo = 32,
  -- Ground contact. Game choices, to be sourced: clothing under the body keeps
  -- 10% of its insulation; contact resistance of bare ground 0.05 m2 K/W.
  clo_compressed = 0.1,
  r_ground = 0.05,
  -- End points, the only two the game needs (user, 2026-11-27). Limbs fail
  -- below a muscle temperature of 28 C, the minimum for hand function (Heus,
  -- Daanen and Havenith 1995, Applied Ergonomics 26). Blackout at a core of
  -- 30 C, the end point of survival models (Tikuisis 1995); consciousness is
  -- lost below 28 C in the Swiss staging.
  limb_muscle = 28,
  blackout_core = 30,
  -- Too hot, by core temperature. Heatstroke, "the breakdown of the body's heat
  -- regulatory system (body temperature more than 40.5 degrees C ...)", brings
  -- "unconsciousness or delirium" (FM 3-05.70, 2002, 4-106); heat exhaustion comes
  -- below 40 C (Oxford Handbook of Emergency Medicine, 4th ed., 2012, p. 264): from
  -- 39.5 here, and the first sign from 38.5, above the 36-38 C the body normally keeps
  -- (same page; both game choices).
  hot = {38.5, 39.5, 40.5},
  -- Longest step, minutes.
  max_step = 1.0,
}
M.S = S

local P   -- segment parameters, set by M.setup(params)

function M.setup(params)
  P = params
  P.area = P.area_core + P.area_limbs
  M.P = P
  M._neutral = nil
  return M
end

function M.p_sat_torr(t)
  return math.exp(18.6686 - 4030.183 / (t + 235.0))
end

-- Hypothermia stage from core temperature (Swiss staging, Durrer et al. 2003).
function M.stage(t_core)
  if t_core >= 35 then return 0 elseif t_core >= 32 then return 1
  elseif t_core >= 28 then return 2 elseif t_core >= 24 then return 3 end
  return 4
end

-- Too hot: 0 no, 1 overheating, 2 heat exhaustion, 3 heatstroke.
function M.hot(t_core)
  local n = 0
  for i, t in ipairs(S.hot) do
    if t_core >= t then n = i end
  end
  return n
end

local function clamp(x, lo, hi)
  if x < lo then return lo elseif x > hi then return hi end
  return x
end

-- The environment as seen by one segment.
local function segment_env(env, seg)
  local clo = env["clo_" .. seg] or env.clo or 0
  local imm = clamp(env["imm_" .. seg] or 0, 0, 1)
  local gnd = clamp(env["ground_" .. seg] or 0, 0, 1 - imm)
  return { clo = clo, imm = imm, gnd = gnd, air = 1 - imm - gnd,
           area = (seg == "core") and P.area_core or P.area_limbs }
end

-- Heat leaving one segment's skin at skin temperature t, W, with its parts.
-- c holds what is common to both segments (air, sweat demand).
local function skin_out(t, g, env, c)
  local wet = c.wet
  local conv, rad, ewet, esk, water, ground, radiant, g_rad = 0, 0, 0, 0, 0, 0, 0, 0
  if g.air > 0 then
    local r_cl = 0.155 * g.clo * (1 - S.wet_loss * wet)
    local f_a = 1.0 + 0.15 * g.clo
    local h_c = c.h_c
    local function e_cloth(tc)
      if wet <= 0 or r_cl <= 0 then return 0 end
      return wet * c.lr * f_a * h_c * math.max(M.p_sat_torr(tc) - c.vp, 0)
    end
    -- Clothing surface temperature: heat through the clothing equals what
    -- leaves its surface by convection, radiation and evaporation.
    local t_cl, h_r, r_a, t_op = t, 4.7, 0, 0
    for _ = 1, 100 do
      h_r = 4.0 * 0.95 * SBC * ((t_cl + env.tr) / 2.0 + 273.15) ^ 3.0 * c.rad_frac
      local h_t = h_r + h_c
      r_a = 1.0 / (f_a * h_t)
      t_op = (h_r * env.tr + h_c * env.tdb) / h_t
      local new = (r_a * t + r_cl * t_op - r_a * r_cl * e_cloth(t_cl)) / (r_a + r_cl)
      local done = math.abs(new - t_cl) < 1e-4
      t_cl = new
      if done then break end
    end
    ewet = e_cloth(t_cl)
    conv = f_a * h_c * (t_cl - env.tdb)
    rad = f_a * h_r * (t_cl - env.tr)
    radiant = f_a * h_r * (env.tr - env.tdb)  -- of rad: what a fire adds (or the sky takes), against the air's own
    g_rad = f_a * h_r
    -- Sweat and skin diffusion through the clothing (Gagge et al. 1986).
    local i_cl = (g.clo > 0) and 0.45 or 1.0
    local r_ea = 1.0 / (c.lr * f_a * h_c)
    local r_ecl = r_cl / (c.lr * i_cl)
    local e_max = (M.p_sat_torr(t) - c.vp) / (r_ea + r_ecl)
    if e_max > 0 then
      local w_max = (g.clo > 0) and 0.59 * c.v ^ -0.08 or 0.38 * c.v ^ -0.29
      local w = 0.06 + 0.94 * c.e_rsw / e_max
      if w > w_max then w = w_max end
      if g.clo == 0 and wet > w then w = math.min(wet, 1) end  -- rain on bare skin
      esk = w * e_max
    end
    local A = g.area * g.air
    conv, rad, ewet, esk, radiant, g_rad = conv * A, rad * A, ewet * A, esk * A, radiant * A, g_rad * A
  end
  if g.imm > 0 then
    water = (t - env.t_water) / (0.155 * g.clo * S.imm_keep + 1 / S.h_water)
            * g.area * g.imm
  end
  if g.gnd > 0 then
    ground = (t - env.t_ground)
             / (0.155 * g.clo * S.clo_compressed + (env.r_bed or 0) + S.r_ground)
             * g.area * g.gnd
  end
  return conv + rad + ewet + esk + water + ground,
         { conv = conv, rad = rad, wet = ewet, sweat = esk, water = water, ground = ground,
           radiant = radiant, g_rad = g_rad }
end

-- Solve a skin temperature: heat in from the body equals heat out to the world.
-- inflow(t) falls as t rises and skin_out rises, so bisection is safe.
local function solve_skin(g, env, c, inflow, lo, hi)
  for _ = 1, 50 do
    local mid = 0.5 * (lo + hi)
    if skin_out(mid, g, env, c) > inflow(mid) then hi = mid else lo = mid end
  end
  local t = 0.5 * (lo + hi)
  local _, parts = skin_out(t, g, env, c)
  return t, parts
end

function M.new_state(t_core, t_limbs)
  return { t_core = t_core or T_CORE_N, t_limbs = t_limbs or 35.0,
           t_skin_core = 34.0, t_skin_limbs = 32.5 }
end

-- One substep of h minutes. See M.step for env.
local function substep(s, env, h)
  local A = P.area
  local wet = clamp(env.wet or 0, 0, 1)
  local v = math.max(env.v, 0.1)
  local met = env.met

  -- A fever raises the core's set point (illness.lua): the body warms itself to it.
  local set_core = T_CORE_N + (env.fever or 0)
  local c_warm = math.max(s.t_core - set_core, 0)
  local c_cold = math.max(set_core - s.t_core, 0)

  -- Heat production: basal by segment (JOS-3), the rest of the activity
  -- distributed as JOS-3 distributes work, shivering as JOS-3 distributes it.
  local m_act = met * MET * A
  local basal = P.bmr_core + P.bmr_limbs
  local work = math.max(m_act - basal, 0)
  local scale = math.min(m_act / basal, 1)

  -- What both skins share.
  local vp = env.rh * M.p_sat_torr(env.tdb) / 100
  local h_c = math.max(3.0, 8.600001 * v ^ 0.53)
  if met > 0.85 then h_c = math.max(h_c, 5.66 * (met - 0.85) ^ 0.39) end
  local c = { wet = wet, vp = vp, lr = 2.2, h_c = h_c, v = v,
              e_rsw = 0, rad_frac = 0.73 }

  local gc, gl = segment_env(env, "core"), segment_env(env, "limbs")
  local lo = math.min(env.tdb, env.tr, env.t_water or 99, env.t_ground or 99) - 20
  local hi = math.max(s.t_core, s.t_limbs) + 1
  local tc, tl = s.t_core, s.t_limbs

  -- The control laws acting on a mean skin temperature t_sk, and the skins they
  -- lead to.
  local function solve(t_sk)
    local r = {}
    local warm_sk = math.max(t_sk - T_SKIN_N, 0)
    local colds = math.max(T_SKIN_N - t_sk, 0)
    -- Gagge's regulated body temperature, with his neutral weighting.
    local warm_b = math.max(0.1 * t_sk + 0.9 * tc
                            - (0.1 * T_SKIN_N + 0.9 * set_core), 0)
    -- Skin blood flow (Gagge's law and his neutral flow, which belong together:
    -- JOS-3's basal flows go with JOS-3's own set points, not Gagge's), L/h.
    local bl = clamp((BLOOD_N + 120 * c_warm) / (1 + 0.5 * colds), BLOOD_MIN, BLOOD_MAX)
    r.fsk_core, r.fsk_limbs = bl * P.area_core, bl * P.area_limbs
    local shiver = 19.4 * colds * c_cold * A
    shiver = math.min(shiver, S.shiver_max_met * MET * A * (env.shiver_cap or 1))
    r.shiver = shiver * clamp((tc - S.shiver_fade_lo)
                              / (S.shiver_fade_hi - S.shiver_fade_lo), 0, 1)
    -- Muscle heat in the core segment (work and shivering) is made outside the
    -- deep core: a share beta_core flows out to the skin, the rest into the core
    -- (derived from JOS-3's layer conductances, see params.lua).
    r.q_muscle = work * P.work_core + r.shiver * P.shiver_core
    -- Sweat demand (Gagge), W per m2 of skin.
    c.e_rsw = LATENT * math.min(170 * warm_b * math.exp(warm_sk / 10.7), 500)
    local k_c, q_m = P.k_core + CB * r.fsk_core, P.beta_core * r.q_muscle
    r.t_skc, r.parts_c = solve_skin(gc, env, c,
        function(t) return k_c * (tc - t) + q_m end, lo, hi + 10)
    local f_l = r.fsk_limbs
    r.t_skl, r.parts_l = solve_skin(gl, env, c,
        function(t) return P.k_limbs * (tl - t) + CB * f_l * (tc - t) end, lo, hi)
    r.t_sk = (P.area_core * r.t_skc + P.area_limbs * r.t_skl) / A
    return r
  end
  -- The skins store no heat, so the controls and the skins must agree: find the
  -- mean skin temperature that the control laws, acting on it, lead to. (Taking
  -- the controls from the last step's skins, as until 2026-12-04, made shivering
  -- flip between two values from step to step wherever the loop's gain exceeds
  -- one.) Sensed colder, the body shivers and the skin warms, so the skin it
  -- leads to falls as the sensed one rises, and the root is bracketed: found by
  -- regula falsi in its Illinois form, to a thousandth of a degree.
  local a, b = lo, hi + 10
  local fa, fb = solve(a).t_sk - a, solve(b).t_sk - b
  local side = 0
  local r
  for _ = 1, 60 do
    local x = (a * fb - b * fa) / (fb - fa)
    r = solve(x)
    local fx = r.t_sk - x
    if math.abs(fx) < 1e-3 or b - a < 1e-3 then break end
    if (fx > 0) == (fa > 0) then
      a, fa = x, fx
      if side == -1 then fb = fb / 2 end
      side = -1
    else
      b, fb = x, fx
      if side == 1 then fa = fa / 2 end
      side = 1
    end
  end
  local shiver, q_muscle, fsk_core, fsk_limbs = r.shiver, r.q_muscle, r.fsk_core, r.fsk_limbs
  local t_skc, parts_c, t_skl, parts_l = r.t_skc, r.parts_c, r.t_skl, r.parts_l
  local m_core = P.bmr_core * scale + (1 - P.beta_core) * q_muscle
  local m_limbs = P.bmr_limbs * scale + work * P.work_limbs + shiver * P.shiver_limbs
  local m_total = P.bmr_core * scale + q_muscle + m_limbs

  -- Blood flow to limb tissue rises 1 L/h per 1.163 W of extra muscle heat (JOS-3).
  local k_cl = CB * P.flow_limbs + (work * P.work_limbs + shiver * P.shiver_limbs)

  -- Breath (Gagge's formulas, on all heat production), from the core.
  local q_res = 0.0023 * (m_total / A) * (44.0 - vp) * A
  local c_res = 0.0014 * (m_total / A) * (34.0 - env.tdb) * A

  -- The two nodes.
  local to_skin_c = (P.k_core + CB * fsk_core) * (tc - t_skc)
  local core_to_limb_skin = CB * fsk_limbs * (tc - t_skl)
  local limb_to_skin = P.k_limbs * (tl - t_skl)
  local core_to_limbs = k_cl * (tc - tl)
  -- (Breath is taken from the core node, so m_core here excludes the muscle heat
  -- that went straight to the skin.)
  local d_core = m_core - q_res - c_res - to_skin_c - core_to_limb_skin - core_to_limbs
  local d_limbs = m_limbs + core_to_limbs - limb_to_skin
  local dt = 60 * h
  s.t_core = tc + d_core * dt / P.cap_core
  s.t_limbs = tl + d_limbs * dt / P.cap_limbs
  s.t_skin_core, s.t_skin_limbs = t_skc, t_skl

  local function sum(k) return parts_c[k] + parts_l[k] end
  local sweat = sum("sweat")
  return {
    t_core = s.t_core, t_limbs = s.t_limbs,
    t_skin_core = t_skc, t_skin_limbs = t_skl,
    t_skin = (P.area_core * t_skc + P.area_limbs * t_skl) / A,
    stage = M.stage(s.t_core),
    -- end points
    limbs_fail = s.t_limbs < S.limb_muscle,
    blackout = s.t_core < S.blackout_core,
    hot = M.hot(s.t_core),
    -- heat leaving, by cause, W
    q_conv = sum("conv"), q_rad = sum("rad"), q_wet = sum("wet"),
    q_water = sum("water"), q_ground = sum("ground"), e_skin = sweat,
    q_resp = q_res + c_res,
    -- heat from radiant sources (a fire) above the air's temperature, taken in
    -- at the clothing's surface, W, less what a sky colder than the air takes;
    -- q_rad is net of it. g_radiant, W/K: how q_radiant grows with the mean radiant
    -- temperature, to split it by source.
    q_radiant = sum("radiant"), g_radiant = sum("g_rad"),
    -- heat made, W
    metabolic = m_total - shiver, shivering = shiver,
    -- net change of heat stored, W
    storage = d_core + d_limbs,
    -- check: heat made minus heat lost minus storage (should be ~0), W
    balance = m_total - (sum("conv") + sum("rad") + sum("wet") + sum("water")
              + sum("ground") + sweat + q_res + c_res) - (d_core + d_limbs),
    -- water lost by the body (sweat, skin diffusion, breath), g/h
    water_loss = (sweat + q_res) / LATENT,
    -- water leaving wet clothing, g/h
    cloth_dry = sum("wet") / LATENT,
    -- energy spent, kcal/h (1 W = 0.8598 kcal/h)
    kcal = m_total * 0.8598,
  }
end

-- Advance the body `dt` minutes of body time (default 1) in the environment:
--   tdb  air temperature, C          tr   mean radiant temperature, C
--   v    air speed, m/s              rh   relative humidity, %
--   met  activity, met
--   clo, or clo_core and clo_limbs   dry clothing insulation, clo
--   wet                              wetness of clothing (or bare skin), 0-1
--   imm_core, imm_limbs              fraction of each segment's skin in water
--   t_water                          water temperature, C
--   ground_core, ground_limbs        fraction of each segment's skin on the ground
--   t_ground, r_bed                  ground temperature, C; bedding, m2 K/W
--   shiver_cap                       share of the shivering limit left, 0-1 (default 1)
--   fever                            C added to the core's set point (default 0)
-- Returns the state (updated in place) and the last substep's results.
function M.step(s, env, dt)
  dt = dt or 1
  local n = math.max(1, math.ceil(dt / S.max_step - 1e-9))
  local out
  for _ = 1, n do out = substep(s, env, dt / n) end
  return s, out
end

-- A body at rest in a comfortable room for 12 hours: the starting state.
M.REFERENCE = { tdb = 22, tr = 22, v = 0.1, rh = 50, met = 1.0, clo = 1.0 }
function M.neutral_state()
  if not M._neutral then
    local s = M.new_state()
    for _ = 1, 12 * 60 do M.step(s, M.REFERENCE) end
    M._neutral = s
  end
  local n = M._neutral
  return { t_core = n.t_core, t_limbs = n.t_limbs,
           t_skin_core = n.t_skin_core, t_skin_limbs = n.t_skin_limbs }
end

return M
