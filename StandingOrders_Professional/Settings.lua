-- The Options page (Esc > Options > AddOns > Standing Orders: Professional, and the Standing Orders hub's
-- tab, which borrows pages named "Standing Orders: X"). /sop settings or /sop options opens it. Choices are
-- dropdowns (wow-mod-dev ui.md 1), switches are checkboxes.
--
-- Simple options up front, the rest behind "Show advanced options" (like Standing Orders: Custodian), with
-- a note of which advanced options differ from their defaults and "Back to simple" to reset them. Other
-- files add rows with ns.AddSettings(function(B) ... end); a row with { advanced = true, default = v } goes
-- in the advanced part. Every builder runs twice: once for the simple rows, once for the advanced ones.

local _, ns = ...
local panel, category, content, adv, advCheck, advNote
local rows = {}     -- widgets with a refresh()
local advRows = {}  -- { label, changed(), reset() } for the note and Back to simple
local y, parent, pass, pendingHeader = -16, nil, "simple", nil
local simpleHeight, advHeight = 0, 0

local LOG_CHOICES = {
  { value = "off", text = "Off", tip = "Only results, warnings and replies to what you do." },
  { value = "basic", text = "Basic", tip = "Also routine lines: a craft counted down, materials ready at a mailbox." },
  { value = "verbose", text = "Verbose", tip = "Also debugging detail, in grey. For chasing a problem." },
}
local function LogChoices()
  local out = {}
  for _, c in ipairs(LOG_CHOICES) do
    -- Verbose is offered on dev builds, or when it's already the level in use.
    if c.value ~= "verbose" or ns.IsDevBuild() or ns.ChatLevel() == "verbose" then out[#out + 1] = c end
  end
  return out
end
ns.LogChoices = LogChoices

local function TextOf(choices, value)
  for _, c in ipairs(choices) do if c.value == value then return c.text end end
  return tostring(value)
end

local function Tip(widget, title, text)
  widget:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Builders for rows, top to bottom. A row is built only in its pass (simple or advanced); a header is
-- built just before the first row under it in each pass.
local B = {}
ns.SettingsBuilders = B

local function Mine(opts) return (opts and opts.advanced and "advanced" or "simple") == pass end
local function FlushHeader()
  if not pendingHeader then return end
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  fs:SetPoint("TOPLEFT", 16, y - 8)
  fs:SetText(pendingHeader)
  pendingHeader = nil
  y = y - 30
end
local function Track(opts, label, get, set)
  if opts and opts.advanced and opts.default ~= nil then
    local function value()
      local v = get()
      if type(opts.default) == "boolean" then return v and true or false end -- never set counts as off
      return v
    end
    advRows[#advRows + 1] = { label = label, changed = function() return value() ~= opts.default end, reset = function() set(opts.default) end }
  end
end

function B.Header(text) pendingHeader = text end

function B.Note(text, opts)
  if not Mine(opts) then return end
  FlushHeader()
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 20, y)
  fs:SetWidth(520)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  y = y - 26
  return fs
end

function B.Check(label, tip, get, set, opts)
  if not Mine(opts) then return end
  FlushHeader()
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", 16, y)
  cb.Text:SetText(label)
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); ns.RefreshSettings() end)
  Tip(cb, label, tip)
  cb.refresh = function() cb:SetChecked(get()) end
  rows[#rows + 1] = cb
  Track(opts, label, get, set)
  y = y - 28
  return cb
end

-- A dropdown of choices() = { { value, text, tip } }, ticked at cur(); picking one calls set(value).
function B.Choice(name, label, width, choices, cur, set, opts)
  if not Mine(opts) then return end
  FlushHeader()
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", 20, y - 6)
  fs:SetText(label)
  local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
  dd:SetPoint("TOPLEFT", 170, y)
  UIDropDownMenu_SetWidth(dd, width)
  UIDropDownMenu_Initialize(dd, function(_, level)
    for _, c in ipairs(choices()) do
      local info = UIDropDownMenu_CreateInfo()
      info.text, info.arg1, info.checked = c.text, c.value, cur() == c.value
      info.tooltipTitle, info.tooltipText, info.tooltipOnButton = c.text, c.tip, true
      info.func = function(_, v) set(v); CloseDropDownMenus(); ns.RefreshSettings() end
      UIDropDownMenu_AddButton(info, level)
    end
  end)
  dd.refresh = function() UIDropDownMenu_SetText(dd, TextOf(choices(), cur())) end
  rows[#rows + 1] = dd
  Track(opts, label, cur, set)
  y = y - 34
  return dd
end

-- A dropdown of choices() where several can be ticked: isOn(value), toggle(value, on), text() for the box.
function B.Multi(name, label, width, choices, isOn, toggle, text, opts)
  if not Mine(opts) then return end
  FlushHeader()
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", 20, y - 6)
  fs:SetText(label)
  local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
  dd:SetPoint("TOPLEFT", 170, y)
  UIDropDownMenu_SetWidth(dd, width)
  UIDropDownMenu_Initialize(dd, function(_, level)
    for _, c in ipairs(choices()) do
      local info = UIDropDownMenu_CreateInfo()
      info.text, info.arg1, info.checked = c.text, c.value, isOn(c.value)
      info.isNotRadio, info.keepShownOnClick = true, true
      info.tooltipTitle, info.tooltipText, info.tooltipOnButton = c.text, c.tip, true
      info.func = function(_, v) toggle(v, not isOn(v)); UIDropDownMenu_SetText(dd, text()) end
      UIDropDownMenu_AddButton(info, level)
    end
  end)
  dd.refresh = function() UIDropDownMenu_SetText(dd, text()) end
  rows[#rows + 1] = dd
  y = y - 34
  return dd
end

function B.Button(label, tip, onClick, opts)
  if not Mine(opts) then return end
  FlushHeader()
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(160, 22)
  b:SetPoint("TOPLEFT", 20, y)
  b:SetText(label)
  b:SetScript("OnClick", onClick)
  Tip(b, label, tip)
  y = y - 30
  return b
end

-- Other files' rows (guild and friends, requests you help with), built after this file's own, in order.
local extra = {}
function ns.AddSettings(build) extra[#extra + 1] = build end

local function Changed()
  local out = {}
  for _, r in ipairs(advRows) do if r.changed() then out[#out + 1] = r.label end end
  return out
end
ns.ChangedAdvanced = Changed

-- Puts every advanced option back to its default. Moves and choices for single requests stay.
function ns.BackToSimple()
  for _, r in ipairs(advRows) do r.reset() end
  ns.Invalidate()
  if ns.RestartSharing then ns.RestartSharing() end
  ns.RefreshSettings()
  ns.Print("Advanced options are back to their defaults (your list, its order and your choices for single requests stay).")
end

StaticPopupDialogs.SOP_BACK_TO_SIMPLE = {
  text = "Put every advanced option of Standing Orders: Professional back to its default?\n\nYour crafting list, its order and your choices for single requests stay.",
  button1 = OKAY or "OK",
  button2 = CANCEL or "Cancel",
  OnAccept = function() ns.BackToSimple() end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}
function ns.AskBackToSimple() StaticPopup_Show("SOP_BACK_TO_SIMPLE") end

local function Layout()
  local show = ns.db.advanced and true or false
  if show then adv:Show() else adv:Hide() end
  content:SetHeight(simpleHeight + (show and advHeight or 0) + 20)
end

function ns.RefreshSettings()
  if not panel then return end
  panel.title:SetText(ns.NAME .. ns.DemoTag())
  for _, r in ipairs(rows) do r.refresh() end
  panel.count:SetText(("%d recipes on the crafting list here. /sop lists them."):format(#ns.Entries()))
  advCheck:SetChecked(ns.db.advanced and true or false)
  local on = Changed()
  advNote:SetText(#on == 0 and "All advanced options are at their defaults."
    or ((#on == 1 and "1 advanced option differs from its default: " or (#on .. " advanced options differ from their defaults: ")) .. table.concat(on, ", ") .. "."))
  Layout()
  ns.RefreshMarks()
end

local function Run(which)
  pass, pendingHeader = which, nil
  B.Header("General")
  B.Choice("StandingOrdersProfessionalLogDropDown", "Chat logging", 120, LogChoices, ns.ChatLevel, ns.SetChatLevel)
  -- ns.db at call time: during the demo it's the demo's in-memory copy.
  B.Check("Tooltip lines", "Show what the crafting list needs on item tooltips (works in every bag addon).",
    function() return ns.db.tooltips ~= false end, function(on) ns.db.tooltips = on end)
  B.Check("Mark bag slots", "Show a small mailbox mark on Blizzard's bag slots that hold materials another character needs.",
    function() return ns.db.bagMarks ~= false end, function(on) ns.db.bagMarks = on end, { advanced = true, default = true })
  for _, build in ipairs(extra) do build(B) end
end

local function Build()
  panel = CreateFrame("Frame", "StandingOrdersProfessionalOptions", UIParent)
  panel.name = ns.NAME
  panel:Hide()
  local scroll = CreateFrame("ScrollFrame", "StandingOrdersProfessionalOptionsScroll", panel, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -4)
  scroll:SetPoint("BOTTOMRIGHT", -28, 4)
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(560, 400)
  scroll:SetScrollChild(content)
  parent = content
  local logo = content:CreateTexture(nil, "ARTWORK")
  logo:SetSize(40, 40)
  logo:SetPoint("TOPLEFT", 16, y)
  logo:SetTexture(ns.ICON)
  local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
  title:SetText(ns.NAME)
  panel.title = title
  y = y - 52
  panel.count = B.Note("")
  Run("simple")
  -- The switch, the note of what differs, then the advanced options in a frame of their own.
  y = y - 8
  advCheck = CreateFrame("CheckButton", "StandingOrdersProfessionalAdvancedCheck", content, "UICheckButtonTemplate")
  advCheck:SetPoint("TOPLEFT", 16, y)
  advCheck.Text:SetText("Show advanced options")
  advCheck:SetScript("OnClick", function(self) ns.db.advanced = self:GetChecked() and true or false; ns.RefreshSettings() end)
  Tip(advCheck, "Show advanced options", "Bag-slot marks, sharing with friends and how often, and which requests you help with first.")
  advNote = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  advNote:SetPoint("TOPLEFT", 44, y - 28)
  advNote:SetWidth(500)
  advNote:SetJustifyH("LEFT")
  y = y - 52
  simpleHeight = -y
  adv = CreateFrame("Frame", "StandingOrdersProfessionalAdvanced", content)
  adv:SetPoint("TOPLEFT", 0, y)
  adv:SetSize(560, 10)
  parent, y = adv, 0
  B.Button("Back to simple", "Put every advanced option back to its default (asks first).", ns.AskBackToSimple, { advanced = true })
  Run("advanced")
  advHeight = -y
  adv:SetHeight(advHeight)
  panel:SetScript("OnShow", ns.RefreshSettings)
end

-- Registered at login, like the other Standing Orders addons, so the hub's hooks see it.
table.insert(ns.LOGIN, function()
  Build()
  if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, ns.NAME)
    Settings.RegisterAddOnCategory(category)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
    category = panel
  end
end)

function ns.OpenSettings()
  if not panel then return end
  if category and Settings and Settings.OpenToCategory and category.GetID then
    Settings.OpenToCategory(category:GetID())
  elseif category and InterfaceOptionsFrame_OpenToCategory then
    InterfaceOptionsFrame_OpenToCategory(category)
    InterfaceOptionsFrame_OpenToCategory(category)
  else
    -- No Options window on this client: show the page on its own.
    panel:SetParent(UIParent)
    panel:ClearAllPoints()
    panel:SetPoint("CENTER")
    panel:SetSize(600, 480)
    panel:Show()
  end
end
function ns.SettingsCategory() return category end
function ns.HasDropdowns() return type(UIDropDownMenu_Initialize) == "function" end

ns.COMMANDS.simple = function() ns.AskBackToSimple() end
ns.HELP[#ns.HELP + 1] = "/sop simple - put the advanced options back to their defaults (asks first)"
