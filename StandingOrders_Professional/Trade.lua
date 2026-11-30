-- Trading with a crafter who needs materials (a guild member or friend whose list you use, or one of
-- your own crafters): a "Fill trade" button on the trade window puts exactly the missing counts in your
-- trade slots (splitting stacks). It never accepts the trade: you check it and click Trade yourself.
-- Also /sop trade and a keybinding. What you gave counts down their shared list until their next one.

local _, ns = ...
local Needs, Names, Sync = ns.Needs, ns.Names, ns.Sync
local C = C_Container
local SLOTS = 6 -- the seventh trade slot is "will not be traded"
local button, partner, partnerKey, offered, received = nil, nil, nil, nil, nil

-- The partner's needs: { [itemID] = count } and the key of their list (nil for one of our own crafters).
local function PartnerNeeds()
  if not partner then return nil end
  local n = ns.NormName(partner)
  for crafter, items in pairs(ns.AllNeeds()) do
    if ns.NormName(crafter) == n then return Needs.Wanted(items, true), nil end
  end
  for crafter, items in pairs(ns.RemoteNeeds()) do
    if ns.NormName(crafter) == n then
      local want = {}
      for id, it in pairs(items) do want[id] = it.n end
      return want, crafter
    end
  end
end

local function FreeSlots()
  local free = {}
  for i = 1, SLOTS do
    if not GetTradePlayerItemInfo(i) then free[#free + 1] = i end
  end
  return free
end

-- Already in our trade slots: { [itemID] = count }.
local function InTrade()
  local items = {}
  for i = 1, SLOTS do
    local link = GetTradePlayerItemLink and GetTradePlayerItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    local _, _, count = GetTradePlayerItemInfo(i)
    if id then items[id] = (items[id] or 0) + (count or 1) end
  end
  return items
end

-- What one click would put in: the plan for the partner's needs less what's already in the trade.
local function Plan()
  local want = PartnerNeeds()
  if not want then return nil end
  for id, n in pairs(InTrade()) do
    if want[id] then want[id] = want[id] - n; if want[id] <= 0 then want[id] = nil end end
  end
  return Needs.Plan(want, ns.Stacks(want), #FreeSlots())
end

-- The click: fill the free trade slots. Never accepts the trade.
function ns.FillTrade()
  if not partner then return ns.Err("Open a trade with the crafter first.") end
  local plan, sent = Plan()
  if not plan or #plan == 0 then return ns.Print("Nothing in your bags that %s still needs (or no free trade slots).", partner) end
  local free = FreeSlots()
  for i, p in ipairs(plan) do
    ClearCursor()
    if p.split then C.SplitContainerItem(p.bag, p.slot, p.take) else C.PickupContainerItem(p.bag, p.slot) end
    ClickTradeButton(free[i])
    ClearCursor()
  end
  ns.Print("Put %s in the trade for %s. Check it and click Trade.", ns.Summary(sent), partner)
  ns.Journal("acc-trade-fill", true, #plan .. " slots")
end
function ns.SOP:FillTrade() ns.FillTrade(); ns.RefreshTradeButton() end

function ns.RefreshTradeButton()
  if not button then return end
  local plan = Plan()
  if plan and #plan > 0 then
    button:SetText(("Fill trade (%d)"):format(#plan))
    button:Show()
  else
    button:Hide()
  end
end

local function MakeButton()
  if button or not TradeFrame then return end
  button = CreateFrame("Button", "StandingOrdersProfessionalTradeButton", TradeFrame, "UIPanelButtonTemplate")
  button:SetSize(130, 22)
  button:SetPoint("TOPLEFT", TradeFrame, "TOPRIGHT", 4, -40)
  button:Hide()
  button:SetScript("OnClick", function() ns.SOP:FillTrade() end)
  button:SetScript("OnEnter", function(self)
    local _, sent = Plan()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.ICON_TEXT .. ns.NAME)
    GameTooltip:AddLine(("Puts what %s's crafting list still needs into the trade:"):format(partner or "?"), 1, 1, 1, true)
    for id, n in pairs(sent or {}) do GameTooltip:AddLine(("  %d x %s"):format(n, ns.ItemName(id)), 0.2, 1, 0.6) end
    GameTooltip:AddLine("You still check the trade and click Trade yourself. Also: /sop trade or a keybinding.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
function ns.HasTradeButton() return button ~= nil end

ns.COMMANDS.trade = function() ns.SOP:FillTrade() end
ns.HELP[#ns.HELP + 1] = "/sop trade - put what the crafter you're trading with still needs into the trade (you click Trade)"

local f = CreateFrame("Frame")
for _, e in ipairs({ "TRADE_SHOW", "TRADE_CLOSED", "TRADE_ACCEPT_UPDATE", "TRADE_PLAYER_ITEM_CHANGED", "UI_INFO_MESSAGE" }) do
  pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event, a1, a2)
  if event == "TRADE_SHOW" then
    local name, second = UnitName("NPC")
    partner = name and Names.Full(name, second, ns.Surnames()) or nil
    partnerKey, offered = select(2, PartnerNeeds()), nil
    MakeButton()
    ns.RefreshTradeButton()
    if button and button:IsShown() then ns.Log("basic", "%s needs materials you have: click Fill trade.", partner) end
  elseif event == "TRADE_PLAYER_ITEM_CHANGED" then
    ns.RefreshTradeButton()
  elseif event == "TRADE_ACCEPT_UPDATE" then
    offered = InTrade() -- what goes if the trade completes
    received = { items = {}, from = partner }
    for i = 1, SLOTS do
      local link = GetTradeTargetItemLink and GetTradeTargetItemLink(i)
      local id = link and tonumber(link:match("item:(%d+)"))
      local _, _, count = GetTradeTargetItemInfo and GetTradeTargetItemInfo(i)
      if id then received.items[id] = (received.items[id] or 0) + (count or 1) end
    end
  elseif event == "UI_INFO_MESSAGE" and a2 == ERR_TRADE_COMPLETE then
    if received then ns.Receive(received.items, received.from) end
    received = nil
    if partnerKey and offered then
      Sync.Subtract(ns.db.remote, partnerKey, offered)
      ns.Invalidate(); ns.RefreshMarks()
      ns.Journal("acc-trade-done", true, "shared list counted down")
    end
    offered = nil
  elseif event == "TRADE_CLOSED" then
    partner = nil
    if button then button:Hide() end
  end
end)
