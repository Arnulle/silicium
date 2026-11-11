-- dev sheet: blocks of the crystal through the camera, painted far to near
local ink = require("silicium-ink")
local lattice = require("silicium-lattice")
local camera = require("silicium-camera")
local scene = require("silicium-scene")

local S = {}
local labels = {}
local function label(x, y, s) labels[#labels + 1] = string.format("\\put(%.2f,%.2f){\\small %s}", x, y, s) end

local function block(cells_x, cells_y, cells_z)
  return lattice.block({ i0 = 0, i1 = 4 * cells_x, j0 = 0, j1 = 4 * cells_y, k0 = 0, k1 = 4 * cells_z })
end
local function centre(cx, cy, cz) return { cx * lattice.A / 2, cy * lattice.A / 2, cz * lattice.A / 2 } end

function S.draw()
  ink.set_transform({ ink.CM, 0, 0, ink.CM, 0, 0 })
  local total = 0
  -- 1. the default view: along [1-10], [001] up, turned 14 and 11 degrees, perspective
  local L1 = block(3, 3, 4)
  local c1 = camera.new({ at = centre(3, 3, 4), x = 4.6, y = 19.0, scale = 0.42, dist = 45 })
  local s1 = scene.draw(L1, c1, { seed = 1 })
  label(0, 26.3, string.format("default view, perspective (%d atoms drawn, %d hidden)", s1.atoms, s1.hidden))
  total = total + ink.flush()
  -- 2. the same block, parallel projection
  local c2 = camera.new({ at = centre(3, 3, 4), x = 14.2, y = 19.0, scale = 0.42 })
  scene.draw(L1, c2, { seed = 1 })
  label(9.8, 26.3, "same, parallel")
  total = total + ink.flush()
  -- 3. a deeper, more turned view: a tall column, as a margin would hold
  local L3 = block(2, 2, 6)
  local c3 = camera.new({ at = centre(2, 2, 6), x = 4.6, y = 5.8, scale = 0.32, dist = 40, yaw = 24, pitch = 16 })
  local s3 = scene.draw(L3, c3, { seed = 2 })
  label(0, 12.0, string.format("turned 24 / 16 degrees (%d drawn, %d hidden)", s3.atoms, s3.hidden))
  total = total + ink.flush()
  -- 4. straight down [1-10], no turn: the zigzag chains with atoms behind atoms
  local c4 = camera.new({ at = centre(2, 2, 6), x = 14.2, y = 5.8, scale = 0.32, dist = 40, yaw = 0, pitch = 0 })
  scene.draw(L3, c4, { seed = 2 })
  label(9.8, 12.0, "straight along [1-10]")
  total = total + ink.flush()
  texio.write_nl("silicium block: " .. total .. " bytes of PDF operators")
end

function S.labels() for _, s in ipairs(labels) do tex.sprint(s) end end

return S
