-- silicium-camera.lua -- seeing the crystal: orientation, a little perspective, depth.
-- Copyright (c) 2026 Arnulf J. Snedker-Nielsen. MIT License.
--
-- The camera looks along a crystal direction `dir` with `up` (a crystal direction roughly
-- across it) toward the top of the page, then turns by `yaw` (about the page's vertical)
-- and `pitch` (about its horizontal) so the rows of atoms do not stack exactly behind one
-- another. The default looks along [1-10] with [001] up, the classic zigzag view of the
-- (1-10) plane, turned 14 and 11 degrees. Perspective comes from a viewer `dist` Å in
-- front of the look-at point `at`; nil gives a parallel projection.
--
-- project(x, y, z) (Å, crystal axes) returns the page position in cm (sx, sy), the depth
-- in Å behind the look-at point (larger is farther), and f, the perspective scale there.

local M = {}
M.version = "0.1.0"

local sqrt, sin, cos, rad = math.sqrt, math.sin, math.cos, math.rad

local function norm(v) local l = sqrt(v[1] ^ 2 + v[2] ^ 2 + v[3] ^ 2) return { v[1] / l, v[2] / l, v[3] / l } end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
-- v turned by angle t (degrees) about the unit axis k (Rodrigues)
local function turn(v, k, t)
  local c, s = cos(rad(t)), sin(rad(t))
  local kv, kd = cross(k, v), dot(k, v)
  return { v[1] * c + kv[1] * s + k[1] * kd * (1 - c), v[2] * c + kv[2] * s + k[2] * kd * (1 - c), v[3] * c + kv[3] * s + k[3] * kd * (1 - c) }
end

function M.new(o)
  o = o or {}
  local fwd = norm(o.dir or { 1, -1, 0 })           -- into the page
  local up0 = o.up or { 0, 0, 1 }
  local right = norm(cross(fwd, up0))
  local up = cross(right, fwd)
  -- turn the view: yaw about up, then pitch about the new right
  local yaw, pitch = o.yaw or 14, o.pitch or 11
  fwd, right = turn(fwd, up, yaw), turn(right, up, yaw)
  fwd, up = turn(fwd, right, pitch), turn(up, right, pitch)
  local cam = {
    right = right, up = up, fwd = fwd,
    at = o.at or { 0, 0, 0 },
    scale = o.scale or 0.3,                         -- cm per Å at the look-at point
    dist = o.dist,                                  -- Å; nil = parallel
    x = o.x or 0, y = o.y or 0,                     -- page cm of the look-at point
  }
  function cam.project(x, y, z)
    local p = { x - cam.at[1], y - cam.at[2], z - cam.at[3] }
    local d = dot(p, cam.fwd)
    local f = cam.dist and cam.dist / (cam.dist + d) or 1
    return cam.x + dot(p, cam.right) * cam.scale * f, cam.y + dot(p, cam.up) * cam.scale * f, d, f
  end
  return cam
end

return M
