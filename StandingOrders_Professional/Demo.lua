-- The demo tour (/sop demo): made-up crafting lists in the real frames, one step per feature, with a
-- tour panel beside the frame each step shows (its lines, Back, Next, End tour). Started only by the player. While it runs:
--   * the saved data is swapped for an in-memory copy with made-up lists (ns.UseDB), so nothing is saved;
--   * ns.DemoBlocked refuses every action (mail, trade, craft, sharing), and frames say DEMO;
--   * opening a mailbox or a trade ends it, so what you can act on is always real.
-- /reload and logging out end it too.

local _, ns = ...
local Demo = {}
ns.Demo = Demo

-- Made-up characters: obviously not real players. Real items and recipes are game data.
local TAILOR, SMITH, GUILDMATE, FRIEND, CUSTOMER, CRAFTER =
  "Demo Tailor", "Sample Smith", "Demo Guildmate", "Sample Friend", "Sample Customer", "Sample Crafter"
local RUNECLOTH, BOLT, LEATHER, THREAD, FELCLOTH = 14047, 14048, 8170, 14341, 14256
local THORIUM_BAR, THORIUM_ORE, ARCANE_CRYSTAL = 12359, 10620, 12363
-- What "your bags" hold in the demo: what the Alts and Others tabs share out.
local BAGS = { [RUNECLOTH] = 40, [FELCLOTH] = 4, [THORIUM_ORE] = 10 }

local real, swapped, panel = nil, {}, nil
local step = 0

local function Copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = Copy(v) end
  return out
end

local function R(id, n, name) return { id = id, n = n, name = name } end

-- The demo's data: your settings (copied), made-up lists and characters.
local function Build(scenario)
  local me, realm, faction = ns.Me()
  local now = time()
  local db = Copy(real)
  db.journal, db.transit, db.remoteFormat, db.owner = {}, {}, 2, "demo0"
  db.share = { every = 10, use = true }
  local function E(t) t.realm, t.faction = realm, faction; return t end
  db.list = scenario == "empty" and {} or {
    E({ recipeID = 18405, name = "Runecloth Bag", output = 14046, count = 2, crafter = me, added = now - 300,
      reagents = { R(BOLT, 5, "Bolt of Runecloth"), R(LEATHER, 2, "Rugged Leather"), R(THREAD, 1, "Rune Thread") },
      subs = { [BOLT] = { name = "Bolt of Runecloth", yield = 1, reagents = { R(RUNECLOTH, 4, "Runecloth") } } } }),
    E({ recipeID = 18560, name = "Mooncloth", output = 14342, count = 3, crafter = me, added = now - 200,
      forName = CUSTOMER, funded = { [FELCLOTH] = 6 }, fundedBy = CUSTOMER, readyAt = now - 60, readyBy = CUSTOMER,
      reagents = { R(FELCLOTH, 2, "Felcloth") } }),
    E({ recipeID = 17187, name = "Transmute: Arcanite", output = 12360, count = 4, crafter = me, added = now - 100,
      reagents = { R(THORIUM_BAR, 1, "Thorium Bar"), R(ARCANE_CRYSTAL, 1, "Arcane Crystal") },
      alts = { [THORIUM_BAR] = { id = THORIUM_ORE, ratio = 1 } } }),
    E({ recipeID = 18560, name = "Mooncloth", output = 14342, count = 4, crafter = TAILOR, added = now - 400,
      reagents = { R(FELCLOTH, 2, "Felcloth") } }),
    E({ recipeID = 16153, name = "Smelt Thorium", output = THORIUM_BAR, count = 10, crafter = SMITH, added = now - 500,
      reagents = { R(THORIUM_ORE, 1, "Thorium Ore") } }),
  }
  if scenario == "long" then
    db.list[1].name, db.list[1].count = "Runecloth Bag of the Exceptionally Long Recipe Name for Testing", 999
  end
  local mine = Copy(real.chars and real.chars[realm] and real.chars[realm][me] or {})
  mine.faction, mine.bags, mine.bank, mine.inbox = faction, { [BOLT] = 3, [LEATHER] = 2, [FELCLOTH] = 6, [ARCANE_CRYSTAL] = 4 }, {}, {}
  db.chars = { [realm] = {
    [me] = mine,
    [TAILOR] = { faction = faction, class = "MAGE", seen = now, bags = { [FELCLOTH] = 2 } },
    [SMITH] = { faction = faction, class = "WARRIOR", seen = now, bags = {} },
  } }
  local function I(id, n, r, a, f, o) return { id = id, n = n, r = r, a = now - a, f = f, o = o } end
  db.remote = { demo1 = { owner = "demo1", stamp = now, t = now, faction = faction, ruleset = realm, crafters = {
    [GUILDMATE] = { I(RUNECLOTH, 20, 18405, 900) },
    [FRIEND] = { I(THORIUM_BAR, 6, 16153, 800, nil, true) },
    [CRAFTER] = { I(FELCLOTH, 4, 18560, 700, me) }, -- a direct request: they craft it for you
  } } }
  return db
end

-- Lookups the demo answers for itself, put back when it ends.
local function Swap(key, fn) swapped[key] = swapped[key] or ns[key]; ns[key] = fn end
local function Stacks(want)
  local out, slot = {}, 0
  for id, n in pairs(BAGS) do
    if want[id] then slot = slot + 1; out[#out + 1] = { bag = 0, slot = slot, id = id, count = n } end
  end
  return out
end

local function Refresh()
  ns.Invalidate()
  if ns.RefreshWindow then ns.RefreshWindow() end
  if ns.RefreshSettings then pcall(ns.RefreshSettings) end
  if ns.RefreshMarks then pcall(ns.RefreshMarks) end
end

local function Busy()
  if MailFrame and MailFrame:IsShown() then return "Close the mailbox first: the demo never runs where you could mail." end
  if TradeFrame and TradeFrame:IsShown() then return "Finish the trade first: the demo never runs where you could trade." end
end

function Demo.Start(scenario)
  if ns.demo then Demo.Stop(true) end
  local busy = Busy()
  if busy then return ns.Err(busy) end
  real = ns.db
  ns.demo = true
  ns.UseDB(Build(scenario))
  local guild, friends = { [GUILDMATE] = true }, { [FRIEND] = true }
  Swap("Stacks", Stacks)
  Swap("Snapshot", function() ns.Invalidate() end) -- your real bags don't change the made-up lists
  Swap("IsGuildMate", function(n) return guild[n] or false end)
  Swap("IsFriend", function(n) return friends[n] or false end)
  Swap("GuildRankOf", function(n) return guild[n] and 3 or nil end)
  Refresh()
end

function Demo.Stop(quiet)
  if not ns.demo then return end
  for k, fn in pairs(swapped) do ns[k] = fn end
  swapped = {}
  ns.UseDB(real)
  ns.demo, ns.demoShots, real, step = nil, nil, nil, 0
  if panel then panel:Hide() end
  GameTooltip:Hide()
  Refresh()
  if not quiet then ns.Print("Demo ended: your own lists are back. /sop demo replays the tour.") end
end

function Demo.On() return ns.demo == true end
ns.DemoStop = Demo.Stop

---------------------------------------------------------------------------------------------------
-- The tour: one step per feature, in the README's order.

-- The tooltip step's tooltip, built line by line: an item tooltip (SetItemByID and the like) would let
-- other addons add the player's real data to it. The item is real game data (name, icon, quality); the
-- lines are this addon's, from the made-up lists. tip: GameTooltip, or the self-test's own tooltip.
function Demo.BuildTip(tip, id, owner)
  tip:SetOwner(owner or UIParent, owner and "ANCHOR_BOTTOM" or "ANCHOR_NONE")
  local q = (C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)) or 1
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] or { r = 1, g = 1, b = 1 }
  local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or 134400
  tip:SetText(("|T%s:16:16|t %s"):format(tostring(icon), ns.ItemName(id, "Felcloth")), c.r, c.g, c.b)
  if ns.AddMarkLines then ns.AddMarkLines(tip, id) end
  tip:Show()
end

local function Tip(id)
  if panel then Demo.BuildTip(GameTooltip, id, panel) end
end

local STEPS = {
  { key = "list", title = "Your crafting list", run = function() ns.OpenWindow("mine") end, lines = {
    "This is the requests window (/sop). Your requests: this character's crafting list, in priority order. Drag a row to reorder it.",
    "You add a recipe from the profession window: type a count in the small box, then click Crafting list next to Create (or /sop add).",
    "Runecloth Bag asks for Runecloth, not Bolts of Runecloth: you make the bolts yourself, so your alts send what goes into them." } },
  { key = "direct", title = "Direct requests", run = function() ns.OpenWindow("mine") end, lines = {
    "Mooncloth for Sample Customer is a direct request: Shift-click Crafting list with them targeted. Only their materials pay for it.",
    "Theirs arrived, so it says Ready to craft. Craft and Craft N make one or all (refused in the demo)." } },
  { key = "ore", title = "Bars or ore, vendor materials", run = function() ns.OpenWindow("mine") end, lines = {
    "Transmute: Arcanite takes Thorium Bar, or Thorium Ore when you have Mining: helpers send bars first, then ore.",
    "Rune Thread is marked (vendor): you choose in the options who's asked for what merchants sell." } },
  { key = "alts", title = "What your alts need", run = function() ns.OpenWindow("alts") end, lines = {
    "Alts: your other characters' requests, in the order you'd send. Ticked is accepted.",
    "The counts are what your bags would send of what's still needed: 4 Felcloth for Demo Tailor, all 10 Thorium Ore for Sample Smith." } },
  { key = "tooltip", title = "Tooltip lines", run = function() ns.OpenWindow("alts"); Tip(FELCLOTH) end, lines = {
    "Every needed material says who needs it, for what and how many, in any bag addon (here: Felcloth).",
    "Blizzard's bag slots holding them get a small mailbox mark." } },
  { key = "mail", title = "One-click mail", run = function() GameTooltip:Hide(); ns.OpenWindow("alts") end, lines = {
    "At a mailbox on another character, a Mail n to <crafter> button sends one letter with exactly what's still needed (stacks split to fit).",
    "One click, one letter: nothing is sent by itself. Opening a mailbox ends the demo, so nothing here is ever mailed.",
    "Letters on their way count, so two alts don't send the same Felcloth." } },
  { key = "others", title = "Guild and friends", run = function() ns.OpenWindow("others") end, lines = {
    "Others: lists your guild and friends share (switch sharing on in the options). Badges say Direct, Friend or Guild.",
    "Trading with their crafter, Fill trade puts in what they need; at a mailbox, Fill letter fills a letter. You click Trade or Send." } },
  { key = "options", title = "Options", run = function() if ns.OpenSettings then ns.OpenSettings() end end, lines = {
    "The Options page: simple options up front, the rest behind Show advanced options.",
    "Changes made during the demo aren't kept." } },
  { key = "start", title = "Start for real", run = function() if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end ns.OpenWindow("mine") end, lines = {
    "To start: on your crafter, open a profession, pick a recipe and click Crafting list. Your alts then see what to send.",
    "Click End tour (or /sop demo off) to get your own lists back; /sop demo replays this tour." } },
}
Demo.STEPS = STEPS

-- The frame a step shows: the tour panel sits beside its right edge and moves with it.
local function StepFrame(s)
  local list = s.key == "options" and { SettingsPanel, InterfaceOptionsFrame, StandingOrdersProfessionalOptions }
    or { StandingOrdersProfessionalWindow }
  for _, f in ipairs(list) do if f and f:IsShown() then return f end end
end

local function Place(s)
  local f = StepFrame(s)
  panel:ClearAllPoints()
  if f then panel:SetPoint("TOPLEFT", f, "TOPRIGHT", 8, 0) else panel:SetPoint("TOP", UIParent, "TOP", 0, -120) end
end

local function Show(i)
  step = i
  local s = STEPS[i]
  s.run()
  if panel then
    panel.count:SetText(("%d/%d"):format(i, #STEPS))
    panel.step:SetText(s.title)
    panel.body:SetText(table.concat(s.lines, "\n\n"))
    panel:SetHeight(math.max(140, (panel.body:GetStringHeight() or 0) + 104))
    panel.back:SetEnabled(i > 1)
    panel.next:SetText(i == #STEPS and "Finish" or "Next")
    Place(s)
    if ns.demoShots then panel:Hide() else panel:Show() end
  end
  ns.Print("|cffffd200Tour %d/%d: %s|r", i, #STEPS, s.title)
  for _, line in ipairs(s.lines) do print("  " .. line) end
end

local function MakePanel()
  panel = CreateFrame("Frame", "StandingOrdersProfessionalTour", UIParent, "BasicFrameTemplateWithInset")
  panel:SetSize(330, 160)
  panel:SetPoint("TOP", UIParent, "TOP", 0, -120)
  panel:SetFrameStrata("DIALOG")
  panel:SetClampedToScreen(true)
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton") -- drag it anywhere; the next step puts it beside its frame again
  panel:SetScript("OnDragStart", panel.StartMoving)
  panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
  panel.TitleText:SetText("Professional tour  |cffff4040DEMO|r")
  local close = rawget(panel, "CloseButton") -- the template's X ends the tour too
  if type(close) == "table" then close:SetScript("OnClick", function() Demo.Stop() end) end
  panel.step = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  panel.step:SetPoint("TOPLEFT", 14, -32)
  panel.count = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  panel.count:SetPoint("TOPRIGHT", -14, -33)
  panel.body = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  panel.body:SetPoint("TOPLEFT", 14, -52)
  panel.body:SetWidth(302)
  panel.body:SetJustifyH("LEFT")
  local function B(label, x, fn)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(96, 22)
    b:SetPoint("BOTTOM", x, 12)
    b:SetText(label)
    b:SetScript("OnClick", fn)
    return b
  end
  panel.back = B("Back", -102, function() Demo.Back() end)
  panel.next = B("Next", 0, function() Demo.Next() end)
  panel["end"] = B("End tour", 102, function() Demo.Stop() end)
end

function Demo.Tour(key)
  local at = 1
  for i, s in ipairs(STEPS) do if s.key == key then at = i end end
  if not ns.demo then
    Demo.Start()
    if not ns.demo then return end
  end
  if not panel then MakePanel() end
  Show(at)
end
function Demo.Next()
  if not ns.demo then return ns.Print("No tour running: /sop demo starts it.") end
  if step >= #STEPS then return Demo.Stop() end
  Show(step + 1)
end
function Demo.Back()
  if not ns.demo then return ns.Print("No tour running: /sop demo starts it.") end
  Show(math.max(1, step - 1))
end
function Demo.Step() return step end

ns.COMMANDS.demo = function(rest)
  local word = (rest or ""):lower():match("^(%S*)")
  if word == "" then return Demo.Tour(STEPS[step] and STEPS[step].key or nil) end
  if word == "next" then return Demo.Next() end
  if word == "back" then return Demo.Back() end
  if word == "off" or word == "end" or word == "stop" then
    if not ns.demo then return ns.Print("The demo isn't running.") end
    return Demo.Stop()
  end
  if word == "shots" then
    if ns.DemoShots then return ns.DemoShots() end
    return ns.Print("Screenshot mode is only in development builds.")
  end
  if word == "advanced" then -- the Options page with Show advanced options on (in the demo copy)
    Demo.Tour("options")
    if ns.demo then ns.db.advanced = true; if ns.RefreshSettings then ns.RefreshSettings() end end
    return
  end
  if word == "empty" or word == "long" then
    Demo.Start(word)
    if ns.demo then ns.OpenWindow("mine"); ns.Print("Demo scenario '%s' (not part of the tour). /sop demo off ends it.", word) end
    return
  end
  if word == "list" then
    local keys = {}
    for _, s in ipairs(STEPS) do keys[#keys + 1] = s.key end
    ns.Print("demo scenarios: %s; extra: advanced, empty, long. /sop demo <name> jumps to one.", table.concat(keys, ", "))
    return
  end
  for _, s in ipairs(STEPS) do if s.key == word then return Demo.Tour(word) end end
  ns.Print("No demo scenario '%s': /sop demo list names them.", word)
end
ns.HELP[#ns.HELP + 1] = "/sop demo - a two-minute tour of every feature with made-up lists (next, back, off, list, or a scenario's name)"

-- A mailbox or a trade is where you could act: the demo ends there, so what you see is real.
local f = CreateFrame("Frame")
f:RegisterEvent("MAIL_SHOW")
f:RegisterEvent("TRADE_SHOW")
f:SetScript("OnEvent", function(_, event)
  if not ns.demo then return end
  Demo.Stop(true)
  ns.Print("Demo ended: you opened a %s, and that always uses your real lists. /sop demo starts the tour again.",
    event == "MAIL_SHOW" and "mailbox" or "trade")
end)
