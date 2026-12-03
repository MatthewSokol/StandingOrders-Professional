-- The profession window (Forever has the modern ProfessionsFrame and C_TradeSkillUI): a "Crafting list"
-- button next to Create adds the recipe shown, with the count in the craft-count box. /sop add does
-- the same, or finds a recipe by name. Skillet.lua puts the same button on Skillet's window.

local _, ns = ...
local TS = C_TradeSkillUI

local function BasicType()
  return (Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic) or 1
end

-- { name, output, yield, reagents = { { id, n, name } } } of a recipe, or nil.
local function ReadRecipe(recipeID)
  if not (TS and TS.GetRecipeSchematic) then return nil end
  local ok, s = pcall(TS.GetRecipeSchematic, recipeID, false)
  if not ok or type(s) ~= "table" then return nil end
  local info = TS.GetRecipeInfo and TS.GetRecipeInfo(recipeID)
  local out = { name = (info and info.name) or s.name or ("Recipe " .. recipeID), output = s.outputItemID,
    yield = math.max(1, s.quantityMin or 1), reagents = {}, learned = info and info.learned }
  for _, slot in ipairs(s.reagentSlotSchematics or {}) do
    local r = slot.reagents and slot.reagents[1]
    if slot.reagentType == BasicType() and slot.required ~= false and r and r.itemID then
      out.reagents[#out.reagents + 1] = { id = r.itemID, n = slot.quantityRequired or 1, name = ns.ItemName(r.itemID) }
    end
  end
  return out
end
ns.ReadRecipe = ReadRecipe

-- The open profession's learned recipes by the item they make: { [itemID] = recipeID }.
local function LearnedOutputs()
  local map = {}
  for _, id in ipairs(TS and TS.GetAllRecipeIDs and TS.GetAllRecipeIDs() or {}) do
    local info = TS.GetRecipeInfo(id)
    if info and info.learned then
      local r = ReadRecipe(id)
      if r and r.output and r.output > 0 and not map[r.output] then map[r.output] = id end
    end
  end
  return map
end

-- A list entry for `recipeID`: reagents this character can make itself are expanded one level, so
-- alts are asked for Felcloth rather than Mooncloth.
function ns.BuildEntry(recipeID, count, forName)
  local r = ReadRecipe(recipeID)
  if not r or #r.reagents == 0 then return nil end
  local e = { recipeID = recipeID, name = r.name, output = r.output, count = count, crafter = (ns.Me()), reagents = r.reagents, forName = forName,
    alts = ns.Alternates.ForReagents(r.reagents, ns.HasMining()) }
  local outputs = LearnedOutputs()
  for _, reagent in ipairs(r.reagents) do
    local sub = outputs[reagent.id] and ReadRecipe(outputs[reagent.id])
    if sub and #sub.reagents > 0 then
      e.subs = e.subs or {}
      e.subs[reagent.id] = { name = sub.name, yield = sub.yield, reagents = sub.reagents }
    end
  end
  return e
end

local function Page() return ProfessionsFrame and ProfessionsFrame.CraftingPage end

-- Whether this character has Mining (it can smelt ore into bars, so a request may take ore).
function ns.HasMining()
  if GetProfessions and GetProfessionInfo then
    for _, index in pairs({ GetProfessions() }) do
      local name, _, _, _, _, _, skillLine = GetProfessionInfo(index)
      if skillLine == 186 or name == "Mining" then return true end
    end
    return false
  end
  for i = 1, (GetNumSkillLines and GetNumSkillLines() or 0) do
    if GetSkillLineInfo(i) == "Mining" then return true end
  end
  return false
end

-- The recipe the window shows, if it's this character's own profession.
local function ShownRecipe()
  if TS and TS.IsTradeSkillLinked and TS.IsTradeSkillLinked() then return nil, "That's someone else's profession: open your own." end
  if TS and TS.IsNPCCrafting and TS.IsNPCCrafting() then return nil, "That's a crafting order window: open your own profession." end
  local other, why -- Skillet's window, when it replaces Blizzard's
  if ns.SkilletRecipe then other, why = ns.SkilletRecipe() end
  if other or why then return other, why end
  local form = Page() and Page().SchematicForm
  local info = form and form.GetRecipeInfo and form:GetRecipeInfo()
  return info and info.recipeID
end

local function FindByName(text)
  text = text:lower()
  for _, id in ipairs(TS and TS.GetAllRecipeIDs and TS.GetAllRecipeIDs() or {}) do
    local info = TS.GetRecipeInfo(id)
    if info and info.learned and info.name and info.name:lower():find(text, 1, true) then return id end
  end
end

function ns.AddFromWindow(count, name, forName)
  local id, problem = ShownRecipe()
  if problem then return ns.Err(problem) end
  if name and name ~= "" then id = FindByName(name) end
  if not id then
    return ns.Err((name and name ~= "" and ("No recipe you know matches \"" .. name .. "\" in the open profession.") or
      "Open the profession window on the recipe first, or /sop add <count> <recipe name>."))
  end
  local e = ns.BuildEntry(id, math.max(1, count or 1), forName)
  if not e then return ns.Err("Couldn't read that recipe's reagents.") end
  ns.AddEntry(e)
  if forName and ns.PushTo then ns.PushTo(forName) end -- they see it straight away (if they're a guild member or friend)
end

-- Takes the shown recipe off this character's list (right-click on the button).
function ns.RemoveShown()
  local id = ShownRecipe()
  local me = ns.Me()
  for _, e in ipairs(ns.Entries()) do
    if e.recipeID == id and e.crafter == me then
      ns.RemoveEntry(e)
      return ns.Print("%s taken off the crafting list.", e.name)
    end
  end
  ns.Print("That recipe isn't on this character's crafting list.")
end

---------------------------------------------------------------------------------------------------
-- The button

-- Our own count box: Blizzard's craft-count box won't go above what you can craft right now, and the
-- list is for what you can't craft yet.
local button, countBox
local function CraftCount()
  local n = countBox and tonumber(countBox:GetText())
  return (n and n >= 1) and math.min(math.floor(n), 999) or 1
end
ns.CraftCount = CraftCount

local function MakeButton()
  local page = Page()
  if button or not page then return end
  button = CreateFrame("Button", "StandingOrdersProfessionalAddButton", page, "UIPanelButtonTemplate")
  button:SetSize(110, 22)
  local anchor = page.CreateAllButton or page.CreateMultipleInputBox or page.CreateButton
  if anchor then button:SetPoint("RIGHT", anchor, "LEFT", -8, 0) else button:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 300, 6) end
  button:SetText("Crafting list")
  countBox = CreateFrame("EditBox", "StandingOrdersProfessionalCountBox", page, "InputBoxTemplate")
  countBox:SetSize(34, 20)
  countBox:SetPoint("RIGHT", button, "LEFT", -6, 0)
  countBox:SetAutoFocus(false)
  countBox:SetNumeric(true)
  countBox:SetMaxLetters(3)
  countBox:SetText("1")
  countBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  countBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  countBox:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("How many to add")
    GameTooltip:AddLine("How many of this recipe Crafting list adds, even if you have none of the materials yet.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  countBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
  ns.CraftingListScripts(button, CraftCount, "Set how many in the box to the left. /sop shows the list.")
  ns.Debug("profession window button added")
end

-- What a Crafting list button does, on Blizzard's window or another (Skillet): `count()` is how many to add.
function ns.CraftingListScripts(b, count, hint)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then return ns.RemoveShown() end
    -- Shift-click with a player targeted: a direct request for them.
    if IsShiftKeyDown and IsShiftKeyDown() then
      if not (UnitIsPlayer and UnitIsPlayer("target")) or (UnitIsUnit and UnitIsUnit("target", "player")) then
        return ns.Err("Shift-click makes a direct request: target the player you'll craft it for first.")
      end
      local name, second = UnitName("target")
      return ns.AddFromWindow(count(), nil, ns.Names.Full(name, second, ns.Surnames()))
    end
    ns.AddFromWindow(count())
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(ns.ICON_TEXT .. ns.NAME)
    GameTooltip:AddLine(("Adds %d of this recipe to the crafting list, crafted by this character. Your other characters then mail the materials still missing."):format(count()), 1, 1, 1, true)
    GameTooltip:AddLine("Shift-click with a player targeted: a direct request (you craft it for them, they send the materials).", 1, 0.82, 0, true)
    GameTooltip:AddLine("Right-click: take this recipe off the list.", 1, 0.82, 0, true)
    GameTooltip:AddLine(hint, 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
ns.HasAddButton = function() return button ~= nil end

-- This character's entries take ore for their bars when it has Mining (and not when it hasn't): at login,
-- so entries added before, or before Mining was learned, follow.
function ns.RefreshAlternates()
  local me, mining = ns.Me(), ns.HasMining()
  for _, e in ipairs(ns.Entries()) do
    if e.crafter == me then e.alts = ns.Alternates.ForReagents(e.reagents, mining) end
  end
  ns.Invalidate()
end
table.insert(ns.LOGIN, ns.RefreshAlternates)
function ns.SOP:AddShownRecipe() ns.AddFromWindow(CraftCount()) end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
pcall(f.RegisterEvent, f, "TRADE_SKILL_SHOW")
f:SetScript("OnEvent", function(_, event, arg1)
  if event == "TRADE_SKILL_SHOW" or arg1 == "Blizzard_Professions" then MakeButton() end
end)
