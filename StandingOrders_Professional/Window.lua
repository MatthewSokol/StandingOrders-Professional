-- The requests window (/sop window, a keybinding, or the Options page): two tabs.
--   Requests you make: your crafting list in priority order (drag a row, or its arrows, to reorder), each
--     ready or waiting, who it's for, and Craft / Craft all when you can craft it now.
--   Requests you help with: a checklist in the order you'd send. Ticked is accepted, unticked rejected;
--     drag to reorder; the colour says what your bags cover now. It's what you'd send, not what you have.

local _, ns = ...
local ROWS, ROW_H = 12, 24
local frame, tab, offset, dragFrom = nil, "mine", 0, nil
local rows, tabs = {}, {}

local COVER_COLOR = { full = { 0.25, 1, 0.25 }, part = { 1, 0.82, 0 }, none = { 0.6, 0.6, 0.6 }, rejected = { 1, 0.4, 0.4 } }

local function Summary(items)
  local parts = {}
  for id, n in pairs(items) do parts[#parts + 1] = n .. " " .. ns.ItemName(id) end
  table.sort(parts)
  return table.concat(parts, ", ")
end

-- This tab's rows: { text, color, checked (help tab), craft = { recipeID, count } (mine), move(to), remove() }.
local function MineData()
  local out, waiting, me = {}, ns.Waiting(), ns.Me()
  local needs = ns.AllNeeds()
  for i, e in ipairs(ns.Entries()) do
    local missing = {}
    for id, item in pairs(needs[e.crafter] or {}) do
      for _, r in ipairs(item.rows) do if r.entry == e and r.remaining > 0 then missing[id] = (missing[id] or 0) + r.remaining end end
    end
    local ready = not waiting[e]
    local who = e.crafter == me and "" or (" by " .. e.crafter)
    local text = ("%d. %d x %s%s%s - %s"):format(i, e.count, e.name, who, e.forName and (", for " .. e.forName) or "",
      ready and ("Ready to craft" .. ns.ReadyNote(e)) or ("waiting for " .. Summary(missing)))
    local craft
    if e.crafter == me then
      local info = C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(e.recipeID)
      local can = info and info.learned and (info.numAvailable or 0) or 0
      craft = { recipeID = e.recipeID, count = math.min(can, e.count), open = info ~= nil }
    end
    out[#out + 1] = { text = text, color = ready and COVER_COLOR.full or { 1, 1, 1 }, craft = craft,
      move = function(to) ns.MoveEntry(e, to) end, remove = function() ns.RemoveEntry(e) end }
  end
  return out
end

local function HelpData()
  local out = {}
  for i, r in ipairs(ns.HelpList().list) do
    out[#out + 1] = {
      text = ("%d. [%s] %s: %s%s - %s"):format(i, ns.GroupLabel(r.group), r.crafter, r.name or "?", r["for"] and (" for " .. r["for"]) or "", Summary(r.items)),
      color = COVER_COLOR[r.cover] or { 1, 1, 1 }, checked = ns.Accepted(r),
      check = function(on) ns.SetAccepted(r, on) end, move = function(to) ns.MoveRequest(i, to) end,
    }
  end
  return out
end

local data = {}
local function Refresh()
  if not (frame and frame:IsShown()) then return end
  data = tab == "mine" and MineData() or HelpData()
  offset = math.max(0, math.min(offset, #data - ROWS))
  for i, row in ipairs(rows) do
    local d, index = data[i + offset], i + offset
    row.index = index
    if d then
      row.text:SetText(d.text)
      row.text:SetTextColor(d.color[1], d.color[2], d.color[3])
      row.check:SetShown(tab == "help")
      row.check:SetChecked(d.checked and true or false)
      row.remove:SetShown(tab == "mine")
      local craft = d.craft
      row.craft:SetShown(craft ~= nil)
      row.craftAll:SetShown(craft ~= nil)
      if craft then
        row.craft:SetEnabled(craft.count > 0)
        row.craftAll:SetEnabled(craft.count > 1)
        row.craftAll:SetText(craft.count > 1 and ("Craft " .. craft.count) or "Craft all")
      end
      row:Show()
    else
      row:Hide()
    end
  end
  frame.empty:SetShown(#data == 0)
  frame.note:SetText(tab == "mine"
    and "Your list's order is its priority: materials that aren't earmarked fill the first rows first. Drag a row or use its arrows."
    or "What you'd send, in this order (not what you have). Ticked: accepted. Green: your bags cover it now, yellow: part, grey: nothing yet, red: not accepted.")
  for id, b in pairs(tabs) do b:SetEnabled(id ~= tab) end
end
ns.RefreshWindow = Refresh

local function Move(from, to)
  local d = data[from]
  if d and to >= 1 and to <= #data and to ~= from then d.move(to); ns.RefreshMarks(); Refresh() end
end

local function Craft(row, all)
  local d = data[row.index]
  local c = d and d.craft
  if not c then return end
  if not c.open then return ns.Err("Open this profession's window first, then click Craft.") end
  if c.count < 1 then return ns.Err("The materials aren't all in your bags yet.") end
  C_TradeSkillUI.CraftRecipe(c.recipeID, all and c.count or 1) -- one click, like the profession window's Create / Create All
  ns.Journal("acc-craft-button", true, all and "all" or "one")
end

local function Arrow(row, texture, dx, delta)
  local b = CreateFrame("Button", nil, row)
  b:SetSize(18, 18)
  b:SetPoint("LEFT", dx, 0)
  b:SetNormalTexture(texture .. "-Up")
  b:SetPushedTexture(texture .. "-Down")
  b:SetScript("OnClick", function() Move(row.index, row.index + delta) end)
  return b
end

local function MakeRow(i)
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(620, ROW_H)
  row:SetPoint("TOPLEFT", 12, -60 - (i - 1) * ROW_H)
  row:RegisterForDrag("LeftButton")
  row:SetScript("OnDragStart", function(self) dragFrom = self.index end)
  row:SetScript("OnDragStop", function()
    local from = dragFrom
    dragFrom = nil
    for _, other in ipairs(rows) do
      if other:IsShown() and other:IsMouseOver() then return Move(from, other.index) end
    end
  end)
  row.up = Arrow(row, "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton", 0, -1)
  row.down = Arrow(row, "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton", 18, 1)
  row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
  row.check:SetSize(22, 22)
  row.check:SetPoint("LEFT", 38, 0)
  row.check:SetScript("OnClick", function(self)
    local d = data[row.index]
    if d and d.check then d.check(self:GetChecked() and true or false); Refresh() end
  end)
  row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.text:SetPoint("LEFT", 62, 0)
  row.text:SetWidth(400)
  row.text:SetJustifyH("LEFT")
  row.craft = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.craft:SetSize(50, 20)
  row.craft:SetPoint("RIGHT", -84, 0)
  row.craft:SetText("Craft")
  row.craft:SetScript("OnClick", function() Craft(row, false) end)
  row.craftAll = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.craftAll:SetSize(60, 20)
  row.craftAll:SetPoint("RIGHT", -22, 0)
  row.craftAll:SetScript("OnClick", function() Craft(row, true) end)
  row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButton")
  row.remove:SetSize(20, 20)
  row.remove:SetPoint("RIGHT", 0, 0)
  row.remove:SetScript("OnClick", function()
    local d = data[row.index]
    if d and d.remove then d.remove(); Refresh() end
  end)
  return row
end

local function Make()
  frame = CreateFrame("Frame", "StandingOrdersProfessionalWindow", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(650, 120 + ROWS * ROW_H)
  frame:SetPoint("CENTER")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetFrameStrata("DIALOG")
  frame.TitleText:SetText(ns.NAME)
  tinsert(UISpecialFrames, "StandingOrdersProfessionalWindow") -- Esc closes it
  local x = 14
  for _, t in ipairs({ { "mine", "Requests you make" }, { "help", "Requests you help with" } }) do
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(170, 22)
    b:SetPoint("TOPLEFT", x, -28)
    b:SetText(t[2])
    b:SetScript("OnClick", function() tab, offset = t[1], 0; Refresh() end)
    tabs[t[1]], x = b, x + 176
  end
  for i = 1, ROWS do rows[i] = MakeRow(i) end
  frame.empty = frame:CreateFontString(nil, "ARTWORK", "GameFontDisable")
  frame.empty:SetPoint("TOP", 0, -90)
  frame.empty:SetText("Nothing here yet.")
  frame.note = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  frame.note:SetPoint("BOTTOMLEFT", 14, 14)
  frame.note:SetWidth(620)
  frame.note:SetJustifyH("LEFT")
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; Refresh() end)
  frame:SetScript("OnShow", Refresh)
  frame:Hide()
end

function ns.OpenWindow(which)
  if not frame then Make() end
  if which then tab = which end
  frame:Show()
  Refresh()
end
function ns.SOP:ToggleWindow()
  if frame and frame:IsShown() then frame:Hide() else ns.OpenWindow() end
end

ns.COMMANDS.window = function(rest) ns.OpenWindow(rest == "help" and "help" or (rest == "mine" and "mine" or nil)) end
ns.HELP[#ns.HELP + 1] = "/sop window - the requests window: requests you make (order, Craft) and requests you help with (checklist)"

ns.AddSettings(function(B)
  B.Header("Requests window")
  B.Button("Open requests window", "Your requests in priority order with Craft buttons, and the checklist of requests you help with. Also /sop window or a keybinding.",
    function() ns.OpenWindow() end)
end)

local f = CreateFrame("Frame")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:SetScript("OnEvent", function() Refresh() end)
function ns.WindowRows() return rows end -- for the smoke test
