-- Requests you help with: your other characters' crafting lists and the lists guild members and friends
-- share, as one list in priority order (Core/Requests: group order, newest or oldest first, your own
-- moves). Each request is accepted or not (its group's default, or your choice for that one), and your bags
-- are shared out down the list: the mailbox and trade buttons, and Standing Orders: Mail through the API,
-- send exactly that. Nothing here sends anything; it only decides what the buttons offer.

local _, ns = ...
local Requests = ns.Requests

local function P()
  local db = ns.db
  db.prio = db.prio or {}
  local p = db.prio
  p.accept, p.groups, p.score = p.accept or {}, p.groups or {}, p.score or {}
  if p.groups.guild_crafter ~= nil then p.groups.guild_leader, p.groups.guild_crafter = p.groups.guild_crafter, nil end
  return p
end

local function GroupInfo(id)
  for _, g in ipairs(Requests.GROUPS) do if g.id == id then return g end end
end

-- Our other characters' requests (never a direct request: our own materials don't pay for those).
local function OwnRequests(myGuild)
  local me, out, byEntry = ns.Me(), {}, {}
  for crafter, items in pairs(ns.AllNeeds()) do
    if crafter ~= me then
      for id, item in pairs(items) do
        for _, row in ipairs(item.rows) do
          local e = row.entry
          if not e.forName and row.remaining > 0 and not ns.VendorExcluded(id, "self") then
            local r = byEntry[e]
            if not r then
              local rec = ns.FindChar(crafter)
              r = { key = ("L|%s|%d"):format(crafter, e.recipeID or 0), crafter = crafter, name = e.name, recipeID = e.recipeID,
                added = e.added or 0, items = {}, own = true,
                group = Requests.Classify({ own = true, sameGuild = myGuild ~= nil and rec ~= nil and rec.guild == myGuild }) }
              byEntry[e], out[#out + 1] = r, r
            end
            r.items[id] = (r.items[id] or 0) + row.remaining
            if item.alt then r.alts = r.alts or {}; r.alts[id] = item.alt end
          end
        end
      end
    end
  end
  return out
end

-- Guild members' and friends' requests (Share.lua), each in its group.
local function SharedRequests()
  local out = {}
  for _, r in ipairs(ns.SharedRequests and ns.SharedRequests() or {}) do
    local guildmate = ns.IsGuildMate(r.crafter)
    local rankIndex = ns.GuildRankOf(r.crafter)
    local leader = guildmate and ns.IsLeaderRank(rankIndex)
    r.group = Requests.Classify({ forMe = r.forMe, friend = ns.IsFriend(r.crafter), guildmate = guildmate, guildLeader = leader })
    r.name = r.name or ns.RecipeName(r.recipeID) or "their crafting list"
    out[#out + 1] = r
  end
  return out
end

-- Whether a request is accepted: your choice for it, else its group's default.
function ns.Accepted(r)
  local p = P()
  if p.accept[r.key] ~= nil then return p.accept[r.key] end
  if p.groups[r.group] ~= nil then return p.groups[r.group] end
  local g = GroupInfo(r.group)
  return g and g.accept or false
end

local cache
local invalidate = ns.Invalidate
function ns.Invalidate() cache = nil; invalidate() end

-- The list in order, each request with its cover ("full", "part", "none", "rejected") and give, and the
-- totals per crafter: { list, alloc = { [crafter] = { [itemID] = count } } }.
function ns.HelpList()
  if cache then return cache end
  if not ns.db then return { list = {}, alloc = {} } end
  local myGuild = GetGuildInfo and GetGuildInfo("player")
  local list = OwnRequests(myGuild)
  for _, r in ipairs(SharedRequests()) do list[#list + 1] = r end
  Requests.Sort(list, P().order or "lifo", P().score)
  local want, have, alts = {}, {}, {}
  for _, r in ipairs(list) do
    for id in pairs(r.items) do want[id] = true end
    for id, alt in pairs(r.alts or {}) do want[alt.id] = true; alts[r.crafter] = alts[r.crafter] or {}; alts[r.crafter][id] = alt end
  end
  for _, s in ipairs(ns.Stacks(want)) do have[s.id] = (have[s.id] or 0) + s.count end
  -- Ore counts toward bars a request takes it for, in whole bars.
  local pool = {}
  for id, n in pairs(have) do pool[id] = n end
  for _, byCrafter in pairs(alts) do
    for id, alt in pairs(byCrafter) do
      if not pool["ore" .. alt.id] then pool["ore" .. alt.id] = true; pool[id] = (pool[id] or 0) + math.floor((have[alt.id] or 0) / alt.ratio) end
    end
  end
  for k in pairs(pool) do if type(k) == "string" then pool[k] = nil end end
  cache = { list = list, alloc = Requests.Allocate(list, ns.Accepted, pool), have = have, alts = alts }
  return cache
end

-- What to send each crafter now: their share of your bags ({ [itemID] = count }), with ore for bars where
-- the request takes it and you have it (Core/Alternates), or nil.
function ns.AllocFor(crafter)
  local h = ns.HelpList()
  local a = h.alloc[crafter]
  if not a then return nil end
  return ns.Alternates.Substitute(a, h.have, h.alts and h.alts[crafter])
end

function ns.SetAccepted(r, on) P().accept[r.key] = on; ns.Invalidate(); ns.RefreshMarks() end
function ns.MoveRequest(from, to)
  local list = ns.HelpList().list
  local r = list[from]
  if not r then return false end
  P().score[r.key] = Requests.MoveScore(list, from, to)
  ns.Invalidate()
  return true
end
function ns.ResetRequestOrder() P().score = {}; ns.Invalidate() end
function ns.GroupLabel(id) local g = GroupInfo(id); return g and g.label or id end

---------------------------------------------------------------------------------------------------
-- Settings and commands

local ORDER = {
  { value = "lifo", text = "Newest first", tip = "Within each group, the request made last is filled first (LIFO)." },
  { value = "fifo", text = "Oldest first", tip = "Within each group, the request made first is filled first (FIFO)." },
}

ns.AddSettings(function(B)
  B.Header("Requests you help with")
  B.Note("The order the trade and mailbox buttons fill requests in: groups top to bottom. Untick a group to skip it unless you tick a request yourself.", { advanced = true })
  B.Choice("StandingOrdersProfessionalOrderDropDown", "Within a group", 130, function() return ORDER end,
    function() return P().order or "lifo" end, function(v) P().order = v; ns.Invalidate() end, { advanced = true, default = "lifo" })
  for _, g in ipairs(Requests.GROUPS) do
    B.Check(g.label, ("Accept requests from this group unless you choose otherwise for one. Default: %s."):format(g.accept and "on" or "off"),
      function() local v = P().groups[g.id]; if v == nil then return g.accept end return v end,
      function(on) P().groups[g.id] = on; ns.Invalidate() end, { advanced = true, default = g.accept })
  end
  B.Button("Reset your order", "Forget the moves you made and use the group order again.", function()
    ns.ResetRequestOrder(); ns.Print("Requests are back in the group order.")
  end, { advanced = true })
end)

local COVER = { full = "|cff40ff40your bags cover it|r", part = "|cffffd200partly in your bags|r", none = "|cff888888nothing in your bags|r",
  rejected = "|cffff6060not accepted|r" }

local function ShowList()
  local h = ns.HelpList()
  if #h.list == 0 then return ns.Print("No requests to help with right now (your other characters' lists, and guild and friends' if you use them).") end
  ns.Print("Requests you help with, in the order you'd send (what you'd send, not what you have):")
  for i, r in ipairs(h.list) do
    if i > 25 then print(("  ... and %d more"):format(#h.list - 25)); break end
    local parts = {}
    for id, n in pairs(r.items) do parts[#parts + 1] = n .. " " .. ns.ItemName(id) end
    table.sort(parts)
    print(("  %d. [%s] %s: %s%s - %s (%s)"):format(i, ns.GroupLabel(r.group), r.crafter, r.name or "?",
      r["for"] and (" for " .. r["for"]) or "", table.concat(parts, ", "), COVER[r.cover] or "?"))
  end
  print("  /sop requests accept <n> on||off||default, /sop requests move <n> <position>, /sop requests order newest||oldest, /sop requests reset")
end

ns.COMMANDS.requests = function(rest)
  local verb, a, b = rest:lower():match("^(%S*)%s*(%S*)%s*(%S*)$")
  local list = ns.HelpList().list
  if verb == "accept" then
    local r = list[tonumber(a) or 0]
    if not r then return ns.Err("No request %s: /sop requests lists them.", a) end
    if b == "default" then P().accept[r.key] = nil; ns.Invalidate()
    elseif b == "on" or b == "off" then ns.SetAccepted(r, b == "on")
    else return ns.Err("/sop requests accept <n> on||off||default") end
  elseif verb == "move" then
    if not ns.MoveRequest(tonumber(a) or 0, tonumber(b) or 0) then return ns.Err("/sop requests move <n> <position>") end
  elseif verb == "order" and (a == "newest" or a == "oldest") then
    P().order = a == "oldest" and "fifo" or "lifo"; ns.Invalidate()
  elseif verb == "reset" then
    ns.ResetRequestOrder()
  elseif verb ~= "" then
    return ns.Err("/sop requests [accept||move||order||reset]")
  end
  ShowList()
end
ns.HELP[#ns.HELP + 1] = "/sop requests - the requests you help with, in the order you'd send, and what your bags cover"
