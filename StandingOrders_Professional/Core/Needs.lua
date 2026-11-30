-- Core/Needs: what a crafting list still needs, with no WoW API calls (tested offline in
-- Tests/Core/needs_spec.lua).
--
-- An entry is one recipe on the list:
--   { recipeID, name, count = crafts wanted, crafter = "Full Name",
--     reagents = { { id = itemID, n = per craft, name = "..." }, ... },
--     subs = { [reagentID] = { name, yield = made per craft, reagents = { { id, n, name }, ... } } } }
-- subs holds the reagents the crafter can make themselves (Mooncloth from Felcloth): the crafter makes
-- those, so other characters are asked for what goes into them.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Needs = {}
ns.Needs = Needs

local function Take(pool, id, want)
  local got = math.min(pool[id] or 0, want)
  if got > 0 then pool[id] = pool[id] - got end
  return got
end

-- The base materials of one entry, each { id, need, remaining, name }, using up `pool`
-- ({ [itemID] = count } the crafter has or has on the way) as it goes. Entries share one pool per
-- crafter, in list order, so two recipes never count the same Felcloth.
function Needs.Rows(entry, pool)
  local rows, count = {}, math.max(0, math.floor(entry.count or 0))
  local function add(r, need)
    if need <= 0 then return end
    local remaining = need - Take(pool, r.id, need)
    local alt = entry.alts and entry.alts[r.id] -- bars that can come as ore (Core/Alternates)
    if alt and remaining > 0 then
      local use = math.min(pool[alt.id] or 0, remaining * alt.ratio)
      use = use - use % alt.ratio
      if use > 0 then pool[alt.id] = pool[alt.id] - use; remaining = remaining - use / alt.ratio end
    end
    rows[#rows + 1] = { id = r.id, name = r.name, need = need, remaining = remaining, alt = alt }
  end
  for _, r in ipairs(entry.reagents or {}) do
    local need = (r.n or 1) * count
    local sub = entry.subs and entry.subs[r.id]
    if sub and need > 0 then
      local short = need - Take(pool, r.id, need)
      local crafts = math.ceil(short / math.max(1, sub.yield or 1))
      for _, s in ipairs(sub.reagents or {}) do add(s, (s.n or 1) * crafts) end
    else
      add(r, need)
    end
  end
  return rows
end

-- Everything the list needs, per crafter: { [crafter] = { [itemID] = { need, remaining, name,
-- rows = { { entry, need, remaining } } } } }. pools: { [crafter] = { [itemID] = count } } (not changed).
--
-- A direct request (entry.forName: crafted for another player, who sends the materials) is paid for only
-- by what other players sent for it (entry.funded, see Needs.Earmark), never by the crafter's own stock.
-- Those earmarked materials are set aside: the other entries can't count them. item.private is what the
-- crafter's own characters may still send (everything but direct requests).
function Needs.Compute(entries, pools)
  local out, work = {}, {}
  for _, e in ipairs(entries or {}) do
    local c = e.crafter
    if c and not work[c] then
      work[c] = {}
      for id, n in pairs((pools or {})[c] or {}) do work[c][id] = n end
      for _, d in ipairs(entries) do -- set aside what's earmarked for this crafter's direct requests
        if d.crafter == c and d.forName then
          for id, n in pairs(d.funded or {}) do work[c][id] = math.max(0, (work[c][id] or 0) - n) end
        end
      end
    end
  end
  for _, e in ipairs(entries or {}) do
    local c = e.crafter
    if c then
      out[c] = out[c] or {}
      local pool = work[c]
      if e.forName then
        pool = {}
        for id, n in pairs(e.funded or {}) do pool[id] = n end
      end
      for _, row in ipairs(Needs.Rows(e, pool)) do
        local item = out[c][row.id] or { need = 0, remaining = 0, private = 0, name = row.name, rows = {}, alt = row.alt }
        out[c][row.id] = item
        item.need, item.remaining = item.need + row.need, item.remaining + row.remaining
        if not e.forName then item.private = item.private + row.remaining end
        item.rows[#item.rows + 1] = { entry = e, need = row.need, remaining = row.remaining }
      end
    end
  end
  return out
end

-- What one character should mail to one crafter: { [itemID] = count } of the items still needed.
-- private: only what the crafter's own characters may send (direct requests left out).
function Needs.Wanted(byItem, private)
  local want = {}
  for id, item in pairs(byItem or {}) do
    local n = private and (item.private or item.remaining) or item.remaining
    if n > 0 then want[id] = n end
  end
  return want
end

-- Materials that arrived from another player (not one of the crafter's own characters): earmark them for
-- the crafter's direct requests, the sender's own first (same(a, b) compares names), then the others in
-- list order. Adds to entry.funded and sets entry.fundedBy. Returns what's left: it goes to the other
-- entries in list order like anything else in the bags.
function Needs.Earmark(entries, received, sender, same)
  local left = {}
  for id, n in pairs(received or {}) do left[id] = n end
  local order = {}
  for _, e in ipairs(entries or {}) do if e.forName and same(e.forName, sender) then order[#order + 1] = e end end
  for _, e in ipairs(entries or {}) do if e.forName and not same(e.forName, sender) then order[#order + 1] = e end end
  for _, e in ipairs(order) do
    local pool = {}
    for id, n in pairs(e.funded or {}) do pool[id] = n end
    for _, row in ipairs(Needs.Rows(e, pool)) do
      local give = math.min(row.remaining, left[row.id] or 0)
      if give > 0 then
        e.funded = e.funded or {}
        e.funded[row.id] = (e.funded[row.id] or 0) + give
        e.fundedBy = sender
        left[row.id] = left[row.id] - give
      end
    end
  end
  return left
end

-- Crafting one of a direct request uses up one craft's worth of what was earmarked for it.
function Needs.UseFunded(e)
  if not (e.forName and e.funded) then return end
  for _, row in ipairs(Needs.Rows({ reagents = e.reagents, subs = e.subs, count = 1 }, {})) do
    e.funded[row.id] = math.max(0, (e.funded[row.id] or 0) - row.need)
  end
end

-- Which bag stacks to attach to one letter. stacks: { { bag, slot, id, count } } of items this character
-- may mail. Returns { { bag, slot, id, take, split } } (split: take part of the stack) and the
-- { [itemID] = count } it covers; at most `max` attachments. Bigger stacks go first, so fewer slots.
function Needs.Plan(want, stacks, max)
  local left, by = {}, {}
  for id, n in pairs(want or {}) do left[id] = n end
  for _, s in ipairs(stacks or {}) do
    if left[s.id] then by[s.id] = by[s.id] or {}; table.insert(by[s.id], s) end
  end
  local ids = {}
  for id in pairs(by) do ids[#ids + 1] = id end
  table.sort(ids)
  local plan, sent = {}, {}
  for _, id in ipairs(ids) do
    table.sort(by[id], function(a, b) return a.count > b.count end)
    for _, s in ipairs(by[id]) do
      if #plan >= (max or 12) or left[id] <= 0 then break end
      local take = math.min(s.count, left[id])
      plan[#plan + 1] = { bag = s.bag, slot = s.slot, id = id, take = take, split = take < s.count }
      left[id], sent[id] = left[id] - take, (sent[id] or 0) + take
    end
  end
  return plan, sent
end

-- Mail on its way to a crafter, counted as theirs until it arrives: letters = { { token, t, items =
-- { [itemID] = n } } }. Drops letters seen in the inbox (counted there) or taken, and letters older than
-- `maxAge` seconds at `now` (delivered by then). Returns the kept letters and their totals.
function Needs.Transit(letters, now, inboxTokens, maxAge)
  local kept, totals = {}, {}
  for _, l in ipairs(letters or {}) do
    local gone = (inboxTokens and inboxTokens[l.token]) or l.taken or (now and l.t and now - l.t > (maxAge or 3600))
    if not gone then
      kept[#kept + 1] = l
      for id, n in pairs(l.items or {}) do totals[id] = (totals[id] or 0) + n end
    end
  end
  return kept, totals
end

-- "[SOP:k3f9a]" in a subject -> "k3f9a".
function Needs.Token(subject) return subject and subject:match("%[SOP:(%w+)%]") end

return Needs
