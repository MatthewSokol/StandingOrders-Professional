-- The requests window (/sop, /sop window, a keybinding, or the Options page), with tabs along the bottom:
--   Your requests: this character's crafting list in priority order (drag a row by its grip, or use its
--     arrows), each ready or waiting, who it's for, and Craft / Craft N when you can craft it now.
--   Alts: your other characters' requests. Others: guild members' and friends' (an advanced option splits
--     it into Guild and Friends). A checklist in the order you'd send: ticked is accepted. Badges say
--     whether a request is direct to you, from a friend, the guild or an alt. The counts are what you'd send
--     of what's still needed, not what you have.
-- Each row: an icon, the title with badges and status, then each material as its icon with counts.

local _, ns = ...
local ROWS, ROW_H, WIDTH = 8, 54, 900
local NB = "\194\160" -- a no-break space: a material's icon, counts and name stay on one line
local frame, tab, offset, dragFrom, insertLine = nil, "mine", 0, nil, nil
local rows, tabButtons = {}, {}

local GREEN, YELLOW, GREY, RED = "ff40ff40", "ffffd200", "ff9d9d9d", "ffff6060"
local COVER = {
  full = { GREEN, "Your bags cover it" }, part = { YELLOW, "Partly in your bags" },
  none = { GREY, "Nothing in your bags yet" }, rejected = { RED, "Not accepted" },
}
local BADGE = { direct = "|cffffd200Direct|r", friend = "|cff40ff40Friend|r", guild = "|cff66bbffGuild|r", alt = "|cffcc88ffAlt|r" }

local function ItemIcon(id)
  return (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id)) or 134400
end
local function RecipeIcon(output, recipeID)
  if output then return ItemIcon(output) end
  return (recipeID and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(recipeID)) or 134400
end
local function Icon(tex, size) return ("|T%s:%d:%d|t"):format(tostring(tex), size, size) end

-- "icon 4/6 Name   icon 0/6 Name": each material with a count pair, coloured full / part / none, kept
-- together on one line (no-break spaces inside an item). Also returns one plain line per item, for the tooltip.
local function Materials(list)
  local parts, lines = {}, {}
  table.sort(list, function(a, b) return a.id < b.id end)
  local function nb(s) return (s:gsub(" ", NB)) end
  for _, m in ipairs(list) do
    local color = m.a >= m.b and GREEN or (m.a > 0 and YELLOW or GREY)
    local extra = ns.IsVendorItem and ns.IsVendorItem(m.id) and " (vendor)" or ""
    if m.alt then extra = extra .. " or " .. ns.ItemName(m.alt.id) end
    local alt = m.alt and (NB .. "|cff9d9d9dor|r" .. NB .. Icon(ItemIcon(m.alt.id), 16) .. NB .. nb(ns.ItemName(m.alt.id))) or ""
    local vendor = ns.IsVendorItem and ns.IsVendorItem(m.id) and (NB .. "|cff9d9d9d(vendor)|r") or ""
    -- "11 of 36", not "11/36": the game breaks lines after a slash even with no space there.
    parts[#parts + 1] = Icon(ItemIcon(m.id), 16) .. NB .. ("|c%s%d" .. NB .. "of" .. NB .. "%d|r"):format(color, m.a, m.b) .. NB .. nb(ns.ItemName(m.id)) .. vendor .. alt
    lines[#lines + 1] = ("|c%s%d of %d|r %s%s"):format(color, m.a, m.b, ns.ItemName(m.id), extra)
  end
  return table.concat(parts, "    "), lines
end

---------------------------------------------------------------------------------------------------
-- Tabs and their rows. A row: { title, status, statusColor, icon, mats, checked, check(on), craft,
-- remove(), key (what a move targets) }.

local function SplitOthers() return ns.db and ns.db.splitOthers and true or false end
local function Tabs()
  if SplitOthers() then
    return { { "mine", "Your requests" }, { "alts", "Alts" }, { "guild", "Guild" }, { "friends", "Friends" } }
  end
  return { { "mine", "Your requests" }, { "alts", "Alts" }, { "others", "Others" } }
end

local function MineData()
  local out, waiting, me = {}, ns.Waiting(), ns.Me()
  local needs = ns.AllNeeds()
  for _, e in ipairs(ns.Entries()) do
    if e.crafter == me then
      local mats = {}
      for id, item in pairs(needs[e.crafter] or {}) do
        for _, r in ipairs(item.rows) do
          if r.entry == e then mats[#mats + 1] = { id = id, a = r.need - r.remaining, b = r.need, alt = item.alt } end
        end
      end
      local ready = not waiting[e]
      local info = C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(e.recipeID)
      local can = info and info.learned and (info.numAvailable or 0) or 0
      out[#out + 1] = {
        title = ("%d x %s%s"):format(e.count, e.name, e.forName and ("  |cffffd200for " .. e.forName .. "|r") or ""),
        status = ready and ("Ready to craft" .. ns.ReadyNote(e)) or "Waiting for materials",
        statusColor = ready and GREEN or YELLOW, icon = RecipeIcon(e.output, e.recipeID), mats = Materials(mats), matLines = select(2, Materials(mats)),
        craft = { recipeID = e.recipeID, count = math.min(can, e.count), open = info ~= nil },
        remove = function() ns.RemoveEntry(e) end, entry = e, count = e.count,
        paid = e.forName ~= nil and not ready,
      }
    end
  end
  return out
end

-- A help request's badges: direct to you, friend, guild, alt (several when more than one applies).
local function Badges(r)
  local out = {}
  if r.forMe then out[#out + 1] = BADGE.direct end
  if r.own then out[#out + 1] = BADGE.alt end
  if not r.own and ns.IsFriend and ns.IsFriend(r.crafter) then out[#out + 1] = BADGE.friend end
  if not r.own and ns.IsGuildMate and ns.IsGuildMate(r.crafter) then out[#out + 1] = BADGE.guild end
  return table.concat(out, " ")
end

local function InTab(r, which)
  if which == "alts" then return r.own == true end
  if r.own then return false end
  if which == "others" then return true end
  local guild = ns.IsGuildMate and ns.IsGuildMate(r.crafter)
  if which == "guild" then return guild end
  return not guild -- friends, and direct requests from outside the guild
end

local function HelpData(which)
  local out = {}
  for i, r in ipairs(ns.HelpList().list) do
    if InTab(r, which) then
      local mats = {}
      for id, n in pairs(r.items) do mats[#mats + 1] = { id = id, a = r.give and r.give[id] or 0, b = n, alt = r.alts and r.alts[id] } end
      local badges = Badges(r)
      local cover = COVER[r.cover] or COVER.none
      out[#out + 1] = {
        title = ("%s%s: %s%s"):format(badges ~= "" and (badges .. "  ") or "", r.crafter, r.name or "?",
          r["for"] and ("  |cffffd200for " .. r["for"] .. "|r") or ""),
        status = cover[2], statusColor = cover[1], icon = RecipeIcon(nil, r.recipeID),
        mats = Materials(mats) .. (r.gold and ("    |cffffd200+" .. NB .. "%s" .. NB .. "for" .. NB .. "vendor" .. NB .. "items|r"):format(ns.Vendor.Money(r.gold)) or ""),
        matLines = select(2, Materials(mats)),
        checked = ns.Accepted(r), check = function(on) ns.SetAccepted(r, on) end, index = i,
      }
    end
  end
  return out
end

local data = {}
local function Data() if tab == "mine" then return MineData() end return HelpData(tab) end

local function Refresh()
  if not (frame and frame:IsShown()) then return end
  ns.LagCount("window_redraw", 1)
  frame.TitleText:SetText(ns.NAME .. ns.DemoTag())
  local list = Tabs()
  local known = false
  for _, t in ipairs(list) do if t[1] == tab then known = true end end
  if not known then tab = (tab == "guild" or tab == "friends") and "others" or (tab == "others" and "guild" or "mine") end
  data = Data()
  offset = math.max(0, math.min(offset, #data - ROWS))
  for i, row in ipairs(rows) do
    local d, index = data[i + offset], i + offset
    row.index = index
    if d then
      row.icon:SetTexture(d.icon)
      row.title:SetText(d.title .. ("    |c%s%s|r"):format(d.statusColor, d.status))
      row.status:SetText("")
      row.mats:SetText(d.mats)
      row.check:SetShown(tab ~= "mine")
      row.check:SetChecked(d.checked and true or false)
      local mine = tab == "mine"
      row.remove:SetShown(mine)
      row.count:SetShown(mine)
      row.forBtn:SetShown(mine)
      row.done:SetShown(mine)
      row.paid:SetShown(mine and d.paid and true or false)
      if mine and not row.count:HasFocus() then row.count:SetText(tostring(d.count or 1)) end
      local textWidth = mine and (WIDTH - 102 - 375) or (WIDTH - 150) -- clear of the count box and buttons
      row.title:SetWidth(textWidth)
      row.mats:SetWidth(textWidth)
      local craft = tab == "mine" and d.craft or nil
      row.craft:SetShown(craft ~= nil)
      row.craftAll:SetShown(craft ~= nil)
      if craft then
        row.craft:SetEnabled(craft.count > 0)
        row.craftAll:SetEnabled(craft.count > 1)
        row.craftAll:SetText(craft.count > 1 and ("Craft " .. craft.count) or "Craft all")
      end
      row:SetAlpha(dragFrom == index and 0.5 or 1)
      row:Show()
    else
      row:Hide()
    end
  end
  frame.empty:SetShown(#data == 0)
  frame.clear:SetShown(tab == "mine")
  frame.push:SetShown(tab == "mine")
  frame.note:SetText(tab == "mine"
    and "This character's requests. The order is their priority: materials that aren't earmarked fill the top rows first. Drag a row by its grip, or use its arrows."
    or "What you'd send, in this order: ticked is accepted. The counts are what you'd send of what's still needed, not what you have.")
  for i, t in ipairs(list) do
    local b = tabButtons[i]
    b:SetText(t[2])
    b.id = t[1]
    b:Show()
    if PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, b, 0) end
  end
  for i = #list + 1, #tabButtons do tabButtons[i]:Hide() end
  if PanelTemplates_SetNumTabs then PanelTemplates_SetNumTabs(frame, #list) end
  for i, t in ipairs(list) do
    if t[1] == tab then
      frame.selectedTab = i
      if PanelTemplates_SetTab then PanelTemplates_SetTab(frame, i) end
    end
  end
end
ns.RefreshWindow = Refresh

-- Moves the row at `from` to where the row at `to` is, in this tab.
local function Move(from, to)
  local a, b = data[from], data[to]
  if not (a and b) or from == to then return end
  if tab == "mine" then
    local pos
    for i, e in ipairs(ns.Entries()) do if e == b.entry then pos = i end end
    ns.MoveEntry(a.entry, pos)
  else
    ns.MoveRequest(a.index, b.index)
  end
  ns.RefreshMarks()
  Refresh()
end

local function Craft(row, all)
  if ns.DemoBlocked() then return end
  local d = data[row.index]
  local c = d and d.craft
  if not c then return end
  if not c.open then return ns.Err("Open this profession's window first, then click Craft.") end
  if c.count < 1 then return ns.Err("The materials aren't all in your bags yet.") end
  C_TradeSkillUI.CraftRecipe(c.recipeID, all and c.count or 1) -- one click, like the profession window's Create / Create All
  ns.Journal("acc-craft-button", true, all and "all" or "one")
end
ns.CraftRow = Craft -- for the demo guard's self-test

---------------------------------------------------------------------------------------------------
-- Building it

local function RowUnderMouse()
  for _, r in ipairs(rows) do if r:IsShown() and r:IsMouseOver() then return r end end
end

local function Arrow(row, texture, y, delta)
  local b = CreateFrame("Button", nil, row)
  b:SetSize(16, 16)
  b:SetPoint("TOPLEFT", 22, y)
  b:SetNormalTexture(texture .. "-Up")
  b:SetPushedTexture(texture .. "-Down")
  b:SetScript("OnClick", function() Move(row.index, row.index + delta) end)
  return b
end

local function MakeRow(i)
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(WIDTH - 28, ROW_H)
  row:SetPoint("TOPLEFT", 14, -32 - (i - 1) * ROW_H)
  row:RegisterForDrag("LeftButton")
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, button)
    local d = data[self.index]
    if button == "RightButton" and tab == "mine" and d and d.entry then ns.OpenRowMenu(d.entry) end
  end)
  local hl = row:CreateTexture(nil, "BACKGROUND")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.03 or 0)
  -- The grip: drag the row by it (or anywhere on the row); a gold line shows where it lands.
  row.grip = row:CreateTexture(nil, "ARTWORK")
  row.grip:SetSize(16, 16)
  row.grip:SetPoint("LEFT", 2, 0)
  row.grip:SetTexture("Interface\\CURSOR\\UI-Cursor-Move")
  row:SetScript("OnDragStart", function(self)
    dragFrom = self.index
    self:SetAlpha(0.5)
    frame:SetScript("OnUpdate", function()
      local over = RowUnderMouse()
      if over and over.index ~= dragFrom then
        insertLine:ClearAllPoints()
        insertLine:SetPoint(over.index > dragFrom and "BOTTOMLEFT" or "TOPLEFT", over, over.index > dragFrom and "BOTTOMLEFT" or "TOPLEFT", 0, 0)
        insertLine:SetWidth(WIDTH - 28)
        insertLine:Show()
      else
        insertLine:Hide()
      end
    end)
  end)
  row:SetScript("OnDragStop", function()
    local from = dragFrom
    dragFrom = nil
    frame:SetScript("OnUpdate", nil)
    insertLine:Hide()
    local over = RowUnderMouse()
    if over then Move(from, over.index) else Refresh() end
  end)
  row.up = Arrow(row, "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton", -4, -1)
  row.down = Arrow(row, "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton", -22, 1)
  row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
  row.check:SetSize(24, 24)
  row.check:SetPoint("LEFT", 40, 0)
  row.check:SetScript("OnClick", function(self)
    local d = data[row.index]
    if d and d.check then d.check(self:GetChecked() and true or false); Refresh() end
  end)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(30, 30)
  row.icon:SetPoint("LEFT", 66, 0)
  row.title = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  row.title:SetPoint("TOPLEFT", 102, -5)
  row.title:SetJustifyH("LEFT")
  if row.title.SetWordWrap then row.title:SetWordWrap(false) end -- one line; a long title ends in "..."
  row.status = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.status:SetPoint("TOPRIGHT", -150, -6)
  row.status:SetJustifyH("RIGHT")
  row.mats = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.mats:SetPoint("TOPLEFT", 102, -24)
  row.mats:SetWidth(WIDTH - 280)
  row.mats:SetJustifyH("LEFT")
  if row.mats.SetMaxLines then row.mats:SetMaxLines(2) end -- two lines at most; the tooltip lists them all
  row:SetScript("OnEnter", function(self)
    local d = data[self.index]
    if not d then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(d.title)
    GameTooltip:AddLine(("|c%s%s|r"):format(d.statusColor, d.status))
    for _, line in ipairs(d.matLines or {}) do GameTooltip:AddLine(line, 1, 1, 1) end
    GameTooltip:AddLine("Drag to reorder.", 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row.craft = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.craft:SetSize(50, 20)
  row.craft:SetPoint("RIGHT", -86, 0)
  row.craft:SetText("Craft")
  row.craft:SetScript("OnClick", function() Craft(row, false) end)
  row.craftAll = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.craftAll:SetSize(62, 20)
  row.craftAll:SetPoint("RIGHT", -22, 0)
  row.craftAll:SetScript("OnClick", function() Craft(row, true) end)
  -- Your requests: the count, who it's for, Done (one without a craft), Paid (a direct request paid another way).
  local function Small(label, width, x, onClick, tip)
    local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    b:SetSize(width, 20)
    b:SetPoint("RIGHT", x, 0)
    b:SetText(label)
    b:SetScript("OnClick", function() local d = data[row.index]; if d and d.entry then onClick(d.entry); Refresh() end end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(label); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end
  row.paid = Small("Paid", 44, -150, function(e) ns.MarkPaid(e) end,
    "They paid for it another way (the guild bank, gold): count your own materials toward it, so it's ready to craft.")
  row.done = Small("Done", 44, -196, function(e) ns.CountDown(e, true) end,
    "One of these is done without crafting it here: count it down by one (off the list at zero).")
  row.forBtn = Small("For...", 48, -242, function(e) StaticPopup_Show("SOP_SET_FOR", e.name, nil, e) end,
    "Make it a direct request for a player (you craft it for them, they send the materials), or clear that.")
  row.count = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
  row.count:SetSize(30, 20)
  row.count:SetPoint("RIGHT", -296, 0)
  row.count:SetAutoFocus(false)
  row.count:SetNumeric(true)
  row.count:SetMaxLetters(3)
  row.count:SetScript("OnEnterPressed", function(self)
    local d = data[row.index]
    if d and d.entry then ns.SetCount(d.entry, self:GetText()) end
    self:ClearFocus(); Refresh()
  end)
  row.count:SetScript("OnEscapePressed", function(self) self:ClearFocus(); Refresh() end)
  row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButton")
  row.remove:SetSize(20, 20)
  row.remove:SetPoint("RIGHT", 0, 0)
  row.remove:SetScript("OnClick", function()
    local d = data[row.index]
    if d and d.remove then d.remove(); Refresh() end
  end)
  return row
end

-- Real tabs along the bottom, like the character window's.
local function MakeTab(i)
  local name = "StandingOrdersProfessionalWindowTab" .. i
  local b
  for _, template in ipairs({ "PanelTabButtonTemplate", "CharacterFrameTabButtonTemplate" }) do
    local ok, made = pcall(CreateFrame, "Button", name, frame, template)
    if ok and made then b = made; break end
  end
  b = b or CreateFrame("Button", name, frame, "UIPanelButtonTemplate")
  b:SetID(i)
  if i == 1 then b:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2) else b:SetPoint("LEFT", tabButtons[i - 1], "RIGHT", -14, 0) end
  b:SetScript("OnClick", function(self) tab, offset = self.id, 0; Refresh() end)
  return b
end

local function Make()
  frame = CreateFrame("Frame", "StandingOrdersProfessionalWindow", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(WIDTH, 80 + ROWS * ROW_H)
  frame:SetPoint("CENTER")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetFrameStrata("DIALOG")
  frame.TitleText:SetText(ns.NAME)
  tinsert(UISpecialFrames, "StandingOrdersProfessionalWindow") -- Esc closes it
  for i = 1, ROWS do rows[i] = MakeRow(i) end
  for i = 1, 4 do tabButtons[i] = MakeTab(i) end
  insertLine = frame:CreateTexture(nil, "OVERLAY")
  insertLine:SetHeight(2)
  insertLine:SetColorTexture(1, 0.82, 0, 0.9)
  insertLine:Hide()
  frame.empty = frame:CreateFontString(nil, "ARTWORK", "GameFontDisable")
  frame.empty:SetPoint("TOP", 0, -90)
  frame.empty:SetText("Nothing here yet.")
  frame.note = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  frame.note:SetPoint("BOTTOMLEFT", 14, 12)
  frame.note:SetWidth(WIDTH - 330)
  -- Your requests: send your list to one player, or clear it (asks first).
  local function Foot(label, x, onClick, tip)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(130, 22)
    b:SetPoint("BOTTOMRIGHT", x, 10)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(label); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end
  frame.clear = Foot("Clear list...", -14, function() StaticPopup_Show("SOP_CLEAR_LIST") end,
    "Take every request on this list off (asks first). Also /sop clear.")
  frame.push = Foot("Send list to...", -150, function() StaticPopup_Show("SOP_PUSH_TO") end,
    "Send your crafting list to one guild member or friend now. Also /sop push <name>.")
  frame.note:SetJustifyH("LEFT")
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; Refresh() end)
  frame:SetScript("OnShow", Refresh)
  frame:Hide()
end

StaticPopupDialogs.SOP_SET_FOR = {
  text = "Who is %s for? A player's name makes it a direct request (they send the materials); leave it empty for none.",
  button1 = OKAY or "OK",
  button2 = CANCEL or "Cancel",
  hasEditBox = 1,
  OnShow = function(self, e)
    local box = self.editBox or self.EditBox
    if box then box:SetText(e and e.forName or ""); box:SetFocus() end
  end,
  OnAccept = function(self, e)
    local box = self.editBox or self.EditBox
    if e and box then ns.SetFor(e, box:GetText()); Refresh() end
  end,
  EditBoxOnEnterPressed = function(self)
    local parent = self:GetParent()
    StaticPopupDialogs.SOP_SET_FOR.OnAccept(parent, parent.data)
    parent:Hide()
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

-- Right-click a row on Your requests: crafted by (your characters here), for a player, done, remove.
local rowMenu, menuEntry
function ns.OpenRowMenu(e)
  menuEntry = e
  if not rowMenu then
    rowMenu = CreateFrame("Frame", "StandingOrdersProfessionalRowMenu", UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(rowMenu, function(_, level, menuList)
      local entry = menuEntry
      if not entry then return end
      local function add(info) UIDropDownMenu_AddButton(info, level) end
      if level == 2 and menuList == "crafters" then
        local me = ns.Me()
        local names = { me }
        for _, n in ipairs(ns.Alts()) do names[#names + 1] = n end
        for _, n in ipairs(names) do
          local info = UIDropDownMenu_CreateInfo()
          info.text, info.checked, info.arg1 = n, entry.crafter == n, n
          info.func = function(_, who) ns.SetCrafter(entry, who); CloseDropDownMenus(); Refresh() end
          add(info)
        end
        return
      end
      local title = UIDropDownMenu_CreateInfo()
      title.text, title.isTitle, title.notCheckable = entry.name, true, true
      add(title)
      local crafted = UIDropDownMenu_CreateInfo()
      crafted.text, crafted.hasArrow, crafted.menuList, crafted.notCheckable = "Crafted by", true, "crafters", true
      add(crafted)
      local items = {
        { "For a player...", function() StaticPopup_Show("SOP_SET_FOR", entry.name, nil, entry) end },
        { "Done (one)", function() ns.CountDown(entry, true) end },
        { "Remove", function() ns.RemoveEntry(entry); ns.Print("%s taken off the crafting list.", entry.name) end },
      }
      for _, it in ipairs(items) do
        local info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable = it[1], true
        info.func = function() it[2](); CloseDropDownMenus(); Refresh() end
        add(info)
      end
    end, "MENU")
  end
  ToggleDropDownMenu(1, nil, rowMenu, "cursor", 0, 0)
end
ns.RowMenuEntry = function() return menuEntry end

StaticPopupDialogs.SOP_CLEAR_LIST = {
  text = "Take every request off your crafting list here? This can't be undone.",
  button1 = YES or "Yes",
  button2 = NO or "No",
  OnAccept = function() ns.ClearList(); Refresh() end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  showAlert = true,
  preferredIndex = 3,
}

StaticPopupDialogs.SOP_PUSH_TO = {
  text = "Send your crafting list to which guild member or friend?",
  button1 = OKAY or "OK",
  button2 = CANCEL or "Cancel",
  hasEditBox = 1,
  OnAccept = function(self)
    local box = self.editBox or self.EditBox
    if box and ns.PushTo then ns.PushTo(box:GetText()) end
  end,
  EditBoxOnEnterPressed = function(self)
    local parent = self:GetParent()
    StaticPopupDialogs.SOP_PUSH_TO.OnAccept(parent)
    parent:Hide()
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

local ALIASES = { help = "others", yours = "mine", self = "mine" }
function ns.OpenWindow(which)
  if not frame then Make() end
  if which then tab = ALIASES[which] or which end
  frame:Show()
  Refresh()
end
function ns.SOP:ToggleWindow()
  if frame and frame:IsShown() then frame:Hide() else ns.OpenWindow() end
end

ns.COMMANDS.window = function(rest)
  local t = rest:lower()
  ns.OpenWindow(t ~= "" and t or nil)
end
ns.HELP[#ns.HELP + 1] = "/sop window [mine||alts||others] - the requests window (tabs: Your requests, Alts, Others)"

ns.AddSettings(function(B)
  B.Header("Requests window")
  B.Button("Open requests window", "Your requests in priority order with Craft buttons, and the checklists of your alts' and others' requests. Also /sop or a keybinding.",
    function() ns.OpenWindow() end)
  B.Check("Split Others into Guild and Friends tabs", "Show guild members' requests and friends' requests on tabs of their own.",
    function() return ns.db.splitOthers and true or false end, function(on) ns.db.splitOthers = on; Refresh() end,
    { advanced = true, default = false })
end)

local f = CreateFrame("Frame")
f:RegisterEvent("BAG_UPDATE_DELAYED")
pcall(f.RegisterEvent, f, "GET_ITEM_INFO_RECEIVED")
local redraw = false
f:SetScript("OnEvent", function(_, event, id)
  if event ~= "GET_ITEM_INFO_RECEIVED" then return Refresh() end
  if not (id and ns.itemWait[id]) then return end
  ns.itemWait[id] = nil
  if redraw then return end -- one redraw for a burst of names
  redraw = true
  C_Timer.After(0.2, function() redraw = false; Refresh() end)
end)

function ns.WindowRows() return rows end -- for the smoke test
function ns.WindowTab() return tab end
