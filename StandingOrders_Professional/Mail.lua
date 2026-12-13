-- At a mailbox: one button sends one letter of crafting materials to one of your crafters, with exactly
-- the counts still needed (splitting a stack when it holds more). Each letter is one click: nothing here
-- sends by itself, retries, or chains letters. For guild members and friends whose lists you use, a second
-- button only fills the letter: you check it and click Send. On the crafter, the inbox is counted, so materials that
-- arrived stop being "on the way".

local _, ns = ...
local Needs = ns.Needs
local C = C_Container
local ATTACH_MAX = ATTACHMENTS_MAX_SEND or 12
local MAIL_KEEP = 30 * 86400 -- mail is kept 30 days: a letter not seen in the inbox by then is gone
ns.MAIL_KEEP = MAIL_KEEP

local mailOpen, pending, lastTo, lastSubject, lastItems = false, nil, nil, nil, nil
local mailOwner -- the addon that shows the mail buttons instead of us (SOP:HandOffMail)
local button, fillButton

local function Protected(id)
  local CUS = _G.StandingOrdersCustodian
  if not (CUS and CUS.GetLevel and CUS.LEVELS) then return false end
  local ok, level = pcall(CUS.GetLevel, id)
  return ok and level and level >= (CUS.LEVELS.CONFIRM or 3)
end

-- Stacks in the bags that could go: not soulbound, not locked, not protected by Custodian. The reagent bag
-- (bag 5, where the client has one) counts too: C_Item.GetItemCount sees it, so what we send must as well.
local function Stacks(want)
  local out = {}
  for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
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
-- The first crafter in priority order (Priority.lua) whose share of our bags is non-empty: crafter, plan, counts.
-- own: our own characters (true) or guild members' and friends' (false).
local function NextFor(own)
  local me, seen = ns.Me(), {}
  for _, r in ipairs(ns.HelpList().list) do
    if (r.own or false) == own and r.crafter ~= me and not seen[r.crafter] then
      seen[r.crafter] = true
      local want = ns.AllocFor(r.crafter) or {}
      local plan, sent = Needs.Plan(want, Stacks(want), ATTACH_MAX)
      if #plan > 0 then return r.crafter, plan, sent end
    end
  end
end
function ns.NextLetter() return NextFor(true) end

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

-- Checks before a letter: an open mailbox, nothing pending, an empty Send Mail page. Returns a problem.
local function NotReady()
  if not mailOpen then return "Open a mailbox first." end
  if pending and pending.manual then return "There's a filled letter on the Send Mail page: click Send, or clear it." end
  if pending then return "The last letter is still on its way to the server." end
  if C_Mail and C_Mail.IsCommandPending and C_Mail.IsCommandPending() then return "The mailbox is busy (another addon). Click again in a moment." end
  if SendMailFrame and not SendMailFrame:IsShown() and MailFrameTab_OnClick then MailFrameTab_OnClick(nil, 2) end
  if select(2, Attached()) > 0 then return "The Send Mail page already has items on it: send or clear them first." end
end

-- Attaches a plan's stacks; returns what's attached, the letter's token and subject, or nil if postage is short.
local function Attach(plan)
  for i, p in ipairs(plan) do
    ClearCursor()
    if p.split then C.SplitContainerItem(p.bag, p.slot, p.take) else C.PickupContainerItem(p.bag, p.slot) end
    ClickSendMailItemButton(i)
    ClearCursor()
  end
  if (GetSendMailPrice() or 0) > (GetMoney() or 0) then
    ClearSendMail()
    return ns.Err("Not enough money for the postage.")
  end
  local token = Token()
  return Attached(), token, ("Crafting materials [SOP:%s]"):format(token)
end

-- The click: attach and send one letter, all inside this one press.
function ns.SendNext()
  if ns.DemoBlocked() then return end
  local problem = NotReady()
  if problem then return ns.Err(problem) end
  local crafter, plan, sent = ns.NextLetter()
  if not crafter then return ns.Print("Nothing here that a crafting list still needs.") end
  local items, token, subject = Attach(plan)
  if not items then return end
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

-- Guild members' and friends' crafters with needs we hold: the next one, its plan and counts.
function ns.NextSharedLetter() return NextFor(false) end

-- The fill button: attaches what a guild member's or friend's crafter needs and fills in the letter.
-- It never sends: you check the letter and click Send.
function ns.FillSharedLetter()
  if ns.DemoBlocked() then return end
  local problem = NotReady()
  if problem then return ns.Err(problem) end
  local crafter, plan = ns.NextSharedLetter()
  if not crafter then return ns.Print("Nothing here that a guild member's or friend's list still needs.") end
  local items, token, subject = Attach(plan)
  if not items then return end
  if SendMailNameEditBox then SendMailNameEditBox:SetText(crafter) end
  if SendMailSubjectEditBox then SendMailSubjectEditBox:SetText(subject) end
  pending = { to = crafter, token = token, items = items, t = time(), manual = true, shared = true }
  ns.Journal("acc-mail-fill", true, #plan .. " stacks")
  ns.Print("Filled a letter to %s: %s. Check it and click Send.", crafter, Summary(items))
end

-- The shared list's key for a recipient, if they're a guild member's or friend's crafter.
local function SharedKey(to)
  local n = ns.NormName(to)
  for crafter in pairs(ns.RemoteNeeds()) do if ns.NormName(crafter) == n then return crafter end end
end

-- Counts a letter that went: to one of our crafters it's "on the way" until their inbox shows it; to a
-- shared list's crafter it counts their list down until their next one arrives.
local function Record(to, token, items, t, shared)
  local key = shared and to or SharedKey(to)
  local own = not shared and ns.AllNeeds()[to] ~= nil
  if own or not key then
    local list = ns.Transit(to)
    list[#list + 1] = { token = token, t = t, items = items }
  else
    ns.Sync.Subtract(ns.db.remote, key, items)
  end
  ns.Invalidate()
end

local function OnSent()
  local p = pending
  pending = nil
  local token = Needs.Token(lastSubject)
  if not token then return end
  if not (p and p.token == token) then
    -- Another addon's letter with our subject tag (Standing Orders: Mail sending crafting needs): count it.
    if lastTo and lastItems and next(lastItems) then Record(lastTo, token, lastItems, time()) end
    ns.Journal("acc-mail-external", true, "letter counted")
    ns.RefreshMarks()
    if ns.RefreshMailButton then ns.RefreshMailButton() end
    return
  end
  local items = lastItems or p.items -- what was attached when the letter went
  Record(p.to, p.token, items, p.t, p.shared)
  ns.Print("Mailed %s to %s.", Summary(items), p.to)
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
    local _, _, sender, subject, _, _, _, hasItem = GetInboxHeaderInfo(i)
    local token = Needs.Token(subject)
    if token then tokens[token] = true end
    if hasItem then
      for a = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
        local _, id, _, count = GetInboxItem(i, a)
        if id and watch[id] then
          inbox[id] = (inbox[id] or 0) + (count or 1)
          if sender then ns.NoteSource(id, sender) end
        end
      end
    end
  end
  rec.inbox = inbox
  ns.db.transit[ns.TransitKey(me)] = (Needs.Transit(ns.Transit(me), time(), tokens, MAIL_KEEP))
  ns.Invalidate()
  ns.CheckReady()
end
ns.ScanInbox = ScanInbox

---------------------------------------------------------------------------------------------------
-- The button, beside the mail window

function ns.RefreshMailButton()
  if mailOwner then -- another addon shows these buttons now; /sop mail, /sop fill and the keybindings still work
    if fillButton then fillButton:Hide() end
    if button then button:Hide() end
    return
  end
  if fillButton then
    local crafter, plan = nil, nil
    if mailOpen and not pending then crafter, plan = ns.NextSharedLetter() end
    if crafter then
      fillButton:SetText(("Fill letter: %d to %s"):format(#plan, (crafter:match("^(%S+)") or crafter)))
      fillButton:Show()
    else
      fillButton:Hide()
    end
  end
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

local function MakeFillButton()
  fillButton = CreateFrame("Button", "StandingOrdersProfessionalFillButton", UIParent, "UIPanelButtonTemplate")
  fillButton:SetSize(170, 24)
  fillButton:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 4, -88)
  fillButton:SetFrameStrata("HIGH")
  fillButton:Hide()
  fillButton:SetScript("OnClick", function() ns.SOP:FillLetter() end)
  fillButton:SetScript("OnEnter", function(self)
    local crafter, _, sent = ns.NextSharedLetter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.ICON_TEXT .. ns.NAME)
    if crafter then
      GameTooltip:AddLine(("Fills a letter to %s (a guild member's or friend's crafter) with what they still need:"):format(crafter), 1, 1, 1, true)
      for id, n in pairs(sent) do GameTooltip:AddLine(("  %d x %s"):format(n, ns.ItemName(id)), 0.2, 1, 0.6) end
      GameTooltip:AddLine("It doesn't send: you check the letter and click Send. Also /sop fill or a keybinding.", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
  end)
  fillButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
function ns.SOP:FillLetter() ns.FillSharedLetter(); ns.RefreshMailButton() end

-- For Standing Orders: Mail (or another mail addon) to show the crafting-needs mail buttons instead of us.
-- SOP:GetMailNeeds() and SOP:GetSharedMailNeeds() say what to send; a letter whose subject comes from
-- SOP:LetterSubject() is counted here when it goes (MAIL_SEND_SUCCESS), whoever sent it.
function ns.SOP:HandOffMail(owner)
  mailOwner = type(owner) == "string" and owner or "another addon"
  ns.Debug("%s shows the mail buttons now", mailOwner)
  ns.RefreshMailButton()
end
function ns.SOP:LetterSubject()
  local token = Token()
  return ("Crafting materials [SOP:%s]"):format(token), token
end
function ns.SOP:GetSharedMailNeeds()
  local out = {}
  if not ns.db or ns.demo then return out end
  for crafter in pairs(ns.RemoteNeeds()) do
    for id, n in pairs(ns.AllocFor(crafter) or {}) do out[#out + 1] = { to = crafter, id = id, count = n, shared = true } end
  end
  return out
end
function ns.MailOwner() return mailOwner end
ns.COMMANDS.fill = function() ns.SOP:FillLetter() end
ns.HELP[#ns.HELP + 1] = "/sop fill - at a mailbox, fill a letter for a guild member's or friend's crafter (you click Send)"
-- The other ways to send (button, /sop mail, keybinding; a macro uses /click on the button): one letter each.
function ns.SOP:MailNext() ns.SendNext(); ns.RefreshMailButton() end

table.insert(ns.LOGIN, function()
  MakeButton()
  MakeFillButton()
  hooksecurefunc("SendMail", function(to, subject) lastTo, lastSubject, lastItems = to, subject, Attached() end)
  -- Taking mail (by hand or with a mail addon, which calls these too): what came from whom.
  local function Took(i, a)
    local _, _, sender = GetInboxHeaderInfo(i)
    local items = {}
    for k = a or 1, a or (ATTACHMENTS_MAX_RECEIVE or 16) do
      local _, id, _, count = GetInboxItem(i, k)
      if id then items[id] = (items[id] or 0) + (count or 1) end
    end
    ns.Receive(items, sender)
  end
  if TakeInboxItem then hooksecurefunc("TakeInboxItem", function(i, a) Took(i, a) end) end
  if AutoLootMailItem then hooksecurefunc("AutoLootMailItem", function(i) Took(i) end) end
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
    pending, lastSubject = nil, nil
  elseif event == "BAG_UPDATE_DELAYED" and mailOpen then
    ns.RefreshMailButton()
  end
end)
