-- In-game self-tests: what only a live client can show (the profession, mail and tooltip APIs, the
-- buttons). Run at login into the test journal and from /sop test or Mechanic's Tests tab. Read-only.

local _, ns = ...

local function Detail(label, value, ok, warn)
  return { label = label, value = tostring(value), status = ok and "pass" or (warn and "warn" or "fail") }
end

local TESTS = {
  { id = "loaded", name = "Loaded and set up", category = "Setup", type = "auto",
    description = "SavedVariables loaded, this character remembered, mailbox button built." },
  { id = "names", name = "Forever full names", category = "Setup", type = "auto",
    description = "This character's name includes its surname, so crafters get mailed by full name." },
  { id = "profapi", name = "Profession API present", category = "Professions", type = "auto",
    description = "C_TradeSkillUI can read recipes and their reagents on this client." },
  { id = "mailapi", name = "Mail API present", category = "Mail", type = "auto",
    description = "The mail functions the one-click letter uses exist on this client." },
  { id = "tradeapi", name = "Trade API present", category = "Mail", type = "auto",
    description = "The trade functions the Fill trade button uses exist on this client." },
  { id = "marks", name = "Marks hooked", category = "Setup", type = "auto",
    description = "The tooltip line is hooked, and Blizzard's bag frames were found for slot marks." },
  { id = "settings", name = "Settings window", category = "Setup", type = "auto",
    description = "The dropdown API the settings window uses exists on this client." },
  { id = "chatlog", name = "Chat logging", category = "Setup", type = "auto",
    description = "Off by default on every build; dev and release builds are told apart (for Verbose); the level in use is valid." },
  { id = "demoguard", name = "Demo guard", category = "Setup", type = "auto",
    description = "While the demo is on, mailing, filling a letter or trade, crafting and sharing are all refused, and other addons get no mail needs." },
  { id = "whatsnew", name = "What's new highlights", category = "Setup", type = "auto",
    description = "The What's new table: versions newest first, each X.Y.Z, no line over 90 characters, none newer than this build." },
  { id = "demotip", name = "Demo tooltip", category = "Setup", type = "auto",
    description = "The demo builds its tooltip line by line: it never holds a real item, so other addons can't add your real data to it." },
}

-- Builds the demo's tooltip on a hidden tooltip of our own and checks it holds no item.
local tester
local function DemoTip()
  tester = tester or CreateFrame("GameTooltip", "StandingOrdersProfessionalTipTest", UIParent, "GameTooltipTemplate")
  ns.Demo.BuildTip(tester, 14256)
  local _, link = tester:GetItem()
  local lines = tester.NumLines and tester:NumLines() or 1
  tester:Hide()
  local ok = link == nil and (lines or 0) >= 1
  return { passed = ok, message = ok and "Built line by line, no item in it" or "The demo tooltip holds a real item",
    details = { Detail("item", link and "present" or "none", link == nil), Detail("lines", lines or 0, (lines or 0) >= 1) } }
end

local function WhatsNewTable()
  local details, ok, prev = {}, true, nil
  local running = ns.RunningVersion()
  for i, e in ipairs(ns.WhatsNew or {}) do
    local valid = type(e.v) == "string" and e.v:match("^%d+%.%d+%.%d+$") ~= nil
    local order = i == 1 or ns.VersionNewer(prev, e.v)
    local short = true
    for _, line in ipairs(e) do if #line > 90 then short = false end end
    local fine = valid and order and short and #e > 0 and (i > 1 or not ns.VersionNewer(e.v, running))
    ok = ok and fine
    details[#details + 1] = Detail(tostring(e.v), fine and (#e .. " lines") or "bad entry", fine)
    prev = e.v
  end
  ok = ok and #(ns.WhatsNew or {}) > 0
  return { passed = ok, message = ok and ("Highlights up to " .. tostring(ns.WhatsNew[1].v)) or "The What's new table has a bad entry", details = details }
end

-- Each action with the demo on, quietly: the guard must refuse it before it does anything. (With no
-- mailbox, trade or name, none of them could act anyway, so a broken guard can't send anything here.)
local function DemoGuard()
  local was, wasQuiet, before = ns.demo, ns.demoQuiet, ns.demoRefused or 0
  ns.demo, ns.demoQuiet = true, true
  local actions = { { "mail", ns.SendNext }, { "fill letter", ns.FillSharedLetter }, { "fill trade", ns.FillTrade },
    { "craft", function() ns.CraftRow({ index = 0 }) end }, { "push", function() ns.PushTo("") end } }
  local details, ok = {}, true
  for _, a in ipairs(actions) do
    local n = ns.demoRefused or 0
    pcall(a[2])
    local refused = (ns.demoRefused or 0) == n + 1
    ok = ok and refused
    details[#details + 1] = Detail(a[1], refused and "refused" or "NOT refused", refused)
  end
  local api = #ns.SOP:GetMailNeeds() == 0 and #ns.SOP:GetSharedMailNeeds() == 0
  ok = ok and api
  details[#details + 1] = Detail("mail needs for other addons", api and "none" or "some", api)
  ns.demo, ns.demoQuiet, ns.demoRefused = was, wasQuiet, before
  return { passed = ok, message = ok and "Every action refused in the demo" or "An action got past the demo guard", details = details }
end

local function Check(names, where)
  local details, ok = {}, true
  for _, name in ipairs(names) do
    local has = type((where or _G)[name]) == "function"
    ok = ok and has
    details[#details + 1] = Detail(name, has and "present" or "missing", has)
  end
  return ok, details
end

local function Result(id)
  local me = ns.Me()
  if id == "loaded" then
    local ok = ns.db ~= nil and me ~= nil and ns.HasMailButton()
    return { passed = ok, message = ok and "Ready" or "Not set up", details = { Detail("SavedVariables", ns.db ~= nil, ns.db ~= nil),
      Detail("mailbox button", ns.HasMailButton(), ns.HasMailButton()), Detail("entries here", #ns.Entries(), true) } }
  elseif id == "names" then
    local full = me and me:find(" ", 1, true) ~= nil
    local ok = (not ns.Surnames()) or full
    return { passed = ok and true or false, message = ns.Surnames() and (full and "Full name in use" or "Surname missing") or "This client has no surnames" }
  elseif id == "profapi" then
    local ok, details = Check({ "GetRecipeSchematic", "GetRecipeInfo", "GetAllRecipeIDs" }, C_TradeSkillUI or {})
    return { passed = ok, message = ok and "All present" or "Missing functions: /sop add can't read recipes", details = details }
  elseif id == "mailapi" then
    local ok, details = Check({ "SendMail", "ClickSendMailItemButton", "GetSendMailItem", "GetSendMailPrice", "ClearSendMail", "GetInboxItem", "GetInboxHeaderInfo" })
    local split = C_Container and type(C_Container.SplitContainerItem) == "function"
    details[#details + 1] = Detail("C_Container.SplitContainerItem", split and "present" or "missing", split)
    ok = ok and split
    return { passed = ok, message = ok and "All present" or "Missing functions", details = details }
  elseif id == "tradeapi" then
    local ok, details = Check({ "ClickTradeButton", "GetTradePlayerItemInfo", "GetTradePlayerItemLink" })
    return { passed = ok, message = ok and "All present" or "Missing functions: Fill trade can't work", details = details }
  elseif id == "marks" then
    local tip, frames = ns.MarksStatus()
    return { passed = tip ~= nil, message = (tip and ("Tooltip via " .. tip) or "No tooltip hook") .. ", " .. frames .. " bag frames",
      details = { Detail("tooltip", tip or "none", tip ~= nil), Detail("bag frames", frames, frames > 0, true) } }
  end
  if id == "settings" then
    local ok = ns.HasDropdowns()
    return { passed = ok, message = ok and "UIDropDownMenu present" or "No UIDropDownMenu: /sop log still works",
      details = { Detail("UIDropDownMenu_Initialize", ok and "present" or "missing", ok) } }
  end
  if id == "chatlog" then
    local cases = { ["1.2.0"] = false, ["v1.2.0"] = false, ["v1.2.0-3-gabc1234"] = true, ["@project-version@"] = true,
      dev = true, ["1152a65"] = true, ["v1.2.0-dirty"] = true,
      ["candidate/v0.1.0"] = true }
    local details, ok = {}, true
    for v, want in pairs(cases) do
      local got = ns.IsDevBuild(v)
      ok = ok and got == want
      details[#details + 1] = Detail(v, got and "dev" or "release", got == want)
    end
    local default = ns.DefaultChatLevel()
    ok = ok and default == "off"
    details[#details + 1] = Detail("default with no saved choice", default, default == "off")
    local level = ns.ChatLevel()
    ok = ok and ns.LOG_LEVELS[level] ~= nil
    details[#details + 1] = Detail("level in use", level, ns.LOG_LEVELS[level] ~= nil)
    return { passed = ok, message = "Level " .. level .. (ns.IsDevBuild() and " (dev build)" or " (release build)"), details = details }
  end
  if id == "demoguard" then return DemoGuard() end
  if id == "whatsnew" then return WhatsNewTable() end
  if id == "demotip" then return DemoTip() end
  return { passed = false, message = "Unknown test ID" }
end

local function Run(id)
  local ok, result = pcall(Result, id)
  if not ok then result = { passed = false, message = "Error: " .. tostring(result) } end
  result.id = id
  return result
end

local function RunAll()
  local passed, results, all = 0, {}, true
  for _, t in ipairs(TESTS) do
    local r = Run(t.id)
    results[t.id] = r
    if r.passed then passed = passed + 1 else all = false end
  end
  return all, passed, #TESTS, results
end

ns.SelfTest = { TESTS = TESTS, Run = Run, RunAll = RunAll }
