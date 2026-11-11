-- dev sheet: each defect close up, in two orientations, under the margin's camera
local ink = require("silicium-ink")
local lattice = require("silicium-lattice")
local camera = require("silicium-camera")
local scene = require("silicium-scene")
local defects = require("silicium-defects")

local S = {}
local labels = {}
local function label(x, y, s) labels[#labels + 1] = string.format("\\put(%.2f,%.2f){\\small %s}", x, y, s) end

local function cluster()
  return lattice.block({ i0 = -8, i1 = 8, j0 = -8, j1 = 8, k0 = -8, k1 = 8,
    keep = function(i, j, k)
      local d = (i * i + j * j + k * k) * lattice.Q ^ 2
      return d <= 5.6 ^ 2 and i - j >= -2 and i - j <= 6
    end })
end

local NAMES = { Cs = "lone C$_s$", T = "T centre, (C--C)$_s$--H", G = "G centre, B form, C$_s$--Si$_i$--C$_s$", C = "C centre, C$_i$--O$_i$", I = "I centre, T centre with an O$_i$ nearby", HCCH_iso = "HCCH, iso (H--C--C--H dihedral $+90^\\circ$)", HCCH_trans = "HCCH, trans (dihedral $-90^\\circ$)" }
local ROWS = { "Cs", "T", "G", "C", "I", "HCCH_iso", "HCCH_trans" }

function S.draw()
  ink.set_transform({ ink.CM, 0, 0, ink.CM, 0, 0 })
  local total = 0
  local y = 24.6
  for row, kind in ipairs(ROWS) do
    label(0, y + 1.8, NAMES[kind])
    for col = 1, 2 do
      local L = cluster()
      local host = lattice.find(L, 0, 0, 0)
      local cx = 4.6 + (col - 1) * 9.4
      local cam = camera.new({ at = { 0, 0, 0 }, x = cx, y = y, scale = 0.36, dist = 700, yaw = col == 1 and 14 or -14, pitch = 11 })
      local rng = ink.rng(1000 * row + col)
      local added, op = defects.put(L, host, kind, cam, rng)
      if not added then label(cx - 1, y, "(did not fit)") end
      local base = {}
      for n, a in ipairs(L.atoms) do base[n] = a.i and 0.8 * (a.i - a.j + 2) / 8 or 0 end
      for _, m in ipairs(added or {}) do base[m] = 0 end
      scene.draw(L, cam, { seed = row * 10 + col, base = base })
      total = total + ink.flush()
      if op then label(cx + 2.2, y - 1.6, string.format("\\scriptsize Td op: perm %d%d%d, signs %+d%+d%+d",
        op.p[1], op.p[2], op.p[3], op.s[1], op.s[2], op.s[3])) end
    end
    y = y - 3.7
  end
  texio.write_nl("silicium defects sheet: " .. total .. " bytes")
end

function S.labels() for _, s in ipairs(labels) do tex.sprint(s) end end
return S
