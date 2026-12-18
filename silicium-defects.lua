-- silicium-defects.lua -- colour centres, put into the lattice.
-- Copyright (c) 2026 Arnulf J. Snedker-Nielsen. MIT License.
--
-- Each defect is written once around a host site on sublattice A, in the frame where the
-- host's neighbors are n1 = q(1,1,1), n2 = q(1,-1,-1), n3 = q(-1,1,-1), n4 = q(-1,-1,1)
-- (q = a/4), and turned into place by one of the 24 operations of Td (lattice.TD), inverted
-- on a B site (lattice.apply). Geometry is idealized (the user, 2026-11-11: it need not be
-- scientifically precise, but follows the literature; see CLAUDE.md for the references):
-- bond lengths are round numbers near the relaxed ones, and only the first neighbors move.
--
-- A kind: atoms(op, sub) lists the defect's own atoms {el, v (Å from the host site)} (the
-- placement scores an orientation by how far apart they fall on the page); fits(L, host,
-- op) says whether the neighbors it needs are there; build(L, host, op) rewrites the
-- lattice and returns the indices of the atoms it added.

local lattice = require("silicium-lattice")

local M = {}
M.version = "0.1.0"

local Q = lattice.Q
local sqrt = math.sqrt
local N = { { 1, 1, 1 }, { 1, -1, -1 }, { -1, 1, -1 }, { -1, -1, 1 } }   -- n1..n4, in q

-- drawn bond lengths, Å
M.SIC = 1.95          -- Si-C of a substitutional carbon (Si-Si is 2.35)
M.CC = 1.38           -- the T centre's C-C pair
M.CH = 1.25           -- C-H, drawn a little longer than the real 1.09 so the H shows
M.SICI = 1.76         -- C-Si(i) in the G centre
M.CRING = 1.85        -- Si-C in the C centre's ring
M.SIO = 1.62          -- Si-O (the C centre's ring, the I centre's O_i)
M.OPUSH = 0.55        -- the I centre: how far the O_i pushes the far Si of its bond out

local function add(a, b) return { a[1] + b[1], a[2] + b[2], a[3] + b[3] } end
local function scale(v, k) return { v[1] * k, v[2] * k, v[3] * k } end
local function unit(v) local l = sqrt(v[1] ^ 2 + v[2] ^ 2 + v[3] ^ 2) return { v[1] / l, v[2] / l, v[3] / l } end

-- the host site's position (Å), and a local vector turned into place
local function site(L, host) local a = L.atoms[host] return { a.i * Q, a.j * Q, a.k * Q } end
local function turned(op, sub, v) return lattice.apply(op, v, sub) end
-- the atom on the host's neighbor site `k` (1..4 in the local frame), turned into place
local function neighbor(L, host, op, k)
  local a = L.atoms[host]
  local d = turned(op, a.sub, N[k])
  return lattice.find(L, a.i + d[1], a.j + d[2], a.k + d[3])
end
-- the atom on the site at host + v (v in q, local frame), turned into place
local function siteat(L, host, op, v)
  local a = L.atoms[host]
  local d = turned(op, a.sub, v)
  return lattice.find(L, a.i + d[1], a.j + d[2], a.k + d[3])
end
local function bonded(L, a, b) return a and b and L.adj[a] and L.adj[a][b] and true or false end
local function issi(L, n) return n and not L.atoms[n].gone and L.atoms[n].el == "Si" end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function sub3(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
-- move atom m along the line to point p until it is `dist` from it
local function pull(L, m, p, dist)
  local a = L.atoms[m]
  local v = { a.x - p[1], a.y - p[2], a.z - p[3] }
  local u = unit(v)
  a.x, a.y, a.z = p[1] + u[1] * dist, p[2] + u[2] * dist, p[3] + u[3] * dist
end
local function place(L, n, p) local a = L.atoms[n] a.x, a.y, a.z = p[1], p[2], p[3] end
-- the host is still silicon with all four neighbors present and still silicon (in a thin
-- slab a neighbor's own neighbors may lie outside it, which is fine: they are not drawn)
local function intact(L, host, op, ks)
  if L.atoms[host].el ~= "Si" or #lattice.neighbors(L, host) ~= 4 then return false end
  for _, k in ipairs(ks or { 1, 2, 3, 4 }) do
    local m = neighbor(L, host, op, k)
    if not m or L.atoms[m].el ~= "Si" then return false end
  end
  return true
end

M.KINDS = {}

-- a lone substitutional carbon: the host becomes C, its neighbors drawn in
M.KINDS.Cs = {
  label = "C_s",
  atoms = function() return { { "C", { 0, 0, 0 } } } end,
  fits = function(L, host, op) return intact(L, host, op) end,
  build = function(L, host, op)
    local p = site(L, host)
    L.atoms[host].el = "C"
    for k = 1, 4 do pull(L, neighbor(L, host, op, k), p, M.SIC) end
    return {}
  end,
}

-- the T centre, (C-C)_s-H: two carbons share the host site, split along z; Ca bonds n1 and
-- n4 (the +z side), Cb n2 and n3. The H sits on Ca, perpendicular to the plane of Ca's two
-- Si neighbors (the user, 2026-11-11), its bond a little shorter. Cb keeps three bonds (its
-- unpaired electron is the centre's spin). Which carbon holds the H, the split axis and the
-- side the H points to all come from the Td operation.
local T = {
  ca = { 0, 0, M.CC / 2 }, cb = { 0, 0, -M.CC / 2 },
  h = { M.CH / sqrt(2), -M.CH / sqrt(2), M.CC / 2 },   -- along (1,-1,0), normal to the n1-Ca-n4 plane
}
M.KINDS.T = {
  label = "T",
  atoms = function(op, sub)
    return { { "C", turned(op, sub, T.ca) }, { "C", turned(op, sub, T.cb) }, { "H", turned(op, sub, T.h) } }
  end,
  fits = function(L, host, op) return intact(L, host, op) end,
  build = function(L, host, op)
    local sub, p = L.atoms[host].sub, site(L, host)
    local n = {}
    for k = 1, 4 do n[k] = neighbor(L, host, op, k) end
    local ca, cb, h = add(p, turned(op, sub, T.ca)), add(p, turned(op, sub, T.cb)), add(p, turned(op, sub, T.h))
    L.atoms[host].el = "C"
    place(L, host, ca)
    local b = lattice.add_atom(L, "C", cb[1], cb[2], cb[3])
    local hh = lattice.add_atom(L, "H", h[1], h[2], h[3])
    lattice.remove_bond(L, host, n[2]) lattice.remove_bond(L, host, n[3])
    lattice.add_bond(L, b, n[2]) lattice.add_bond(L, b, n[3])
    lattice.add_bond(L, host, b) lattice.add_bond(L, host, hh)
    pull(L, n[1], ca, M.SIC) pull(L, n[4], ca, M.SIC)
    pull(L, n[2], cb, M.SIC - 0.05) pull(L, n[3], cb, M.SIC - 0.05)
    return { b, hh }
  end,
}

-- the G centre, B form (emitting), C_s-Si_i-C_s: the host and its neighbor n1 both become C,
-- pushed a little apart along their bond, and a Si interstitial sits in the bond between
-- them, buckled off the bond's centre along (1,1,-2) (Deák et al. 2023: "the two carbon
-- atoms are substitutional, with a buckled bond-centre silicon interstitial between them")
local G = {}
do
  local u, w = unit({ 1, 1, 1 }), unit({ 1, 1, -2 })
  local half = Q * sqrt(3) / 2 + 0.2                    -- each C 0.2 Å further from the centre
  local mid = scale({ 1, 1, 1 }, Q / 2)
  G.c1 = scale(u, -0.2)
  G.c2 = add(scale({ 1, 1, 1 }, Q), scale(u, 0.2))
  G.si = add(mid, scale(w, sqrt(M.SICI ^ 2 - half ^ 2)))
end
M.KINDS.G = {
  label = "G",
  atoms = function(op, sub)
    return { { "C", turned(op, sub, G.c1) }, { "C", turned(op, sub, G.c2) }, { "Si", turned(op, sub, G.si) } }
  end,
  fits = function(L, host, op)
    if not intact(L, host, op) then return false end
    -- the partner keeps its other bonds: it needs at least two of them to read as in the lattice
    return #lattice.neighbors(L, neighbor(L, host, op, 1)) >= 3
  end,
  build = function(L, host, op)
    local sub, p = L.atoms[host].sub, site(L, host)
    local m = neighbor(L, host, op, 1)
    local c1, c2, si = add(p, turned(op, sub, G.c1)), add(p, turned(op, sub, G.c2)), add(p, turned(op, sub, G.si))
    local others1, others2 = {}, {}
    for _, k in ipairs(lattice.neighbors(L, host)) do if k ~= m then others1[#others1 + 1] = k end end
    for _, k in ipairs(lattice.neighbors(L, m)) do if k ~= host then others2[#others2 + 1] = k end end
    L.atoms[host].el, L.atoms[m].el = "C", "C"
    place(L, host, c1) place(L, m, c2)
    lattice.remove_bond(L, host, m)
    local s = lattice.add_atom(L, "Si", si[1], si[2], si[3])
    lattice.add_bond(L, host, s) lattice.add_bond(L, m, s)
    for _, k in ipairs(others1) do pull(L, k, c1, M.SIC) end
    for _, k in ipairs(others2) do pull(L, k, c2, M.SIC) end
    return { s }
  end,
}

-- the C centre, C_i-O_i (the user, 2026-11-11, with a render): two neighboring Si, A (the
-- host) and B (n1), lose their bond; a C and an O both bridge them, a four-membered ring
-- A-C-B-O, and each also bonds one more ordinary Si: the C a neighbor of B (X), the O a
-- neighbor of A (Y), whose bonds to B and A they take. A and B keep two lattice bonds each.
-- The ring lies in the (1-10) plane through A and B (`face`: its normal), C on the
-- (1,1,-2) side of the A-B bond, O on the other.
local CC = {}
do
  local mid = scale({ 1, 1, 1 }, Q / 2)
  local w = unit({ 1, 1, -2 })
  local half = Q * sqrt(3) / 2
  CC.b = scale({ 1, 1, 1 }, Q)
  CC.c = add(mid, scale(w, sqrt(M.CRING ^ 2 - half ^ 2)))
  CC.o = add(mid, scale(w, -sqrt(M.SIO ^ 2 - half ^ 2)))
  CC.x = { 2, 2, 0 }        -- q: B's neighbor on the carbon's side
  CC.y = { -1, -1, 1 }      -- q: A's neighbor (n4) on the oxygen's side
end
M.KINDS.C = {
  label = "C",
  face = { -1, 1, 0 },
  atoms = function(op, sub)
    return { { "Si", { 0, 0, 0 } }, { "Si", turned(op, sub, CC.b) }, { "C", turned(op, sub, CC.c) }, { "O", turned(op, sub, CC.o) } }
  end,
  fits = function(L, host, op)
    if not issi(L, host) then return false end
    local b, x, y = siteat(L, host, op, { 1, 1, 1 }), siteat(L, host, op, CC.x), siteat(L, host, op, CC.y)
    return issi(L, b) and issi(L, x) and issi(L, y) and bonded(L, host, b) and bonded(L, b, x) and bonded(L, host, y)
  end,
  build = function(L, host, op)
    local sub, p = L.atoms[host].sub, site(L, host)
    local b, x, y = siteat(L, host, op, { 1, 1, 1 }), siteat(L, host, op, CC.x), siteat(L, host, op, CC.y)
    local c, o = add(p, turned(op, sub, CC.c)), add(p, turned(op, sub, CC.o))
    lattice.remove_bond(L, host, b) lattice.remove_bond(L, b, x) lattice.remove_bond(L, host, y)
    local nc = lattice.add_atom(L, "C", c[1], c[2], c[3])
    local no = lattice.add_atom(L, "O", o[1], o[2], o[3])
    for _, m in ipairs({ host, b, x }) do lattice.add_bond(L, nc, m) end
    for _, m in ipairs({ host, b, y }) do lattice.add_bond(L, no, m) end
    pull(L, x, c, M.SIC) pull(L, y, o, M.SIO)
    return { nc, no }
  end,
}

-- the I centre: a T centre perturbed by an oxygen nearby (the user, 2026-11-11, with a
-- render): an O_i in the bond between the bare carbon's (Cb's) Si neighbor n2 (S1) and that
-- Si's neighbor S2 = q(0,-2,-2), on the side away from the H; S2 pushed out along the bond
-- by OPUSH so the Si-O-Si angle opens to ~130 degrees, the O bent off the bond toward
-- (2,-1,-1).
local IC = {}
do
  local s1, s2 = scale({ 1, -1, -1 }, Q), scale({ 0, -2, -2 }, Q)
  local d = unit(sub3(s2, s1))
  local s2p = add(s2, scale(d, M.OPUSH))
  local half = sqrt(dot(sub3(s2p, s1), sub3(s2p, s1))) / 2
  IC.s2 = { 0, -2, -2 }
  IC.w = unit({ 2, -1, -1 })
  IC.o = add(scale(add(s1, s2p), 0.5), scale(IC.w, sqrt(M.SIO ^ 2 - half ^ 2)))
end
M.KINDS.I = {
  label = "I",
  atoms = function(op, sub)
    local t = M.KINDS.T.atoms(op, sub)
    t[#t + 1] = { "O", turned(op, sub, IC.o) }
    return t
  end,
  fits = function(L, host, op)
    if not M.KINDS.T.fits(L, host, op) then return false end
    local s1, s2 = neighbor(L, host, op, 2), siteat(L, host, op, IC.s2)
    return issi(L, s2) and bonded(L, s1, s2)
  end,
  build = function(L, host, op)
    local sub = L.atoms[host].sub
    local s1, s2 = neighbor(L, host, op, 2), siteat(L, host, op, IC.s2)
    local added = M.KINDS.T.build(L, host, op)
    local a1, a2 = L.atoms[s1], L.atoms[s2]
    local d = unit({ a2.x - a1.x, a2.y - a1.y, a2.z - a1.z })
    a2.x, a2.y, a2.z = a2.x + d[1] * M.OPUSH, a2.y + d[2] * M.OPUSH, a2.z + d[3] * M.OPUSH
    local v = { a2.x - a1.x, a2.y - a1.y, a2.z - a1.z }
    local half = sqrt(dot(v, v)) / 2
    local w = turned(op, sub, IC.w)
    w = unit(sub3(w, scale(d, dot(w, d))))
    local o = add({ (a1.x + a2.x) / 2, (a1.y + a2.y) / 2, (a1.z + a2.z) / 2 }, scale(w, sqrt(math.max(0, M.SIO ^ 2 - half ^ 2))))
    lattice.remove_bond(L, s1, s2)
    local no = lattice.add_atom(L, "O", o[1], o[2], o[3])
    lattice.add_bond(L, s1, no) lattice.add_bond(L, no, s2)
    added[#added + 1] = no
    return added
  end,
}

-- HCCH: a T centre with a hydrogen on each carbon, one H per carbon (the user, 2026-11-11).
-- Each H is perpendicular to its own carbon's Si-C-Si plane, as the T centre's is: Ca's along
-- (1,-1,0), Cb's along +-(1,1,0), so seen down the C-C axis the two C-H bonds are 90 degrees
-- apart, and the two forms are the mirror-image twists: iso, both H leaning to the same side
-- (+x) of the C-C axis (H-C-C-H dihedral +90), trans to opposite sides (-90).
local function hcch(sign)
  local hb = { sign * M.CH / sqrt(2), sign * M.CH / sqrt(2), -M.CC / 2 }
  return {
    label = sign > 0 and "HCCH iso" or "HCCH trans",
    atoms = function(op, sub)
      local t = M.KINDS.T.atoms(op, sub)
      t[#t + 1] = { "H", turned(op, sub, hb) }
      return t
    end,
    fits = function(L, host, op) return M.KINDS.T.fits(L, host, op) end,
    build = function(L, host, op)
      local sub, p = L.atoms[host].sub, site(L, host)
      local added = M.KINDS.T.build(L, host, op)       -- { Cb, Ca's H }
      local h = add(p, turned(op, sub, hb))
      local nh = lattice.add_atom(L, "H", h[1], h[2], h[3])
      lattice.add_bond(L, added[1], nh)
      added[#added + 1] = nh
      return added
    end,
  }
end
M.KINDS.HCCH_iso = hcch(1)
M.KINDS.HCCH_trans = hcch(-1)

-- W (I_3, three self-interstitials): on hold (the user, 2026-11-11: too hard to see here)
M.ORDER = { "Cs", "T", "G", "C", "I", "HCCH" }          -- drawn by default
M.NAMES = { "Cs", "T", "G", "C", "I", "HCCH" }          -- every name a user may ask for
M.WEIGHTS = { Cs = 4, T = 4, G = 3, C = 3, I = 2, HCCH = 3 }
-- a user's name to the kind drawn: HCCH is iso or trans by the option hcch (iso, trans, both)
M.HCCHFORM = "both"
function M.resolve(name, rng)
  if name ~= "HCCH" then return name end
  if M.HCCHFORM == "iso" then return "HCCH_iso" elseif M.HCCHFORM == "trans" then return "HCCH_trans" end
  return rng.chance(0.5) and "HCCH_iso" or "HCCH_trans"
end

-- choose a Td operation for `kind` at `host` that shows it well under the camera: every
-- operation that fits is scored by the smallest distance on the page between the defect's
-- own atoms, and cut to a quarter for each of them that a nearer atom of the lattice would
-- hide (a T centre's H behind a silicon in front); one is drawn among those within 75% of
-- the best. rsi: silicon's drawn radius in Å (the scene's), for the hiding test.
M.RSI = 0.6
function M.orient(L, host, kind, cam, rng, rsi, inside)
  rsi = rsi or M.RSI
  local K = M.KINDS[kind]
  local sub, p = L.atoms[host].sub, site(L, host)
  local R = { Si = 1.0, C = 0.8, O = 0.8, H = 0.5 }
  -- the lattice near the host, on the page; the atoms the defect replaces are left out below
  local near = {}
  for n, a in ipairs(L.atoms) do
    if not a.gone and n ~= host and (a.x - p[1]) ^ 2 + (a.y - p[2]) ^ 2 + (a.z - p[3]) ^ 2 < 49 then
      local sx, sy, d = cam.project(a.x, a.y, a.z)
      near[#near + 1] = { x = a.x, y = a.y, z = a.z, sx = sx, sy = sy, d = d, r = rsi * (R[a.el] or 1) * cam.scale }
    end
  end
  local scored, best = {}, 0
  for _, op in ipairs(lattice.TD) do
    if K.fits(L, host, op) then
      local pts = {}
      for _, at in ipairs(K.atoms(op, sub)) do
        local q = add(p, at[2])
        local sx, sy, d = cam.project(q[1], q[2], q[3])
        pts[#pts + 1] = { sx, sy, d, q, rsi * (R[at[1]] or 1) * cam.scale }
      end
      local s = math.huge
      for a = 1, #pts do
        for b = a + 1, #pts do s = math.min(s, sqrt((pts[a][1] - pts[b][1]) ^ 2 + (pts[a][2] - pts[b][2]) ^ 2)) end
      end
      if s == math.huge then s = 1 end
      if inside then                                   -- every atom where the caller allows it
        for _, pt in ipairs(pts) do if not inside(pt[1], pt[2]) then s = 0 end end
      end
      for _, pt in ipairs(pts) do
        for _, o in ipairs(near) do
          local same = (o.x - pt[4][1]) ^ 2 + (o.y - pt[4][2]) ^ 2 + (o.z - pt[4][3]) ^ 2 < 0.25
          if not same and o.d < pt[3] - 0.2 and sqrt((o.sx - pt[1]) ^ 2 + (o.sy - pt[2]) ^ 2) < o.r + 0.6 * pt[5] then
            s = s * 0.25
            break
          end
        end
      end
      if K.face then                                   -- a ring is best seen face on
        local nf = unit(turned(op, sub, K.face))
        s = s * (0.25 + 0.75 * math.abs(dot(nf, cam.fwd)))
      end
      if s > 0 then scored[#scored + 1] = { op = op, s = s } end
      if s > best then best = s end
    end
  end
  local good = {}
  for _, c in ipairs(scored) do if c.s >= 0.75 * best then good[#good + 1] = c.op end end
  if #good == 0 then return nil end
  return good[rng.int(1, #good)]
end

-- put a defect of `kind` at `host`; returns the atoms it added, or nil when it does not fit.
-- inside(sx, sy), optional: false where none of the defect's atoms may fall on the page
function M.put(L, host, kind, cam, rng, inside)
  local op = M.orient(L, host, kind, cam, rng, nil, inside)
  if not op then return nil end
  return M.KINDS[kind].build(L, host, op), op
end

return M
