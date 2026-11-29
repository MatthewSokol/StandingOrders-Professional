-- The Options page (Esc > Options > AddOns > Standing Orders: Professional, and the Standing Orders hub's
-- tab, which borrows pages named "Standing Orders: X"). /sop settings or /sop options opens it. Choices are
-- dropdowns (wow-mod-dev ui.md 1), switches are checkboxes. Other files add rows with ns.AddSettings.

local _, ns = ...
local panel, category, logDrop
local rows = {} -- widgets with a refresh()
local y = -16   -- where the next row goes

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

-- Builders for rows, top to bottom. Each returns its widget.
local B = {}
ns.SettingsBuilders = B

function B.Header(text)
  local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  fs:SetPoint("TOPLEFT", 16, y - 8)
  fs:SetText(text)
  y = y - 30
  return fs
end

function B.Note(text)
  local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 20, y)
  fs:SetWidth(520)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  y = y - 22
  return fs
end

function B.Check(label, tip, get, set)
  local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", 16, y)
  cb.Text:SetText(label)
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); ns.RefreshSettings() end)
  Tip(cb, label, tip)
  cb.refresh = function() cb:SetChecked(get()) end
  rows[#rows + 1] = cb
  y = y - 28
  return cb
end

-- A dropdown of choices() = { { value, text, tip } }, ticked at cur(); picking one calls set(value).
function B.Choice(name, label, width, choices, cur, set)
  local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", 20, y - 6)
  fs:SetText(label)
  local dd = CreateFrame("Frame", name, panel, "UIDropDownMenuTemplate")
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
  y = y - 34
  return dd
end

function B.Button(label, tip, onClick)
  local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  b:SetSize(140, 22)
  b:SetPoint("TOPLEFT", 20, y)
  b:SetText(label)
  b:SetScript("OnClick", onClick)
  Tip(b, label, tip)
  y = y - 30
  return b
end

-- Other files' rows (the guild and friends section), built after this file's own, in order.
local extra = {}
function ns.AddSettings(build) extra[#extra + 1] = build end

function ns.RefreshSettings()
  if not panel then return end
  for _, r in ipairs(rows) do r.refresh() end
  panel.count:SetText(("%d recipes on the crafting list here. /sop lists them."):format(#ns.Entries()))
  ns.RefreshMarks()
end

local function Build()
  panel = CreateFrame("Frame", "StandingOrdersProfessionalOptions", UIParent)
  panel.name = ns.NAME
  panel:Hide()
  local logo = panel:CreateTexture(nil, "ARTWORK")
  logo:SetSize(40, 40)
  logo:SetPoint("TOPLEFT", 16, y)
  logo:SetTexture(ns.ICON)
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
  title:SetText(ns.NAME)
  y = y - 52
  panel.count = B.Note("")
  B.Header("General")
  logDrop = B.Choice("StandingOrdersProfessionalLogDropDown", "Chat logging", 120, LogChoices, ns.ChatLevel, ns.SetChatLevel)
  local db = ns.db
  B.Check("Tooltip lines", "Show what the crafting list needs on item tooltips (works in every bag addon).",
    function() return db.tooltips ~= false end, function(on) db.tooltips = on end)
  B.Check("Mark bag slots", "Show a small mailbox mark on Blizzard's bag slots that hold materials another character needs.",
    function() return db.bagMarks ~= false end, function(on) db.bagMarks = on end)
  for _, build in ipairs(extra) do build(B) end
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
