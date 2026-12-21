-- Standing Orders: Professional: an account-wide crafting list. A crafter puts a recipe on it (the
-- profession window's button, or /sop add); every other character then sees which of its materials the
-- crafter still lacks (tooltips and bag marks, Marks.lua) and mails exactly that with one click per
-- letter at a mailbox (Mail.lua). Needs count down as materials are mailed and as the crafter crafts.
--
-- Layout (Mechanic's layers): Core/*.lua is pure logic tested offline; this file is the WoW side's
-- base (saved data, characters, counts, the list, slash commands); Recipes.lua reads the profession
-- window; Marks.lua and Mail.lua are the alts' side; Mechanic.lua hooks into Mechanic when installed.

local ADDON, ns = ...
-- LagLens helpers (LagReports.lua) default to doing nothing: after an update and a /reload the game still
-- runs the old file list, without LagReports.lua, until a restart.
ns.LagCount = ns.LagCount or function() end
ns.LagMark = ns.LagMark or function() end
ns.LagStart = ns.LagStart or function() end
ns.LagStop = ns.LagStop or function() end
local Names, Needs = ns.Names, ns.Needs
local SOP = {}
_G.StandingOrdersProfessional = SOP
ns.SOP = SOP

local NAME = "Standing Orders: Professional"
ns.ICON = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Icon" -- the project logo, 128x128 TGA
ns.ICON_TEXT = "|T" .. ns.ICON .. ":16:16|t " -- inline in tooltips
ns.LOGIN = {} -- the other files' login steps, run in order at PLAYER_LOGIN
ns.COMMANDS, ns.HELP = {}, {} -- the other files' /sop words (word -> function(rest)) and help lines
ns.NAME = NAME
local db
local realm, me, faction

---------------------------------------------------------------------------------------------------
-- Output

local function Print(msg, ...)
  if select("#", ...) > 0 then msg = msg:format(...) end
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99" .. NAME .. "|r: " .. msg)
end
ns.Print = Print

function ns.Err(msg, ...)
  if select("#", ...) > 0 then msg = msg:format(...) end
  UIErrorsFrame:AddMessage(msg, 1, 0.2, 0.2)
  Print("|cffff4040%s|r", msg)
end

-- Test journal (wow-mod-dev): self-test results and key events with the build's version and the
-- checklist step they prove. Counts and results only, never names.
local VERSION = ((C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata)(ADDON, "Version") or "?"
function ns.Journal(step, ok, info)
  if not db then return end
  db.journal = db.journal or {}
  local j = db.journal
  j[#j + 1] = { t = time(), v = VERSION, step = step, ok = ok and true or false, info = info }
  while #j > 200 do table.remove(j, 1) end
end

-- Chat logging (wow-mod-dev ui.md 5): off, basic or verbose; off on every build until the player picks
-- one, and a saved choice is never reset. It limits logging only: feature output, warnings, errors and
-- replies to what the player did always use Print. ns.Log("basic", ...) is for routine lines,
-- ns.Log("verbose", ...) (ns.Debug) for debugging detail. Mechanic's console gets every line.
local LEVELS = { off = 0, basic = 1, verbose = 2 }
ns.LOG_LEVELS = LEVELS
function ns.IsDevBuild(v)
  v = v or VERSION
  return v == "" or v == "?" or v == "dev" or v:find("@project-version@", 1, true) ~= nil
    or v:find("%-g%x+") ~= nil or v:find("dirty", 1, true) ~= nil or v:find("^%x+$") ~= nil
    or v:find("candidate/", 1, true) ~= nil -- installed exactly at a candidate tag (candidate/v0.1.0)
end
function ns.DefaultChatLevel() return "off" end
function ns.ChatLevel() return (db and LEVELS[db.chatLog or ""] and db.chatLog) or ns.DefaultChatLevel() end
function ns.SetChatLevel(level)
  if not LEVELS[level] then return false end
  db.chatLog = level
  return true
end
function ns.Log(level, msg, ...)
  if select("#", ...) > 0 then msg = msg:format(...) end
  if ns.DebugSink then ns.DebugSink(msg) end
  if LEVELS[ns.ChatLevel()] >= (LEVELS[level] or 2) then
    Print(level == "verbose" and ("|cff888888" .. msg .. "|r") or msg)
  end
end
function ns.Debug(msg, ...) ns.Log("verbose", msg, ...) end

---------------------------------------------------------------------------------------------------
-- Demo mode (Demo.lua): made-up data in the real frames. ns.UseDB swaps the saved data for an in-memory
-- copy, so nothing done in the demo is saved. ns.DemoBlocked is the one guard where every action starts
-- (mail, trade, craft, sharing): while the demo is on it refuses, so no button, key or macro gets past it.

function ns.DemoBlocked(quiet)
  if not ns.demo then return false end
  ns.demoRefused = (ns.demoRefused or 0) + 1
  if not (quiet or ns.demoQuiet) then Print("Not in the demo: nothing is mailed, traded, crafted or shared. /sop demo off ends it.") end
  return true
end
-- The DEMO marker for titles and tooltips (screenshot mode, a dev-only file, hides it).
function ns.DemoTag() return (ns.demo and not ns.demoShots) and "  |cffff4040DEMO|r" or "" end
function ns.UseDB(t)
  local old = db
  db, ns.db = t, t
  if ns.Invalidate then ns.Invalidate() end
  return old
end

---------------------------------------------------------------------------------------------------
-- Characters. Forever names have a surname ("Bob Smith"), and mail needs the full name.

local SURNAMES = (function()
  if RegionalUniqueNamesEnabled then
    local ok, on = pcall(RegionalUniqueNamesEnabled)
    if ok and on then return true end
  end
  local consts = type(Constants) == "table" and Constants.CharacterNameSeparatorConsts
  return type(consts) == "table" and consts.CHARACTERNAME_SURNAME_SEPARATOR ~= nil
end)()

-- The ruleset from the client's game rules ("PvP", "RP-PvE", "Hardcore"...), or nil on clients without
-- them, which key by realm name instead. Characters of one ruleset and faction can mail and trade.
local function Ruleset()
  local R, active = Enum and Enum.GameRule, C_GameRules and C_GameRules.IsGameRuleActive
  if not (R and active) or (R.PvPRuleset == nil and R.RPRuleset == nil and R.HardcoreRuleset == nil) then return end
  local function On(rule)
    if rule == nil then return false end
    local ok, v = pcall(active, rule)
    return ok and v and true or false
  end
  if On(R.HardcoreRuleset) then return "Hardcore" end
  local rp, pvp = On(R.RPRuleset), On(R.PvPRuleset)
  return (rp and "RP-" or "") .. (pvp and "PvP" or "PvE")
end
ns.Ruleset = Ruleset

-- me, the ruleset (or realm name) and the faction: what the list, mail and trades are kept per.
function ns.Me() return me, realm, faction end
function ns.Surnames() return SURNAMES end

local function Chars() return db.chars[realm] end
-- The record and stored name when `name` is one of your characters on this realm.
function ns.FindChar(name)
  local rec, key, n = Names.Find(db and db.chars, realm, name)
  if rec and key == realm then return rec, n end
end

-- Your other characters on this realm and faction (mail can't cross either), sorted.
function ns.Alts()
  local list = {}
  for name, rec in pairs(Chars() or {}) do
    if name ~= me and rec.faction == faction then list[#list + 1] = name end
  end
  table.sort(list)
  return list
end

---------------------------------------------------------------------------------------------------
-- The list: db.list = { entries }, each with realm and faction (Core/Needs has the fields).

-- This realm's and faction's entries, in list order.
function ns.Entries()
  local out = {}
  for _, e in ipairs(db and db.list or {}) do
    if e.realm == realm and e.faction == faction then out[#out + 1] = e end
  end
  return out
end

-- Every item the list counts for `crafter`: reagents, the crafter's own sub-recipes and their reagents.
function ns.WatchedIDs(crafter)
  local ids = {}
  for _, e in ipairs(ns.Entries()) do
    if e.crafter == crafter then
      for _, r in ipairs(e.reagents or {}) do
        ids[r.id] = true
        local alt = e.alts and e.alts[r.id]
        if alt then ids[alt.id] = true end -- ore that can stand in for bars
        local sub = e.subs and e.subs[r.id]
        for _, s in ipairs(sub and sub.reagents or {}) do ids[s.id] = true end
      end
    end
  end
  return ids
end

local GetCount = (C_Item and C_Item.GetItemCount) or GetItemCount
local bankSeen = false -- the bank was opened this session, so bank counts are current
function ns.SetBankSeen() bankSeen = true end

-- Saves what this character holds of the items it's the crafter for (bags, and the bank once seen),
-- so alts can work out the needs while it's logged out.
function ns.Snapshot()
  local rec = Chars() and Chars()[me]
  if not rec then return end
  local bags, bank = {}, rec.bank or {}
  for id in pairs(ns.WatchedIDs(me)) do
    local inBags = GetCount(id) or 0
    bags[id] = inBags > 0 and inBags or nil
    if bankSeen then
      local extra = (GetCount(id, true) or 0) - inBags
      bank[id] = extra > 0 and extra or nil
    end
  end
  rec.bags, rec.bank = bags, bank
  ns.Invalidate()
  ns.CheckReady()
end

---------------------------------------------------------------------------------------------------
-- Ready to craft: an entry whose materials are all here (bags, bank, mailbox) moves from "waiting" to
-- "ready", once, with a note of who sent the last of them. For a direct request that may be the customer
-- or someone else (their alt): "completed by X, for Y".

-- Who sent materials most recently: rec.sources[itemID] = { from, t } (the mailbox and trades fill it).
function ns.NoteSource(id, from)
  local rec = Chars() and Chars()[me]
  if not (rec and id and from) then return end
  rec.sources = rec.sources or {}
  rec.sources[id] = { from = from, t = time() }
end

-- Materials that reached this crafter from `sender` (a letter taken, a trade): from another player they're
-- earmarked for direct requests (Needs.Earmark); from one of our own characters they're not ("private").
function ns.Receive(items, sender)
  if not (db and me and sender and next(items or {})) then return end
  for id in pairs(items) do ns.NoteSource(id, sender) end
  if ns.FindChar(sender) then return end
  local mine = {}
  for _, e in ipairs(ns.Entries()) do if e.crafter == me then mine[#mine + 1] = e end end
  local norm = ns.NormName or function(s) return (s or ""):lower() end
  local before = 0
  for _, e in ipairs(mine) do for _, n in pairs(e.funded or {}) do before = before + n end end
  Needs.Earmark(mine, items, sender, function(a, b) return norm(a) == norm(b) end)
  local after = 0
  for _, e in ipairs(mine) do for _, n in pairs(e.funded or {}) do after = after + n end end
  if after > before then
    ns.Log("basic", "%d materials from %s set aside for direct requests.", after - before, sender)
    ns.Journal("acc-earmark", true, tostring(after - before))
    ns.Invalidate()
    ns.CheckReady()
  end
end

local function LastSource(e)
  if e.forName then return e.fundedBy end
  local rec = Chars() and Chars()[me]
  local best
  local function look(id)
    local s = rec and rec.sources and rec.sources[id]
    if s and (not best or s.t >= best.t) then best = s end
  end
  for _, r in ipairs(e.reagents or {}) do
    look(r.id)
    local sub = e.subs and e.subs[r.id]
    for _, x in ipairs(sub and sub.reagents or {}) do look(x.id) end
  end
  return best and best.from
end

-- Entries still waiting for something: { [entry] = true }.
local function Waiting()
  local out = {}
  for _, items in pairs(ns.AllNeeds()) do
    for _, item in pairs(items) do
      for _, row in ipairs(item.rows) do if row.remaining > 0 then out[row.entry] = true end end
    end
  end
  return out
end
ns.Waiting = Waiting

function ns.ReadyNote(e)
  local by, who = e.readyBy, e.forName
  if who and by and ns.NormName and ns.NormName(by) ~= ns.NormName(who) then return (" (completed by %s, for %s)"):format(by, who) end
  if who then return (" (for %s%s)"):format(who, by and ", materials from them" or "") end
  if by then return (" (materials from %s)"):format(by) end
  return ""
end

function ns.CheckReady()
  if not (db and me) then return end
  local waiting = Waiting()
  for _, e in ipairs(ns.Entries()) do
    if e.crafter == me then
      if not waiting[e] and not e.readyAt then
        e.readyAt, e.readyBy = time(), LastSource(e)
        Print("%s is ready to craft%s.", e.name, ns.ReadyNote(e))
        ns.Journal("acc-ready", true, e.forName and "direct" or "own")
      elseif waiting[e] and e.readyAt then
        e.readyAt, e.readyBy = nil, nil -- materials used elsewhere: waiting again
      end
    end
  end
end

-- Letters on their way to `crafter`: db.transit["realm|crafter"].
function ns.TransitKey(crafter) return realm .. "|" .. crafter end
function ns.Transit(crafter)
  local k = ns.TransitKey(crafter)
  db.transit[k] = db.transit[k] or {}
  return db.transit[k]
end

-- What `crafter` has or has on the way: bags + bank + inbox + letters still travelling.
local function Pool(crafter)
  local pool, rec = {}, Chars() and Chars()[crafter]
  local function add(t) for id, n in pairs(t or {}) do pool[id] = (pool[id] or 0) + n end end
  if rec then add(rec.bags); add(rec.bank); add(rec.inbox) end
  local kept, totals = Needs.Transit(ns.Transit(crafter), time(), nil, 30 * 86400)
  db.transit[ns.TransitKey(crafter)] = kept
  add(totals)
  return pool
end

-- Needs.Compute for this realm and faction, cached until something changes.
local cache
function ns.Invalidate() cache = nil end
function ns.NeedsCached() return cache ~= nil end
function ns.AllNeeds()
  if cache then return cache end
  local t0 = GetTimePreciseSec and GetTimePreciseSec()
  local entries, pools = ns.Entries(), {}
  for _, e in ipairs(entries) do pools[e.crafter] = pools[e.crafter] or Pool(e.crafter) end
  cache = Needs.Compute(entries, pools)
  if ns.LagNeedsBuilt then ns.LagNeedsBuilt(t0 and (GetTimePreciseSec() - t0) * 1000 or 0) end
  return cache
end

-- Public API for other addons (Standing Orders: Mail, the all-in-one config): what this character
-- should mail, as { { to = crafter, id = itemID, count = n } }. Read-only.
function SOP:GetMailNeeds()
  local out = {}
  if not db or ns.demo then return out end -- the demo's crafters are made up: nothing to mail them
  for crafter, items in pairs(ns.AllNeeds()) do
    if crafter ~= me then
      for id, n in pairs(ns.AllocFor and ns.AllocFor(crafter) or Needs.Wanted(items, true)) do out[#out + 1] = { to = crafter, id = id, count = n } end
    end
  end
  return out
end
function SOP:GetEntries() return db and ns.Entries() or {} end

function ns.AddEntry(e)
  e.realm, e.faction, e.added = realm, faction, time()
  for _, old in ipairs(db.list) do
    if old.realm == realm and old.recipeID == e.recipeID and old.crafter == e.crafter and old.forName == e.forName then
      old.count = old.count + e.count
      ns.Snapshot()
      Print("%s for %s: now %d.", old.name, old.crafter, old.count)
      return old
    end
  end
  db.list[#db.list + 1] = e
  ns.Snapshot()
  if e.forName then
    Print("Added %d x %s, crafted by %s, as a direct request for %s: their materials come to %s.", e.count, e.name, e.crafter, e.forName, e.crafter)
  else
    Print("Added %d x %s for %s.", e.count, e.name, e.crafter)
  end
  ns.Journal("acc-add", true, #e.reagents .. " reagents")
  return e
end

-- Crafting one counts it down; done at zero.
-- One of entry e is done (crafted, or marked done by hand): count it down; off the list at zero.
function ns.CountDown(e, byHand)
  Needs.UseFunded(e)
  e.count = e.count - 1
  if e.count <= 0 then
    for i, x in ipairs(db.list) do if x == e then table.remove(db.list, i); break end end
    Print("%s: done, taken off the crafting list.", e.name)
  elseif byHand then
    Print("%s: one marked done, %d to go.", e.name, e.count)
  else
    ns.Log("basic", "%s: crafted one, %d to go.", e.name, e.count)
  end
  ns.Journal(byHand and "acc-done" or "acc-crafted", true, tostring(e.count))
  ns.Invalidate()
end

function ns.Crafted(recipeID)
  for _, e in ipairs(db.list) do
    if e.realm == realm and e.recipeID == recipeID and e.crafter == me then return ns.CountDown(e) end
  end
end

-- Manual edits (the window's row controls and their slash commands).
function ns.SetCount(e, n)
  n = tonumber(n)
  if not n or n < 1 then return ns.Err("A count is 1 or more (Done or X takes it off).") end
  e.count = math.min(math.floor(n), 999)
  ns.Invalidate()
  Print("%s: %d to craft.", e.name, e.count)
end

-- Makes e a direct request for `who`, or not (nil or "none").
function ns.SetFor(e, who)
  if who == nil or who == "" or who:lower() == "none" then
    e.forName, e.funded, e.fundedBy, e.readyAt = nil, nil, nil, nil
    ns.Invalidate()
    return Print("%s is no longer a direct request.", e.name)
  end
  who = Names.Clean(who)
  if not who or ns.FindChar(who) then return ns.Err("A direct request is for another player (not one of your characters).") end
  e.forName, e.readyAt = who, nil
  ns.Invalidate()
  Print("%s is now a direct request for %s: when their materials reach %s it moves to Ready to craft.", e.name, who, e.crafter)
  if ns.PushTo then ns.PushTo(who) end
end

-- They paid some other way (the guild bank, gold): count your own materials toward a direct request.
function ns.MarkPaid(e)
  if not e.forName then return ns.Err("Only a direct request is paid for by someone else.") end
  e.funded = {}
  for _, row in ipairs(Needs.Rows({ reagents = e.reagents, subs = e.subs, count = e.count }, {})) do
    e.funded[row.id] = (e.funded[row.id] or 0) + row.need
  end
  e.fundedBy, e.readyAt = "you (marked paid)", nil
  ns.Journal("acc-paid", true, "marked paid")
  ns.Invalidate()
  ns.CheckReady()
end

---------------------------------------------------------------------------------------------------
-- Slash commands: /sop

-- An item the client hasn't cached yet has no name: ask for it, and redraw the window once it arrives
-- (GET_ITEM_INFO_RECEIVED, Window.lua), so "item 14047" turns into Runecloth.
ns.itemWait = {}
local function ItemName(id, fallback)
  local n = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id))
  if n then return n end
  if id and not ns.itemWait[id] and C_Item and C_Item.RequestLoadItemDataByID then
    ns.itemWait[id] = true
    pcall(C_Item.RequestLoadItemDataByID, id)
  end
  return fallback or ("item " .. tostring(id))
end
ns.ItemName = ItemName

local function List()
  local entries = ns.Entries()
  if #entries == 0 then
    return Print("The crafting list is empty. Open a profession and click Crafting list (or /sop add).")
  end
  local needs, waiting = ns.AllNeeds(), Waiting()
  Print("Crafting list (%s, %s):", realm, faction or "?")
  local ready = {}
  for i, e in ipairs(entries) do
    if not waiting[e] then ready[#ready + 1] = i end
  end
  if #ready > 0 then
    print("  |cff40ff40Ready to craft:|r")
    for _, i in ipairs(ready) do
      local e = entries[i]
      print(("  %d. %d x %s, crafted by %s%s"):format(i, e.count, e.name, e.crafter, ns.ReadyNote(e)))
    end
  end
  if #ready < #entries then print("  |cffffd200Waiting for materials:|r") end
  for i, e in ipairs(entries) do
    if waiting[e] then
    print(("  %d. %d x %s, crafted by %s%s"):format(i, e.count, e.name, e.crafter, e.forName and (", a direct request for " .. e.forName) or ""))
    for _, row in ipairs(Needs.Rows(e, {})) do
      local item = needs[e.crafter] and needs[e.crafter][row.id]
      local left = 0
      for _, r in ipairs(item and item.rows or {}) do if r.entry == e then left = r.remaining end end
      local color = left > 0 and "ffff8040" or "ff40ff40"
      print(("      |c%s%s: %d of %d still needed|r"):format(color, ItemName(row.id, row.name), left, row.need))
    end
    end
  end
end

local function Pick(n)
  local e = ns.Entries()[tonumber(n or "")]
  if not e then ns.Err("No entry %s. /sop lists them with their numbers.", tostring(n)) end
  return e
end

local function Remove(e)
  for i, x in ipairs(db.list) do if x == e then table.remove(db.list, i) end end
  ns.Invalidate()
end
ns.RemoveEntry = Remove

-- Entry e is crafted by another of your characters (same ruleset and faction).
function ns.SetCrafter(e, who)
  local rec, full = ns.FindChar(who)
  if not rec then return ns.Err("%s isn't one of your characters here (log in on them once with %s enabled).", tostring(who), NAME) end
  e.crafter, e.subs = full, full == me and e.subs or nil
  ns.Invalidate()
  Print("%s is now crafted by %s.", e.name, full)
end

-- Takes every entry of this ruleset and faction off the list.
function ns.ClearList()
  for _, e in ipairs(ns.Entries()) do Remove(e) end
  Print("Crafting list cleared on %s.", realm)
end

-- Puts entry e at position `to` among this ruleset's and faction's entries.
function ns.MoveEntry(e, to)
  Remove(e)
  local entries = ns.Entries()
  to = math.max(1, math.min(to or 1, #entries + 1))
  local before = entries[to]
  local at = #db.list + 1
  for i, x in ipairs(db.list) do if x == before then at = i; break end end
  table.insert(db.list, at, e)
  ns.Invalidate()
end

-- Every action has two or three ways (wow-mod-dev ui.md 4): keybindings (Bindings.xml) call these.
function SOP:ShowList() List() end
BINDING_HEADER_STANDINGORDERSPROFESSIONAL = NAME
BINDING_NAME_STANDINGORDERSPROFESSIONAL_ADD = "Add the shown recipe to the crafting list"
BINDING_NAME_STANDINGORDERSPROFESSIONAL_MAIL = "Mail the next letter of crafting materials"
BINDING_NAME_STANDINGORDERSPROFESSIONAL_LIST = "Show the crafting list"
BINDING_NAME_STANDINGORDERSPROFESSIONAL_WINDOW = "Open or close the requests window"
BINDING_NAME_STANDINGORDERSPROFESSIONAL_TRADE = "Fill the trade with what the crafter needs"
BINDING_NAME_STANDINGORDERSPROFESSIONAL_FILL = "Fill a letter for a guild member's or friend's crafter"

local function Help()
  Print("commands (/sop settings opens the settings):")
  print("  /sop - the requests window (also /sop window)")
  print("  /sop list - the crafting list and what each recipe still needs, in chat")
  print("  /sop settings - chat logging, tooltip lines and bag marks (also /sop options)")
  print("  /sop add [count] [recipe name] - add the recipe shown in the profession window (or by name)")
  print("  /sop mail - at a mailbox, send the next letter of crafting materials (one letter each time)")
  print("  /sop count <n> <count> - change how many of entry n to craft")
  print("  /sop for <n> <character> - entry n is crafted by another of your characters")
  print("  /sop move <n> <position> - your list's order is its priority: what isn't earmarked fills the first entries first")
  print("  /sop request <n> <player> - entry n is a direct request: you craft it for that player, who sends the materials (none to undo)")
  print("  /sop done <n> - one of entry n is done without a craft; /sop paid <n> - a direct request was paid another way")
  print("  /sop remove <n> || /sop clear - take entries off the list (or right-click Crafting list)")
  print("  Keybindings: Options > Keybindings > AddOns. Macro: /click StandingOrdersProfessionalMailButton")
  print("  /sop log off||basic||verbose - how much the addon logs to chat (now: " .. ns.ChatLevel() .. ")")
  for _, line in ipairs(ns.HELP) do print("  " .. line) end
  print("  /sop status || /sop test || /sop debug (verbose on/off)")
end

local function Status()
  local entries, n = ns.Entries(), 0
  for _, items in pairs(ns.AllNeeds()) do for _ in pairs(items) do n = n + 1 end end
  Print("%s %s on %s: %d entries, %d materials tracked, %d alts known here, bank %s this session.",
    NAME, VERSION, realm, #entries, n, #ns.Alts(), bankSeen and "seen" or "not seen")
  print("  chat logging: " .. ns.ChatLevel() .. (ns.db.chatLog and "" or " (the default)"))
  print("  Standing Orders: Mail " .. (_G.StandingOrdersMail and "loaded (Professional's mailbox button sends crafting materials)" or "not loaded"))
  print("  Standing Orders: Custodian " .. (_G.StandingOrdersCustodian and "loaded (protected items are never mailed)" or "not loaded"))
end

local function RunTests()
  local all, passed, total, results = ns.SelfTest.RunAll()
  Print("self-tests: %d/%d passed", passed, total)
  for _, t in ipairs(ns.SelfTest.TESTS) do
    local r = results[t.id]
    print(("  %s %s: %s"):format(r.passed and "|cff40ff40ok|r" or "|cffff4040FAIL|r", t.name, r.message or ""))
  end
  ns.Journal("smoke-selftest", all, passed .. "/" .. total)
end

SLASH_SOP1 = "/sop"
SlashCmdList.SOP = function(msg)
  local cmd, rest = Names.Trim(msg):match("^(%S*)%s*(.-)$")
  cmd = cmd:lower()
  if cmd == "" then
    -- The main thing: the requests window (wow-mod-dev ui.md 6). The chat list is /sop list.
    if ns.OpenWindow then ns.OpenWindow() else List() end
  elseif cmd == "list" then List()
  elseif cmd == "settings" or cmd == "options" or cmd == "config" then ns.OpenSettings()
  elseif cmd == "add" then
    local count, name = rest:match("^(%d+)%s*(.-)$")
    ns.AddFromWindow(tonumber(count) or 1, Names.Trim(name or rest))
  elseif cmd == "mail" then SOP:MailNext()
  elseif cmd == "count" then
    local n, c = rest:match("^(%d+)%s+(%d+)$")
    local e = Pick(n)
    if e and tonumber(c) and tonumber(c) > 0 then e.count = tonumber(c); ns.Invalidate(); Print("%s: %d to craft.", e.name, e.count) end
  elseif cmd == "for" then
    local n, who = rest:match("^(%d+)%s+(.+)$")
    local e = Pick(n)
    if e then ns.SetCrafter(e, who) end
  elseif cmd == "move" then
    -- Your list's order is its priority: materials that aren't earmarked go to the first entries first.
    local n, to = rest:match("^(%d+)%s+(%d+)$")
    local e = Pick(n)
    if not e then return end
    ns.MoveEntry(e, tonumber(to))
    List()
  elseif cmd == "request" then
    local n, who = rest:match("^(%d+)%s+(.+)$")
    local e = Pick(n)
    if e then ns.SetFor(e, who) end
  elseif cmd == "done" then
    local e = Pick(rest)
    if e then ns.CountDown(e, true) end
  elseif cmd == "paid" then
    local e = Pick(rest)
    if e then ns.MarkPaid(e) end
  elseif cmd == "remove" then
    local e = Pick(rest)
    if e then Remove(e); Print("%s taken off the crafting list.", e.name) end
  elseif cmd == "clear" then ns.ClearList()
  elseif cmd == "status" then Status()
  elseif cmd == "test" or cmd == "selftest" then RunTests()
  elseif cmd == "log" then
    rest = rest:lower()
    if rest == "" then return Print("chat logging: %s (/sop log off, basic or verbose).", ns.ChatLevel()) end
    if not ns.SetChatLevel(rest) then return ns.Err("Chat logging is off, basic or verbose.") end
    Print("chat logging: %s.", rest)
  elseif cmd == "debug" then
    -- Verbose on, or back to the level you had before (basic if that isn't known).
    if ns.ChatLevel() == "verbose" then
      ns.SetChatLevel(db.chatLogBeforeDebug or "basic")
      db.chatLogBeforeDebug = nil
    else
      db.chatLogBeforeDebug = ns.ChatLevel()
      ns.SetChatLevel("verbose")
    end
    Print("chat logging: %s.", ns.ChatLevel())
  elseif cmd == "help" or cmd == "?" then Help()
  elseif ns.COMMANDS[cmd] then ns.COMMANDS[cmd](rest)
  else Print("Unknown command '%s': /sop help lists them.", cmd) end
end

---------------------------------------------------------------------------------------------------
-- Events

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("BAG_UPDATE_DELAYED")
pcall(f.RegisterEvent, f, "BANKFRAME_OPENED")
pcall(f.RegisterEvent, f, "PLAYERBANKSLOTS_CHANGED")
pcall(f.RegisterEvent, f, "UNIT_SPELLCAST_SUCCEEDED")
f:SetScript("OnEvent", function(_, event, arg1, _, arg3)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    local existed = StandingOrdersProfessionalDB ~= nil
    ns.freshInstall = not existed -- the Welcome popup (WhatsNew.lua)
    StandingOrdersProfessionalDB = StandingOrdersProfessionalDB or {}
    db = StandingOrdersProfessionalDB
    db.list = db.list or {}       -- entries (Core/Needs), each with realm and faction
    db.chars = db.chars or {}     -- [realm][name] = { faction, class, seen, bags, bank, inbox }
    db.transit = db.transit or {} -- ["realm|crafter"] = { { token, t, items } }
    ns.db = db
    if db.debug ~= nil then db.chatLog, db.debug = db.debug and "verbose" or nil, nil end -- the old switch
    -- Once: earlier dev builds logged at basic without saving it. Keep that for a dev install that has
    -- run before and never picked a level, so the new "off" default doesn't take it away.
    if not db.chatLogUpgraded then
      if existed and db.chatLog == nil and ns.IsDevBuild() then db.chatLog = "basic" end
      db.chatLogUpgraded = true
    end
  elseif event == "PLAYER_LOGIN" then
    local name, second = (UnitNameUnmodified or UnitName)("player")
    me = Names.Full(name, second, SURNAMES)
    faction = UnitFactionGroup("player")
    local realmName = (GetRealmName and GetRealmName()) or ""
    realm = Ruleset() or realmName
    if realm ~= realmName then
      local moved = Names.Regroup(db, realm, realmName, me)
      if moved > 0 then ns.Log("basic", "Moved %d saved record(s) from realm names to the %s ruleset.", moved, realm) end
    end
    db.chars[realm] = db.chars[realm] or {}
    local rec = db.chars[realm][me] or {}
    db.chars[realm][me] = rec
    rec.faction, rec.class, rec.seen = faction, select(2, UnitClass("player")), time()
    rec.guild = GetGuildInfo and GetGuildInfo("player") or nil
    ns.Snapshot()
    ns.Debug("this character: %q (surnames %s)", me, SURNAMES and "on" or "off")
    for _, fn in ipairs(ns.LOGIN) do fn() end
    C_Timer.After(3, function()
      local all, passed, total, results = ns.SelfTest.RunAll()
      for id, r in pairs(results) do ns.Journal("selftest-" .. id, r.passed, r.message) end
      ns.Journal("smoke-selftest", all, passed .. "/" .. total)
    end)
  elseif event == "BANKFRAME_OPENED" then
    bankSeen = true
    ns.Snapshot()
  elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" then
    if me then ns.Snapshot() end
    if ns.RefreshMarks then ns.RefreshMarks() end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" and arg3 then
    ns.Crafted(arg3) -- a recipe's ID is its spell's ID
  end
end)
