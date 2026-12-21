-- Minimal WoW API stubs to load Standing Orders: Professional and drive it (tools/run.js smoke). SCENARIO is set first:
--   crafter    the crafter: adds a recipe from the profession window, crafts, reads its inbox
--   alt        another character: sees the needs, mails them with one click
--   custodian  alt with Standing Orders: Custodian protecting one stack
--   mechanic   alt with a MechanicLib stub
--   fail       alt; the server rejects the letter (MAIL_FAILED)
--   upgrade    alt on a dev build with saved data from an earlier version
LOG = {}
-- upgrade: an alt on a dev build (a bare commit hash) whose earlier version defaulted to basic.
ADDON_VERSION = SCENARIO == "upgrade" and "4af8592" or "1.1.0"
local function log(s) LOG[#LOG + 1] = s end

-- Events that exist on Forever (checked against other Forever addons). Registering anything else throws,
-- like the real client, which stops the rest of the file loading.
KNOWN_EVENTS = { ADDON_LOADED = true, GET_ITEM_INFO_RECEIVED = true, PLAYER_LOGIN = true, MAIL_SHOW = true, MAIL_CLOSED = true, MAIL_FAILED = true,
  MAIL_SEND_SUCCESS = true, MAIL_INBOX_UPDATE = true, BAG_UPDATE_DELAYED = true, BANKFRAME_OPENED = true,
  PLAYERBANKSLOTS_CHANGED = true, TRADE_SKILL_SHOW = true, UNIT_SPELLCAST_SUCCEEDED = true, CHAT_MSG_ADDON = true,
  GUILD_RANKS_UPDATE = true, MERCHANT_SHOW = true, TRADE_SHOW = true, TRADE_CLOSED = true, TRADE_ACCEPT_UPDATE = true, TRADE_PLAYER_ITEM_CHANGED = true, UI_INFO_MESSAGE = true,
  PLAYER_ENTERING_WORLD = true, PLAYER_REGEN_ENABLED = true }

local frames = {}
local function stub(name)
  return setmetatable({ __name = name }, { __index = function(t, k)
    return function(self, ...)
      local a = { ... }
      if k == "CreateTexture" or k == "CreateFontString" then return stub(name .. "." .. k) end
      if k == "GetText" then return rawget(t, "__text") or "" end
      if k == "SetText" then rawset(t, "__text", a[1]); return end
      if k == "IsShown" or k == "IsVisible" then return rawget(t, "__shown") or false end
      if k == "SetShown" then if a[1] then t:Show() else t:Hide() end return end
      if k == "IsMouseOver" then return rawget(t, "__mouse") or false end
      if k == "HasFocus" then return false end
      if k == "Show" then rawset(t, "__shown", true); local s = rawget(t, "__s_OnShow"); if s then s(t) end return end
      if k == "Hide" then rawset(t, "__shown", false); local s = rawget(t, "__s_OnHide"); if s then s(t) end return end
      if k == "SetScript" then rawset(t, "__s_" .. a[1], a[2]); return end
      if k == "GetScript" then return rawget(t, "__s_" .. a[1]) end
      if k == "SetAlpha" then rawset(t, "__alpha", a[1]); return end
      if k == "GetAlpha" or k == "GetEffectiveAlpha" then return rawget(t, "__alpha") or 1 end
      if k == "SetChecked" then rawset(t, "__checked", a[1] and true or false); return end
      if k == "GetChecked" then return rawget(t, "__checked") or false end
      if k == "SetEnabled" then rawset(t, "__enabled", a[1] and true or false); return end
      if k == "IsEnabled" then return rawget(t, "__enabled") ~= false end
      if k == "RegisterEvent" then
        if not KNOWN_EVENTS[a[1]] then error("Frame:RegisterEvent(): Attempt to register unknown event \"" .. tostring(a[1]) .. "\"", 2) end
        local ev = rawget(t, "__ev") or {}; ev[a[1]] = true; rawset(t, "__ev", ev); return
      end
      if k == "UnregisterEvent" then local ev = rawget(t, "__ev"); if ev then ev[a[1]] = nil end return end
      if k == "IsEventRegistered" then local ev = rawget(t, "__ev"); return ev and ev[a[1]] or false end
      return nil
    end
  end })
end
STUB = stub

function CreateFrame(kind, name, parent, template)
  local f = stub(name or kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  if template == "BasicFrameTemplateWithInset" then rawset(f, "TitleText", stub("TitleText")) end
  if template == "UICheckButtonTemplate" then rawset(f, "Text", stub("Text")) end
  return f
end

function FIRE(event, ...)
  for _, f in ipairs(frames) do
    local ev, fn = rawget(f, "__ev"), rawget(f, "__s_OnEvent")
    if ev and ev[event] and fn then
      local ok, err = xpcall(fn, debug.traceback, f, event, ...)
      if not ok then log("ERROR in " .. event .. ": " .. err) end
    end
  end
end

function CALL(label, fn, ...)
  if type(fn) ~= "function" then log("ERROR " .. label .. ": not a function"); return end
  local ok, err = xpcall(fn, debug.traceback, ...)
  log((ok and "ok    " or "ERROR ") .. label .. (ok and "" or (": " .. err)))
end

function CHECK(label, cond, detail)
  log((cond and "ok    " or "FAIL  ") .. label .. ((not cond and detail) and (" (" .. tostring(detail) .. ")") or ""))
end

-- Timers wait in a queue; RUNTIMERS drains it (timers added while draining run too).
-- The clock moves on by each timer's delay as it runs, so waits that count seconds (GetTime) end.
local timers = {}
CLOCK = 1
C_Timer = { After = function(d, f) timers[#timers + 1] = { d = d or 0, f = f } end }
function RUNTIMERS()
  local n = 0
  while #timers > 0 and n < 500 do
    local t = table.remove(timers, 1)
    n = n + 1
    CLOCK = CLOCK + t.d
    local ok, err = xpcall(t.f, debug.traceback)
    if not ok then log("ERROR in timer: " .. err) end
  end
end

-- Chat and errors are captured so the smoke script can look at them.
CHAT = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) CHAT[#CHAT + 1] = m end }
UIErrorsFrame = { AddMessage = function(_, m) CHAT[#CHAT + 1] = "UIERROR " .. m end }
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end CHAT[#CHAT + 1] = table.concat(t, " ") end
function CHAT_HAS(pattern)
  for _, m in ipairs(CHAT) do if m:find(pattern) then return true end end
  return false
end

-- Bags: BAGS[bag][slot] = item info. Mail: attachments, the cursor, sent letters.
BAGS = { [0] = {} }
SENT = {}
local attached, cursor = {}, nil
C_Container = {
  GetContainerNumSlots = function(bag) return BAGS[bag] and 20 or 0 end,
  GetContainerItemInfo = function(bag, slot) return BAGS[bag] and BAGS[bag][slot] end,
  PickupContainerItem = function(bag, slot) cursor = { bag = bag, slot = slot } end,
  SplitContainerItem = function(bag, slot, n) cursor = { bag = bag, slot = slot, count = n } end,
}
function ClearCursor() cursor = nil end
-- Another addon's items on the Send Mail page: FOREIGN[slot] = itemID. FOREIGN_ON_ATTACH = itemID puts one
-- in slot 12 the next time something is attached (another addon filling the page mid-letter). MAIL_BUSY = n
-- makes C_Mail.IsCommandPending say yes n more times (another addon's mail command in flight).
FOREIGN = {}
function ClickSendMailItemButton(i)
  if not cursor then return end
  local info = BAGS[cursor.bag][cursor.slot]
  if info and not info.isLocked then info.isLocked = true; cursor.count = cursor.count or info.stackCount or 1; attached[i] = cursor end
  cursor = nil
  if FOREIGN_ON_ATTACH then FOREIGN[12] = FOREIGN_ON_ATTACH; FOREIGN_ON_ATTACH = nil end
end
function ClickTradeButton(i)
  if not cursor then return end
  local info = BAGS[cursor.bag][cursor.slot]
  if info and not info.isLocked then info.isLocked = true; TRADE_SLOTS[i] = { id = info.itemID, count = cursor.count or info.stackCount or 1 } end
  cursor = nil
end
function GetSendMailItem(i)
  if FOREIGN[i] then return "Item " .. FOREIGN[i], FOREIGN[i], 0, 1, 2 end
  local a = attached[i]
  local info = a and BAGS[a.bag][a.slot]
  if info then return "Item " .. info.itemID, info.itemID, 0, a.count, 2 end
end
MAIL_BUSY = 0
C_Mail = { IsCommandPending = function()
  if MAIL_BUSY > 0 then MAIL_BUSY = MAIL_BUSY - 1; return true end
  return false
end }
function GetSendMailPrice() local n = 0 for _ in pairs(attached) do n = n + 1 end return 30 * n end
function ClearSendMail()
  for _, a in pairs(attached) do local info = BAGS[a.bag][a.slot]; if info then info.isLocked = nil end end
  attached = {}
  FOREIGN = {}
end
function SendMail(to, subject)
  local items = {}
  for _, a in pairs(attached) do items[BAGS[a.bag][a.slot].itemID] = (items[BAGS[a.bag][a.slot].itemID] or 0) + a.count end
  SENT[#SENT + 1] = { to = to, subject = subject, items = items }
  for _, h in ipairs(HOOKS.SendMail or {}) do h(to, subject) end
  if SCENARIO == "fail" then
    C_Timer.After(0, function() FIRE("MAIL_FAILED") end)
  else
    for _, a in pairs(attached) do
      local info = BAGS[a.bag][a.slot]
      info.stackCount = (info.stackCount or 1) - a.count; info.isLocked = nil
      if info.stackCount <= 0 then BAGS[a.bag][a.slot] = nil end
    end
    attached = {}
    C_Timer.After(0, function() FIRE("MAIL_SEND_SUCCESS") end)
  end
end
function GetMoney() return 100000 end
ATTACHMENTS_MAX_SEND = 12
NUM_BAG_SLOTS = 4
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5 -- the reagent bag

-- Character: Forever names have surnames.
function UnitName(u)
  if u == "target" then return TARGET and TARGET[1], TARGET and TARGET[2] end
  if u == "NPC" then return TRADE_PARTNER and TRADE_PARTNER[1], TRADE_PARTNER and TRADE_PARTNER[2] end
  if u ~= "player" then return end
  if SCENARIO == "crafter" then return "Aldren", "Brightwater" end
  return "Bank", "Keeper"
end
function UnitClass() return "Mage", "MAGE" end
function UnitLevel() return 60 end
function UnitFactionGroup() return "Horde", "Horde" end
function GetRealmName() return "Forever" end
function RegionalUniqueNamesEnabled() return true end
function time() return 1000 end
function GetTime() return CLOCK end
function debugprofilestop() return 0 end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
-- The guild (IN_GUILD, GUILD = { names }) and friends (FRIENDS = { { name, connected } }).
IN_GUILD, GUILD, FRIENDS = false, {}, {}
function IsInGuild() return IN_GUILD end
function GetNumGuildMembers() return #GUILD end
-- GUILD[i] is a name, or { name, rankName, rankIndex }.
function GetGuildRosterInfo(i)
  local g = GUILD[i]
  if type(g) == "table" then return g[1], g[2], g[3] end
  return g, "Member", 5
end
function GetGuildInfo(u) if u == "player" and IN_GUILD then return "Testguild", "Member", 5 end end
-- The guild's ranks: RANKS[1] is the guild master (GuildControlGetRankName is 1-based).
RANKS = { "Guild Master", "Officer", "Crafter", "Member" }
function GuildControlGetNumRanks() return IN_GUILD and #RANKS or 0 end
function GuildControlGetRankName(i) return RANKS[i] end
C_FriendList = {
  GetNumFriends = function() return #FRIENDS end,
  GetFriendInfoByIndex = function(i) local f = FRIENDS[i]; return f and { name = f[1], connected = f[2] } end,
}
function Ambiguate(n) return n end
tinsert = table.insert
-- Other addons: INSTALLED[folder] = true has a Title; LOADED[folder] = true is loaded now.
INSTALLED, LOADED = {}, {}
C_AddOns = {
  GetAddOnMetadata = function(name, k)
    if k == "Version" then return ADDON_VERSION end
    if k == "Title" and INSTALLED[name] then return name end
  end,
  IsAddOnLoaded = function(name) return LOADED[name] == true end,
}
RAID_CLASS_COLORS = { MAGE = { colorStr = "ff3fc7eb" } }
UISpecialFrames = {}
StaticPopupDialogs = {}
POPUPS = {}
function StaticPopup_Show(which, a, b, data) POPUPS[#POPUPS + 1] = { which = which, data = data } end
GameTooltip = stub("GameTooltip")
function GameTooltip_Hide() end
UIParent = stub("UIParent")
MailFrame = stub("MailFrame")
SlashCmdList = {}

SendMailFrame = stub("SendMailFrame")
SendMailFrame:Show()
function MailFrameTab_OnClick() SendMailFrame:Show() end
SendMailNameEditBox, SendMailSubjectEditBox = stub("SendMailNameEditBox"), stub("SendMailSubjectEditBox")
math.random = function(a) return a or 0 end

-- hooksecurefunc("Global", fn) and hooksecurefunc(table, "method", fn): post-hooks, like the client.
HOOKS = {}
function hooksecurefunc(a, b, c)
  if type(a) == "string" then HOOKS[a] = HOOKS[a] or {}; table.insert(HOOKS[a], b); return end
  local orig = a[b]
  a[b] = function(...) local r = { orig(...) }; c(...); return (table.unpack or unpack)(r) end
end

-- Items: ITEMS[id] = name. Counts come from BAGS (bags) plus BANK[id].
ITEMS = { [14256] = "Felcloth", [14342] = "Mooncloth", [14047] = "Runecloth", [14140] = "Mooncloth Robe" }
BANK = {}
local function bagCount(id)
  local n = 0
  for _, b in pairs(BAGS) do for _, info in pairs(b) do if info.itemID == id then n = n + (info.stackCount or 1) end end end
  return n
end
C_Item = {
  GetItemCount = function(id, bank) return bagCount(id) + (bank and (BANK[id] or 0) or 0) end,
  GetItemNameByID = function(id) return ITEMS[id] end,
  RequestLoadItemDataByID = function(id) ITEM_REQUESTS = (ITEM_REQUESTS or 0) + 1 end,
  GetItemInfoInstant = function(id) if TRADE_GOODS[id] then return id, nil, nil, nil, nil, 7, 0 end end,
}
-- Trade goods (item class 7) and a merchant: MERCHANT = { { id, price, quantity, available } } (-1 = unlimited).
TRADE_GOODS = { [2320] = true, [14256] = true, [14047] = true, [14342] = true, [99999] = true }
MERCHANT = {}
function GetMerchantNumItems() return #MERCHANT end
function GetMerchantItemLink(i) local m = MERCHANT[i]; return m and ("|Hitem:" .. m[1] .. "::|h[x]|h") end
function GetMerchantItemInfo(i) local m = MERCHANT[i]; if m then return "Item", nil, m[2], m[3], m[4] end end

-- The profession window. RECIPES[id] = { name, output, yield, learned, reagents = { { id, n } } }.
-- Mooncloth Robe (18560) needs 4 Mooncloth + 6 Runecloth; Mooncloth (18401) is made from 2 Felcloth.
Enum = { CraftingReagentType = { Basic = 1 }, TooltipDataType = { Item = 0 } }
RECIPES = {
  [18560] = { name = "Mooncloth Robe", output = 14140, yield = 1, learned = true, reagents = { { 14342, 4 }, { 14047, 6 } } },
  [18401] = { name = "Mooncloth", output = 14342, yield = 1, learned = true, reagents = { { 14256, 2 } } },
}
C_TradeSkillUI = {
  GetAllRecipeIDs = function() local t = {} for id in pairs(RECIPES) do t[#t + 1] = id end table.sort(t) return t end,
  GetRecipeInfo = function(id) local r = RECIPES[id]; return r and { recipeID = id, name = r.name, learned = r.learned, numAvailable = r.available or 0 } end,
  CraftRecipe = function(id, n) CRAFTED = { id = id, n = n } end,
  GetRecipeSchematic = function(id)
    local r = RECIPES[id]
    if not r then return nil end
    local slots = {}
    for _, x in ipairs(r.reagents) do slots[#slots + 1] = { reagentType = 1, required = true, quantityRequired = x[2], reagents = { { itemID = x[1] } } } end
    return { outputItemID = r.output, quantityMin = r.yield, reagentSlotSchematics = slots }
  end,
  IsTradeSkillLinked = function() return false end,
  IsNPCCrafting = function() return false end,
}
SHOWN_RECIPE, CRAFT_COUNT = 18560, 2
ProfessionsFrame = stub("ProfessionsFrame")
local page = stub("CraftingPage")
rawset(ProfessionsFrame, "CraftingPage", page)
local form = stub("SchematicForm")
rawset(form, "GetRecipeInfo", function() return { recipeID = SHOWN_RECIPE } end)
rawset(page, "SchematicForm", form)
local box = stub("CreateMultipleInputBox")
rawset(box, "GetValue", function() return CRAFT_COUNT end)
rawset(page, "CreateMultipleInputBox", box)

-- Tooltips: TOOLTIP(id) returns the lines the addon adds for item `id`.
local tooltipCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) tooltipCalls[#tooltipCalls + 1] = fn end }
function TOOLTIP(id)
  local lines = {}
  local tip = { AddLine = function(_, text) lines[#lines + 1] = text end }
  for _, fn in ipairs(tooltipCalls) do fn(tip, { id = id }) end
  return lines
end

-- Blizzard's bag frame: one, with a button per slot of bag 0.
NUM_CONTAINER_FRAMES = 1
ContainerFrame1 = stub("ContainerFrame1")
BAG_BUTTONS = {}
for slot = 1, 20 do
  local b = stub("Item" .. slot)
  rawset(b, "GetBagID", function() return 0 end)
  rawset(b, "GetID", function() return slot end)
  BAG_BUTTONS[slot] = b
end
rawset(ContainerFrame1, "EnumerateValidItems", function()
  local i = 0
  return function() i = i + 1; if BAG_BUTTONS[i] then return i, BAG_BUTTONS[i] end end
end)
rawset(ContainerFrame1, "UpdateItems", function(self) end)
function MARKED(slot) local t = NS.BagMarks[BAG_BUTTONS[slot]]; return t ~= nil and t:IsShown() end

-- The inbox: INBOX = { { subject, items = { [id] = count } } }.
INBOX = {}
function GetInboxNumItems() return #INBOX end
function GetInboxHeaderInfo(i)
  local l = INBOX[i]
  if l then return nil, nil, l.sender or "Someone", l.subject, 0, 0, 30, next(l.items) ~= nil end
end
function GetInboxItem(i, a)
  local n = 0
  for id, count in pairs(INBOX[i].items) do n = n + 1; if n == a then return "Item " .. id, id, nil, count end end
end

-- Custodian, when the scenario has it (loaded before Professional, like ## OptionalDeps).
if SCENARIO == "custodian" then
  CUS_LEVELS = {}
  StandingOrdersCustodian = {
    LEVELS = { JUNK = 1, MAIL = 1.5, NORMAL = 2, CONFIRM = 3, LOCK = 4, ONME = 5 },
    GetLevel = function(id) return CUS_LEVELS[id] or 2 end,
  }
end

if SCENARIO == "mechanic" then
  MECH = { registered = {}, logs = {}, Categories = { CORE = "[Core]" } }
  function MECH:Register(name, caps) self.registered[name] = caps end
  function MECH:Log(name, msg) self.logs[#self.logs + 1] = msg end
  function LibStub(name, silent) if name == "MechanicLib-1.0" then return MECH end end
end

-- Each addon file runs with ("StandingOrders_Professional", the shared addon table), like WoW does.
NS = {}
function LOADFILE(src, name)
  local chunk, err = load(src, "@" .. name)
  if not chunk then log("ERROR loading " .. name .. ": " .. err); return end
  local ok, e = xpcall(chunk, debug.traceback, "StandingOrders_Professional", NS)
  if not ok then log("ERROR running " .. name .. ": " .. e) end
end

-- Dropdowns: DROPDOWNS[name] = { init, text }; DROPDOWN_ITEMS(name) runs its init and returns the menu.
DROPDOWNS = {}
local function ddName(dd) return rawget(dd, "__name") end
function UIDropDownMenu_SetWidth() end
function UIDropDownMenu_Initialize(dd, fn) DROPDOWNS[ddName(dd)] = { init = fn } end -- a display mode (MENU) is ignored
function UIDropDownMenu_SetText(dd, t) DROPDOWNS[ddName(dd)].text = t end
function UIDropDownMenu_CreateInfo() return {} end
local menu
function UIDropDownMenu_AddButton(info) menu[#menu + 1] = info end
function CloseDropDownMenus() end
function DROPDOWN_ITEMS(name, level, menuList) menu = {}; DROPDOWNS[name].init(nil, level or 1, menuList); return menu end
function ToggleDropDownMenu(level, value, dd) MENU_OPENED = rawget(dd, "__name") end

-- Forever's game rules: this character is on the PvP ruleset. GetRealmName gives "Forever", which earlier
-- versions keyed by, so the saved data moves to "PvP" at login (Names.Regroup).
Enum.GameRule = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 }
C_GameRules = { IsGameRuleActive = function(rule) return rule == 1 end }

-- The Options window: categories registered (CATEGORIES) and the one opened (OPENED).
CATEGORIES, OPENED = {}, nil
Settings = {
  RegisterCanvasLayoutCategory = function(frame, name)
    local c = { frame = frame, name = name }
    function c:GetID() return self.name end
    return c
  end,
  RegisterAddOnCategory = function(c) CATEGORIES[#CATEGORIES + 1] = c end,
  OpenToCategory = function(id) OPENED = id end,
}

-- Addon messages: ADDON_SENT = { { prefix, msg, channel, target } }; tickers are only recorded.
ADDON_SENT, TICKERS = {}, {}
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(p) PREFIX_REGISTERED = p end,
  SendAddonMessage = function(p, m, ch, to) ADDON_SENT[#ADDON_SENT + 1] = { prefix = p, msg = m, channel = ch, target = to } end,
}
C_Timer.NewTicker = function(d, f) local t = { d = d, f = f, Cancel = function(self) self.cancelled = true end }; TICKERS[#TICKERS + 1] = t; return t end
C_Spell = { GetSpellName = function(id) return RECIPES[id] and RECIPES[id].name end }
function SENT_TO(channel, target, kind)
  local n = 0
  for _, s in ipairs(ADDON_SENT) do
    if s.channel == channel and (target == nil or s.target == target) and (kind == nil or s.msg:sub(1, 1) == kind) then n = n + 1 end
  end
  return n
end

-- The trade window: TRADE_PARTNER = { first, surname }; TRADE_SLOTS[i] = { id, count } on our side.
TradeFrame = stub("TradeFrame")
TRADE_SLOTS, ACCEPTED = {}, 0
ERR_TRADE_COMPLETE = "Trade complete."
function GetTradePlayerItemInfo(i) local s = TRADE_SLOTS[i]; if s then return "Item " .. s.id, nil, s.count end end
function GetTradePlayerItemLink(i) local s = TRADE_SLOTS[i]; if s then return "|Hitem:" .. s.id .. "::|h[x]|h" end end
function AcceptTrade() ACCEPTED = ACCEPTED + 1 end

-- The target and modifier keys: TARGET = { first, surname } is a player; SHIFT = true holds Shift.
function UnitIsPlayer(u) return u == "target" and TARGET ~= nil end
function UnitIsUnit(a, b) return a == b end
function IsShiftKeyDown() return SHIFT == true end
function GetTradeTargetItemLink(i) local s = TRADE_TARGET and TRADE_TARGET[i]; if s then return "|Hitem:" .. s .. "::|h[x]|h" end end

-- Taking mail: the client's functions, which addons post-hook.
function TakeInboxItem(i, a) for _, h in ipairs(HOOKS.TakeInboxItem or {}) do h(i, a) end end
function AutoLootMailItem(i) for _, h in ipairs(HOOKS.AutoLootMailItem or {}) do h(i) end end
function GetTradeTargetItemInfo(i) local s = TRADE_TARGET and TRADE_TARGET[i]; if s then return "Item " .. s, nil, TRADE_TARGET_COUNT or 1 end end

-- Professions: MINING = true gives this character Mining (skill line 186).
function GetProfessions() if MINING then return 1 end end
function GetProfessionInfo(i) if i == 1 and MINING then return "Mining", nil, 100, 150, 0, 0, 186 end end
ITEMS[2840], ITEMS[2770] = "Copper Bar", "Copper Ore"
RECIPES[2738] = { name = "Copper Axe", output = 2047, yield = 1, learned = true, reagents = { { 2840, 4 } } }

-- LagLens (optional): records what Professional reports, so the smoke run checks the guarded calls.
function GetTimePreciseSec() return os.clock() end
LAGLENS = { counts = {}, marks = {}, ms = 0 }
LagLens = {
  Count = function(addon, key, n) LAGLENS.addon = addon; LAGLENS.counts[key] = (LAGLENS.counts[key] or 0) + (n or 1) end,
  Mark = function(addon, text) LAGLENS.marks[#LAGLENS.marks + 1] = text end,
  Time = function(addon, ms) LAGLENS.ms = LAGLENS.ms + ms end,
  Provide = function(addon, fn) LAGLENS.provider = fn end,
}
