-- dev sheet: atoms per element at several sizes and depths, bonds, and two small clusters
-- and two small clusters in perspective. Drawn at the picture's origin, in cm.
local ink = require("silicium-ink")
local paint = require("silicium-paint")

local S = {}
local labels = {}
local function label(x, y, s) labels[#labels + 1] = string.format("\\put(%.2f,%.2f){\\small %s}", x, y, s) end

local ORDER = { "Si", "C", "O", "H" }

-- a small 3D cluster: atoms {el, x, y, z} (Å) and bonds {i, j}; rotated, projected with a
-- little perspective, painted far to near (each bond half just before its own atom)
local function cluster(rng, cx, cy, scale, atoms, bonds, yaw, pitch)
  local cyw, syw, cp, sp = math.cos(math.rad(yaw)), math.sin(math.rad(yaw)), math.cos(math.rad(pitch)), math.sin(math.rad(pitch))
  local P, zmin, zmax = {}, math.huge, -math.huge
  for i, a in ipairs(atoms) do
    local x, y, z = a[2], a[3], a[4]
    x, z = cyw * x + syw * z, -syw * x + cyw * z
    y, z = cp * y - sp * z, sp * y + cp * z
    local f = 14 / (14 + z)                          -- z grows away from the viewer
    P[i] = { el = a[1], x = cx + x * scale * f, y = cy + y * scale * f, z = z, f = f }
    zmin, zmax = math.min(zmin, z), math.max(zmax, z)
  end
  local function depth(z) return 0.55 * (z - zmin) / math.max(1e-9, zmax - zmin) end
  local items = {}
  for i, p in ipairs(P) do items[#items + 1] = { z = p.z, atom = i } end
  for _, b in ipairs(bonds) do
    items[#items + 1] = { z = P[b[1]].z + 1e-3, bond = b, from = b[1] }
    items[#items + 1] = { z = P[b[2]].z + 1e-3, bond = b, from = b[2] }
  end
  table.sort(items, function(a, b) return a.z > b.z end)
  local RSI = 0.62                                     -- Å: silicon's drawn radius
  for _, it in ipairs(items) do
    if it.atom then
      local p = P[it.atom]
      paint.atom(rng.fork(), p.el, p.x, p.y, RSI * paint.ELEMENTS[p.el].r * scale * p.f, depth(p.z))
    else
      local a = P[it.from]
      local b = P[it.bond[1] == it.from and it.bond[2] or it.bond[1]]
      paint.halfbond(rng.fork(), a.x, a.y, b.x, b.y, 0.30 * RSI * scale * a.f, depth(a.z))
    end
  end
end

function S.draw()
  ink.set_transform({ ink.CM, 0, 0, ink.CM, 0, 0 })
  local rng = ink.rng(20261111)
  local y = 25.2
  -- 1. every element at five sizes
  local RS = { 0.10, 0.2, 0.35, 0.6, 1.0 }
  for _, el in ipairs(ORDER) do
    local x = 1.6
    label(0, y - 0.15, el)
    for _, r in ipairs(RS) do
      local rr = r * paint.ELEMENTS[el].r
      paint.atom(rng.fork(), el, x, y, rr, 0)
      x = x + 2 * r + 1.4
    end
    y = y - 2.35
  end
  -- 2. silicon and carbon at five depths
  label(0, y + 0.55, "depth 0, 0.25, 0.5, 0.75, 1")
  y = y - 0.6
  for _, el in ipairs({ "Si", "C" }) do
    for k = 0, 4 do
      paint.atom(rng.fork(), el, 1.6 + k * 2.3, y, 0.75 * paint.ELEMENTS[el].r, k / 4)
    end
    label(13.2, y - 0.15, el)
    y = y - 2.0
  end
  -- 3. bonds: pairs of elements, the atoms drawn over their ends
  label(0, y + 0.45, "bonds: Si-Si, Si-C, C-C, C-H, Si-O")
  y = y - 2.4
  local pairs_ = { { "Si", "Si" }, { "Si", "C" }, { "C", "C" }, { "C", "H" }, { "Si", "O" } }
  local x = 1.2
  for i, pr in ipairs(pairs_) do
    local ang = math.rad(20 + 25 * i)
    local L = 1.9
    local x1, y1 = x + L * math.cos(ang), y + L * math.sin(ang)
    paint.bond(rng.fork(), x, y, x1, y1, 0.17, 0, 0)
    paint.atom(rng.fork(), pr[1], x, y, 0.5 * paint.ELEMENTS[pr[1]].r, 0)
    paint.atom(rng.fork(), pr[2], x1, y1, 0.5 * paint.ELEMENTS[pr[2]].r, 0)
    x = x + 3.5
  end
  y = y - 1.4
  -- 4. clusters: a silicon tetrahedron, and the same with carbon at its centre and an H
  local d = 2.352 / math.sqrt(3)
  local tet = { { "Si", 0, 0, 0 }, { "Si", d, d, d }, { "Si", d, -d, -d }, { "Si", -d, d, -d }, { "Si", -d, -d, d } }
  local bonds = { { 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 } }
  y = y - 3.4
  label(0, y + 3.0, "clusters in perspective")
  cluster(rng.fork(), 4.2, y, 1.15, tet, bonds, 28, 18)
  local mix = { { "C", 0, 0, 0 }, { "Si", d, d, d }, { "O", d, -d, -d }, { "Si", -d, d, -d }, { "H", -0.55 * d, -0.55 * d, 0.55 * d } }
  cluster(rng.fork(), 12.6, y, 1.15, mix, bonds, 28, 18)
  local n = ink.flush()
  texio.write_nl("silicium sheet: " .. n .. " bytes of PDF operators")
end

function S.labels() for _, s in ipairs(labels) do tex.sprint(s) end end

return S
