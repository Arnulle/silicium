-- silicium.lua -- glue: the page, the margin's crystal, and what the .sty calls.
-- Copyright (c) 2026 Arnulf J. Snedker-Nielsen. MIT License.
--
-- The margin: a slab of the crystal two cubic cells thick, cut along (1-10) planes, seen
-- by the camera (along [1-10], [001] up the page, turned a little per page), filling the
-- wider side margin and a band along the foot of the page. Toward the text and the end of
-- the band the crystal dissolves: atoms thin out and fade, and the bonds to the atoms that
-- are gone are left loose. The page geometry follows florilegium.lua's (Kevin Raymond,
-- MIT), but nothing is mirrored: the crystal is laid out on the page as it is, so its
-- light comes from the upper left on every page.

local ink = require("silicium-ink")
local lattice = require("silicium-lattice")
local camera = require("silicium-camera")
local scene = require("silicium-scene")
local defects = require("silicium-defects")

local M = {}
M.version = "0.1.0"

M.docseed = 1                 -- \siliciumseed
M.twoside = false             -- \if@twoside, set at each shipout

-- the composition's knobs
M.SCALE = 0.60                -- cm per Å (the user, 2026-11-11: 0.3 first, then atoms twice the size)
M.SIZE = 1                    -- option scale: the crystal's size on the page, times M.SCALE
M.PLANES = 4                  -- the slab, in (2-20) atomic planes, 1.92 Å apart (the user,
                              -- 2026-11-11: 2 cubic cells at first, 5 or 6 planes by where the
                              -- slab fell, then 0.75 of that density; a count of planes is the
                              -- same on every page, a thickness is not)
M.BACKPLANES = 3              -- faint planes behind the slab: one cubic cell more in depth (the
                              -- user, 2026-11-11, "at least for a test": the defects read better
                              -- against a deeper crystal); 0 turns them off
M.BACKFAINT = { 0.9, 1.0 }    -- their fade, front to back: fainter than the slab's back face
M.WASH = 1.25                -- the washed-out zone: atoms pale toward the paper over this many
                              -- dissolve widths from the crystal's inner edge
M.SPILLJAG = 3.5              -- how much more jagged a short page's top edge is (warp, in
                              -- dissolve widths, before `roughness`)
M.DISSOLVET = 1.0             -- the dissolve above a short page's crystal: tighter, so its jagged edge reads
M.RISE = { 0.4, 0.7 }         -- on a short page, how far up the free room the crystal reaches
M.GAP = 0.2                   -- cm kept clear beside the text
M.GAPV = 0.3                  -- cm kept clear below the text
M.DISSOLVE = 3.4              -- cm over which the crystal thins out sideways toward the text
M.DISSOLVEV = 1.4             -- the same below the text: steeper, so the footer band stays full
M.SPILL = 2.0                 -- a page whose text ends this far above the text block's foot
                              -- is short: the crystal fills the room under the text
M.BACKFADE = 0.8              -- the fade of the slab's back face (the front face: 0)
M.RSI = 0.6                   -- Å, silicon's drawn radius
M.DIST = 700                  -- Å, the viewer's distance: a hint of perspective (at 200 the view
                              -- angle changed by 14 degrees down a page, rows stacking at the foot)

local SP_CM = 2.54 / (72.27 * 65536)
local function cm(name) return tex.dimen[name] * SP_CM end

-- the page, in cm from the lower-left corner of the paper; side is the wider margin
function M.geometry()
  local inch = 2.54
  local even = M.twoside and tex.count[0] % 2 == 0
  local g = { pw = cm("paperwidth"), ph = cm("paperheight") }
  g.textleft = inch + tex.hoffset * SP_CM + cm(even and "evensidemargin" or "oddsidemargin")
  g.textright = g.textleft + cm("textwidth")
  g.side = (g.pw - g.textright > g.textleft + 0.05) and "right" or "left"
  g.ytop = g.ph - inch - tex.voffset * SP_CM - cm("topmargin") - cm("headheight") - cm("headsep")
  g.ybot = g.ytop - cm("textheight")
  g.footy = g.ybot - cm("footskip")
  return g
end

-- where the text on this page ends, in cm from the paper's foot: the text block is the
-- box in the shipped-out page that is \textwidth wide and \textheight tall; walking its
-- list from the top (glue as it was set, node.effective_glue) gives the depth of its last
-- line or box. nil when no such box is found (an unusual output routine).
local VLIST, HLIST, RULE, GLUE, KERN = node.id("vlist"), node.id("hlist"), node.id("rule"), node.id("glue"), node.id("kern")
local function find_body(head, th, tw)
  for n in node.traverse(head) do
    if n.id == VLIST and math.abs(n.height - th) < 65536 and math.abs(n.width - tw) < 65536 then return n end
    if (n.id == VLIST or n.id == HLIST) and n.head then
      local b = find_body(n.head, th, tw)
      if b then return b end
    end
  end
end
function M.textbottom(boxnum, g)
  local box = boxnum and tex.box[boxnum]
  if not box or not box.head then return nil end
  local body = find_body(box.head, tex.dimen.textheight, tex.dimen.textwidth)
  if not body then return nil end
  -- the content, as blocks: runs of lines and rules with no gap over M.SPILL between them.
  -- On a short page LaTeX still sets the footnotes (and bottom floats) at the foot of the
  -- text block, below a stretched gap: the text ends at the first such gap, and what lies
  -- below it is returned as islands {top, bottom} (cm from the paper's foot) for the
  -- crystal to wrap round, as it does round the page number.
  local y, blocks, cur = 0, {}, nil
  local gapmax = M.SPILL / SP_CM
  for n in node.traverse(body.head) do
    if n.id == GLUE then y = y + node.effective_glue(n, body)
    elseif n.id == KERN then y = y + n.kern
    elseif n.id == HLIST or n.id == VLIST or n.id == RULE then
      local h, d = n.height or 0, n.depth or 0
      if h < -2 ^ 29 then h = 0 end                  -- a running dimension
      if d < -2 ^ 29 then d = 0 end
      if n.id == RULE or n.head then
        if not cur or y - cur[2] > gapmax then cur = { y, y + h + d } blocks[#blocks + 1] = cur
        else cur[2] = y + h + d end
      end
      y = y + h + d
    end
  end
  if #blocks == 0 then return g.ytop, {} end         -- an empty page: the crystal may fill it
  local islands = {}
  for k = 2, #blocks do islands[#islands + 1] = { g.ytop - blocks[k][1] * SP_CM, g.ytop - blocks[k][2] * SP_CM } end
  return g.ytop - blocks[1][2] * SP_CM, islands
end

-- distance from (x, y) to the rectangle r = {x0, y0, x1, y1}, in units of the
-- rectangle's own dissolve widths r.wx (sideways) and r.wy (up and down); 0 inside
local function rdist(r, x, y)
  local dx = math.max(r[1] - x, 0, x - r[3]) / r.wx
  local dy = math.max(r[2] - y, 0, y - r[4]) / r.wy
  return math.sqrt(dx * dx + dy * dy)
end
local function smooth(t) t = math.max(0, math.min(1, t)) return t * t * (3 - 2 * t) end

-- a site's own number in [0, 1), from the page's seed and its coordinates
local function sitehash(seed, i, j, k)
  local h = (i * 73856093 ~ j * 19349663 ~ k * 83492791 ~ seed * 2654435761) & 0x7fffffff
  return ink.rng(h).u()
end

-- pepper the crystal with defects: hosts on the two front planes, in full colour (outside
-- the washed zone), with every neighbor present, a centimetre clear of the paper's edge,
-- each `M.APART` cm from the others; about one per `M.PERDEFECT` atoms. The atoms a defect
-- adds take their host's fade. Returns the kinds placed, in order.
M.APART = 2.5
M.PERDEFECT = 70
M.EDGE = 1.5                  -- cm a defect's host keeps from the paper's edge; its own atoms keep 0.5
                              -- (inside); both times the option scale, as the defect is that much smaller
-- ---------------------------------------------------------------- user options
-- set from the package options or \siliciumset (silicium.sty): each takes the value as text
M.FADE = 1                    -- strength of the edge wash: 0 none, 1 the default, more wider
M.ROUGH = 1                   -- roughness of the ragged edge: 0 a smooth curve, 1 the default
M.CONC = 1                    -- defect concentration, times the default (one per PERDEFECT atoms)
M.CENTRES = nil               -- the defect kinds to draw, a set; nil: all of defects.ORDER
M.MINPLANES = 2               -- the slab's least depth: defects stand on the second plane
M.SPREAD = false              -- one crystal per two-page spread, across the spine (option spread)
M.SPINE = 1.0                 -- cm a defect's host keeps from the spine; its atoms keep 0.4 (not scaled:
                              -- the binding hides the same width of paper whatever the atoms' size)

local function warn(msg)
  if luatexbase and luatexbase.module_warning then luatexbase.module_warning("silicium", msg)
  else texio.write_nl("silicium warning: " .. msg) end
end
-- the kinds' names as the user may write them
local ALIASES = { cs = "Cs", c_s = "Cs", ["c_{s}"] = "Cs", t = "T", g = "G", c = "C", i = "I", hcch = "HCCH" }
local function isname(k) for _, n in ipairs(defects.NAMES) do if n == k then return true end end return false end

function M.option(key, text)
  text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local function number(lo, default)
    local x = tonumber(text)
    if not x or x ~= x or x == math.huge then
      warn(string.format("%s=%s is not a number; keeping %s", key, text, tostring(default)))
      return default
    end
    if x < lo then
      warn(string.format("%s=%s is below %s; using %s", key, text, lo, lo))
      return lo
    end
    return x
  end
  if key == "depth" then
    local x = math.floor(number(M.MINPLANES, M.PLANES) + 0.5)
    M.PLANES = math.max(M.MINPLANES, x)
  elseif key == "fade" then
    M.FADE = number(0, M.FADE)
  elseif key == "roughness" then
    M.ROUGH = number(0, M.ROUGH)
  elseif key == "concentration" then
    M.CONC = number(0, M.CONC)
  elseif key == "centres" then
    local set, any = {}, false
    if text:lower() ~= "all" then
      for name in text:gmatch("[^,%s]+") do
        local k = ALIASES[name:lower()]
        if not k and isname(name) then k = name end
        if k and isname(k) then
          set[k], any = true, true
        elseif name:lower() ~= "none" then
          warn(string.format("unknown centre '%s' (known: %s; W is not drawn yet)", name, table.concat(defects.NAMES, ", ")))
        end
      end
      M.CENTRES = set
      if not any and text:lower() ~= "none" and text ~= "" then warn("no known centre in centres=" .. text .. "; drawing none") end
    else
      M.CENTRES = nil
    end
  elseif key == "scale" then                           -- the balls and sticks' size, times the default
    M.SIZE = number(0.2, M.SIZE)
  elseif key == "spread" then                          -- one crystal across each spread's spine
    local v = text:lower()
    if v == "" or v == "true" then M.SPREAD = true elseif v == "false" then M.SPREAD = false
    else warn("spread=" .. text .. " is not true or false; keeping " .. tostring(M.SPREAD)) end
  elseif key == "hcch" then                            -- the HCCH centre's form
    local v = text:lower()
    if v == "cis" then v = "iso" end
    if v == "iso" or v == "trans" or v == "both" then defects.HCCHFORM = v
    else warn("hcch=" .. text .. " is not iso, trans or both; keeping " .. defects.HCCHFORM) end
  else
    warn("unknown option " .. key)
  end
end

function M.pepper(L, cam, seed, g, base, fade, deep)
  local rng = ink.rng(seed * 7919 + 503)
  -- the kinds the user wants, in the fixed order (by default defects.ORDER, all six)
  local kinds = {}
  for _, k in ipairs(M.CENTRES and defects.NAMES or defects.ORDER) do
    if not M.CENTRES or M.CENTRES[k] then kinds[#kinds + 1] = k end
  end
  if #kinds == 0 or M.CONC <= 0 then return {} end
  local apart = M.APART * M.SIZE / math.sqrt(math.max(1, M.CONC))   -- denser: closer together
  local front = M.BACKFADE / math.max(3, M.PLANES - 1) + 1e-9
  local cands, total = {}, 0
  -- hosts stand past the default wash (deep[n]: the atom's room, in dissolve widths); where
  -- that strip holds too few, the steps inward to paler atoms below give the page some, down
  -- to the crystal's ragged edge (the user, 2026-12-18: at a high concentration the defects
  -- spread through the wash too, as pale as their hosts, instead of crowding one strip)
  local edge, rim = M.EDGE * M.SIZE, 0.5 * M.SIZE
  local function gather(depthmin)
    cands = {}
    for n, a in ipairs(L.atoms) do
      if not a.gone and a.i and (base[n] or 1) <= front and deep[n] >= depthmin and #lattice.neighbors(L, n) == 4 then
        local sx, sy = cam.project(a.x, a.y, a.z)
        if sx > edge and sx < g.pw - edge and sy > edge and sy < g.ph - edge
          and (not g.spine or math.abs(sx - g.spine) > M.SPINE) then
          cands[#cands + 1] = { n = n, x = sx, y = sy }
        end
      end
    end
  end
  for n, a in ipairs(L.atoms) do
    if not a.gone then
      -- count the front four planes only (as many as the default slab has, scaled up for a
      -- thinner one), so `concentration` means the same whatever the depth
      local k = (base[n] or 1) * math.max(3, M.PLANES - 1) / M.BACKFADE
      if (base[n] or 1) <= M.BACKFADE + 1e-9 and k <= 3 + 1e-6 then total = total + 4 / math.min(4, M.PLANES) end
    end
  end
  -- smaller atoms (scale below 1): more of them on a page, so room for more defects
  local cap = math.ceil(6 * math.max(1, M.CONC) * math.max(1, 1 / M.SIZE ^ 2)) * (g.pages or 1)
  local want = math.max(1, math.min(cap, math.floor(total / M.PERDEFECT * M.CONC * rng.range(0.7, 1.3) + 0.5)))
  for _, f in ipairs({ 0.97, 0.8, 0.65, 0.45, 0.25, 0 }) do
    gather(f * M.WASH)
    if #cands >= 4 * want then break end
  end
  -- a kind once drawn is half as likely for the rest of the page, so a page gets a mix
  local w = {}
  for _, k in ipairs(kinds) do w[k] = defects.WEIGHTS[k] end
  local placed, at = {}, {}
  local function inside(sx, sy)
    return sx > rim and sx < g.pw - rim and sy > rim and sy < g.ph - rim
      and (not g.spine or math.abs(sx - g.spine) > 0.4)
  end
  for _ = 1, want do
    local wsum = 0
    for _, k in ipairs(kinds) do wsum = wsum + w[k] end
    local r, kind = rng.range(0, wsum), kinds[#kinds]
    for _, k in ipairs(kinds) do
      r = r - w[k]
      if r < 0 then kind = k break end
    end
    w[kind] = w[kind] / 2
    local drawn = defects.resolve(kind, rng)              -- HCCH: iso or trans
    for _ = 1, 40 do
      if #cands == 0 then break end
      local c = cands[rng.int(1, #cands)]
      local clear = not L.atoms[c.n].gone and L.atoms[c.n].el == "Si"
      for _, p in ipairs(at) do
        if (c.x - p[1]) ^ 2 + (c.y - p[2]) ^ 2 < apart ^ 2 then clear = false end
      end
      if clear then
        local added = defects.put(L, c.n, drawn, cam, rng, inside)
        if added then
          for _, m in ipairs(added) do base[m], fade[m] = base[c.n], fade[c.n] end
          placed[#placed + 1] = drawn
          at[#at + 1] = { c.x, c.y }
          break
        end
      end
    end
  end
  return placed
end

-- ---------------------------------------------------------------- the regions of a page
-- The crystal fills everything outside a page's rectangles. `left`: the crystal's side of
-- the page; ox: the page's left edge in the drawing's x (0, or the paper width for a
-- spread's right page). rng draws the footer band's length, then on a short page the rise.
local function regions(g, left, tb, islands, rng, ox)
  ox = ox or 0
  local tw = g.textright - g.textleft
  local L0, R0 = g.textleft + ox, g.textright + ox
  local spill = tb - g.ybot > M.SPILL
  local fx = left and L0 + tw * rng.range(0.5, 0.7) or R0 - tw * rng.range(0.5, 0.7)
  local mid = (L0 + R0) / 2
  -- the crystal under the text: up to just below it, or on a short page only part way up
  local ycut = tb - M.GAPV
  if spill then ycut = rng.range(M.RISE[1], M.RISE[2]) * (tb - M.GAPV) end
  local E = {
    -- the text and everything above it (on a short page, the empty room above the cut too)
    { L0 - M.GAP, ycut, R0 + M.GAP, g.ph + 5, wx = M.DISSOLVE, wy = spill and M.DISSOLVET or M.DISSOLVEV },
    -- the page number
    { mid - 1.0, g.footy - 0.4, mid + 1.0, g.footy + 0.55, wx = 1.3, wy = 0.9 },
    -- the other side margin
    left and { R0 + M.GAP, -5, ox + g.pw + 5, g.ph + 5, wx = 2, wy = 2 }
      or { ox - 5, -5, L0 - M.GAP, g.ph + 5, wx = 2, wy = 2 },
  }
  -- footnotes (and bottom floats) set apart at the foot of a short page: a clear patch each,
  -- across the text's width, dissolving as round the page number
  for _, isl in ipairs(islands) do
    E[#E + 1] = { L0 - M.GAP, isl[2] - M.GAPV, R0 + M.GAP, isl[1] + M.GAPV, wx = 1.3, wy = 0.9 }
  end
  if not spill then                                    -- the footer band ends part way along
    E[#E + 1] = left and { fx, -5, ox + g.pw + 5, g.ph + 5, wx = M.DISSOLVE, wy = M.DISSOLVE }
      or { ox - 5, -5, fx, g.ph + 5, wx = M.DISSOLVE, wy = M.DISSOLVE }
  end
  -- how far across the page the crystal may reach (x), for the crystal's box
  local reach = spill and (left and R0 + M.GAP or L0 - M.GAP) or fx
  return { E = E, spill = spill, reach = reach, text = E[1] }
end

-- on a short page the crystal's top edge, under the text, is far more jagged than the
-- margin's sides (the user, 2026-11-11): peaks and deep bays at three scales, mostly a
-- function of x, from a stream of its own (other pages draw exactly as before)
local function jagged(T, trng)
  local t1, t2, t3 = ink.fbm1(trng, 3), ink.fbm1(trng, 3), ink.fbm1(trng, 2)
  return function(x, y)
    local dx = math.max(T[1] - x, 0, x - T[3])
    local dy = math.max(T[2] - y, 0)
    if dy <= 0 then return 0 end
    local k = dy / (dx + dy)                          -- 1 straight under the text, 0 beside it
    return k * M.SPILLJAG * (0.5 * t1(x * 0.45) + 0.32 * t2(x * 1.9 + y * 0.4) + 0.2 * t3(x * 5.5 + y * 1.5))
  end
end

-- ---------------------------------------------------------------- the crystal
-- Build, dissolve, pepper and paint the crystal. o: seed, E (the rectangles), tops (the
-- jagged edges' warps, added), rng (the edge warp's and the camera's stream), cam (cx, cy,
-- yaw sign), box (bx0, bx1, by0, by1: the drawing's region the crystal may cover), pg (the
-- region for M.pepper: pw, ph, and for a spread spine, pages), ox (the page's left edge in
-- the drawing's x) and window (x0, x1: atoms outside it are not painted; nil paints all).
local function crystal(o)
  local seed, E, rng = o.seed, o.E, o.rng
  local fa, fb = ink.fbm1(rng, 3), ink.fbm1(rng, 3)
  local fc, fd = ink.fbm1(rng, 2), ink.fbm1(rng, 2)    -- a finer warp: a jagged, broken edge
  -- how far into the crystal's room (x, y) is, in dissolve widths, warped a little; the warp
  -- vanishes at the edge itself, so nothing is ever placed inside a rectangle
  local function room(x, y)
    local d = math.huge
    for _, r in ipairs(E) do d = math.min(d, rdist(r, x, y)) end
    if d <= 0 then return 0 end
    local w = 0.24 * (fa(y * 0.6) + fb(x * 0.6)) + 0.11 * (fc(y * 3.2 + x * 1.1) + fd(x * 3.2 - y * 0.9))
    for _, top in ipairs(o.tops) do w = w + top(x, y) end
    return math.max(0.001, d + M.ROUGH * w * math.min(1, d / 0.35))
  end
  -- the camera, turned toward the text a little differently on each page (or spread)
  local at = { rng.range(0, lattice.A), rng.range(0, lattice.A), rng.range(0, lattice.A) }
  local scale = M.SCALE * M.SIZE                         -- cm per Å
  local cam = camera.new({ at = at, x = o.cx, y = o.cy, scale = scale, dist = M.DIST,
    yaw = o.yawsign * (14 + rng.sym(5)), pitch = 11 + rng.sym(4) })
  -- the slab: |s| <= T/2 across the (1-10) planes through `at`
  -- every site has i - j even; the planes are i - j = m0, m0 + 2, ..., m0 + 2 (PLANES - 1),
  -- centered on `at`
  local m0 = 2 * math.floor(((at[1] - at[2]) / lattice.Q - (M.PLANES - 1)) / 2 + 0.5)
  local m1 = m0 + 2 * (M.PLANES - 1)
  local n0 = { 1 / math.sqrt(2), -1 / math.sqrt(2), 0 }
  -- which face of the slab is toward the viewer: i - j grows away from it when fwd . n0 > 0
  local away = (cam.fwd[1] * n0[1] + cam.fwd[2] * n0[2] + cam.fwd[3] * n0[3]) > 0 and 1 or -1
  -- the faint planes behind the slab (M.BACKPLANES), on the side away from the viewer
  local b0, b1 = m0, m1
  if M.BACKPLANES > 0 then
    if away > 0 then b1 = m1 + 2 * M.BACKPLANES else b0 = m0 - 2 * M.BACKPLANES end
  end
  local T = (b1 - b0) * lattice.Q / math.sqrt(2) + 1     -- Å, for the crystal box
  -- the drawing's box the crystal may cover, and the crystal box that reaches it
  local bx0, bx1, by0, by1 = o.box[1], o.box[2], o.box[3], o.box[4]
  local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
  for _, px in ipairs({ bx0, bx1 }) do
    for _, py in ipairs({ by0, by1 }) do
      for _, d in ipairs({ -1.5 * T, 1.5 * T }) do
        for c = 1, 3 do
          local v = at[c] + cam.right[c] * (px - o.cx) / scale + cam.up[c] * (py - o.cy) / scale + cam.fwd[c] * d
          lo[c], hi[c] = math.min(lo[c], v), math.max(hi[c], v)
        end
      end
    end
  end
  local Q = lattice.Q
  local function keep(i, j, k)
    local x, y, z = i * Q, j * Q, k * Q
    if i - j < b0 or i - j > b1 then return false end
    local sx, sy = cam.project(x, y, z)
    if sx < bx0 or sx > bx1 or sy < by0 or sy > by1 then return false end
    return room(sx, sy) > 0
  end
  local pad = 6
  local L = lattice.block({
    i0 = math.floor(lo[1] / Q) - pad, i1 = math.ceil(hi[1] / Q) + pad,
    j0 = math.floor(lo[2] / Q) - pad, j1 = math.ceil(hi[2] / Q) + pad,
    k0 = math.floor(lo[3] / Q) - pad, k1 = math.ceil(hi[3] / Q) + pad,
    keep = keep,
  })
  -- the dissolve: each atom stays with the presence at its place; the ones that stay fade
  -- as the crystal thins, and keep their bonds to the ones that went, loose
  local gone, fade, base, deep = {}, {}, {}, {}
  for n, a in ipairs(L.atoms) do
    local sx, sy = cam.project(a.x, a.y, a.z)
    local rm = room(sx, sy)
    deep[n] = rm                         -- how far in: where a defect may stand (M.pepper)
    local p = smooth(rm - 0.03)
    if sitehash(seed, a.i, a.j, a.k) >= p then gone[n] = true else
      -- washed out toward the inner edge, over a wider zone than the atoms thin out in, so
      -- the last atoms are already pale and the crystal fades into the paper
      -- the option fade: 0 none, 1 the default, above 1 a wider wash
      fade[n] = 0.95 * math.min(1, M.FADE) * (1 - smooth(rm / (M.WASH * math.max(0.3, M.FADE)))) ^ 0.8
      -- planes counted from the front face: 0 .. PLANES-1 the slab, then the faint ones behind
      local k = (away > 0 and (a.i - a.j - m0) or (m1 - (a.i - a.j))) / 2
      if k <= M.PLANES - 1 then
        -- 0 on the front face, BACKFADE at the back; a slab of 4 planes or fewer steps as the
        -- default one does, so a 2-plane slab keeps its second plane (the hosts) in colour
        base[n] = M.BACKFADE * k / math.max(3, M.PLANES - 1)
      else
        local u = (k - (M.PLANES - 1)) / M.BACKPLANES          -- (0, 1] through the faint planes
        base[n] = M.BACKFAINT[1] + (M.BACKFAINT[2] - M.BACKFAINT[1]) * u
      end
    end
  end
  -- the atoms that went take their bonds with them: no bond is drawn with only one end
  -- (the user, 2026-11-11: loose half bonds toward dissolved atoms looked wrong), and an
  -- atom left with no bond at all goes too, rather than float
  for n = 1, #L.atoms do if gone[n] then lattice.remove_atom(L, n) end end
  for n, a in ipairs(L.atoms) do
    if not a.gone and #lattice.neighbors(L, n) == 0 then lattice.remove_atom(L, n) end
  end
  -- the defects, from a stream of their own (so the crystal around them is as it was)
  local placed = M.pepper(L, cam, seed, o.pg, base, fade, deep)
  -- a spread: paint only this page's atoms, and those a bond's length past its edges (the
  -- paper clips them), so every bond that crosses onto the page is drawn whole
  if o.window then
    for n, a in ipairs(L.atoms) do
      if not a.gone then
        local sx = cam.project(a.x, a.y, a.z)
        if sx < o.window[1] or sx > o.window[2] then lattice.remove_atom(L, n) end
      end
    end
  end
  ink.set_transform({ ink.CM, 0, 0, ink.CM, -(o.ox or 0) * ink.CM, 0 })
  local stats = scene.draw(L, cam, { seed = seed, rsi = M.RSI, fade = fade, base = base })
  stats.bytes = ink.flush()
  stats.placed = placed
  return stats
end

local function report(page, tb, spill, islands, stats, extra)
  texio.write_nl("log", string.format("silicium: page %d%s, text ends %.1f cm up%s, %d atoms, %d half bonds, %d hidden, %.1f MB, defects: %s",
    page, extra or "", tb, spill and (" (short page" .. (#islands > 0 and ", " .. #islands .. " footnote block(s) wrapped" or "") .. ")") or "", stats.atoms, stats.halfbonds, stats.hidden, stats.bytes / 1e6,
    #stats.placed > 0 and table.concat(stats.placed, " ") or "none"))
end

-- ---------------------------------------------------------------- one page
local function single(page, boxnum)
  local g = M.geometry()
  local seed = M.docseed * 7919 + page
  local rng = ink.rng(seed * 104729 + 11)
  local left = g.side == "left"
  -- where the text ends; a short page lets the crystal fill the room under it
  local tb, islands = M.textbottom(boxnum, g)
  tb, islands = tb or g.ybot, islands or {}
  local R = regions(g, left, tb, islands, rng)
  local pad = 0.4 * M.SIZE                             -- atoms a little past the paper's edge
  local tops = {}
  if R.spill then tops[1] = jagged(R.text, ink.rng(seed * 104729 + 29)) end
  local stats = crystal({
    seed = seed, E = R.E, rng = rng,
    tops = tops,
    cx = left and (g.textleft - M.GAP) / 2 or (g.textright + M.GAP + g.pw) / 2, cy = g.ph / 2,
    yawsign = left and 1 or -1,
    box = { left and -pad or R.reach - pad, left and R.reach + pad or g.pw + pad, -pad, g.ph + pad },
    pg = g,
  })
  report(page, tb, R.spill, islands, stats)
end

-- ---------------------------------------------------------------- a two-page spread
-- With the option spread (two-sided documents), each spread (an even page on the left, the
-- next odd page on the right) is one crystal, laid out across both pages with the spine at
-- x = paper width: it fills the two inner margins and runs over the spine, with a band
-- under each page's text running out from it (the user, 2026-12-18: the gutter column).
-- Both pages build the whole spread's crystal from the same seed and paint their own half.
-- A page cannot see its partner's text at shipout (the left page is shipped first), so each
-- page's text end and footnotes are written to the .aux file and the partner's are read
-- back from the previous run; a page with no record is taken as full. When a record
-- changes, the spreads join only after one more run (LaTeX says so at the end).
M.stored = {}                 -- from the .aux: [shipout number] = { tb, islands }
M.live = {}                   -- this run's: the same
local function parse(tb, isl)
  local islands = {}
  for a, b in tostring(isl):gmatch("([%-%d%.]+):([%-%d%.]+)") do islands[#islands + 1] = { tonumber(a), tonumber(b) } end
  return { tonumber(tb), islands }
end
function M.remember(n, tb, isl) M.stored[tonumber(n)] = parse(tb, isl) end
local function record(tb, islands)
  local parts = {}
  for _, isl in ipairs(islands) do parts[#parts + 1] = string.format("%.3f:%.3f", isl[1], isl[2]) end
  return string.format("%.3f", tb), table.concat(parts, ",")
end
-- at the end of the document: do the records read back match this run's?
function M.check()
  if not M.usedspread then return end
  for n, v in pairs(M.live) do
    local s = M.stored[n]
    local a1, b1 = record(v[1], v[2])
    local a2, b2
    if s then a2, b2 = record(s[1], s[2]) end
    if a1 ~= a2 or b1 ~= b2 then
      warn("the spreads' records have changed: rerun to get the crystal joined across the spine")
      return
    end
  end
end

local function spread(page, boxnum)
  local g = M.geometry()
  local pageno = tex.count[0]
  local isleft = pageno % 2 == 0
  local sp = pageno // 2                               -- pages 2k and 2k+1 face each other
  local seed = M.docseed * 7919 + 2 * sp + 100003
  -- this page's text, live, and its record for the partner (written in the .aux at shipout)
  local tb, islands = M.textbottom(boxnum, g)
  tb, islands = tb or g.ybot, islands or {}
  -- rounded as the record is, so both pages of a spread see the very same numbers
  local a, b = record(tb, islands)
  local mine = parse(a, b)
  M.live[page] = mine
  tex.sprint(string.format("\\csname silicium@record\\endcsname{%d}{%s}{%s}", page, a, b))
  -- the partner, from the previous run's record (none: a full page)
  local other = M.stored[isleft and page + 1 or page - 1] or { g.ybot, {} }
  -- both pages' geometry in the spread's x: the left page from 0, the right from pw
  local function pagegeom(even)
    local q = {}
    for k, v in pairs(g) do q[k] = v end
    local inch = 2.54
    q.textleft = inch + tex.hoffset * SP_CM + cm(even and "evensidemargin" or "oddsidemargin")
    q.textright = q.textleft + cm("textwidth")
    return q
  end
  local gl, gr = pagegeom(true), pagegeom(false)
  local Lrec = isleft and mine or other
  local Rrec = isleft and other or mine
  -- the regions: on the left page the crystal is on its right (the spine), and vice versa
  local Rl = regions(gl, false, Lrec[1], Lrec[2], ink.rng(seed * 104729 + 41), 0)
  local Rr = regions(gr, true, Rrec[1], Rrec[2], ink.rng(seed * 104729 + 43), g.pw)
  local E = {}
  for _, r in ipairs(Rl.E) do E[#E + 1] = r end
  for _, r in ipairs(Rr.E) do E[#E + 1] = r end
  -- a short page's jagged top, felt on its own page and fading out within 2 cm past the
  -- spine, so the edge warp is continuous across it
  local tops = {}
  local function add(R, ox, salt)
    if not R.spill then return end
    local t = jagged(R.text, ink.rng(seed * 104729 + salt))
    tops[#tops + 1] = function(x, y)
      local out = math.max(ox - x, 0, x - (ox + g.pw))
      if out >= 2 then return 0 end
      return t(x, y) * smooth(1 - out / 2)
    end
  end
  add(Rl, 0, 29)
  add(Rr, g.pw, 31)
  local rng = ink.rng(seed * 104729 + 11)
  local ox = isleft and 0 or g.pw
  local pad = 0.4 * M.SIZE
  local stats = crystal({
    seed = seed, E = E, rng = rng, tops = tops,
    cx = g.pw, cy = g.ph / 2,                          -- the camera looks at the spine
    yawsign = (sp % 2 == 0) and 1 or -1,               -- turned one way or the other, by spread
    box = { Rl.reach - pad, Rr.reach + pad, -pad, g.ph + pad },
    pg = { pw = 2 * g.pw, ph = g.ph, spine = g.pw, pages = 2 },
    ox = ox,
    window = { ox - 1.8 * M.SIZE, ox + g.pw + 1.8 * M.SIZE },
  })
  local spill = Rr.spill
  if isleft then spill = Rl.spill end
  report(page, tb, spill, islands, stats, isleft and " (spread, left)" or " (spread, right)")
end

local warned = false
function M.margin(page, boxnum)
  if M.SPREAD and M.twoside then
    M.usedspread = true
    return spread(page, boxnum)
  end
  if M.SPREAD and not warned then
    warn("spread needs a two-sided document (twoside); drawing each page on its own")
    warned = true
  end
  return single(page, boxnum)
end

return M
