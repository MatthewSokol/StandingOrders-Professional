-- Core/Sync: the wire format for sharing crafting needs with guild members and friends, with no WoW API
-- calls (tested offline in Tests/Core/sync_spec.lua).
--
-- What's shared is only what other players need to help: per crafter, each material still missing, how
-- many, and the recipe it's for. An account sends its list as one header and its parts:
--   B^1^<owner>^<stamp>^<faction>^<ruleset>^<parts>
--   P^<owner>^<stamp>^<i>^<crafter>^<itemID>:<count>:<recipeID>,...
-- and asks for others' lists with  Q^1^<owner>.  <owner> is a random id per account (so an account's newest
-- list replaces its older one, whichever of its characters sent it); <stamp> is the send time.
-- Everything received is untrusted: Parse checks every field and the Assembler caps sizes.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Sync = {}
ns.Sync = Sync

Sync.VERSION = 1
Sync.MAX_LEN = 240      -- addon messages carry 255 characters
Sync.MAX_PARTS = 20
Sync.MAX_CRAFTERS = 8   -- per account
Sync.MAX_ITEMS = 60     -- per crafter
Sync.MAX_OWNERS = 60    -- lists kept from other accounts
Sync.FACTIONS = { Horde = true, Alliance = true }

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

-- The messages for one account's list. crafters: { [name] = { [itemID] = { n = count, r = recipeID } } }.
function Sync.Encode(owner, stamp, faction, ruleset, crafters)
  local parts, names = {}, {}
  for name in pairs(crafters or {}) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local ids = {}
    for id in pairs(crafters[name]) do ids[#ids + 1] = id end
    table.sort(ids)
    local head = ("P^%s^%d^%%d^%s^"):format(owner, stamp, (name:gsub("%%", "%%%%")))
    local items = {}
    local function flush()
      if #items > 0 then parts[#parts + 1] = head .. table.concat(items, ","); items = {} end
    end
    for _, id in ipairs(ids) do
      local it = crafters[name][id]
      local s = ("%d:%d:%d"):format(id, it.n, it.r or 0)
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
      local a, b, c = entry:match("^(%d+):(%d+):(%d+)$")
      local id, n, r = Int(a, 1, 9999999), Int(b, 1, 9999), Int(c, 0, 9999999)
      if not (id and n and r) then return nil, "item" end
      items[id] = { n = n, r = r > 0 and r or nil }
    end
    return { kind = "P", owner = f[2], stamp = stamp, index = i, crafter = crafter, items = items }
  end
  return nil, "kind"
end

-- Puts headers and parts back together. Add(msg, now) returns the whole list once its header and every
-- part are in: { owner, stamp, faction, ruleset, t = now, crafters = { [name] = { [id] = { n, r } } } }.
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
        c, p.ncrafters = { n = 0, items = {} }, p.ncrafters + 1
        p.crafters[m.crafter] = c
      end
      for id, it in pairs(c and m.items or {}) do
        if not c.items[id] and c.n < Sync.MAX_ITEMS then c.items[id], c.n = it, c.n + 1 end
      end
    end
    if p.head and p.count >= p.head.parts then
      pending[key] = nil
      local crafters = {}
      for name, c in pairs(p.crafters) do crafters[name] = c.items end
      return { owner = m.owner, stamp = m.stamp, faction = p.head.faction, ruleset = p.head.ruleset, t = now, crafters = crafters }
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

-- What others' lists need, for this faction and ruleset, from lists no older than maxAge seconds:
-- { [crafter] = { [itemID] = { n, r, owner } } }. Our own account (myOwner) is left out.
function Sync.Needs(cache, faction, ruleset, myOwner, now, maxAge)
  local out, newest = {}, {}
  for owner, l in pairs(cache or {}) do
    if owner ~= myOwner and l.faction == faction and l.ruleset == ruleset and now - l.t <= maxAge then
      for crafter, items in pairs(l.crafters) do
        if not newest[crafter] or l.stamp > newest[crafter] then
          newest[crafter] = l.stamp
          out[crafter] = {}
          for id, it in pairs(items) do
            if it.n > 0 then out[crafter][id] = { n = it.n, r = it.r, owner = owner } end
          end
        end
      end
    end
  end
  return out
end

-- Counts down what we gave a crafter (a trade or a letter) until their next list arrives.
function Sync.Subtract(cache, crafter, given)
  for _, l in pairs(cache or {}) do
    local items = l.crafters[crafter]
    for id, n in pairs(items and given or {}) do
      if items[id] then items[id].n = math.max(0, items[id].n - n) end
    end
  end
end

return Sync
