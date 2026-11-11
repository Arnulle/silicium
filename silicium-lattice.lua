-- silicium-lattice.lua -- the crystal: diamond-cubic silicon as atoms and bonds, no drawing.
-- Copyright (c) 2026 Arnulf J. Snedker-Nielsen. MIT License.
--
-- Sites are kept on exact integers in units of a/4 (q = 1.358 Å): sublattice A has all
-- three coordinates even with i + j + k = 0 mod 4 (the FCC sites), sublattice B all odd
-- with i + j + k = 3 mod 4 (A shifted by (1,1,1)). An A site's four neighbors lie at
-- (+1,+1,+1), (+1,-1,-1), (-1,+1,-1), (-1,-1,+1); a B site's at the negatives. Atoms carry
-- their position in Å (x, y, z), which a defect may move off the site; the site they came
-- from stays in (i, j, k). Bonds are an adjacency set; `bonds(L)` lists them in a fixed
-- order (never Lua's pairs() order, which changes from run to run).

local M = {}
M.version = "0.1.0"

M.A = 5.431                          -- Å, the lattice constant at room temperature
M.Q = M.A / 4                        -- Å per lattice unit
M.BOND = M.A * math.sqrt(3) / 4      -- 2.352 Å, the Si-Si bond
M.NEIGH = { { 1, 1, 1 }, { 1, -1, -1 }, { -1, 1, -1 }, { -1, -1, 1 } }   -- from an A site

-- which sublattice (i, j, k) is on: "A", "B" or nil (not a site)
function M.sublattice(i, j, k)
  local s = (i + j + k) % 4                         -- Lua's % is a floor modulo: never negative
  if i % 2 == 0 and j % 2 == 0 and k % 2 == 0 and s == 0 then return "A" end
  if i % 2 == 1 and j % 2 == 1 and k % 2 == 1 and s == 3 then return "B" end
  return nil
end

function M.key(i, j, k) return i .. "," .. j .. "," .. k end

-- the neighbor offsets of a site on sublattice `sub`
function M.offsets(sub)
  if sub == "A" then return M.NEIGH end
  local out = {}
  for n, d in ipairs(M.NEIGH) do out[n] = { -d[1], -d[2], -d[3] } end
  return out
end

-- a block of the crystal: every site with i0 <= i <= i1 (and j, k likewise), in lattice
-- units, for which keep(i, j, k) is true when it is given; bonded to every neighbor present
function M.block(o)
  local L = { atoms = {}, at = {}, adj = {} }
  for k = o.k0, o.k1 do
    for j = o.j0, o.j1 do
      for i = o.i0, o.i1 do
        local sub = M.sublattice(i, j, k)
        if sub and (not o.keep or o.keep(i, j, k)) then
          local n = #L.atoms + 1
          L.atoms[n] = { el = "Si", i = i, j = j, k = k, sub = sub, x = i * M.Q, y = j * M.Q, z = k * M.Q }
          L.at[M.key(i, j, k)] = n
          L.adj[n] = {}
        end
      end
    end
  end
  for n, a in ipairs(L.atoms) do
    if a.sub == "A" then
      for _, d in ipairs(M.NEIGH) do
        local m = L.at[M.key(a.i + d[1], a.j + d[2], a.k + d[3])]
        if m then L.adj[n][m] = true L.adj[m][n] = true end
      end
    end
  end
  return L
end

-- the atom on site (i, j, k), if there is one
function M.find(L, i, j, k) return L.at[M.key(i, j, k)] end

-- atom n's bonded neighbors, sorted
function M.neighbors(L, n)
  local out = {}
  for m in pairs(L.adj[n] or {}) do out[#out + 1] = m end
  table.sort(out)
  return out
end

-- every bond once, as {a, b} with a < b, in a fixed order
function M.bonds(L)
  local out = {}
  for a = 1, #L.atoms do
    if not L.atoms[a].gone then
      for _, b in ipairs(M.neighbors(L, a)) do
        if b > a and not L.atoms[b].gone then out[#out + 1] = { a, b } end
      end
    end
  end
  return out
end

-- editing, for the defects
function M.add_bond(L, a, b) L.adj[a][b] = true L.adj[b][a] = true end
function M.remove_bond(L, a, b) L.adj[a][b] = nil L.adj[b][a] = nil end
function M.remove_atom(L, n)
  for _, m in ipairs(M.neighbors(L, n)) do M.remove_bond(L, n, m) end
  L.atoms[n].gone = true
  local a = L.atoms[n]
  if a.i and L.at[M.key(a.i, a.j, a.k)] == n then L.at[M.key(a.i, a.j, a.k)] = nil end
end
-- an atom at (x, y, z) Å, on no site (an interstitial, or a member of a defect)
function M.add_atom(L, el, x, y, z)
  local n = #L.atoms + 1
  L.atoms[n] = { el = el, x = x, y = y, z = z }
  L.adj[n] = {}
  return n
end

-- the point group Td of a site: the 24 signed permutations of the axes with an even number
-- of sign changes, which map the tetrahedron of an A site's neighbors onto itself. A
-- defect is described once and turned by one of them; on a B site it is also inverted.
M.TD = {}
do
  local perms = { { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } }
  local signs = { { 1, 1, 1 }, { 1, -1, -1 }, { -1, 1, -1 }, { -1, -1, 1 } }
  for _, p in ipairs(perms) do
    for _, s in ipairs(signs) do M.TD[#M.TD + 1] = { p = p, s = s } end
  end
end
-- apply operation `op` to the vector v (and invert it for a B site)
function M.apply(op, v, sub)
  local w = { op.s[1] * v[op.p[1]], op.s[2] * v[op.p[2]], op.s[3] * v[op.p[3]] }
  if sub == "B" then w[1], w[2], w[3] = -w[1], -w[2], -w[3] end
  return w
end

return M
