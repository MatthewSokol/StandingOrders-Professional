-- Automarking: a tooltip line on any item the crafting list needs (works in every bag addon, since it
-- hangs off the item tooltip), and a small mailbox mark on Blizzard's bag slots holding materials
-- another of your characters still needs. Bag addons get the tooltip line; their slot marks are later.

local _, ns = ...
local C = C_Container
local MARK = "Interface\\Minimap\\Tracking\\Mailbox"

-- { { crafter, entry name, remaining, need } } for item `id`, crafters other than this one only
-- when `othersOnly`.
local function Lines(id, othersOnly)
  local out, me = {}, ns.Me()
  if not (id and ns.db) then return out end
  for crafter, items in pairs(ns.AllNeeds()) do
    local item = items[id]
    if item and not (othersOnly and crafter == me) and not (crafter ~= me and ns.VendorExcluded and ns.VendorExcluded(id, "self")) then
      for _, r in ipairs(item.rows) do
        out[#out + 1] = { crafter = crafter, recipe = r.entry.name, remaining = r.remaining, need = r.need, mine = crafter == me }
      end
    end
  end
  -- Ore that stands in for bars a request takes it for.
  for crafter, items in pairs(ns.AllNeeds()) do
    for barID, item in pairs(items) do
      if item.alt and item.alt.id == id and not (othersOnly and crafter == me) then
        for _, r in ipairs(item.rows) do
          out[#out + 1] = { crafter = crafter, recipe = r.entry.name .. " (as " .. ns.ItemName(barID) .. ")", remaining = r.remaining * item.alt.ratio,
            need = r.need * item.alt.ratio, mine = crafter == me }
        end
      end
    end
  end
  -- Guild members' and friends' lists (Share.lua), when you use them.
  for crafter, items in pairs(ns.RemoteNeeds and ns.RemoteNeeds() or {}) do
    local it = items[id]
    if it then
      out[#out + 1] = { crafter = crafter, recipe = ns.RecipeName(it.r) or "their crafting list", remaining = it.n, need = it.n, shared = true }
    end
  end
  return out
end
ns.MarkLines = Lines

-- True when another of your characters still needs some of item `id`.
function ns.NeededByOthers(id)
  for _, l in ipairs(Lines(id, true)) do if l.remaining > 0 then return true end end
  return false
end

local function AddLines(tip, id)
  if ns.db and ns.db.tooltips == false then return end
  if ns.DemoTag() ~= "" and #Lines(id) > 0 then tip:AddLine(ns.NAME .. ": DEMO, made-up lists", 1, 0.25, 0.25) end
  for _, l in ipairs(Lines(id)) do
    if l.mine then
      tip:AddLine(("Crafting list: %d for %s (%d still to come)"):format(l.need, l.recipe, l.remaining), 0.6, 0.8, 1)
    elseif l.shared and l.remaining > 0 then
      tip:AddLine(("Needed by %s (shared) for %s: %d"):format(l.crafter, l.recipe, l.remaining), 0.4, 0.8, 1)
    elseif l.remaining > 0 then
      tip:AddLine(("Needed by %s for %s: %d of %d"):format(l.crafter, l.recipe, l.remaining, l.need), 0.2, 1, 0.6)
    end
  end
end

ns.AddMarkLines = AddLines -- the demo builds its own tooltip with them

local function HookTooltip()
  if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data)
      if data and data.id then
        local t0 = ns.LagStart()
        AddLines(tip, data.id)
        ns.LagCount("tooltip_pass", 1); ns.LagStop(t0)
      end
    end)
    return "TooltipDataProcessor"
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tip)
      local _, link = tip:GetItem()
      local id = link and tonumber(link:match("item:(%d+)"))
      if id then
        local t0 = ns.LagStart()
        AddLines(tip, id)
        ns.LagCount("tooltip_pass", 1); ns.LagStop(t0)
      end
    end)
    return "OnTooltipSetItem"
  end
end

---------------------------------------------------------------------------------------------------
-- Blizzard's bag frames

local hooked = setmetatable({}, { __mode = "k" })
local marks = setmetatable({}, { __mode = "k" }) -- button -> our texture (no fields on Blizzard frames)
ns.BagMarks = marks
local function UpdateButton(btn)
  local bag = btn.GetBagID and btn:GetBagID()
  local slot = btn.GetID and btn:GetID()
  local info = bag and slot and C.GetContainerItemInfo(bag, slot)
  local show = info and info.itemID and not info.isBound and ns.db.bagMarks ~= false and ns.NeededByOthers(info.itemID)
  local tex = marks[btn]
  if show and not tex then
    tex = btn:CreateTexture(nil, "OVERLAY", nil, 6)
    tex:SetSize(14, 14)
    tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    tex:SetTexture(MARK)
    marks[btn] = tex
  end
  if tex then if show then tex:Show() else tex:Hide() end end
end

local function UpdateFrame(frame)
  if not (frame and frame.EnumerateValidItems) then return end
  for _, btn in frame:EnumerateValidItems() do
    if type(btn) == "table" then hooked[btn] = true; UpdateButton(btn) end -- Forever can yield nil slots
  end
end

-- Not ContainerFrameUtil_EnumerateContainerFrames: building its lazy list from addon code taints it.
local function BagFrames()
  local frames = {}
  if ContainerFrameCombinedBags then frames[#frames + 1] = ContainerFrameCombinedBags end
  for i = 1, NUM_CONTAINER_FRAMES or 13 do
    local fr = _G["ContainerFrame" .. i]
    if fr then frames[#frames + 1] = fr end
  end
  return frames
end

function ns.RefreshMarks()
  ns.Invalidate()
  local n = 0
  for btn in pairs(hooked) do UpdateButton(btn); n = n + 1 end
  ns.LagCount("bag_marks", n)
end

local tooltipHook, bagFrames = nil, 0
function ns.MarksStatus() return tooltipHook, bagFrames end

function ns.HookMarks()
  tooltipHook = HookTooltip()
  for _, frame in ipairs(BagFrames()) do
    if frame.UpdateItems then hooksecurefunc(frame, "UpdateItems", UpdateFrame) end
    frame:HookScript("OnShow", function(self) C_Timer.After(0, function() UpdateFrame(self) end) end)
    bagFrames = bagFrames + 1
  end
  ns.Debug("marks: tooltip via %s, %d bag frames", tostring(tooltipHook), bagFrames)
end
table.insert(ns.LOGIN, ns.HookMarks)
