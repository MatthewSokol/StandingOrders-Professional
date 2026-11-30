-- Core/Alternates: materials a request accepts in another form, with no WoW API calls (tested offline in
-- Tests/Core/alternates_spec.lua). Bars can come as the ore to smelt them, for a crafter with Mining. Alloys
-- (bronze, steel) need two ingredients, so they aren't listed.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Alternates = {}
ns.Alternates = Alternates

-- bar -> { id = ore, ratio = ore per bar }
Alternates.ORE = {
  [2840] = { id = 2770, ratio = 1 },   -- Copper Bar <- Copper Ore
  [3576] = { id = 2771, ratio = 1 },   -- Tin Bar <- Tin Ore
  [2842] = { id = 2775, ratio = 1 },   -- Silver Bar <- Silver Ore
  [3575] = { id = 2772, ratio = 1 },   -- Iron Bar <- Iron Ore
  [3577] = { id = 2776, ratio = 1 },   -- Gold Bar <- Gold Ore
  [3860] = { id = 3858, ratio = 1 },   -- Mithril Bar <- Mithril Ore
  [6037] = { id = 7911, ratio = 1 },   -- Truesilver Bar <- Truesilver Ore
  [12359] = { id = 10620, ratio = 1 }, -- Thorium Bar <- Thorium Ore
  [11371] = { id = 11370, ratio = 8 }, -- Dark Iron Bar <- Dark Iron Ore
}

-- The alternate form of `id`, if it has one: { id, ratio }.
function Alternates.For(id) return Alternates.ORE[id] end

-- The alternates an entry accepts, for a crafter who can use them (hasMining): { [reagentID] = { id, ratio } }.
function Alternates.ForReagents(reagents, hasMining)
  if not hasMining then return nil end
  local out
  for _, r in ipairs(reagents or {}) do
    local alt = Alternates.ORE[r.id]
    if alt then out = out or {}; out[r.id] = alt end
  end
  return out
end

-- Turns `want` ({ [itemID] = count }) into what to send from `have` ({ [itemID] = count }): each item
-- first, then its alternate (alts: { [itemID] = { id, ratio } }) for the rest. A new table.
function Alternates.Substitute(want, have, alts)
  local out = {}
  for id, n in pairs(want or {}) do
    local own = math.min(n, (have or {})[id] or 0)
    local alt = alts and alts[id]
    if alt and own < n then
      local ore = math.min((n - own) * alt.ratio, (have or {})[alt.id] or 0)
      ore = ore - ore % alt.ratio -- whole bars' worth
      if ore > 0 then out[alt.id] = (out[alt.id] or 0) + ore end
      local rest = n - own - ore / alt.ratio
      if own + rest > 0 then out[id] = own + rest end -- what's still short stays asked for in its own form
    else
      out[id] = n
    end
  end
  return out
end

return Alternates
