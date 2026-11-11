-- silicium-scene.lua -- a lattice seen by a camera, painted far to near.
-- Copyright (c) 2026 Arnulf J. Snedker-Nielsen. MIT License.
--
-- Painter's algorithm: every atom and every half bond is an item keyed by its depth; a
-- half bond takes its own atom's depth, a hair farther, so it is painted just before the
-- atom and the atom covers its root, while it still passes in front of anything farther.
-- Each item draws from a stream of its own (the seed and the atom's number), so adding or
-- removing one thing never changes how another is painted.

local ink = require("silicium-ink")
local paint = require("silicium-paint")
local lattice = require("silicium-lattice")

local M = {}
M.version = "0.1.0"

-- o: seed, rsi (Å, the drawn radius of silicon, 0.6), bondw (a bond's width as a fraction
-- of rsi, 0.32), near/far (Å of depth mapped to fade 0 and 1; by default the scene's own
-- nearest and farthest atoms), cull(sx, sy, r) -> false to leave an atom out, fade[n] (an
-- atom's extra fade, added to its depth's), dangling ({n, x, y, z}: a half bond from atom n
-- toward a point where its neighbor was, ending loose)
function M.draw(L, cam, o)
  o = o or {}
  local seed = o.seed or 1
  local rsi, bondw = o.rsi or 0.6, o.bondw or 0.32
  local P = {}
  local dmin, dmax = math.huge, -math.huge
  for n, a in ipairs(L.atoms) do
    if not a.gone then
      local sx, sy, d, f = cam.project(a.x, a.y, a.z)
      local r = rsi * paint.ELEMENTS[a.el].r * cam.scale * f
      if not o.cull or o.cull(sx, sy, r) then
        P[n] = { sx = sx, sy = sy, d = d, f = f, r = r }
        if d < dmin then dmin = d end
        if d > dmax then dmax = d end
      end
    end
  end
  -- an atom almost wholly behind a nearer one is left out (what would show of it, a sliver
  -- under the nearer one's pooled rim, is not worth its bytes); its half bonds still draw
  do
    local order = {}
    for n in pairs(P) do order[#order + 1] = n end
    table.sort(order, function(a, b) if P[a].d ~= P[b].d then return P[a].d < P[b].d end return a < b end)
    local G, cell = {}, 0
    for _, n in ipairs(order) do cell = math.max(cell, 2 * P[n].r) end
    cell = math.max(cell, 1e-6)
    for _, n in ipairs(order) do
      local p = P[n]
      local gx, gy = math.floor(p.sx / cell), math.floor(p.sy / cell)
      for u = gx - 1, gx + 1 do
        for v = gy - 1, gy + 1 do
          for _, m in ipairs(G[u .. "," .. v] or {}) do
            local q = P[m]
            if math.sqrt((p.sx - q.sx) ^ 2 + (p.sy - q.sy) ^ 2) + 0.8 * p.r <= q.r then p.hidden = true end
          end
        end
      end
      if not p.hidden then
        local key = gx .. "," .. gy
        G[key] = G[key] or {}
        table.insert(G[key], n)
      end
    end
  end
  local near, far = o.near or dmin, o.far or dmax
  local extra = o.fade or {}
  -- the fade: from o.base[n] when given (a slab fades by its own layers, not by the camera's
  -- depth, which a tilted camera turns into a gradient down the page), else from the depth
  local function depthof(n)
    local d = o.base and o.base[n] or (P[n].d - near) / math.max(1e-9, far - near)
    return math.max(0, math.min(1, d + (extra[n] or 0)))
  end
  local items = {}
  local hidden = 0
  for n, p in pairs(P) do
    if p.hidden then hidden = hidden + 1 else items[#items + 1] = { d = p.d, n = n, kind = 0 } end
  end
  for _, b in ipairs(lattice.bonds(L)) do
    local a, c = b[1], b[2]
    if P[a] and P[c] then
      items[#items + 1] = { d = P[a].d + 1e-6, n = a, to = c, kind = 1, tx = P[c].sx, ty = P[c].sy }
      items[#items + 1] = { d = P[c].d + 1e-6, n = c, to = a, kind = 1, tx = P[a].sx, ty = P[a].sy }
    end
  end
  for k, dg in ipairs(o.dangling or {}) do
    if P[dg[1]] then
      local tx, ty = cam.project(dg[2], dg[3], dg[4])
      items[#items + 1] = { d = P[dg[1]].d + 1e-6, n = dg[1], to = -k, kind = 1, tx = tx, ty = ty }
    end
  end
  -- far first; ties broken by atom, then bond partner, so the order never depends on pairs()
  table.sort(items, function(u, v)
    if u.d ~= v.d then return u.d > v.d end
    if u.n ~= v.n then return u.n < v.n end
    if u.kind ~= v.kind then return u.kind > v.kind end
    return (u.to or 0) < (v.to or 0)
  end)
  local stats = { atoms = 0, halfbonds = 0, hidden = hidden }
  for _, it in ipairs(items) do
    local p = P[it.n]
    if it.kind == 0 then
      paint.atom(ink.rng(seed * 7919 + it.n * 31), L.atoms[it.n].el, p.sx, p.sy, p.r, depthof(it.n))
      stats.atoms = stats.atoms + 1
    else
      paint.halfbond(ink.rng(seed * 7919 + it.n * 31 + it.to * 7 + 3), p.sx, p.sy, it.tx, it.ty, bondw * rsi * cam.scale * p.f, depthof(it.n))
      stats.halfbonds = stats.halfbonds + 1
    end
  end
  return stats
end

return M
