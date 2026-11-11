-- geometry tests, no TeX: texlua tests/lattice.lua (from the silicium folder)
package.path = "./?.lua;" .. package.path
local lattice = require("silicium-lattice")
local camera = require("silicium-camera")

local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1 print("FAIL " .. what) end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 1e-9) end

-- sublattices
check(lattice.sublattice(0, 0, 0) == "A", "origin is on A")
check(lattice.sublattice(1, 1, 1) == "B", "(1,1,1) is on B")
check(lattice.sublattice(2, 2, 0) == "A", "(2,2,0) is on A")
check(lattice.sublattice(-3, 1, 1) == "B", "(-3,1,1) is on B")
check(lattice.sublattice(2, 2, 2) == nil, "(2,2,2) is no site")
check(lattice.sublattice(1, 1, 3) == nil, "(1,1,3) is no site")

-- 8 atoms per conventional cell: a 4x4x4 cell block counted with half-open ranges
local L = lattice.block({ i0 = 0, i1 = 15, j0 = 0, j1 = 15, k0 = 0, k1 = 15 })
check(#L.atoms == 8 * 64, "8 atoms per cell (" .. #L.atoms .. " in 64 cells)")

-- interior atoms have four neighbors at 2.352 Å, in a tetrahedron
local inner, bad = 0, 0
for n, a in ipairs(L.atoms) do
  if a.i >= 2 and a.i <= 13 and a.j >= 2 and a.j <= 13 and a.k >= 2 and a.k <= 13 then
    inner = inner + 1
    local nb = lattice.neighbors(L, n)
    if #nb ~= 4 then bad = bad + 1 end
    for _, m in ipairs(nb) do
      local b = L.atoms[m]
      local d = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
      if not near(d, lattice.BOND, 1e-9) then bad = bad + 1 end
    end
    -- bond angles: every pair at the tetrahedral 109.47 degrees
    for p = 1, #nb do
      for q = p + 1, #nb do
        local u, v = L.atoms[nb[p]], L.atoms[nb[q]]
        local c = ((u.x - a.x) * (v.x - a.x) + (u.y - a.y) * (v.y - a.y) + (u.z - a.z) * (v.z - a.z)) / lattice.BOND ^ 2
        if not near(c, -1 / 3, 1e-9) then bad = bad + 1 end
      end
    end
  end
end
check(inner > 0 and bad == 0, "interior: 4 neighbors at 2.352 Å, tetrahedral angles (" .. inner .. " atoms, " .. bad .. " bad)")
check(near(lattice.BOND, 2.35172, 1e-4), "Si-Si bond 2.352 Å")

-- bonds listed once each, in a fixed order, a < b
local B = lattice.bonds(L)
local seen, dup = {}, 0
for _, b in ipairs(B) do
  if b[1] >= b[2] then dup = dup + 1 end
  local k = b[1] .. "-" .. b[2]
  if seen[k] then dup = dup + 1 end
  seen[k] = true
end
check(dup == 0, "bonds once each, a < b")
local B2 = lattice.bonds(lattice.block({ i0 = 0, i1 = 15, j0 = 0, j1 = 15, k0 = 0, k1 = 15 }))
local same = #B == #B2
for x = 1, math.min(#B, #B2) do if B[x][1] ~= B2[x][1] or B[x][2] ~= B2[x][2] then same = false end end
check(same, "bonds in the same order every time")

-- Td: 24 distinct operations, each maps the A tetrahedron onto itself
check(#lattice.TD == 24, "Td has 24 operations")
local function tetkey(v) return v[1] .. "," .. v[2] .. "," .. v[3] end
local tet = {}
for _, d in ipairs(lattice.NEIGH) do tet[tetkey(d)] = true end
local distinct, okall = {}, true
for _, op in ipairs(lattice.TD) do
  local img = {}
  for _, d in ipairs(lattice.NEIGH) do
    local w = lattice.apply(op, d)
    if not tet[tetkey(w)] then okall = false end
    img[#img + 1] = tetkey(w)
  end
  distinct[table.concat(img, ";")] = true
  -- on a B site: a defect described for an A site (offsets in the A tetrahedron) lands on
  -- the B tetrahedron (the negatives)
  for _, d in ipairs(lattice.NEIGH) do
    local w = lattice.apply(op, d, "B")
    if tet[tetkey(w)] or not tet[tetkey({ -w[1], -w[2], -w[3] })] then okall = false end
  end
end
local nd = 0 for _ in pairs(distinct) do nd = nd + 1 end
check(okall, "every Td operation keeps the tetrahedron")
check(nd == 24, "the 24 operations permute the tetrahedron 24 ways (" .. nd .. ")")

-- editing
local n = lattice.find(L, 4, 4, 0)
check(n ~= nil, "find a site")
local nb = lattice.neighbors(L, n)
lattice.remove_atom(L, n)
check(lattice.find(L, 4, 4, 0) == nil and #lattice.neighbors(L, nb[1]) == 3, "removing an atom drops its bonds")

-- camera: the look-at point projects to (x, y); depth grows away from the viewer
local cam = camera.new({ x = 3, y = 4, at = { 1, 2, 3 }, dist = 60 })
local sx, sy, d, f = cam.project(1, 2, 3)
check(near(sx, 3) and near(sy, 4) and near(d, 0) and near(f, 1), "look-at point projects to the given page point")
local _, _, d2, f2 = cam.project(1 + cam.fwd[1] * 5, 2 + cam.fwd[2] * 5, 3 + cam.fwd[3] * 5)
check(near(d2, 5, 1e-9) and f2 < 1, "farther along the view: larger depth, smaller")
local r, u, w = cam.right, cam.up, cam.fwd
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
check(near(dot(r, u), 0, 1e-12) and near(dot(r, w), 0, 1e-12) and near(dot(u, w), 0, 1e-12), "camera axes orthonormal")
-- [001] points up the page (more or less) with the default camera
local c0 = camera.new()
local _, y0 = c0.project(0, 0, 0)
local _, y1 = c0.project(0, 0, 10)
check(y1 > y0, "[001] points up the page")

print(string.format("%d checks, %d failed", checks, fails))
os.exit(fails == 0 and 0 or 1)
