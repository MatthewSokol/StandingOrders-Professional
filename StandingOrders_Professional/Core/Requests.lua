-- Core/Requests: which crafting requests you help with first, and what your bags can cover, with no WoW
-- API calls (tested offline in Tests/Core/requests_spec.lua).
--
-- A request is one recipe a crafter wants materials for:
--   { key, crafter, name, recipeID, for = customer or nil, added = time, group, items = { [itemID] = count } }
-- Groups come in a strict order (GROUPS); within a group the newest request goes first (LIFO) or the
-- oldest (FIFO). Dragging a request gives it its own score between its new neighbours, so new requests
-- still land where the rules put them. Allocation walks the list in order and gives each accepted request
-- what's left in the bags: plain and quick, no "best value" search.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Requests = {}
ns.Requests = Requests

Requests.GROUPS = {
  { id = "direct", label = "Direct requests to you", accept = true },
  { id = "self_guild", label = "Your characters in this guild", accept = true },
  { id = "self_other", label = "Your other characters", accept = true },
  { id = "guild_friend", label = "Friends in your guild", accept = true },
  { id = "friend", label = "Friends outside your guild", accept = true },
  { id = "guild_crafter", label = "Guild leader and guild crafters", accept = true },
  { id = "guild", label = "Others in your guild", accept = true },
  { id = "other", label = "Others", accept = false },
}
Requests.RANK = {}
for i, g in ipairs(Requests.GROUPS) do Requests.RANK[g.id] = i end

-- The group for what we know about a request's crafter:
-- { forMe, own, sameGuild, friend, guildmate, guildCrafter }.
function Requests.Classify(info)
  if info.forMe then return "direct" end
  if info.own then return info.sameGuild and "self_guild" or "self_other" end
  if info.friend and info.guildmate then return "guild_friend" end
  if info.friend then return "friend" end
  if info.guildCrafter then return "guild_crafter" end
  if info.guildmate then return "guild" end
  return "other"
end

-- Where the rules put a request: lower goes first. mode "lifo" (default) or "fifo".
local GROUP_STEP = 1e10
function Requests.DefaultScore(req, mode)
  local added = req.added or 0
  local within = mode == "fifo" and added or (2 ^ 31 - added)
  return (Requests.RANK[req.group] or #Requests.GROUPS) * GROUP_STEP + within
end

-- Sorts requests in place by their dragged score or the rules' score (mode), ties by key. Sets req.score.
function Requests.Sort(list, mode, custom)
  for _, r in ipairs(list) do r.score = (custom and custom[r.key]) or Requests.DefaultScore(r, mode) end
  table.sort(list, function(a, b)
    if a.score ~= b.score then return a.score < b.score end
    return a.key < b.key
  end)
  return list
end

-- The score that puts list[from] at position `to` (list sorted). Doesn't change the list.
function Requests.MoveScore(list, from, to)
  local order = {}
  for i, r in ipairs(list) do if i ~= from then order[#order + 1] = r end end
  to = math.max(1, math.min(to, #order + 1))
  local before, after = order[to - 1], order[to]
  if before and after then return (before.score + after.score) / 2 end
  -- Dragged to the top or the bottom: half a group past the end, so it stays there as new requests come in.
  if before then return before.score + GROUP_STEP / 2 end
  if after then return after.score - GROUP_STEP / 2 end
  return list[from].score
end

-- Walks the sorted list and gives each accepted request what's left of `have` ({ [itemID] = count }).
-- accepted(req) says whether it's accepted. Sets req.give ({ [itemID] = count }) and req.cover:
-- "full", "part", "none" or "rejected". Returns { [crafter] = { [itemID] = count } }, the totals per crafter.
function Requests.Allocate(list, accepted, have)
  local left, out = {}, {}
  for id, n in pairs(have or {}) do left[id] = n end
  for _, r in ipairs(list) do
    r.give = {}
    if not accepted(r) then
      r.cover = "rejected"
    else
      local want, got = 0, 0
      for id, n in pairs(r.items) do
        local g = math.min(n, left[id] or 0)
        want, got = want + n, got + g
        if g > 0 then
          r.give[id] = g
          left[id] = left[id] - g
          out[r.crafter] = out[r.crafter] or {}
          out[r.crafter][id] = (out[r.crafter][id] or 0) + g
        end
      end
      r.cover = (got >= want and want > 0) and "full" or (got > 0 and "part" or "none")
    end
  end
  return out
end

return Requests
