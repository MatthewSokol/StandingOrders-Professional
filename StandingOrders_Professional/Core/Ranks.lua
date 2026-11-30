-- Core/Ranks: which guild ranks count as "guild leaders", and noticing when the guild's ranks moved, with
-- no WoW API calls (tested offline in Tests/Core/ranks_spec.lua).
--
-- The choice is kept as { [rankIndex] = rankName } (rankIndex 0 is the guild master, as the roster gives
-- it). The name is kept so a change shows: if a rank is inserted ("Officer Alt"), "Crafter" moves from 2 to
-- 3 and rank 2 is something else now, so the choice needs checking.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Ranks = {}
ns.Ranks = Ranks

-- The default: the guild master and the first officer rank. current: { [rankIndex] = rankName }.
function Ranks.Default(current)
  local out = {}
  for i = 0, 1 do if current[i] then out[i] = current[i] end end
  return out
end

-- Where the saved choice no longer matches the guild: { { index, name, now = new index or nil, there = the
-- name at the old index now } }, by old index.
function Ranks.Changes(saved, current)
  local out = {}
  for i, name in pairs(saved or {}) do
    if current[i] ~= name then
      local now
      for j, n in pairs(current) do if n == name then now = j end end
      out[#out + 1] = { index = i, name = name, now = now, there = current[i] }
    end
  end
  table.sort(out, function(a, b) return a.index < b.index end)
  return out
end

-- The same choice by name: each rank where its name is now (dropped if the guild no longer has it).
function Ranks.Follow(saved, current)
  local out = {}
  for _, name in pairs(saved or {}) do
    for j, n in pairs(current) do if n == name then out[j] = name end end
  end
  return out
end

-- One change in words. Ranks are numbered from 1 for players (the guild master is rank 1).
function Ranks.Describe(c)
  if c.now then return ("\"%s\" was rank %d and is rank %d now"):format(c.name, c.index + 1, c.now + 1) end
  if c.there then return ("rank %d was \"%s\" and is \"%s\" now"):format(c.index + 1, c.name, c.there) end
  return ("\"%s\" (rank %d) is gone"):format(c.name, c.index + 1)
end

-- A short key for a set of changes, so the same alarm isn't raised twice in a session.
function Ranks.Signature(changes)
  local parts = {}
  for _, c in ipairs(changes) do parts[#parts + 1] = c.index .. ":" .. c.name .. ":" .. tostring(c.now) end
  return table.concat(parts, ";")
end

return Ranks
