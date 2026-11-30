-- Core/Sync: the wire format for sharing crafting needs with guild members and friends, with no WoW API
-- calls (tested offline in Tests/Core/sync_spec.lua).
--
-- What's shared is only what other players need to help: per crafter and request, each material still
-- missing, how many, the recipe, when it was asked for, and for a direct request who it's for. An account sends its list as one header and its parts:
--   B^1^<owner>^<stamp>^<faction>^<ruleset>^<parts>
--   P^<owner>^<stamp>^<i>^<crafter>^<itemID>:<count>:<recipeID>[:<asked>[:<for>]],...
-- and asks for others' lists with  Q^1^<owner>.  <owner> is a random id per account (so an account's newest
-- list replaces its older one, whichever of its characters sent it); <stamp> is the send time.
-- Everything received is untrusted: Parse checks every field and the Assembler caps sizes.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Sync = {}
ns.Sync = Sync

Sync.VERSION = 2
Sync.MAX_LEN = 240      -- addon messages carry 255 characters
Sync.MAX_PARTS = 20
Sync.MAX_CRAFTERS = 8   -- per account
Sync.MAX_ITEMS = 60     -- per crafter
Sync.MAX_OWNERS = 60    -- lists kept from other accounts
Sync.FACTIONS = { Horde = true, Alliance = true }
Sync.Alternates = ns.Alternates -- Core/Alternates, when loaded first (the TOC and the specs load it before)

-- A character name as it may travel: 2 to 40 characters, none of the separators, no WoW escape (|).
function Sync.CleanName(s)
  if type(s) ~= "string" then return nil end
  s = s:match("^%s*(.-)%s*$")
  if #s < 2 or #s > 40 or s:find("[%^:,|%c]") then return nil end
  return s
end

local function Int(s, lo, hi)
  local n = tonumber(s)
  if not n or n ~= math.floor(n) or n < lo or n > hi then return nil end
  return n
end

-- The messages for one account's list. crafters: { [name] = { { id, n, r, a, f }, ... } }: per request
-- and material, how many are still missing (n), the recipe (r), when it was asked for (a) and, for a
-- direct request, who it's for (f).
function Sync.Encode(owner, stamp, faction, ruleset, crafters)
  local parts, names = {}, {}
  for name in pairs(crafters or {}) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local head = ("P^%s^%d^%%d^%s^"):format(owner, stamp, (name:gsub("%%", "%%%%")))
    local items = {}
    local function flush()
      if #items > 0 then parts[#parts + 1] = head .. table.concat(items, ","); items = {} end
    end
    for _, it in ipairs(crafters[name]) do
      local s = ("%d:%d:%d"):format(it.id, it.n, it.r or 0)
      if it.a or it.f or it.o then s = s .. ":" .. math.floor(it.a or 0) end
      if it.f or it.o then s = s .. ":" .. (it.f or ""):gsub("%%", "%%%%") end
      if it.o then s = s .. ":o" end
      if #head + 3 + #table.concat(items, ",") + 1 + #s > Sync.MAX_LEN then flush() end
      items[#items + 1] = s
    end
    flush()
  end
  local out = { ("B^%d^%s^%d^%s^%s^%d"):format(Sync.VERSION, owner, stamp, faction, ruleset, #parts) }
  for i, p in ipairs(parts) do out[#out + 1] = p:format(i) end
  return out
end

function Sync.Request(owner) return ("Q^%d^%s"):format(Sync.VERSION, owner) end

-- One material of a part: "id:n:r", "id:n:r:a" or "id:n:r:a:for". Returns the item or nil.
local function Item(entry)
  local f = {}
  for field in (entry .. ":"):gmatch("([^:]*):") do f[#f + 1] = field end
  if #f < 3 or #f > 6 then return nil end
  local id = Int(f[1], 0, 9999999) -- 0: gold, in copper, for vendor items left out of a direct request
  local n, r = Int(f[2], 1, id == 0 and 99999999 or 9999), Int(f[3], 0, 9999999)
  local added = f[4] and f[4] ~= "" and Int(f[4], 0, 2 ^ 31) or nil
  local who = f[5] and f[5] ~= "" and Sync.CleanName(f[5]) or nil
  if not (id and n and r) or (f[4] and f[4] ~= "" and not added) or (f[5] and f[5] ~= "" and not who) then return nil end
  if f[6] and f[6] ~= "o" then return nil end
  return { id = id, n = n, r = r > 0 and r or nil, a = added, f = who, o = f[6] == "o" or nil }
end

-- A message as a table ({ kind = "B"|"P"|"Q", ... }), or nil and why.
function Sync.Parse(msg)
  if type(msg) ~= "string" or #msg > 255 then return nil, "size" end
  local f = {}
  for field in (msg .. "^"):gmatch("([^%^]*)%^") do f[#f + 1] = field end
  local kind = f[1]
  if kind == "Q" and #f == 3 and Int(f[2], 1, 99) and f[3]:match("^%w+$") and #f[3] <= 16 then
    return { kind = "Q", version = Int(f[2], 1, 99), owner = f[3] }
  elseif kind == "B" and #f == 7 then
    local v, stamp, n = Int(f[2], 1, 99), Int(f[4], 0, 2 ^ 31), Int(f[7], 0, Sync.MAX_PARTS)
    if not (v and stamp and n and f[3]:match("^%w+$") and #f[3] <= 16) then return nil, "header" end
    if not Sync.FACTIONS[f[5]] or #f[6] > 40 or f[6]:find("[|%c]") then return nil, "place" end
    return { kind = "B", version = v, owner = f[3], stamp = stamp, faction = f[5], ruleset = f[6], parts = n }
  elseif kind == "P" and #f == 6 then
    local stamp, i, crafter = Int(f[3], 0, 2 ^ 31), Int(f[4], 1, Sync.MAX_PARTS), Sync.CleanName(f[5])
    if not (stamp and i and crafter and f[2]:match("^%w+$") and #f[2] <= 16) then return nil, "part" end
    local items = {}
    for entry in f[6]:gmatch("[^,]+") do
      local it = Item(entry)
      if not it then return nil, "item" end
      items[#items + 1] = it
    end
    return { kind = "P", owner = f[2], stamp = stamp, index = i, crafter = crafter, items = items }
  end
  return nil, "kind"
end

-- Puts headers and parts back together. Add(msg, now) returns the whole list once its header and every
-- part are in: { owner, stamp, faction, ruleset, t = now, crafters = { [name] = { { id, n, r, a, f } } } }.
-- Unfinished lists are dropped after 30 seconds.
function Sync.NewAssembler()
  local pending = {}
  local A = {}
  function A:Add(m, now)
    for k, p in pairs(pending) do if now - p.t > 30 then pending[k] = nil end end
    if not m or (m.kind ~= "B" and m.kind ~= "P") then return nil end
    local key = m.owner .. ":" .. m.stamp
    local p = pending[key] or { t = now, got = {}, count = 0, crafters = {}, ncrafters = 0 }
    pending[key] = p
    if m.kind == "B" then
      p.head = m
    elseif not p.got[m.index] then
      p.got[m.index], p.count = true, p.count + 1
      local c = p.crafters[m.crafter]
      if not c and p.ncrafters < Sync.MAX_CRAFTERS then
        c, p.ncrafters = {}, p.ncrafters + 1
        p.crafters[m.crafter] = c
      end
      for _, it in ipairs(c and m.items or {}) do
        if #c < Sync.MAX_ITEMS then c[#c + 1] = it end
      end
    end
    if p.head and p.count >= p.head.parts then
      pending[key] = nil
      return { owner = m.owner, stamp = m.stamp, faction = p.head.faction, ruleset = p.head.ruleset, t = now, crafters = p.crafters }
    end
  end
  return A
end

-- Keeps the newest list per account, at most MAX_OWNERS (the oldest go first). Never older over newer.
function Sync.Store(cache, list)
  local old = cache[list.owner]
  if old and old.stamp > list.stamp then return false end
  cache[list.owner] = list
  local n, oldest, oldestKey = 0, nil, nil
  for k, l in pairs(cache) do
    n = n + 1
    if not oldest or l.t < oldest then oldest, oldestKey = l.t, k end
  end
  if n > Sync.MAX_OWNERS then cache[oldestKey] = nil end
  return true
end

-- Others' requests, for this faction and ruleset, from lists no older than maxAge seconds: one per
-- crafter, recipe and customer: { key, owner, crafter, recipeID, added, for, items = { [itemID] = n } }.
-- Our own account (myOwner) is left out; a crafter in two accounts' lists counts from the newest.
function Sync.Requests(cache, faction, ruleset, myOwner, now, maxAge)
  local newest = {}
  for owner, l in pairs(cache or {}) do
    if owner ~= myOwner and l.faction == faction and l.ruleset == ruleset and now - l.t <= maxAge then
      for crafter in pairs(l.crafters) do
        if not newest[crafter] or l.stamp > newest[crafter].stamp then newest[crafter] = l end
      end
    end
  end
  local out, byKey = {}, {}
  for crafter, l in pairs(newest) do
    for _, it in ipairs(l.crafters[crafter]) do
      if it.n > 0 then
        local key = ("%s|%s|%d|%s"):format(l.owner, crafter, it.r or 0, it.f or "")
        local req = byKey[key]
        if not req then
          req = { key = key, owner = l.owner, crafter = crafter, recipeID = it.r, added = it.a or l.stamp, ["for"] = it.f, items = {} }
          byKey[key], out[#out + 1] = req, req
        end
        if it.id == 0 then req.gold = (req.gold or 0) + it.n
        else
          req.items[it.id] = (req.items[it.id] or 0) + it.n
          if it.o and Sync.Alternates then
            local alt = Sync.Alternates.For(it.id)
            if alt then req.alts = req.alts or {}; req.alts[it.id] = alt end
          end
        end
      end
    end
  end
  return out
end

-- The same, added up per crafter and material: { [crafter] = { [itemID] = { n, r, owner } } }.
function Sync.Needs(cache, faction, ruleset, myOwner, now, maxAge)
  local out = {}
  for _, req in ipairs(Sync.Requests(cache, faction, ruleset, myOwner, now, maxAge)) do
    out[req.crafter] = out[req.crafter] or {}
    for id, n in pairs(req.items) do
      local it = out[req.crafter][id] or { n = 0, r = req.recipeID, owner = req.owner }
      it.n = it.n + n
      out[req.crafter][id] = it
    end
  end
  return out
end

-- Counts down what we gave a crafter (a trade or a letter) until their next list arrives.
function Sync.Subtract(cache, crafter, given)
  for _, l in pairs(cache or {}) do
    local left = {}
    for id, n in pairs(given or {}) do left[id] = n end
    for _, it in ipairs(l.crafters[crafter] or {}) do
      local g = math.min(it.n, left[it.id] or 0)
      if g > 0 then it.n, left[it.id] = it.n - g, left[it.id] - g end
    end
  end
end

return Sync
