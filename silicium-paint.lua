-- silicium-paint.lua -- the watercolour atom and bond.
-- Copyright (c) 2026 Arnulf J. Snedker-Nielsen. MIT License.
--
-- An atom is a sphere lit from the upper left: a wash with a slightly uneven edge, the
-- lower right darkened in two multiplied glazes, a little granulation, the highlight left
-- as paper, and the paint pooled darker along the shadow side of the edge. A bond is a
-- cylinder: a ribbon washed in each atom's color for its half, a shadow glaze along the
-- side away from the light and a pale streak on the lit side. Both take `depth` in [0, 1]
-- (0 nearest): far things are lifted toward the paper and drawn with less detail.
-- Sizes are in the local unit (the caller's transform); detail is chosen by the size on
-- the page (ink.unit()).

local ink = require("silicium-ink")

local M = {}
M.version = "0.1.0"

local sqrt, sin, cos, pi, max, min = math.sqrt, math.sin, math.cos, math.pi, math.max, math.min

-- per element: its color, the window of its ramp the sphere spans (lo: core shadow, hi:
-- the lit side) and the drawn radius relative to silicon's
M.ELEMENTS = {
  Si = { rgb = { 0.97, 0.60, 0.26 }, lo = 0.54, hi = 0.97, r = 1.00 },   -- a weak orange
  C  = { rgb = { 0.22, 0.24, 0.30 }, lo = 0.02, hi = 0.50, r = 0.80 },   -- dark
  O  = { rgb = { 0.45, 0.80, 0.88 }, lo = 0.50, hi = 0.96, r = 0.80 },   -- a pale cyan
  H  = { rgb = { 0.80, 0.79, 0.76 }, lo = 0.66, hi = 0.98, r = 0.50 },   -- pale
}
-- bonds: one neutral gray, paler than the atoms (the user, 2026-11-11)
M.BOND = { rgb = { 0.5, 0.5, 0.5 }, lo = 0.50, hi = 0.97 }

local function ramped(E)
  if not E.ramp then E.ramp = ink.make_ramp(E.rgb[1], E.rgb[2], E.rgb[3]) end
  return E
end
local function element(name)
  return ramped(M.ELEMENTS[name] or error("silicium: unknown element " .. tostring(name), 0))
end

-- the lift that fades a thing at `depth` toward the paper (faster than linear early on:
-- the user, 2026-11-11, wanted depth to fade a little faster than the first pass)
function M.fade(depth) return 0.9 * max(0, min(1, depth or 0)) ^ 0.85 end

-- paint fn(tone) with the element's ramp and the depth's lift; tone(f) runs from the core
-- shadow (f = 0) to the lit side (f = 1) of the element's window
local function with(E, depth, fn)
  local oldr = ink.use_ramp(E.ramp)
  local oldl = ink.set_lift(M.fade(depth))
  fn(function(f) return ink.tone(E.lo + (E.hi - E.lo) * f) end)
  ink.set_lift(oldl)
  ink.use_ramp(oldr)
end

-- level of detail from a radius on the page (cm) and the depth
local function lod(rcm, depth)
  local k = rcm * (1 - 0.6 * (depth or 0))
  if k > 0.32 then return 2 elseif k > 0.11 then return 1 end
  return 0
end

-- points round an arc of the circle (x, y, r) from angle a0 to a1 (degrees)
local function arc(x, y, r, a0, a1, n)
  local out = {}
  for i = 0, n do
    local a = (a0 + (a1 - a0) * i / n) * pi / 180
    out[#out + 1] = { x + r * cos(a), y + r * sin(a) }
  end
  return out
end

-- a brush stroke along a cubic, tapering from w0 to w1 (florilegium's streak)
local function streak(x0, y0, x1, y1, x2, y2, x3, y3, w0, w1, c, op, mult)
  ink.taper(x0, y0, x1, y1, x2, y2, x3, y3, w0, w1)
  ink.fill(c, op, mult)
end

-- the sphere is built as florilegium builds a petal: many weak glazes rather than a few
-- strong ones, so every edge between light and shadow is soft and a little uneven
function M.atom(rng, name, x, y, r, depth)
  local E = element(name)
  local L = lod(r * ink.unit(), depth)
  local rcm = r * ink.unit()
  with(E, depth, function(tone)
    local wave = ink.fbm1(rng, 3)
    local ph = rng.range(0, 50)
    local edge = {}
    local n = ({ 10, 14, 28 })[L + 1]
    for i = 0, n - 1 do
      local a = 2 * pi * i / n
      local k = 1 + (L == 0 and 0.012 or 0.03) * wave(ph + 3 * a / pi)
      edge[#edge + 1] = { x + r * k * cos(a), y + r * k * sin(a) }
    end
    ink.smooth(edge, true)
    ink.clip()
      -- the wash, a little lighter toward the light
      ink.flood(tone(0.74), x - 1.2 * r, y - 1.2 * r, x + 1.2 * r, y + 1.2 * r)
      -- the shadow: glazes stepping toward the lower right, each weak, edges rough
      local ng = ({ 2, 4, 8 })[L + 1]
      for k = 1, ng do
        local f = k / ng
        local off = (0.10 + 0.95 * f) * r
        local R = (1.12 - 0.42 * f) * r
        ink.smooth(ink.blob(rng, x + off * 0.72 + rng.sym(0.05 * r), y - off * 0.70 + rng.sym(0.05 * r), R, R * rng.range(0.92, 1.05), 0.10, L == 2 and 11 or 8), true)
        ink.fill(tone(0.30 - 0.18 * f), ({ 0.36, 0.22, 0.17 })[L + 1], true)
      end
      if L >= 1 then
        -- granulation: pigment settled in the paper, some darker, some paler
        for _ = 1, L == 2 and 16 or 3 do
          local a, d = rng.range(0, 2 * pi), r * sqrt(rng.u()) * 0.95
          local s = r * rng.range(0.05, 0.16)
          ink.smooth(ink.blob(rng, x + d * cos(a), y + d * sin(a), s, s * rng.range(0.5, 1), 0.35, 7), true)
          ink.fill(tone(rng.range(0.15, 0.55)), rng.range(0.08, 0.16), true)
        end
        -- brush strokes following the curve of the sphere on its shadow side
        for _ = 1, L == 2 and 3 or 1 do
          local a0 = rng.range(-150, -20) * pi / 180
          local sweep = rng.range(40, 80) * pi / 180
          local rr = r * rng.range(0.55, 0.92)
          local function p(t) local a = a0 + sweep * t return x + rr * cos(a), y + rr * sin(a) end
          local x0, y0 = p(0) local x1, y1 = p(1 / 3) local x2, y2 = p(2 / 3) local x3, y3 = p(1)
          streak(x0, y0, x1, y1, x2, y2, x3, y3, r * rng.range(0.06, 0.12), r * 0.015, tone(0.15), rng.range(0.07, 0.13), true)
        end
      end
      -- the light: paper lifted out in soft layers, no hard glint
      local nl = ({ 2, 3, 7 })[L + 1]
      for k = 1, nl do
        local f = k / nl
        local R = r * (0.62 - 0.46 * f)
        ink.smooth(ink.blob(rng, x - (0.22 + 0.16 * f) * r, y + (0.24 + 0.17 * f) * r, R, R * 0.88, 0.22, L == 2 and 9 or 7), true)
        ink.fill(ink.paper, ({ 0.3, 0.2, 0.16 })[L + 1])
      end
      if L == 2 then
        -- a streak or two lifted with a damp brush across the light
        for _ = 1, rng.int(1, 2) do
          local a0 = rng.range(105, 150) * pi / 180
          local rr = r * rng.range(0.42, 0.7)
          local function p(t) local a = a0 + rng.range(0.5, 0.7) * t return x + rr * cos(a), y + rr * sin(a) end
          local x0, y0 = p(0) local x1, y1 = p(1 / 3) local x2, y2 = p(2 / 3) local x3, y3 = p(1)
          streak(x0, y0, x1, y1, x2, y2, x3, y3, r * 0.06, r * 0.01, ink.white, rng.range(0.35, 0.6))
        end
      end
      -- pooling: the edge restroked wide and soft, only its inner half shows; heavier in the shadow
      ink.smooth(edge, true)
      ink.stroke(tone(0.08), max(0.15, 2.4 * rcm), 0.28, true)
      if L >= 1 then
        local a0 = 70 + rng.sym(15)
        local a1 = -170 + rng.sym(15)
        ink.poly(ink.ribbon(arc(x, y, r, a0, a1, 28), function(u) return 0.16 * r * sin(pi * u) ^ 0.7 end), true)
        ink.fill(tone(0.05), 0.22, true)
      end
    ink.unclip()
  end)
end

-- half a bond: from (xa, ya), the atom's end, to (xb, yb), past the middle. Every stroke
-- is one tapered cubic (ink.taper: two Béziers), bowed a hair so no two are ruler-straight
local function half(rng, E, depth, xa, ya, xb, yb, w, nx, ny, L)
  with(E, depth, function(tone)
    local b1, b2 = rng.sym(0.06 * w), rng.sym(0.06 * w)
    local function along(off, w0, w1)
      local ox, oy = nx * off, ny * off
      ink.taper(xa + ox, ya + oy,
        xa + (xb - xa) / 3 + ox + nx * b1, ya + (yb - ya) / 3 + oy + ny * b1,
        xa + 2 * (xb - xa) / 3 + ox + nx * b2, ya + 2 * (yb - ya) / 3 + oy + ny * b2,
        xb + ox, yb + oy, w0, w1 or w0)
    end
    local k = w * rng.range(0.95, 1.05)
    along(0, k)
    ink.fill(tone(0.70), 0.92, true)
    -- the shadow side in weak glazes, the light side lifted
    for j = 1, L >= 1 and 2 or 1 do
      along((0.14 + 0.08 * j) * w, (0.7 - 0.2 * j) * w)
      ink.fill(tone(0.30 - 0.08 * j), L >= 1 and 0.24 or 0.35, true)
    end
    if L >= 1 then
      along(-0.22 * w, 0.2 * w, 0.06 * w)
      ink.fill(ink.paper, 0.35)
      -- pooled edges
      along(0, k)
      ink.stroke(tone(0.1), max(0.1, 0.9 * w * ink.unit()), 0.22, true)
    end
  end)
end

-- the half of a bond that belongs to atom a (x0, y0), toward atom b (x1, y1): w wide, in
-- the bonds' gray, reaching just past the middle to meet b's half. A scene paints each
-- half just before its own atom (with that atom's depth), so the atom covers its root.
function M.halfbond(rng, x0, y0, x1, y1, w, da)
  local dx, dy = x1 - x0, y1 - y0
  local len = sqrt(dx * dx + dy * dy)
  if len < 1e-9 then return end
  local nx, ny = -dy / len, dx / len
  if nx * 0.7 - ny * 0.7 < 0 then nx, ny = -nx, -ny end   -- n points to the shadow (lower right)
  local L = lod(w * ink.unit() * 1.6, da)
  half(rng, ramped(M.BOND), da, x0, y0, x0 + dx * 0.51, y0 + dy * 0.51, w, nx, ny, L)
end

-- a whole bond, both halves
function M.bond(rng, x0, y0, x1, y1, w, da, db)
  M.halfbond(rng, x0, y0, x1, y1, w, da)
  M.halfbond(rng, x1, y1, x0, y0, w, db)
end

return M
