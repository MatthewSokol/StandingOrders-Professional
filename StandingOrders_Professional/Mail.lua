-- At a mailbox: one button sends one letter of crafting materials to one crafter, with exactly the
-- counts still needed (splitting a stack when it holds more). Each letter is one click: nothing here
-- sends by itself, retries, or chains letters. On the crafter, the inbox is counted, so materials that
-- arrived stop being "on the way".

local _, ns = ...
local Needs = ns.Needs
local C = C_Container
local ATTACH_MAX = ATTACHMENTS_MAX_SEND or 12
local MAIL_KEEP = 30 * 86400 -- mail is kept 30 days: a letter not seen in the inbox by then is gone
ns.MAIL_KEEP = MAIL_KEEP

local mailOpen, pending, lastSubject = false, nil, nil
local button

local function Protected(id)
  local CUS = _G.StandingOrdersCustodian
  if not (CUS and CUS.GetLevel and CUS.LEVELS) then return false end
  local ok, level = pcall(CUS.GetLevel, id)
  return ok and level and level >= (CUS.LEVELS.CONFIRM or 3)
end

-- Stacks in the bags that could go: not soulbound, not locked, not protected by Custodian.
local function Stacks(want)
  local out = {}
  for bag = 0, NUM_BAG_SLOTS or 4 do
    for slot = 1, (C.GetContainerNumSlots(bag) or 0) do
      local info = C.GetContainerItemInfo(bag, slot)
      if info and want[info.itemID] and not info.isBound and not info.isLocked and not Protected(info.itemID) then
        out[#out + 1] = { bag = bag, slot = slot, id = info.itemID, count = info.stackCount or 1 }
      end
    end
  end
  return out
end
ns.Stacks = Stacks

-- The next letter: crafter, plan, { [itemID] = count }. Crafters in name order.
function ns.NextLetter()
  local me, crafters, needs = ns.Me(), {}, ns.AllNeeds()
  for crafter in pairs(needs) do if crafter ~= me then crafters[#crafters + 1] = crafter end end
  table.sort(crafters)
  for _, crafter in ipairs(crafters) do
    local want = Needs.Wanted(needs[crafter])
    local plan, sent = Needs.Plan(want, Stacks(want), ATTACH_MAX)
    if #plan > 0 then return crafter, plan, sent end
  end
end

local function Token() return ("%x%x"):format(time() % 1048576, math.random(0, 4095)) end

local function Summary(items)
  local parts = {}
  for id, n in pairs(items) do parts[#parts + 1] = n .. " " .. ns.ItemName(id) end
  table.sort(parts)
  return table.concat(parts, ", ")
end
ns.Summary = Summary

local function Attached()
  local items, n = {}, 0
  for i = 1, ATTACH_MAX do
    local _, id, _, count = GetSendMailItem(i)
    if id then items[id] = (items[id] or 0) + (count or 1); n = n + 1 end
  end
  return items, n
end

local function Same(a, b)
  for k, v in pairs(a) do if b[k] ~= v then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

-- The click: attach and send one letter, all inside this one press.
function ns.SendNext()
  if not mailOpen then return ns.Err("Open a mailbox first.") end
  if pending then return ns.Err("The last letter is still on its way to the server.") end
  if C_Mail and C_Mail.IsCommandPending and C_Mail.IsCommandPending() then return ns.Err("The mailbox is busy (another addon). Click again in a moment.") end
  local crafter, plan, sent = ns.NextLetter()
  if not crafter then return ns.Print("Nothing here that a crafting list still needs.") end
  if SendMailFrame and not SendMailFrame:IsShown() and MailFrameTab_OnClick then MailFrameTab_OnClick(nil, 2) end
  if select(2, Attached()) > 0 then return ns.Err("The Send Mail page already has items on it: send or clear them first.") end

  for i, p in ipairs(plan) do
    ClearCursor()
    if p.split then C.SplitContainerItem(p.bag, p.slot, p.take) else C.PickupContainerItem(p.bag, p.slot) end
    ClickSendMailItemButton(i)
    ClearCursor()
  end
  local items = Attached()
  local token = Token()
  local subject = ("Crafting materials [SOP:%s]"):format(token)
  if (GetSendMailPrice() or 0) > (GetMoney() or 0) then
    ClearSendMail()
    return ns.Err("Not enough money for the postage.")
  end
  if not Same(items, sent) then
    -- The game didn't take everything at once (it can lag on split stacks): leave the letter ready.
    if SendMailNameEditBox then SendMailNameEditBox:SetText(crafter) end
    if SendMailSubjectEditBox then SendMailSubjectEditBox:SetText(subject) end
    pending = { to = crafter, token = token, items = items, t = time(), manual = true }
    ns.Journal("acc-mail-manual", true, "attachments differ from the plan")
    return ns.Print("Attached %s. Check the letter and click Send.", Summary(items))
  end
  pending = { to = crafter, token = token, items = items, t = time() }
  SendMail(crafter, subject, "Sent by " .. ns.NAME .. " for your crafting list.")
end

local function OnSent()
  local p = pending
  pending = nil
  if not (p and lastSubject and Needs.Token(lastSubject) == p.token) then return end
  local list = ns.Transit(p.to)
  list[#list + 1] = { token = p.token, t = p.t, items = p.items }
  ns.Print("Mailed %s to %s.", Summary(p.items), p.to)
  ns.Journal("acc-mail-sent", true, tostring(select(2, Attached()) == 0))
  ns.RefreshMarks()
  if ns.RefreshMailButton then ns.RefreshMailButton() end
end

-- The crafter's inbox: count the list's items in it, and stop counting letters that arrived as "on the way".
local function ScanInbox()
  local me, realm = ns.Me()
  local rec = ns.db and ns.db.chars[realm] and ns.db.chars[realm][me]
  if not (rec and GetInboxNumItems) then return end
  local inbox, tokens, watch = {}, {}, ns.WatchedIDs(me)
  for i = 1, (GetInboxNumItems() or 0) do
    local _, _, _, subject, _, _, _, hasItem = GetInboxHeaderInfo(i)
    local token = Needs.Token(subject)
    if token then tokens[token] = true end
    if hasItem then
      for a = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
        local _, id, _, count = GetInboxItem(i, a)
        if id and watch[id] then inbox[id] = (inbox[id] or 0) + (count or 1) end
      end
    end
  end
  rec.inbox = inbox
  ns.db.transit[ns.TransitKey(me)] = (Needs.Transit(ns.Transit(me), time(), tokens, MAIL_KEEP))
  ns.Invalidate()
end
ns.ScanInbox = ScanInbox

---------------------------------------------------------------------------------------------------
-- The button, beside the mail window

function ns.RefreshMailButton()
  if not button then return end
  local crafter, plan = nil, nil
  if mailOpen then crafter, plan = ns.NextLetter() end
  if crafter then
    button:SetText(("Mail %d to %s"):format(#plan, (crafter:match("^(%S+)") or crafter)))
    button.crafter = crafter
    button:Show()
  else
    button:Hide()
  end
end

local function MakeButton()
  button = CreateFrame("Button", "StandingOrdersProfessionalMailButton", UIParent, "UIPanelButtonTemplate")
  button:SetSize(170, 24)
  button:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 4, -60)
  button:SetFrameStrata("HIGH")
  button:Hide()
  button:SetScript("OnClick", function() ns.SOP:MailNext() end)
  button:SetScript("OnEnter", function(self)
    local crafter, _, sent = ns.NextLetter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.ICON_TEXT .. ns.NAME)
    if crafter then
      GameTooltip:AddLine(("One letter to %s for their crafting list:"):format(crafter), 1, 1, 1, true)
      for id, n in pairs(sent) do GameTooltip:AddLine(("  %d x %s"):format(n, ns.ItemName(id)), 0.2, 1, 0.6) end
      GameTooltip:AddLine("Each click sends one letter. Postage is paid as usual.", 0.6, 0.6, 0.6, true)
      GameTooltip:AddLine("Also: /sop mail, a keybinding, or a macro with /click StandingOrdersProfessionalMailButton.", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
function ns.HasMailButton() return button ~= nil end
-- The other ways to send (button, /sop mail, keybinding; a macro uses /click on the button): one letter each.
function ns.SOP:MailNext() ns.SendNext(); ns.RefreshMailButton() end

table.insert(ns.LOGIN, function()
  MakeButton()
  hooksecurefunc("SendMail", function(_, subject) lastSubject = subject end)
end)

local f = CreateFrame("Frame")
f:RegisterEvent("MAIL_SHOW")
f:RegisterEvent("MAIL_CLOSED")
f:RegisterEvent("MAIL_FAILED")
pcall(f.RegisterEvent, f, "MAIL_SEND_SUCCESS")
pcall(f.RegisterEvent, f, "MAIL_INBOX_UPDATE")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:SetScript("OnEvent", function(_, event)
  if event == "MAIL_SHOW" then
    mailOpen = true
    ns.RefreshMailButton()
    if button and button:IsShown() then ns.Log("basic", "Crafting materials ready for %s: click %s.", button.crafter, button:GetText()) end
  elseif event == "MAIL_CLOSED" then
    mailOpen, pending = false, nil
    ns.RefreshMailButton()
  elseif event == "MAIL_INBOX_UPDATE" then
    ScanInbox()
    ns.RefreshMailButton()
  elseif event == "MAIL_SEND_SUCCESS" then
    OnSent()
  elseif event == "MAIL_FAILED" then
    if pending then ns.Err("That letter didn't go through, so nothing was counted as sent.") end
    pending = nil
  elseif event == "BAG_UPDATE_DELAYED" and mailOpen then
    ns.RefreshMailButton()
  end
end)
