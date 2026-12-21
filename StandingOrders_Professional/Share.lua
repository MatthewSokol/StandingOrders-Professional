-- Guild and friends (optional, all off until switched on): share what your crafting list still needs with
-- your guild and your online friends, and use the lists they share, so you can trade or mail them the
-- materials (Trade.lua, Mail.lua: a fill button each, never automatic). Lists go out at login, every few
-- minutes and on Share now; lists come in silently. Only lists of your own faction and ruleset are used,
-- since those are the players you can trade and mail. The wire format and its checks are Core/Sync.lua.

local _, ns = ...
local Sync, Names = ns.Sync, ns.Names
local PREFIX = "SOProf"
local EVERY = { 5, 10, 15, 30, 60 } -- minutes
local MAX_AGE = 24 * 3600          -- shared lists older than this are ignored
local assembler = Sync.NewAssembler()
local queue, pumping, ticker = {}, false, nil
local replied = {} -- sender -> when we last answered their request
local stats = { sent = 0, received = 0, refused = 0 }
ns.ShareStats = stats

local function S()
  local db = ns.db
  db.share = db.share or { every = 10 }
  return db.share
end

---------------------------------------------------------------------------------------------------
-- Who's who. Forever names have surnames, and addon messages may name the sender "Name-Server" or
-- "Name Surname": compare without the server part, case-insensitively.

local function Norm(name)
  if type(name) ~= "string" then return "" end
  name = (Ambiguate and Ambiguate(name, "none")) or name
  return (name:gsub("%-.*$", ""):lower():gsub("%s+", " "):match("^%s*(.-)%s*$"))
end
ns.NormName = Norm

local function OnlineFriends()
  local out, FL = {}, C_FriendList
  if not (FL and FL.GetNumFriends) then return out end
  for i = 1, math.min(FL.GetNumFriends() or 0, 100) do
    local info = FL.GetFriendInfoByIndex(i)
    if info and info.connected and info.name then out[#out + 1] = info.name end
  end
  return out
end

local function IsFriend(sender)
  local n = Norm(sender)
  local FL = C_FriendList
  for i = 1, math.min(FL and FL.GetNumFriends and FL.GetNumFriends() or 0, 100) do
    local info = FL.GetFriendInfoByIndex(i)
    if info and Norm(info.name) == n then return true end
  end
  return false
end

-- The guild roster entry for a name: rankIndex (0 = guild leader) and rankName, or nil.
local function RosterEntry(sender)
  if not (IsInGuild and IsInGuild() and GetGuildRosterInfo) then return nil end
  local n = Norm(sender)
  for i = 1, math.min(GetNumGuildMembers() or 0, 1000) do
    local name, rankName, rankIndex = GetGuildRosterInfo(i)
    if name and (Norm(name) == n or Norm((name:gsub("%-", " "))) == n) then return rankIndex or 99, rankName end
  end
end
local function IsGuildMate(sender) return RosterEntry(sender) ~= nil end
ns.IsFriend = function(name) return IsFriend(name) end
ns.IsGuildMate, ns.GuildRankOf = IsGuildMate, RosterEntry

---------------------------------------------------------------------------------------------------
-- Sending: a small queue, a few messages a second, so the server never drops them.

local function Pump()
  local m = table.remove(queue, 1)
  if not m then pumping = false; return end
  local send = C_ChatInfo and C_ChatInfo.SendAddonMessage
  if send then pcall(send, PREFIX, m.msg, m.channel, m.target); stats.sent = stats.sent + 1; ns.LagCount("msg_sent", 1) end
  C_Timer.After(0.25, Pump)
end

function ns.ShareQueueLength() return #queue end

local function Queue(msgs, channel, target)
  if ns.DemoBlocked(true) then return end -- nothing other players can see while the demo is on
  for _, msg in ipairs(msgs) do queue[#queue + 1] = { msg = msg, channel = channel, target = target } end
  if not pumping and #queue > 0 then pumping = true; C_Timer.After(0, Pump) end
end

-- Our crafters' missing materials, per request (recipe and customer) and material:
-- { [crafter] = { { id, n, r, a, f } } } (this ruleset and faction).
local function MyLists()
  local out, gold = {}, {}
  for crafter, items in pairs(ns.AllNeeds()) do
    for id, item in pairs(items) do
      for _, row in ipairs(item.rows) do
        local e = row.entry
        if row.remaining > 0 and ns.VendorExcluded(id, e.forName and "direct" or "open") then
          -- Left out: a direct request asks for its gold value instead, when the price is known.
          local price = e.forName and ns.VendorPrice(id)
          if price then gold[e] = (gold[e] or 0) + price * row.remaining end
        elseif row.remaining > 0 then
          out[crafter] = out[crafter] or {}
          table.insert(out[crafter], { id = id, n = row.remaining, r = e.recipeID, a = e.added, f = e.forName, o = item.alt ~= nil or nil })
        end
      end
    end
  end
  for e, copper in pairs(gold) do
    out[e.crafter] = out[e.crafter] or {}
    table.insert(out[e.crafter], { id = 0, n = copper, r = e.recipeID, a = e.added, f = e.forName })
  end
  return out
end
ns.MyShareLists = MyLists

local function Encoded()
  local _, ruleset, faction = ns.Me()
  return Sync.Encode(ns.db.owner, time(), faction, ruleset, MyLists())
end

-- Sends our list to the guild and online friends, as switched on. Returns how many it went to.
function ns.ShareNow()
  local n, msgs = 0, nil
  if S().guild and IsInGuild and IsInGuild() then
    msgs = msgs or Encoded()
    Queue(msgs, "GUILD"); n = n + 1
  end
  if S().friends then
    for _, name in ipairs(OnlineFriends()) do
      msgs = msgs or Encoded()
      Queue(msgs, "WHISPER", name); n = n + 1
      if n > 20 then break end
    end
  end
  ns.Debug("shared the crafting list with %d channel(s)", n)
  return n
end

-- Pushes our list to one player now (they keep it if we're their guild member or friend).
function ns.PushTo(name)
  if ns.DemoBlocked() then return end
  name = Names.Clean(name)
  if not name then return ns.Err("/sop push <character> sends your list to one guild member or friend.") end
  Queue(Encoded(), "WHISPER", name)
  ns.Print("Sent your crafting list to %s.", name)
end

-- Asks guild members (and online friends) for their lists.
local function AskForLists()
  if not S().use then return end
  local q = { Sync.Request(ns.db.owner) }
  if IsInGuild and IsInGuild() then Queue(q, "GUILD") end
  for _, name in ipairs(OnlineFriends()) do Queue(q, "WHISPER", name) end
end
ns.AskForLists = AskForLists

local function Restart()
  if ticker and ticker.Cancel then ticker:Cancel() end
  ticker = nil
  if not (S().guild or S().friends) then return end
  local every = (S().every or 10) * 60
  if C_Timer.NewTicker then ticker = C_Timer.NewTicker(every, ns.ShareNow) end
end
ns.RestartSharing = Restart

---------------------------------------------------------------------------------------------------
-- Receiving: silently, from guild members and friends only, this faction and ruleset only.

-- Requests in the lists guild members and friends share (Sync.Requests), our own characters left out.
-- With "use shared lists" off, only direct requests to one of your characters count.
local requestCache, remoteCache
function ns.SharedRequests()
  if not ns.db then return {} end
  if requestCache then return requestCache end
  local me, ruleset, faction = ns.Me()
  requestCache = {}
  for _, r in ipairs(Sync.Requests(ns.db.remote, faction, ruleset, ns.db.owner, time(), MAX_AGE)) do
    if not (ns.FindChar(r.crafter) or Norm(r.crafter) == Norm(me)) then
      r.forMe = r["for"] ~= nil and (ns.FindChar(r["for"]) ~= nil or Norm(r["for"]) == Norm(me)) or nil
      if S().use or r.forMe then requestCache[#requestCache + 1] = r end
    end
  end
  return requestCache
end

-- The same, added up per crafter and material: { [crafter] = { [itemID] = { n, r, owner } } }.
function ns.RemoteNeeds()
  if remoteCache then return remoteCache end
  remoteCache = {}
  for _, req in ipairs(ns.SharedRequests()) do
    remoteCache[req.crafter] = remoteCache[req.crafter] or {}
    for id, n in pairs(req.items) do
      local it = remoteCache[req.crafter][id] or { n = 0, r = req.recipeID, owner = req.owner }
      it.n = it.n + n
      remoteCache[req.crafter][id] = it
    end
  end
  return remoteCache
end
local invalidate = ns.Invalidate
function ns.Invalidate() requestCache, remoteCache = nil, nil; invalidate() end

-- The recipe's name from its ID (a recipe's ID is its spell's).
function ns.RecipeName(r)
  if not r then return nil end
  local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(r)) or (GetSpellInfo and GetSpellInfo(r))
  return name
end

function ns.OnAddonMessage(prefix, text, channel, sender)
  if prefix ~= PREFIX or not ns.db then return end
  ns.LagCount("msg_received", 1)
  local m = Sync.Parse(text)
  if not m then stats.refused = stats.refused + 1; return end
  if m.owner == ns.db.owner then return end -- our own, echoed back by the guild channel
  local trusted = channel == "GUILD" or (channel == "WHISPER" and (IsFriend(sender) or IsGuildMate(sender)))
  if not trusted then stats.refused = stats.refused + 1; ns.Debug("ignored a list from %s (not a guild member or friend)", tostring(sender)); return end
  if m.kind == "Q" then
    local now = GetTime()
    local shares = (channel == "GUILD" and S().guild) or (channel == "WHISPER" and S().friends)
    if shares and (not replied[sender] or now - replied[sender] > 60) then
      replied[sender] = now
      C_Timer.After(1 + (math.random(0, 30) / 10), function() Queue(Encoded(), "WHISPER", sender) end)
    end
    return
  end
  local list = assembler:Add(m, time())
  if not list then return end
  local _, ruleset, faction = ns.Me()
  if list.faction ~= faction or list.ruleset ~= ruleset then stats.refused = stats.refused + 1; return end
  if Sync.Store(ns.db.remote, list) then
    stats.received = stats.received + 1
    ns.Debug("list from %s: %d crafter(s)", tostring(sender), (function() local n = 0 for _ in pairs(list.crafters) do n = n + 1 end return n end)())
    ns.Journal("acc-share-received", true, "list stored")
    ns.Invalidate()
    ns.RefreshMarks()
  end
end

---------------------------------------------------------------------------------------------------
-- Settings and commands

local function Count()
  local players, crafters = 0, 0
  for _ in pairs(ns.db.remote) do players = players + 1 end
  for _ in pairs(ns.RemoteNeeds()) do crafters = crafters + 1 end
  return players, crafters
end

ns.AddSettings(function(B)
  B.Header("Guild and friends")
  B.Note("Share what your crafting list still needs with players of your faction and ruleset. Nothing is traded or mailed without your click.")
  B.Check("Share my list with my guild", "Your guild members who use this addon see what your crafters still need.",
    function() return S().guild end, function(on) S().guild = on; Restart(); if on then ns.ShareNow() end end)
  B.Check("Share my list with online friends", "Your online friends who use this addon see what your crafters still need.",
    function() return S().friends end, function(on) S().friends = on; Restart(); if on then ns.ShareNow() end end,
    { advanced = true, default = false })
  B.Check("Use lists guild members and friends share", "Their needs show on your tooltips, and the trade and mailbox fill buttons offer them.",
    function() return S().use end, function(on) S().use = on; ns.Invalidate(); if on then AskForLists() end end)
  local choices = {}
  for _, m in ipairs(EVERY) do choices[#choices + 1] = { value = m, text = m .. " minutes", tip = ("Send your list again every %d minutes while you play."):format(m) } end
  B.Choice("StandingOrdersProfessionalEveryDropDown", "Share again every", 110, function() return choices end,
    function() return S().every end, function(v) S().every = v; Restart() end, { advanced = true, default = 10 })
  B.Button("Share now", "Send your list to your guild and friends now, and ask for theirs.", function()
    local n = ns.ShareNow(); AskForLists()
    ns.Print(n > 0 and "Shared your crafting list." or "Sharing is off: tick Share with guild or friends first.")
  end, { advanced = true })
end)

local function OnOff(word) if word == "on" then return true elseif word == "off" then return false end end

-- A value as players scan for it: in capitals and colored, since chat text can't be bold.
local function Value(on, text)
  return (on and "|cff40ff40" or "|cffff6060") .. (text or (on and "ON" or "OFF")) .. "|r"
end

-- /sop sharing: the settings, one per line.
local function ShowSharing()
  local players, crafters = Count()
  local _, ruleset, faction = ns.Me()
  ns.Print("Sharing (%s, %s):", tostring(ruleset), tostring(faction))
  print("  \226\128\162 Share my list with my guild: " .. Value(S().guild))
  print("  \226\128\162 Share my list with online friends: " .. Value(S().friends))
  print("  \226\128\162 Use lists guild members and friends share: " .. Value(S().use))
  print("  \226\128\162 Share again every: " .. Value(true, S().every .. " MINUTES"))
  print(("  \226\128\162 Lists from |cffffffff%d|r players; |cffffffff%d|r crafters need something you can see."):format(players, crafters))
  print("  Change: /sop sharing guild||friends||use on||off, /sop sharing every <minutes>. Send now: /sop share.")
end

-- /sop sharing [guild||friends||use on||off] [every <minutes>]: change a setting, then show them all.
ns.COMMANDS.sharing = function(rest)
  local what, word = rest:lower():match("^(%S*)%s*(%S*)$")
  local on = OnOff(word)
  if (what == "guild" or what == "friends" or what == "use") and on ~= nil then
    S()[what] = on; Restart(); ns.Invalidate()
    if on and what ~= "use" then ns.ShareNow() elseif on then AskForLists() end
  elseif what == "every" and tonumber(word) then
    S().every = math.max(1, math.min(120, math.floor(tonumber(word)))); Restart()
  elseif what ~= "" then
    return ns.Err("/sop sharing guild||friends||use on||off, or /sop sharing every <minutes>.")
  end
  ShowSharing()
end

-- /sop share (and /sop sync): send our list now and ask for theirs.
local function ShareCommand(rest)
  if rest ~= "" then return ns.COMMANDS.sharing(rest) end -- "/sop share guild on" still changes the setting
  if ns.DemoBlocked() then return end
  local n = ns.ShareNow(); AskForLists()
  ns.Print(n > 0 and "Sent your crafting list to your guild and friends, and asked for theirs."
    or "Sharing is off, so nothing was sent: /sop sharing guild on, or /sop sharing friends on.")
end
ns.COMMANDS.share, ns.COMMANDS.sync = ShareCommand, ShareCommand
ns.COMMANDS.push = function(rest) ns.PushTo(rest) end
ns.HELP[#ns.HELP + 1] = "/sop share - send your list to your guild and friends now (/sop sync too); /sop push <name> - to one player"
ns.HELP[#ns.HELP + 1] = "/sop sharing - the sharing settings; /sop sharing guild||friends||use on||off, /sop sharing every <minutes>"

---------------------------------------------------------------------------------------------------

table.insert(ns.LOGIN, function()
  local db = ns.db
  db.share = db.share or {}
  if db.share.every == nil then db.share.every = 10 end
  if db.remoteFormat ~= 2 then db.remote, db.remoteFormat = {}, 2 end -- lists saved by earlier builds had another shape
  db.remote = db.remote or {}
  if not db.owner then db.owner = ("%x%x"):format(time() % 2147483647, math.random(0, 16777215)) end
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
  Restart()
  -- A few seconds after login: our list out, theirs in.
  C_Timer.After(8, function() ns.ShareNow(); AskForLists() end)
end)

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "CHAT_MSG_ADDON")
f:SetScript("OnEvent", function(_, _, ...) ns.OnAddonMessage(...) end)
