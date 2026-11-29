-- The settings window: /sop settings or /sop options. Chat logging is a dropdown (wow-mod-dev ui.md 1),
-- the marks are checkboxes.

local _, ns = ...
local frame, logDrop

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

local function TextOf(value)
  for _, c in ipairs(LOG_CHOICES) do if c.value == value then return c.text end end
  return value
end

-- A dropdown of choices() = { { value, text, tip } }, ticked at cur(); picking one calls set(value).
local function ChoiceDropDown(name, parent, width, choices, cur, set)
  local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
  UIDropDownMenu_SetWidth(dd, width)
  UIDropDownMenu_Initialize(dd, function(_, level)
    for _, c in ipairs(choices()) do
      local info = UIDropDownMenu_CreateInfo()
      info.text, info.arg1, info.checked = c.text, c.value, cur() == c.value
      info.tooltipTitle, info.tooltipText, info.tooltipOnButton = c.text, c.tip, true
      info.func = function(_, v) set(v); CloseDropDownMenus(); UIDropDownMenu_SetText(dd, TextOf(cur())) end
      UIDropDownMenu_AddButton(info, level)
    end
  end)
  return dd
end

local function Check(label, tip, y, get, set)
  local cb = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", 16, y)
  cb.Text:SetText(label)
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); ns.RefreshMarks() end)
  cb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(label)
    GameTooltip:AddLine(tip, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  cb.refresh = function() cb:SetChecked(get()) end
  return cb
end

local checks = {}
local function Refresh()
  if not frame then return end
  UIDropDownMenu_SetText(logDrop, TextOf(ns.ChatLevel()))
  for _, cb in ipairs(checks) do cb.refresh() end
  frame.count:SetText(("%d recipes on the crafting list here. /sop lists them."):format(#ns.Entries()))
end
ns.RefreshSettings = Refresh

local function Make()
  frame = CreateFrame("Frame", "StandingOrdersProfessionalSettings", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(340, 210)
  frame:SetPoint("CENTER")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame.TitleText:SetText(ns.NAME)
  local logo = frame:CreateTexture(nil, "ARTWORK")
  logo:SetSize(56, 56)
  logo:SetPoint("BOTTOMRIGHT", -14, 14)
  logo:SetTexture(ns.ICON)
  tinsert(UISpecialFrames, "StandingOrdersProfessionalSettings") -- Esc closes it
  local label = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  label:SetPoint("TOPLEFT", 20, -38)
  label:SetText("Chat logging")
  logDrop = ChoiceDropDown("StandingOrdersProfessionalLogDropDown", frame, 120, LogChoices, ns.ChatLevel, ns.SetChatLevel)
  logDrop:SetPoint("TOPLEFT", 120, -30)
  local db = ns.db
  checks[1] = Check("Tooltip lines", "Show what the crafting list needs on item tooltips (works in every bag addon).", -70,
    function() return db.tooltips ~= false end, function(on) db.tooltips = on end)
  checks[2] = Check("Mark bag slots", "Show a small mailbox mark on Blizzard's bag slots that hold materials another character needs.", -100,
    function() return db.bagMarks ~= false end, function(on) db.bagMarks = on end)
  frame.count = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  frame.count:SetPoint("BOTTOMLEFT", 20, 20)
  frame:SetScript("OnShow", Refresh)
  frame:Hide()
end

function ns.OpenSettings()
  if not frame then Make() end
  frame:Show()
  Refresh()
end
function ns.HasDropdowns() return type(UIDropDownMenu_Initialize) == "function" end
