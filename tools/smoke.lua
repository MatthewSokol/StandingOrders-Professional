-- Drives Standing Orders: Professional through login, the profession window, tooltips, bag marks, the
-- mailbox and the inbox (node tools/run.js smoke). Runs once per SCENARIO (see wowstub.lua). Lines
-- starting with ERROR or FAIL turn the run red.
local SLASH = SlashCmdList.SOP
local CRAFTER, ALT = "Aldren Brightwater", "Bank Keeper"
local FELCLOTH, MOONCLOTH, RUNECLOTH = 14256, 14342, 14047
local function bag(slot, id, count, extra)
  local info = { itemID = id, hyperlink = "[Item " .. id .. "]", quality = 1, stackCount = count }
  for k, v in pairs(extra or {}) do info[k] = v end
  BAGS[0][slot] = info
end
local function journaled(step)
  for _, e in ipairs(StandingOrdersProfessionalDB.journal or {}) do if e.step == step and e.ok and e.v == ADDON_VERSION then return true end end
  return false
end
local function has(lines, pattern) for _, l in ipairs(lines) do if l:find(pattern) then return true end end return false end
local function remaining(id)
  local item = NS.AllNeeds()[CRAFTER] and NS.AllNeeds()[CRAFTER][id]
  return item and item.remaining or 0
end

if SCENARIO == "crafter" then
  bag(1, MOONCLOTH, 1); bag(2, RUNECLOTH, 2)
  FIRE("ADDON_LOADED", "StandingOrders_Professional")
  FIRE("PLAYER_LOGIN")
  CHECK("loaded: /sop", SLASH ~= nil and SLASH_SOP1 == "/sop")
  CHECK("names: saved by full name", StandingOrdersProfessionalDB.chars.PvP[CRAFTER] ~= nil)
  FIRE("TRADE_SKILL_SHOW")
  CHECK("window: Crafting list button", StandingOrdersProfessionalAddButton ~= nil)
  CHECK("window: our own count box, 1 to start", StandingOrdersProfessionalCountBox and StandingOrdersProfessionalCountBox:GetText() == "1")
  StandingOrdersProfessionalCountBox:SetText("2")
  CALL("window: click the button", StandingOrdersProfessionalAddButton:GetScript("OnClick"))
  local e = StandingOrdersProfessionalDB.list[1]
  CHECK("add: entry saved", e and e.name == "Mooncloth Robe" and e.count == 2 and e.crafter == CRAFTER, e and e.name)
  CHECK("add: Mooncloth expanded to Felcloth", e and e.subs and e.subs[MOONCLOTH] and e.subs[MOONCLOTH].reagents[1].id == FELCLOTH)
  CHECK("add: bags counted", e and StandingOrdersProfessionalDB.chars.PvP[CRAFTER].bags[MOONCLOTH] == 1)
  -- 2 robes: 8 Mooncloth, 1 on hand -> 7 to make -> 14 Felcloth; 12 Runecloth, 2 on hand -> 10.
  CHECK("needs: Felcloth", remaining(FELCLOTH) == 14, remaining(FELCLOTH))
  CHECK("needs: Runecloth", remaining(RUNECLOTH) == 10, remaining(RUNECLOTH))
  CHECK("journal: acc-add", journaled("acc-add"))
  CALL("/sop add again by name", SLASH, "add 1 robe")
  CHECK("add: same recipe adds to the count", #StandingOrdersProfessionalDB.list == 1 and e.count == 3, e and e.count)
  CHECK("tooltip: the crafter sees its own line", has(TOOLTIP(RUNECLOTH), "Crafting list: 18 for Mooncloth Robe"), TOOLTIP(RUNECLOTH)[1])
  -- A letter from an alt arrives: it stops being "on the way" and counts from the inbox.
  StandingOrdersProfessionalDB.transit["PvP|" .. CRAFTER] = { { token = "ab1", t = 900, items = { [RUNECLOTH] = 5 } } }
  NS.Invalidate()
  CHECK("transit: counted before it arrives", remaining(RUNECLOTH) == 11, remaining(RUNECLOTH))
  INBOX = { { subject = "Crafting materials [SOP:ab1]", items = { [RUNECLOTH] = 5 } } }
  FIRE("MAIL_SHOW"); FIRE("MAIL_INBOX_UPDATE")
  CHECK("inbox: letter no longer in transit", #StandingOrdersProfessionalDB.transit["PvP|" .. CRAFTER] == 0)
  CHECK("inbox: counted once", remaining(RUNECLOTH) == 11, remaining(RUNECLOTH))
  CHECK("mail: no button for the crafter's own needs", not StandingOrdersProfessionalMailButton:IsShown())
  FIRE("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 18560)
  CHECK("craft: counts down", e.count == 2, e.count)
  CALL("/sop list", SLASH, "list")
  CHECK("list: shows the entry", CHAT_HAS("2 x Mooncloth Robe for " .. CRAFTER))
  -- The bare command shows the list (its main job), help lists the commands, an unknown word gets one line.
  local n = #CHAT
  CALL("/sop help", SLASH, "help")
  CHECK("help: lists the commands and names settings", CHAT_HAS("/sop settings opens the settings") and #CHAT - n > 8, #CHAT - n)
  n = #CHAT
  CALL("/sop ?", SLASH, "?")
  CHECK("help: ? is an alias", #CHAT - n > 8)
  n = #CHAT
  CALL("/sop frobnicate", SLASH, "frobnicate")
  CHECK("help: unknown word is one line", #CHAT - n == 1 and CHAT_HAS("Unknown command 'frobnicate': /sop help lists them"))
  CALL("/sop test", SLASH, "test")
  CHECK("selftest: in chat", CHAT_HAS("self%-tests: %d+/%d+ passed"))
  -- Chat logging: 1.0.0 is a release build, so off by default; routine lines show only at basic and up.
  CHECK("log: off by default, nothing saved, no upgrade on a fresh install", NS.ChatLevel() == "off" and StandingOrdersProfessionalDB.chatLog == nil and StandingOrdersProfessionalDB.chatLogUpgraded)
  CHECK("log: the routine craft line stayed out of chat at off", not CHAT_HAS("crafted one"))
  local before = #CHAT
  NS.Log("basic", "routine line"); NS.Log("verbose", "detail line")
  CHECK("log: nothing at off", #CHAT == before)
  CALL("/sop log basic", SLASH, "log basic")
  CHECK("log: saved", StandingOrdersProfessionalDB.chatLog == "basic")
  NS.Log("basic", "routine line"); NS.Log("verbose", "detail line")
  CHECK("log: basic shows routine, not detail", CHAT_HAS("routine line") and not CHAT_HAS("detail line"))
  CALL("/sop debug", SLASH, "debug")
  CHECK("log: debug switches verbose on", NS.ChatLevel() == "verbose")
  CALL("/sop log nonsense", SLASH, "log nonsense")
  CHECK("log: bad level refused", NS.ChatLevel() == "verbose" and CHAT_HAS("off, basic or verbose"))
  CALL("/sop debug again", SLASH, "debug")
  CHECK("log: debug returns to the level before (basic)", NS.ChatLevel() == "basic", NS.ChatLevel())
  CALL("/sop log off", SLASH, "log off")
  CALL("/sop debug", SLASH, "debug")
  CALL("/sop debug again", SLASH, "debug")
  CHECK("log: debug returns to the level before (off), not to basic", NS.ChatLevel() == "off", NS.ChatLevel())
  CALL("/sop debug", SLASH, "debug") -- verbose again for the settings checks below
  -- Settings: both words open the window; the dropdown ticks the level and sets it.
  CALL("/sop settings", SLASH, "settings")
  CHECK("settings: an Options page named for the hub", #CATEGORIES == 1 and CATEGORIES[1].name == "Standing Orders: Professional" and CATEGORIES[1].frame == StandingOrdersProfessionalOptions)
  CHECK("settings: /sop settings opens it", OPENED == "Standing Orders: Professional")
  OPENED = nil
  CALL("/sop options", SLASH, "options")
  CHECK("settings: /sop options opens it too", OPENED == "Standing Orders: Professional")
  OPENED = nil
  CALL("/sop config", SLASH, "config")
  CHECK("settings: /sop config as well", OPENED == "Standing Orders: Professional")
  local items = DROPDOWN_ITEMS("StandingOrdersProfessionalLogDropDown")
  CHECK("settings: release build offers Off, Basic and the level in use", #items == 3, #items)
  local ticked = 0
  for _, i in ipairs(items) do if i.checked then ticked = ticked + 1; CHECK("settings: current level ticked", i.arg1 == "verbose", i.arg1) end end
  CHECK("settings: one choice ticked, each with a tooltip", ticked == 1 and items[1].tooltipText ~= nil)
  CALL("settings: pick Off", items[1].func, nil, items[1].arg1)
  CHECK("settings: Off applied", NS.ChatLevel() == "off" and DROPDOWNS.StandingOrdersProfessionalLogDropDown.text == "Off")
  CHECK("settings: release build hides Verbose once it isn't in use", #DROPDOWN_ITEMS("StandingOrdersProfessionalLogDropDown") == 2)
  -- Simple up front, advanced behind a switch, with a note of what differs and Back to simple.
  NS.RefreshSettings()
  CHECK("settings: advanced options hidden at first", not StandingOrdersProfessionalAdvanced:IsShown())
  StandingOrdersProfessionalAdvancedCheck:SetChecked(true)
  CALL("settings: Show advanced options", StandingOrdersProfessionalAdvancedCheck:GetScript("OnClick"), StandingOrdersProfessionalAdvancedCheck)
  CHECK("settings: advanced options shown", StandingOrdersProfessionalAdvanced:IsShown() and StandingOrdersProfessionalDB.advanced)
  StandingOrdersProfessionalDB.bagMarks = false
  StandingOrdersProfessionalDB.share.every = 30
  NS.RefreshSettings()
  CHECK("settings: the note names what differs", #NS.ChangedAdvanced() == 2, table.concat(NS.ChangedAdvanced(), "; "))
  CALL("/sop simple", SLASH, "simple")
  CHECK("settings: /sop simple asks first", POPUPS[#POPUPS] and POPUPS[#POPUPS].which == "SOP_BACK_TO_SIMPLE" and StandingOrdersProfessionalDB.share.every == 30)
  CALL("settings: OK", StaticPopupDialogs.SOP_BACK_TO_SIMPLE.OnAccept)
  CHECK("settings: back to the defaults", StandingOrdersProfessionalDB.bagMarks == true and StandingOrdersProfessionalDB.share.every == 10 and #NS.ChangedAdvanced() == 0)
  -- Sharing with the guild: off until switched on; then the list goes out and requests get an answer.
  IN_GUILD, GUILD = true, { "Cara Moonfield" }
  RUNTIMERS()
  CHECK("share: nothing sent while off", #ADDON_SENT == 0, #ADDON_SENT)
  CALL("/sop sharing guild on", SLASH, "sharing guild on")
  RUNTIMERS()
  CHECK("share: list sent to the guild", SENT_TO("GUILD", nil, "B") == 1 and SENT_TO("GUILD", nil, "P") >= 1, #ADDON_SENT)
  CHECK("share: prefix registered, refresh timer at 10 minutes", PREFIX_REGISTERED == "SOProf" and TICKERS[#TICKERS].d == 600)
  FIRE("CHAT_MSG_ADDON", "SOProf", "Q^1^zz9", "GUILD", "Cara Moonfield")
  RUNTIMERS()
  CHECK("share: a guild member's request is answered by whisper", SENT_TO("WHISPER", "Cara Moonfield", "B") == 1)
  FIRE("CHAT_MSG_ADDON", "SOProf", "Q^1^yy8", "WHISPER", "Some Stranger")
  RUNTIMERS()
  CHECK("share: a stranger's request is ignored", SENT_TO("WHISPER", "Some Stranger") == 0)
  CALL("/sop sharing every 15", SLASH, "sharing every 15")
  CHECK("share: interval changed", TICKERS[#TICKERS].d == 900 and TICKERS[#TICKERS - 1].cancelled)
  CHECK("sharing: one bulleted line per setting, values in capitals", CHAT_HAS("Share my list with my guild: |cff40ff40ON|r") and CHAT_HAS("Share my list with online friends: |cffff6060OFF|r") and CHAT_HAS("15 MINUTES"))
  local sent = #ADDON_SENT
  CALL("/sop share", SLASH, "share")
  RUNTIMERS()
  CHECK("share: /sop share sends now", #ADDON_SENT > sent and CHAT_HAS("Sent your crafting list to your guild and friends"))
  CALL("/sop remove 1", SLASH, "remove 1")
  CHECK("remove: list empty", #StandingOrdersProfessionalDB.list == 0)
  -- The other ways: the keybinding adds the shown recipe, a right-click on the button takes it off.
  CALL("keybinding: add", StandingOrdersProfessional.AddShownRecipe, StandingOrdersProfessional)
  CHECK("keybinding: added with the box's count", #StandingOrdersProfessionalDB.list == 1 and StandingOrdersProfessionalDB.list[1].count == 2)
  StandingOrdersProfessionalCountBox:SetText("0")
  CHECK("window: an empty or zero box counts as 1", NS.CraftCount() == 1)
  StandingOrdersProfessionalCountBox:SetText("2")
  CALL("right-click: remove", StandingOrdersProfessionalAddButton:GetScript("OnClick"), StandingOrdersProfessionalAddButton, "RightButton")
  CHECK("right-click: taken off", #StandingOrdersProfessionalDB.list == 0)
  CALL("keybinding: list", StandingOrdersProfessional.ShowList, StandingOrdersProfessional)
  CHECK("keybinding: binding names set", BINDING_NAME_STANDINGORDERSPROFESSIONAL_MAIL ~= nil and BINDING_HEADER_STANDINGORDERSPROFESSIONAL ~= nil)

  -- A direct request: Shift-click with a friend targeted. Our own Felcloth and our alt's letter don't pay
  -- for it; the friend's alt's letter does.
  StandingOrdersProfessionalDB.list = {}
  StandingOrdersProfessionalDB.chars.PvP["Bank Keeper"] = { faction = "Horde" }
  bag(9, FELCLOTH, 5)
  FRIENDS = { { "Dana Brook", true } }
  SHOWN_RECIPE, SHIFT = 18401, true
  StandingOrdersProfessionalCountBox:SetText("1")
  CALL("direct: Shift-click with no target", StandingOrdersProfessionalAddButton:GetScript("OnClick"), StandingOrdersProfessionalAddButton, "LeftButton")
  CHECK("direct: asks for a target first", CHAT_HAS("target the player you'll craft it for first") and #StandingOrdersProfessionalDB.list == 0)
  TARGET = { "Dana", "Brook" }
  CALL("direct: Shift-click with a friend targeted", StandingOrdersProfessionalAddButton:GetScript("OnClick"), StandingOrdersProfessionalAddButton, "LeftButton")
  SHIFT = nil
  local d = StandingOrdersProfessionalDB.list[1]
  CHECK("direct: saved for the friend", d and d.forName == "Dana Brook" and d.name == "Mooncloth", d and d.forName)
  CHECK("direct: our own 5 Felcloth don't pay for it", d and not d.readyAt and remaining(FELCLOTH) == 2, remaining(FELCLOTH))
  RUNTIMERS()
  local pushed
  for _, s in ipairs(ADDON_SENT) do if s.target == "Dana Brook" and s.msg:find(":Dana Brook", 1, true) then pushed = true end end
  CHECK("direct: pushed to them at once, saying who it's for", pushed)
  CALL("/sop list", SLASH, "list")
  CHECK("direct: listed as waiting, for the friend", CHAT_HAS("Waiting for materials") and CHAT_HAS("a direct request for Dana Brook"))
  INBOX = { { subject = "mats", sender = "Bank Keeper", items = { [FELCLOTH] = 2 } } }
  CALL("direct: take our alt's letter", TakeInboxItem, 1, 1)
  CHECK("direct: our own alt's materials don't pay for it either", not (d.funded and d.funded[FELCLOTH]))
  INBOX = { { subject = "Felcloth for you", sender = "Evan Brook", items = { [FELCLOTH] = 2 } } }
  CALL("direct: take the friend's alt's letter", TakeInboxItem, 1, 1)
  CHECK("direct: earmarked for the request", d.funded and d.funded[FELCLOTH] == 2, d.funded and d.funded[FELCLOTH])
  CHECK("direct: ready, completed by the alt, for the friend", d.readyAt ~= nil and CHAT_HAS("Mooncloth is ready to craft %(completed by Evan Brook, for Dana Brook%)"))
  CALL("/sop list", SLASH, "list")
  CHECK("direct: listed under Ready to craft", CHAT_HAS("Ready to craft"))
  CHECK("journal: acc-ready and acc-earmark", journaled("acc-ready") and journaled("acc-earmark"))
  FIRE("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 18401)
  CHECK("direct: crafting it uses its materials and finishes it", #StandingOrdersProfessionalDB.list == 0)
  StandingOrdersProfessionalDB.list = { d }
  d.count, d.funded, d.readyAt = 1, nil, nil
  -- Your own list's order is its priority.
  StandingOrdersProfessionalDB.list[2] = { realm = "PvP", faction = "Horde", recipeID = 18560, name = "Mooncloth Robe", count = 1, crafter = CRAFTER,
    reagents = { { id = MOONCLOTH, n = 4 }, { id = RUNECLOTH, n = 6 } } }
  CALL("/sop move 2 1", SLASH, "move 2 1")
  CHECK("move: the robe is first now", StandingOrdersProfessionalDB.list[1].name == "Mooncloth Robe" and StandingOrdersProfessionalDB.list[2] == d)
  table.remove(StandingOrdersProfessionalDB.list, 1)
  CALL("/sop request 1 none", SLASH, "request 1 none")
  CHECK("direct: /sop request <n> none undoes it", d.forName == nil)
  CALL("/sop request 1 Dana Brook", SLASH, "request 1 Dana Brook")
  CHECK("direct: /sop request <n> <player> sets it", d.forName == "Dana Brook")

  -- The requests window: your requests with Craft buttons, in an order you can change.
  StandingOrdersProfessionalDB.list[2] = { realm = "PvP", faction = "Horde", recipeID = 18560, name = "Mooncloth Robe", count = 3, crafter = CRAFTER,
    reagents = { { id = MOONCLOTH, n = 4 }, { id = RUNECLOTH, n = 6 } } }
  RECIPES[18560].available = 2
  NS.Invalidate()
  CALL("/sop", SLASH, "")
  CHECK("window: bare /sop opens the requests window", StandingOrdersProfessionalWindow:IsShown())
  local rows = NS.WindowRows()
  CHECK("window: opens on Your requests", NS.WindowTab() == "mine")
  CHECK("window: the direct request says who it's for", rows[1].title:GetText():find("for Dana Brook", 1, true) ~= nil, rows[1].title:GetText())
  CHECK("window: materials as icons with have/need counts", rows[2].mats:GetText():find("|T", 1, true) ~= nil and rows[2].mats:GetText():find("of\194\16018", 1, true) ~= nil, rows[2].mats:GetText())
  CHECK("window: status after the title", rows[2].title:GetText():find("Waiting for materials", 1, true) ~= nil, rows[2].title:GetText())
  CHECK("window: a material's icon, counts and name stay together", rows[2].mats:GetText():find("\194\160", 1, true) ~= nil)
  CALL("window: hover a row", rows[2]:GetScript("OnEnter"), rows[2])
  CHECK("window: Craft all offers what the bags allow", rows[2].craftAll:IsShown() and rows[2].craftAll:GetText() == "Craft 2", rows[2].craftAll:GetText())
  CALL("window: Craft all", rows[2].craftAll:GetScript("OnClick"))
  CHECK("window: crafts 2 of the robe in one click", CRAFTED and CRAFTED.id == 18560 and CRAFTED.n == 2)
  CALL("window: the robe's up arrow", rows[2].up:GetScript("OnClick"))
  CHECK("window: the robe is first now", StandingOrdersProfessionalDB.list[1].name == "Mooncloth Robe")
  rawset(rows[2], "__mouse", true)
  CALL("window: drag row 1 onto row 2", function() rows[1]:GetScript("OnDragStart")(rows[1]); rows[1]:GetScript("OnDragStop")(rows[1]) end)
  CHECK("window: dragged back down", StandingOrdersProfessionalDB.list[2].name == "Mooncloth Robe")
  rawset(rows[2], "__mouse", false)
  -- Manual edits on Your requests: the count, Done, For..., Paid.
  local robe = StandingOrdersProfessionalDB.list[2]
  rows[2].count:SetText("5")
  CALL("window: count box, Enter", rows[2].count:GetScript("OnEnterPressed"), rows[2].count)
  CHECK("window: count changed", robe.count == 5, robe.count)
  CALL("window: Done", rows[2].done:GetScript("OnClick"))
  CHECK("window: Done counts one down without a craft", robe.count == 4 and CHAT_HAS("one marked done, 4 to go"))
  CHECK("window: Paid only on a waiting direct request", rows[1].paid:IsShown() and not rows[2].paid:IsShown())
  CALL("window: For...", rows[1].forBtn:GetScript("OnClick"))
  CHECK("window: For... asks who", POPUPS[#POPUPS].which == "SOP_SET_FOR" and POPUPS[#POPUPS].data == d)
  CALL("window: For..., a name", StaticPopupDialogs.SOP_SET_FOR.OnAccept, { editBox = { GetText = function() return "Evan Brook" end } }, d)
  CHECK("window: now for that player", d.forName == "Evan Brook")
  CALL("window: Paid", rows[1].paid:GetScript("OnClick"))
  CHECK("window: Paid makes it ready, marked paid", d.readyAt ~= nil and CHAT_HAS("completed by you %(marked paid%), for Evan Brook"))
  CHECK("journal: acc-done and acc-paid", journaled("acc-done") and journaled("acc-paid"))
  CALL("/sop done 2", SLASH, "done 2")
  CHECK("/sop done counts down too", robe.count == 3, robe.count)
  -- Second ways for the slash-only actions: right-click a row (crafted by, for, done, remove), Send list to..., Clear list...
  CALL("window: right-click a row", rows[2]:GetScript("OnClick"), rows[2], "RightButton")
  CHECK("window: the row menu opens for that entry", MENU_OPENED == "StandingOrdersProfessionalRowMenu" and NS.RowMenuEntry() == robe)
  local items = DROPDOWN_ITEMS("StandingOrdersProfessionalRowMenu")
  local labels = {}
  for _, it in ipairs(items) do labels[#labels + 1] = it.text end
  CHECK("window: menu has Crafted by, For a player, Done, Remove", table.concat(labels, "|"):find("Crafted by|For a player...|Done (one)|Remove", 1, true) ~= nil, table.concat(labels, "|"))
  StandingOrdersProfessionalDB.chars.PvP["Bank Keeper"] = StandingOrdersProfessionalDB.chars.PvP["Bank Keeper"] or { faction = "Horde" }
  local crafters = DROPDOWN_ITEMS("StandingOrdersProfessionalRowMenu", 2, "crafters")
  local bk
  for _, it in ipairs(crafters) do if it.arg1 == "Bank Keeper" then bk = it end end
  CHECK("window: Crafted by lists your characters here", bk ~= nil and crafters[1].arg1 == CRAFTER)
  CALL("window: crafted by Bank Keeper", bk and bk.func, nil, "Bank Keeper")
  CHECK("window: the entry is crafted by Bank Keeper now", robe.crafter == "Bank Keeper")
  robe.crafter = CRAFTER
  CALL("window: Send list to...", StandingOrdersProfessionalWindow.push:GetScript("OnClick"))
  CHECK("window: Send list to... asks who", POPUPS[#POPUPS].which == "SOP_PUSH_TO")
  local sentBefore = SENT_TO("WHISPER", "Cara Moonfield")
  CALL("window: send to a name", StaticPopupDialogs.SOP_PUSH_TO.OnAccept, { editBox = { GetText = function() return "Cara Moonfield" end } })
  RUNTIMERS()
  CHECK("window: list sent to that player", SENT_TO("WHISPER", "Cara Moonfield") > sentBefore)
  CALL("window: Clear list...", StandingOrdersProfessionalWindow.clear:GetScript("OnClick"))
  CHECK("window: Clear list... asks first, nothing gone yet", POPUPS[#POPUPS].which == "SOP_CLEAR_LIST" and #NS.Entries() > 0)
  local keep = {}
  for i, e in ipairs(StandingOrdersProfessionalDB.list) do keep[i] = e end
  CALL("window: Yes", StaticPopupDialogs.SOP_CLEAR_LIST.OnAccept)
  CHECK("window: list cleared", #NS.Entries() == 0)
  StandingOrdersProfessionalDB.list = keep

  -- Vendor materials: learned at a merchant; left out of open requests; a direct request asks for gold instead.
  local THREAD = 2320
  MERCHANT = { { THREAD, 10, 1, -1 }, { FELCLOTH, 5000, 1, 3 } }
  FIRE("MERCHANT_SHOW")
  CHECK("vendor: price learned for an unlimited trade good", StandingOrdersProfessionalDB.vendor[THREAD] == 10)
  CHECK("vendor: limited stock isn't a vendor material", StandingOrdersProfessionalDB.vendor[FELCLOTH] == nil)
  StandingOrdersProfessionalDB.list = {
    { realm = "PvP", faction = "Horde", recipeID = 18401, name = "Mooncloth", count = 1, crafter = CRAFTER, forName = "Dana Brook", added = 5,
      reagents = { { id = FELCLOTH, n = 2 }, { id = THREAD, n = 3 } } },
    { realm = "PvP", faction = "Horde", recipeID = 18560, name = "Mooncloth Robe", count = 1, crafter = CRAFTER, added = 6,
      reagents = { { id = MOONCLOTH, n = 5 }, { id = THREAD, n = 2 } } },
  }
  NS.Invalidate()
  local shared = NS.MyShareLists()[CRAFTER] or {}
  local function has(id, f) for _, it in ipairs(shared) do if it.id == id and it.f == f then return it end end end
  CHECK("vendor: open request leaves the thread out", has(MOONCLOTH, nil) and not has(THREAD, nil))
  CHECK("vendor: direct request asks for its gold value instead", has(FELCLOTH, "Dana Brook") and not has(THREAD, "Dana Brook") and has(0, "Dana Brook") and has(0, "Dana Brook").n == 30)
  StandingOrdersProfessionalDB.vendorAsk = { direct = true }
  NS.Invalidate()
  shared = NS.MyShareLists()[CRAFTER] or {}
  CHECK("vendor: ticked, the direct request asks for the thread", has(THREAD, "Dana Brook") and not has(0, "Dana Brook"))
  StandingOrdersProfessionalDB.vendorAsk = nil

  -- Alternates: with Mining, a recipe needing Copper Bar takes Copper Ore too; ore in the bags counts.
  StandingOrdersProfessionalDB.list = {}
  MINING, SHOWN_RECIPE = true, 2738
  StandingOrdersProfessionalCountBox:SetText("3")
  bag(10, 2770, 5)
  CALL("alts: add the axe", StandingOrdersProfessionalAddButton:GetScript("OnClick"), StandingOrdersProfessionalAddButton, "LeftButton")
  local axe = StandingOrdersProfessionalDB.list[1]
  CHECK("alts: the entry takes ore for its bars", axe and axe.alts and axe.alts[2840] and axe.alts[2840].id == 2770)
  CHECK("alts: 5 ore count toward the 12 bars", remaining(2840) == 7, remaining(2840))
  local s2 = NS.MyShareLists()[CRAFTER] or {}
  CHECK("alts: the shared list says ore is welcome", s2[1] and s2[1].id == 2840 and s2[1].o == true)
  axe.alts = nil -- as if added before alternates existed
  CALL("alts: login refresh", NS.RefreshAlternates)
  CHECK("alts: an older entry takes ore after the login refresh", axe.alts and axe.alts[2840] ~= nil)
  MINING = nil
  StandingOrdersProfessionalDB.list = {}
  return
end

-- The alt's scenarios: the crafter added 2 robes earlier (saved data) and has 1 Mooncloth, 2 Runecloth.
StandingOrdersProfessionalDB = {
  chars = { Forever = { [CRAFTER] = { faction = "Horde", bags = { [MOONCLOTH] = 1, [RUNECLOTH] = 2 } } } },
  list = { { realm = "Forever", faction = "Horde", recipeID = 18560, name = "Mooncloth Robe", count = 2, crafter = CRAFTER,
    reagents = { { id = MOONCLOTH, n = 4 }, { id = RUNECLOTH, n = 6 } },
    subs = { [MOONCLOTH] = { name = "Mooncloth", yield = 1, reagents = { { id = FELCLOTH, n = 2 } } } } } },
}
bag(1, FELCLOTH, 20); bag(2, RUNECLOTH, 4); bag(3, RUNECLOTH, 3); bag(4, 999, 1); bag(5, RUNECLOTH, 1, { isBound = true })
if SCENARIO == "custodian" then CUS_LEVELS[RUNECLOTH] = StandingOrdersCustodian.LEVELS.LOCK end
FIRE("ADDON_LOADED", "StandingOrders_Professional")
FIRE("PLAYER_LOGIN")
RUNTIMERS()
if SCENARIO == "upgrade" then
  CHECK("upgrade: an earlier dev install keeps basic, saved", StandingOrdersProfessionalDB.chatLog == "basic" and StandingOrdersProfessionalDB.chatLogUpgraded)
  StandingOrdersProfessionalDB.chatLog = nil
  FIRE("ADDON_LOADED", "StandingOrders_Professional")
  CHECK("upgrade: runs only once", StandingOrdersProfessionalDB.chatLog == nil and NS.ChatLevel() == "off")
  StandingOrdersProfessionalDB.chatLog = "verbose"
else
  CHECK("log: a release build with saved data stays off", NS.ChatLevel() == "off" and StandingOrdersProfessionalDB.chatLog == nil)
end
for _, e in ipairs(StandingOrdersProfessionalDB.journal or {}) do if not e.ok then CHECK("journal: " .. e.step, false, e.info) end end
CHECK("ruleset: saved data moved from the realm name to PvP", StandingOrdersProfessionalDB.chars.PvP[CRAFTER] ~= nil and StandingOrdersProfessionalDB.chars.Forever == nil and StandingOrdersProfessionalDB.list[1].realm == "PvP")
CHECK("journal: self-tests ran", journaled("smoke-selftest"))
CHECK("needs: Felcloth", remaining(FELCLOTH) == 14, remaining(FELCLOTH))
CHECK("tooltip: needed by the crafter", has(TOOLTIP(FELCLOTH), "Needed by " .. CRAFTER .. " for Mooncloth Robe: 14 of 14"), TOOLTIP(FELCLOTH)[1])
CHECK("tooltip: nothing on other items", #TOOLTIP(999) == 0)
if not OLD_FILES then
local state = LAGLENS.provider and LAGLENS.provider("api") or {}
CHECK("laglens: counts under our folder name", LAGLENS.addon == "StandingOrders_Professional" and (LAGLENS.counts.tooltip_pass or 0) > 0 and (LAGLENS.counts.needs_rebuild or 0) > 0, LAGLENS.addon)
CHECK("laglens: tooltip time reported", LAGLENS.ms >= 0 and LAGLENS.counts.tooltip_pass ~= nil)
CHECK("laglens: state is a small plain table", type(state.entries) == "number" and type(state.needsCached) == "boolean" and type(state.lettersOnTheWay) == "number", tostring(state.entries))
local was = CLOCK
CLOCK = 3000; NS.LagNeedsBuilt(40); CLOCK = 3050; NS.LagNeedsBuilt(30); CLOCK = 3070
local s70 = LAGLENS.provider("api")
CLOCK = 3071; NS.LagNeedsBuilt(1)
local s71 = LAGLENS.provider("api")
CLOCK = was
CHECK("laglens: slowest rebuild of the last 30 to 60 s", s70.worstNeedsMs == 30 and s70.worstNeedsAgo == 20 and s71.worstNeedsMs == 30 and s71.worstNeedsAgo == 21, tostring(s70.worstNeedsMs) .. " " .. tostring(s70.worstNeedsAgo))
else
CHECK("reload without the new file: no LagLens reports, no errors", LAGLENS.provider == nil and next(LAGLENS.counts) == nil)
end
ContainerFrame1:UpdateItems()
CHECK("marks: Felcloth slot marked", MARKED(1))
CHECK("marks: unneeded and soulbound slots not", not MARKED(4) and not MARKED(5))
StandingOrdersProfessionalDB.bagMarks, StandingOrdersProfessionalDB.tooltips = false, false
NS.RefreshMarks()
CHECK("settings: marks and tooltip lines can be turned off", not MARKED(1) and #TOOLTIP(FELCLOTH) == 0)
StandingOrdersProfessionalDB.bagMarks, StandingOrdersProfessionalDB.tooltips = nil, nil
NS.RefreshMarks()

FIRE("MAIL_SHOW")
CHECK("mail: button shown", StandingOrdersProfessionalMailButton:IsShown())
CHECK("mail: nothing sent before the click", #SENT == 0)
-- Three ways to send one letter: the button (alt, fail), /sop mail (mechanic), the keybinding's call (custodian).
if SCENARIO == "mechanic" then CALL("mail: /sop mail", SLASH, "mail")
elseif SCENARIO == "custodian" then CALL("mail: keybinding", StandingOrdersProfessional.MailNext, StandingOrdersProfessional)
else CALL("mail: click", StandingOrdersProfessionalMailButton:GetScript("OnClick")) end
CALL("mail: a second /sop mail sends nothing more", SLASH, "mail")
RUNTIMERS()
CHECK("mail: still one letter", #SENT == 1, #SENT)
RUNTIMERS()
CHECK("mail: one letter per click", #SENT == 1, #SENT)
local l = SENT[1]
CHECK("mail: to the crafter's full name", l and l.to == CRAFTER, l and l.to)
CHECK("mail: exactly 14 Felcloth (split)", l and l.items[FELCLOTH] == 14, l and l.items[FELCLOTH])
if SCENARIO == "custodian" then
  CHECK("custodian: Locked Runecloth stays", l and l.items[RUNECLOTH] == nil)
else
  CHECK("mail: all 7 unbound Runecloth", l and l.items[RUNECLOTH] == 7, l and l.items[RUNECLOTH])
end

if SCENARIO == "fail" then
  CHECK("fail: error shown", CHAT_HAS("didn't go through"))
  CHECK("fail: nothing counted as sent", remaining(FELCLOTH) == 14, remaining(FELCLOTH))
  return
end
CHECK("countdown: Felcloth covered", remaining(FELCLOTH) == 0, remaining(FELCLOTH))
CHECK("countdown: tooltip gone", not has(TOOLTIP(FELCLOTH), "Needed by"))
CHECK("countdown: Felcloth left in bags", BAGS[0][1] and BAGS[0][1].stackCount == 6)
CHECK("journal: acc-mail-sent", journaled("acc-mail-sent"))
if SCENARIO ~= "custodian" then
  CHECK("mail: button hides when nothing is left", not StandingOrdersProfessionalMailButton:IsShown())
  CHECK("countdown: Runecloth 3 still needed", remaining(RUNECLOTH) == 3, remaining(RUNECLOTH))
end
CHECK("api: GetMailNeeds", type(StandingOrdersProfessional:GetMailNeeds()) == "table")
if SCENARIO == "mechanic" then
  CHECK("mechanic: registered", MECH.registered.StandingOrders_Professional ~= nil)
  CHECK("mechanic: tests", MECH.registered.StandingOrders_Professional and #MECH.registered.StandingOrders_Professional.tests.getAll() == 11)
  local guard = NS.SelfTest.Run("demoguard")
  CHECK("demo: the guard refuses every action", guard.passed, guard.message)
  CHECK("demo: off again after the self-test", not NS.demo)
end

-- Lists shared by guild members and friends (the alt scenario).
if SCENARIO == "alt" then
  local Sync = NS.Sync
  local GUILDIE, FRIEND = "Cara Moonfield", "Dana Brook"
  IN_GUILD, GUILD, FRIENDS = true, { GUILDIE }, { { FRIEND, true } }
  local function push(owner, faction, ruleset, crafter, channel, sender, n)
    for _, m in ipairs(Sync.Encode(owner, 900, faction, ruleset, { [crafter] = { { id = FELCLOTH, n = n or 5, r = 18560, a = 800 } } })) do
      FIRE("CHAT_MSG_ADDON", "SOProf", m, channel, sender)
    end
  end
  push("zz9", "Horde", "PvP", GUILDIE, "GUILD", GUILDIE)
  CHECK("shared: ignored until 'use' is on", next(NS.RemoteNeeds()) == nil)
  CALL("/sop share while sharing is off", SLASH, "share")
  CHECK("share: says nothing was sent while off", CHAT_HAS("Sharing is off, so nothing was sent"))
  CALL("/sop sharing use on", SLASH, "sharing use on")
  RUNTIMERS()
  CHECK("shared: asking the guild for lists", SENT_TO("GUILD", nil, "Q") == 1)
  push("zz9", "Horde", "PvP", GUILDIE, "GUILD", GUILDIE)
  CHECK("shared: a guild member's list is used", NS.RemoteNeeds()[GUILDIE] and NS.RemoteNeeds()[GUILDIE][FELCLOTH].n == 5)
  CHECK("shared: on the tooltip", has(TOOLTIP(FELCLOTH), "Needed by " .. GUILDIE .. " %(shared%) for Mooncloth Robe: 5"), TOOLTIP(FELCLOTH)[1])
  push("aa1", "Alliance", "PvP", "Other Faction", "GUILD", GUILDIE)
  push("bb2", "Horde", "PvE", "Other Ruleset", "GUILD", GUILDIE)
  CHECK("shared: other factions and rulesets are left out", not NS.RemoteNeeds()["Other Faction"] and not NS.RemoteNeeds()["Other Ruleset"])
  push("cc3", "Horde", "PvP", "Evil Person", "WHISPER", "Evil Person")
  CHECK("shared: a stranger's whisper is ignored", not NS.RemoteNeeds()["Evil Person"])
  push("dd4", "Horde", "PvP", FRIEND, "WHISPER", FRIEND)
  CHECK("shared: a friend's silent push is kept", NS.RemoteNeeds()[FRIEND] ~= nil)
  FIRE("CHAT_MSG_ADDON", "SOProf", "P^zz9^901^1^|cffff0000Evil|r^14256:5:0", "GUILD", GUILDIE)
  CHECK("shared: escape codes in a name are refused", NS.ShareStats.refused >= 1)
  CHECK("journal: acc-share-received", journaled("acc-share-received"))

  -- Trading with the guild member: Fill trade puts exactly what they need in; we never accept.
  CALL("trade: /sop trade with no trade open", SLASH, "trade")
  CHECK("trade: says to open a trade first", CHAT_HAS("Open a trade with the crafter first"))
  TRADE_PARTNER = { "Cara", "Moonfield" }
  FIRE("TRADE_SHOW")
  CHECK("trade: Fill trade shown for a crafter who needs something", StandingOrdersProfessionalTradeButton and StandingOrdersProfessionalTradeButton:IsShown())
  CALL("trade: click Fill trade", StandingOrdersProfessionalTradeButton:GetScript("OnClick"))
  -- 6 Felcloth in the bags: the friend (a higher group) has 5 set aside, so the guild member gets the last 1.
  CHECK("trade: what's left after higher priorities, 1 Felcloth", TRADE_SLOTS[1] and TRADE_SLOTS[1].id == FELCLOTH and TRADE_SLOTS[1].count == 1, TRADE_SLOTS[1] and TRADE_SLOTS[1].count)
  CHECK("trade: never accepted for you", ACCEPTED == 0)
  FIRE("TRADE_PLAYER_ITEM_CHANGED")
  CHECK("trade: button hides once filled", not StandingOrdersProfessionalTradeButton:IsShown())
  FIRE("TRADE_ACCEPT_UPDATE", 1, 1)
  FIRE("TRADE_CLOSED")
  FIRE("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE)
  CHECK("trade: their shared list counts down", NS.RemoteNeeds()[GUILDIE] and NS.RemoteNeeds()[GUILDIE][FELCLOTH].n == 4)
  CHECK("journal: acc-trade-fill", journaled("acc-trade-fill"))
  TRADE_PARTNER, TRADE_SLOTS = { "Some", "Stranger" }, {}
  FIRE("TRADE_SHOW")
  CHECK("trade: no button for someone who needs nothing", not StandingOrdersProfessionalTradeButton:IsShown())
  FIRE("TRADE_CLOSED")

  -- The mailbox for a friend's crafter: Fill letter attaches and fills in, but never sends.
  bag(6, FELCLOTH, 10)
  FIRE("MAIL_CLOSED"); FIRE("MAIL_SHOW")
  local before = #SENT
  CHECK("fill: button shown for the friend's crafter", StandingOrdersProfessionalFillButton:IsShown())
  CALL("fill: click Fill letter", StandingOrdersProfessionalFillButton:GetScript("OnClick"))
  CHECK("fill: nothing sent by the addon", #SENT == before)
  CHECK("fill: addressed to the friend's crafter", SendMailNameEditBox:GetText() == FRIEND)
  local _, id, _, count = GetSendMailItem(1)
  CHECK("fill: exactly 5 Felcloth attached", id == FELCLOTH and count == 5, count)
  CALL("fill: you click Send", SendMail, FRIEND, SendMailSubjectEditBox:GetText(), "")
  RUNTIMERS()
  CHECK("fill: their list counts down once sent", not (NS.RemoteNeeds()[FRIEND] and NS.RemoteNeeds()[FRIEND][FELCLOTH]))
  CHECK("fill: then the guild member, next in priority", StandingOrdersProfessionalFillButton:IsShown() and StandingOrdersProfessionalFillButton:GetText():find("to Cara", 1, true))
  CALL("fill: click again", StandingOrdersProfessionalFillButton:GetScript("OnClick"))
  CALL("fill: you click Send", SendMail, GUILDIE, SendMailSubjectEditBox:GetText(), "")
  RUNTIMERS()
  CHECK("fill: button hides with nothing left", not StandingOrdersProfessionalFillButton:IsShown())
  CHECK("journal: acc-mail-fill", journaled("acc-mail-fill"))
  CALL("fill: /sop fill with nothing to fill", SLASH, "fill")
  CHECK("fill: says so", CHAT_HAS("Nothing here that a guild member's or friend's list still needs"))

  -- Standing Orders: Mail takes over the mail buttons and sends with our subject: we still count it.
  bag(7, RUNECLOTH, 5)
  CALL("handoff: HandOffMail", StandingOrdersProfessional.HandOffMail, StandingOrdersProfessional, "Standing Orders: Mail")
  FIRE("MAIL_CLOSED"); FIRE("MAIL_SHOW")
  CHECK("handoff: our mail buttons stay hidden", not StandingOrdersProfessionalMailButton:IsShown() and not StandingOrdersProfessionalFillButton:IsShown())
  local wantRune = 0
  for _, n in ipairs(StandingOrdersProfessional:GetMailNeeds()) do if n.to == CRAFTER and n.id == RUNECLOTH then wantRune = n.count end end
  CHECK("handoff: GetMailNeeds says 3 Runecloth to the crafter", wantRune == 3, wantRune)
  CHECK("handoff: GetSharedMailNeeds is a list", type(StandingOrdersProfessional:GetSharedMailNeeds()) == "table")
  local subject = StandingOrdersProfessional:LetterSubject()
  C_Container.SplitContainerItem(0, 7, 3); ClickSendMailItemButton(1)
  CALL("handoff: the other addon sends", SendMail, CRAFTER, subject, "")
  RUNTIMERS()
  CHECK("handoff: its letter counts as on the way", remaining(RUNECLOTH) == 0, remaining(RUNECLOTH))
  CHECK("journal: acc-mail-external", journaled("acc-mail-external"))

  -- Priority: a direct request to us beats a guild member's, which beats an 'other'; our bags go in that order.
  GUILD = { GUILDIE, { "Gwen Leader", "Guild Master", 0 } }
  FIRE("MAIL_CLOSED")
  bag(8, FELCLOTH, 6)
  for k in pairs(StandingOrdersProfessionalDB.remote) do StandingOrdersProfessionalDB.remote[k] = nil end
  local function list(owner, crafter, n, a, f)
    for _, m in ipairs(Sync.Encode(owner, 950 + a, "Horde", "PvP", { [crafter] = { { id = FELCLOTH, n = n, r = 18560, a = a, f = f } } })) do
      FIRE("CHAT_MSG_ADDON", "SOProf", m, "GUILD", GUILDIE)
    end
  end
  list("g1", GUILDIE, 4, 10)
  list("g2", "Gwen Leader", 4, 20)
  list("g3", "Ivy Guildie", 4, 30, "Bank Keeper")
  local h = NS.HelpList()
  local order = {}
  for i, r in ipairs(h.list) do order[i] = r.group end
  CHECK("priority: direct, then guild leader, then guild", order[1] == "direct" and order[2] == "guild_leader" and order[3] == "guild", table.concat(order, " "))
  CHECK("priority: bags go down the list", h.list[1].cover == "full" and h.list[2].cover == "part" and h.list[3].cover == "none",
    (h.list[1].cover or "?") .. " " .. (h.list[2].cover or "?") .. " " .. (h.list[3].cover or "?"))
  CALL("/sop requests", SLASH, "requests")
  CHECK("priority: /sop requests lists them in order", CHAT_HAS("1%. %[Direct requests to you%] Ivy Guildie"))
  CALL("/sop requests accept 1 off", SLASH, "requests accept 1 off")
  h = NS.HelpList()
  CHECK("priority: a rejected request gets nothing", h.list[1].cover == "rejected" and h.list[2].cover == "full")
  CALL("/sop requests move 3 1", SLASH, "requests move 3 1")
  CHECK("priority: moved to the top", NS.HelpList().list[1].crafter == GUILDIE)
  CALL("/sop requests reset", SLASH, "requests reset")
  CHECK("priority: reset puts the groups back", NS.HelpList().list[1].group == "direct")
  -- Guild leaders are the ranks you pick (guild master and officer by default); a rank you opt in counts too.
  GUILD[#GUILD + 1] = { "Hal Crafter", "Crafter", 2 }
  list("g4", "Hal Crafter", 1, 40)
  local function groupOf(name) for _, r in ipairs(NS.HelpList().list) do if r.crafter == name then return r.group end end end
  CHECK("ranks: a Crafter is just guild at first", groupOf("Hal Crafter") == "guild", groupOf("Hal Crafter"))
  CALL("/sop ranks 3 on", SLASH, "ranks 3 on")
  CHECK("ranks: opted in, a Crafter counts as a guild leader", groupOf("Hal Crafter") == "guild_leader", groupOf("Hal Crafter"))
  CHECK("ranks: /sop ranks lists them", CHAT_HAS("%[x%] 3%. Crafter"))
  -- An 'Officer Alt' rank is inserted above Crafter: alarm, then follow the names.
  table.insert(RANKS, 3, "Officer Alt")
  FIRE("GUILD_RANKS_UPDATE")
  CHECK("ranks: alarm in chat and a popup", CHAT_HAS("Your guild's ranks changed") and POPUPS[#POPUPS].which == "SOP_RANKS_CHANGED")
  CHECK("ranks: says what moved", CHAT_HAS("\"Crafter\" was rank 3 and is rank 4 now"))
  local popups = #POPUPS
  FIRE("GUILD_RANKS_UPDATE")
  CHECK("ranks: not raised twice in a session", #POPUPS == popups)
  CALL("ranks: Follow the names", StaticPopupDialogs.SOP_RANKS_CHANGED.OnAccept)
  CHECK("ranks: Crafter is ticked at its new position", NS.IsLeaderRank(3) and not NS.IsLeaderRank(2))
  CHECK("journal: acc-ranks-alarm", journaled("acc-ranks-alarm"))
  CALL("/sop requests accept 1 default", SLASH, "requests accept 1 default")
  CALL("/sop window others", SLASH, "window others")
  local rows = NS.WindowRows()
  CHECK("window: Others tab, the direct request first with its badge", NS.WindowTab() == "others" and rows[1].title:GetText():find("Direct", 1, true) ~= nil, rows[1].title:GetText())
  CHECK("window: help counts are what you'd send of what's needed", rows[1].mats:GetText():find("of", 1, true) ~= nil)
  CHECK("window: the checklist ticks accepted requests", rows[1].check:IsShown() and rows[1].check:GetChecked())
  rows[1].check:SetChecked(false)
  CALL("window: untick the first", rows[1].check:GetScript("OnClick"), rows[1].check)
  CHECK("window: unticked is rejected", NS.HelpList().list[1].cover == "rejected")
  table.insert(StandingOrdersProfessionalDB.list, { realm = "PvP", faction = "Horde", recipeID = 18401, name = "Mooncloth", count = 50, crafter = CRAFTER,
    reagents = { { id = FELCLOTH, n = 2 } } })
  NS.Invalidate()
  StandingOrdersProfessionalDB.list[#StandingOrdersProfessionalDB.list].reagents[2] = { id = 2320, n = 1 }
  NS.Invalidate()
  local function ownHas(id) for _, r in ipairs(NS.HelpList().list) do if r.own and r.items[id] then return true end end end
  CHECK("vendor: your alts are asked for vendor items by default", ownHas(2320))
  -- Your alt's request takes ore for bars: you send bars first, then ore.
  table.insert(StandingOrdersProfessionalDB.list, { realm = "PvP", faction = "Horde", recipeID = 2738, name = "Copper Axe", count = 3, crafter = CRAFTER, added = 7,
    reagents = { { id = 2840, n = 4 } }, alts = { [2840] = { id = 2770, ratio = 1 } } })
  bag(11, 2840, 4); bag(12, 2770, 20)
  NS.Invalidate()
  local send = NS.AllocFor(CRAFTER) or {}
  CHECK("alts: bars first, then ore for the rest", send[2840] == 4 and send[2770] == 8, tostring(send[2840]) .. " / " .. tostring(send[2770]))
  CHECK("alts: an ore holder sees the request on the ore's tooltip", has(TOOLTIP(2770), "as Copper Bar"), TOOLTIP(2770)[1])
  table.remove(StandingOrdersProfessionalDB.list)
  BAGS[0][11], BAGS[0][12] = nil, nil
  NS.Invalidate()
  StandingOrdersProfessionalDB.vendorAsk = { self = false }
  NS.Invalidate()
  CHECK("vendor: switched off, your alts aren't", not ownHas(2320) and #TOOLTIP(2320) == 0)
  StandingOrdersProfessionalDB.vendorAsk = nil
  NS.Invalidate()
  CALL("/sop window alts", SLASH, "window alts")
  CHECK("window: Alts tab shows your other characters' requests, with the Alt badge", rows[1]:IsShown() and rows[1].title:GetText():find("Alt", 1, true) ~= nil and rows[1].title:GetText():find(CRAFTER, 1, true) ~= nil, rows[1].title:GetText())
  StandingOrdersProfessionalDB.splitOthers = true
  CALL("/sop window friends", SLASH, "window friends")
  local friendsTab = {}
  for _, r in ipairs(rows) do if r:IsShown() then friendsTab[#friendsTab + 1] = r.title:GetText() end end
  CHECK("window: split, the Friends tab has the direct request from outside the guild", friendsTab[1] and friendsTab[1]:find("Ivy Guildie", 1, true) ~= nil, table.concat(friendsTab, " / "))
  CALL("/sop window guild", SLASH, "window guild")
  CHECK("window: split, the Guild tab has guild members", rows[1].title:GetText():find("Guild", 1, true) ~= nil, rows[1].title:GetText())
  StandingOrdersProfessionalDB.splitOthers = nil
  CALL("/sop window", SLASH, "window")
  CHECK("window: unsplit again, back to Others", NS.WindowTab() == "others")
end

-- The demo tour (on the alt, which runs to the end): made-up lists in the real frames, every step, and the real saved data untouched.
if SCENARIO == "alt" then
  local function dump(t, seen)
    if type(t) ~= "table" then return tostring(t) end
    local keys = {}
    for k in pairs(t) do if k ~= "journal" then keys[#keys + 1] = tostring(k) end end
    table.sort(keys)
    local out = {}
    for _, k in ipairs(keys) do
      local v = t[k]; if v == nil then v = t[tonumber(k)] end
      out[#out + 1] = k .. "=" .. dump(v)
    end
    return "{" .. table.concat(out, ",") .. "}"
  end
  local realDB = StandingOrdersProfessionalDB
  local before = dump(realDB)
  local itemTip = false -- the demo never puts a real item in a tooltip: other addons would add real data
  for _, k in ipairs({ "SetItemByID", "SetHyperlink", "SetBagItem" }) do rawset(GameTooltip, k, function() itemTip = true end) end
  CALL("/sop demo", SLASH, "demo")
  CHECK("demo: on, with made-up data in place of the saved data", NS.demo and NS.db ~= realDB)
  CHECK("demo: the window says DEMO", StandingOrdersProfessionalWindow.TitleText:GetText():find("DEMO", 1, true) ~= nil)
  CHECK("demo: the tour panel shows step 1", StandingOrdersProfessionalTour:IsShown() and NS.Demo.Step() == 1)
  CHECK("demo: the panel holds the step's lines and count", StandingOrdersProfessionalTour.body:GetText():find("requests window", 1, true) ~= nil and StandingOrdersProfessionalTour.count:GetText() == "1/9")
  CHECK("demo: Your requests shows the made-up list", NS.WindowRows()[1].title:GetText():find("Runecloth Bag", 1, true) ~= nil, NS.WindowRows()[1].title:GetText())
  CHECK("demo: the direct request is ready to craft", NS.WindowRows()[2].title:GetText():find("Ready to craft", 1, true) ~= nil, NS.WindowRows()[2].title:GetText())
  CHECK("demo: a needed material's tooltip says DEMO", has(TOOLTIP(14256), "DEMO") and has(TOOLTIP(14256), "Demo Tailor"), table.concat(TOOLTIP(14256), " / "))
  CHECK("demo: no mail needs for Standing Orders: Mail", #StandingOrdersProfessional:GetMailNeeds() == 0)
  local alloc = NS.AllocFor("Sample Smith") or {}
  CHECK("demo: your made-up bags cover Sample Smith's ore", alloc[10620] == 10, tostring(alloc[10620]))
  CHECK("demo: guild and friends' lists show", #NS.SharedRequests() == 3, #NS.SharedRequests())
  for i = 2, #NS.Demo.STEPS do CALL("demo: Next to step " .. i, SLASH, "demo next") end
  CHECK("demo: reached the last step", NS.Demo.Step() == #NS.Demo.STEPS)
  CHECK("demo: no step put a real item in a tooltip", not itemTip)
  CALL("/sop demo back", SLASH, "demo back")
  CHECK("demo: Back goes one step back", NS.Demo.Step() == #NS.Demo.STEPS - 1)
  -- Things a player might do in the demo: all in memory.
  CALL("/sop count 1 7", SLASH, "count 1 7")
  NS.db.tooltips = false
  CALL("/sop log verbose", SLASH, "log verbose")
  CALL("/sop share", SLASH, "share")
  CHECK("demo: Share now is refused", CHAT_HAS("Not in the demo"))
  FIRE("BAG_UPDATE_DELAYED")
  CALL("/sop demo off", SLASH, "demo off")
  CHECK("demo: off, the saved data is back", not NS.demo and NS.db == realDB and StandingOrdersProfessionalDB == realDB)
  CHECK("demo: nothing in the saved data changed", dump(realDB) == before)
  CHECK("demo: the window title is plain again", StandingOrdersProfessionalWindow.TitleText:GetText():find("DEMO", 1, true) == nil)
  CALL("/sop demo direct", SLASH, "demo direct")
  CHECK("demo: a scenario's name jumps to its step", NS.demo and NS.Demo.STEPS[NS.Demo.Step()].key == "direct")
  CALL("/sop demo advanced", SLASH, "demo advanced")
  CHECK("demo: the advanced scenario shows advanced options in the demo copy", NS.demo and NS.db.advanced == true and not realDB.advanced)
  FIRE("MAIL_SHOW")
  CHECK("demo: opening a mailbox ends it", not NS.demo and NS.db == realDB)
  FIRE("MAIL_CLOSED")
  CHECK("demo: still unchanged after the mailbox", dump(realDB) == before)
end

-- Screenshot mode (dev builds only): hides the DEMO marker and the tour panel.
if SCENARIO == "alt" then
  CALL("/sop demo", SLASH, "demo")
  CALL("/sop demo shots", SLASH, "demo shots")
  CHECK("demo shots: no DEMO marker in the title", NS.demo and StandingOrdersProfessionalWindow.TitleText:GetText():find("DEMO", 1, true) == nil)
  CHECK("demo shots: tour panel hidden", not StandingOrdersProfessionalTour:IsShown())
  CALL("/sop demo off", SLASH, "demo off")
  CHECK("demo shots: off with the demo", not NS.demoShots)
end

-- Welcome and What's new popups (once per version; the tour button starts the demo).
if SCENARIO == "alt" then
  local db = StandingOrdersProfessionalDB
  db.lastSeenVersion = "1.0.0"
  NS.freshInstall = false
  CALL("whatsnew: login check", NS.MaybeWhatsNew)
  CHECK("whatsnew: shown after the upgrade", StandingOrdersProfessionalWhatsNew:IsShown() and StandingOrdersProfessionalWhatsNew.heading:GetText() == "What's new")
  CHECK("whatsnew: lists 1.1.0", StandingOrdersProfessionalWhatsNew.body:GetText():find("1.1.0", 1, true) ~= nil)
  CALL("whatsnew: Take the tour", StandingOrdersProfessionalWhatsNew.tour:GetScript("OnClick"))
  CHECK("whatsnew: the tour starts at step 1, popup closed", NS.demo and NS.Demo.Step() == 1 and not StandingOrdersProfessionalWhatsNew:IsShown())
  CHECK("whatsnew: closing saved lastSeenVersion in the real data", db.lastSeenVersion == NS.RunningVersion())
  CALL("/sop demo off", SLASH, "demo off")
  CALL("whatsnew: next login", NS.MaybeWhatsNew)
  CHECK("whatsnew: once per version", not StandingOrdersProfessionalWhatsNew:IsShown())
  NS.freshInstall, db.lastSeenVersion = true, nil
  CALL("whatsnew: fresh install", NS.MaybeWhatsNew)
  CHECK("whatsnew: Welcome on a fresh install", StandingOrdersProfessionalWhatsNew.heading:GetText():find("Welcome", 1, true) ~= nil)
  CALL("whatsnew: Close", StandingOrdersProfessionalWhatsNew.close:GetScript("OnClick"))
  CHECK("whatsnew: closed, seen", not StandingOrdersProfessionalWhatsNew:IsShown() and db.lastSeenVersion == NS.RunningVersion())
  NS.freshInstall = false
  CALL("/sop whatsnew", SLASH, "whatsnew")
  CHECK("whatsnew: /sop whatsnew shows it again", StandingOrdersProfessionalWhatsNew:IsShown())
  local t = NS.SelfTest.Run("whatsnew")
  CHECK("whatsnew: self-test", t.passed, t.message)
end

-- An item the client hasn't cached: its id until the name arrives, then a redraw with the name.
if SCENARIO == "crafter" then
  local before = ITEM_REQUESTS or 0
  CHECK("item names: an uncached item falls back to its id", NS.ItemName(77777) == "item 77777", NS.ItemName(77777))
  CHECK("item names: its data is requested once", (ITEM_REQUESTS or 0) == before + 1, tostring(ITEM_REQUESTS))
  ITEMS[77777] = "Test Cloth"
  FIRE("GET_ITEM_INFO_RECEIVED", 77777, true)
  CHECK("item names: the arrival clears the wait", NS.itemWait[77777] == nil)
  RUNTIMERS()
  CHECK("item names: the name shows once it arrives", NS.ItemName(77777) == "Test Cloth")
end

-- A material in the reagent bag (bag 5) can be mailed too.
if SCENARIO == "crafter" then
  BAGS[5] = { [1] = { itemID = 77778, stackCount = 3 } }
  local found = 0
  for _, s in ipairs(NS.Stacks({ [77778] = true })) do if s.bag == 5 then found = found + s.count end end
  CHECK("reagent bag: its stacks can be sent", found == 3, tostring(found))
  BAGS[5] = nil
end
