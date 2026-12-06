-- Skillet (optional): it turns Blizzard's profession window off and shows its own, so Blizzard's Crafting list
-- button never shows. This puts the same button on Skillet's window, beside its Queue and Create buttons, for the
-- recipe Skillet has selected, using Skillet's own count box.

local _, ns = ...
local button

-- The recipe selected in Skillet's window: recipeID, or nil and why not while Skillet's window is open
-- (nil, nil when it's closed: Blizzard's window is the one to read).
function ns.SkilletRecipe()
  local S = rawget(_G, "Skillet")
  local frame = rawget(_G, "SkilletFrame")
  if not (S and frame and frame:IsShown() and S.GetSkill) then return nil end
  if S.currentPlayer and S.currentPlayer ~= UnitName("player") then
    return nil, "Skillet is showing another character's profession: switch it to this character."
  end
  local ok, skill = false, nil
  if S.selectedSkill then ok, skill = pcall(S.GetSkill, S, S.currentPlayer, S.currentTrade, S.selectedSkill) end
  local id = ok and type(skill) == "table" and tonumber(skill.id)
  if id and id > 0 then return id end
  return nil, "Select a recipe in Skillet first."
end

local function Count()
  local box = rawget(_G, "SkilletItemCountInputBox")
  local n = box and box.GetNumber and box:GetNumber()
  return (n and n >= 1) and math.min(math.floor(n), 999) or 1
end

local function MakeButton()
  local frame = rawget(_G, "SkilletFrame")
  if button or not frame then return end
  button = CreateFrame("Button", "StandingOrdersProfessionalSkilletButton", frame, "UIPanelButtonTemplate")
  button:SetSize(105, 22)
  local queue = rawget(_G, "SkilletQueueButton")
  if queue then button:SetPoint("LEFT", queue, "RIGHT", 6, 0) else button:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 40) end
  button:SetFrameLevel((frame:GetFrameLevel() or 1) + 3)
  button:SetText("Crafting list")
  ns.CraftingListScripts(button, Count, "Set how many in Skillet's count box. /sop shows the list.")
  ns.Debug("Skillet button added")
end
ns.HasSkilletButton = function() return button ~= nil end

-- Skillet's frame exists once Skillet has loaded (it's an OptionalDep, so usually before us).
local function Hook()
  local frame = rawget(_G, "SkilletFrame")
  if not frame or ns.skilletHooked then return end
  ns.skilletHooked = true
  frame:HookScript("OnShow", MakeButton)
  if frame:IsShown() then MakeButton() end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, name)
  if name == "Skillet" or name == "StandingOrders_Professional" then Hook() end
end)
