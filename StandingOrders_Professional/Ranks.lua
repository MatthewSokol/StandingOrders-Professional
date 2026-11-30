-- Guild leaders: the guild ranks whose requests come in the "Guild leaders" group (Core/Requests). The guild
-- master and the officer rank by default; any rank can be opted in, per guild. Each pick keeps the rank's
-- name next to its position, so when the guild's ranks move (an "Officer Alt" rank inserted above
-- "Crafter") an alarm asks you to check: follow the names, or pick again (Core/Ranks).

local _, ns = ...
local Ranks = ns.Ranks
local alarmed = {} -- signatures already raised this session

-- The guild's ranks now: { [rankIndex] = name } (0 is the guild master) and how many.
local function Current()
  local out, n = {}, (GuildControlGetNumRanks and GuildControlGetNumRanks()) or 0
  for i = 1, n do out[i - 1] = GuildControlGetRankName(i) end
  return out, n
end

local function GuildKey()
  local g = GetGuildInfo and GetGuildInfo("player")
  if not g then return nil end
  local _, realm = ns.Me()
  return tostring(realm) .. "|" .. g
end

-- This guild's picks, made from the default the first time the guild's ranks are known.
local function Picks()
  local key = GuildKey()
  if not (key and ns.db) then return nil end
  ns.db.ranks = ns.db.ranks or {}
  if not ns.db.ranks[key] then
    local cur, n = Current()
    if n == 0 then return nil end
    ns.db.ranks[key] = Ranks.Default(cur)
  end
  return ns.db.ranks[key]
end
ns.LeaderRanks = Picks

-- Whether a roster rank counts as a guild leader. Before the ranks are known: the guild master and officers.
function ns.IsLeaderRank(rankIndex)
  if rankIndex == nil then return false end
  local p = Picks()
  if p then return p[rankIndex] ~= nil end
  return rankIndex <= 1
end

function ns.SetLeaderRank(rankIndex, on)
  local p = Picks()
  if not p then return false end
  local cur = Current()
  p[rankIndex] = on and cur[rankIndex] or nil
  ns.Invalidate()
  return true
end

local function FollowNames()
  local key, cur = GuildKey(), Current()
  if not key then return end
  ns.db.ranks[key] = Ranks.Follow(ns.db.ranks[key], cur)
  ns.Invalidate()
  ns.Print("Guild leader ranks follow their names again: %s.", ns.LeaderRankNames())
end
ns.FollowRankNames = FollowNames

function ns.LeaderRankNames()
  local p, names = Picks() or {}, {}
  local idx = {}
  for i in pairs(p) do idx[#idx + 1] = i end
  table.sort(idx)
  for _, i in ipairs(idx) do names[#names + 1] = ("%s (rank %d)"):format(p[i], i + 1) end
  return #names > 0 and table.concat(names, ", ") or "none"
end

StaticPopupDialogs.SOP_RANKS_CHANGED = {
  text = "Standing Orders: Professional\n\nYour guild's ranks changed:\n%s\n\nThe ranks you count as guild leaders may be the wrong ones now.",
  button1 = "Follow the names",
  button2 = "Later",
  button3 = "Open settings",
  OnAccept = function() FollowNames() end,
  OnAlt = function() ns.OpenSettings() end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  showAlert = true,
  preferredIndex = 3,
}

-- The alarm: once a session per change, a warning in chat and a popup that asks what to do.
function ns.CheckRanks()
  local p = Picks()
  local cur, n = Current()
  if not p or n == 0 then return end
  local changes = Ranks.Changes(p, cur)
  if #changes == 0 then return end
  local sig = Ranks.Signature(changes)
  if alarmed[sig] then return end
  alarmed[sig] = true
  local lines = {}
  for _, c in ipairs(changes) do lines[#lines + 1] = Ranks.Describe(c) end
  ns.Err("Your guild's ranks changed (%s): check which ranks count as guild leaders (/sop ranks).", table.concat(lines, "; "))
  StaticPopup_Show("SOP_RANKS_CHANGED", table.concat(lines, "\n"))
  ns.Journal("acc-ranks-alarm", true, #changes .. " change(s)")
end

---------------------------------------------------------------------------------------------------
-- Settings and commands

ns.AddSettings(function(B)
  B.Header("Guild leaders")
  B.Note("Requests from these ranks of your guild come in the Guild leaders group. You're warned if the guild's ranks move.", { advanced = true })
  B.Multi("StandingOrdersProfessionalRanksDropDown", "Ranks that count", 200,
    function()
      local cur, n = Current()
      local out = {}
      for i = 0, n - 1 do
        out[#out + 1] = { value = i, text = ("%d. %s"):format(i + 1, cur[i] or "?"), tip = "Count this rank's members as guild leaders." }
      end
      return out
    end,
    function(i) return ns.IsLeaderRank(i) end,
    function(i, on) ns.SetLeaderRank(i, on) end,
    function() return IsInGuild and IsInGuild() and ns.LeaderRankNames() or "Not in a guild" end,
    { advanced = true })
end)

ns.COMMANDS.ranks = function(rest)
  local n, word = rest:lower():match("^(%d+)%s+(%S+)$")
  if rest:lower() == "follow" then return FollowNames() end
  if n then
    if not ns.SetLeaderRank(tonumber(n) - 1, word == "on") then return ns.Err("You're not in a guild, or its ranks aren't known yet.") end
  elseif rest ~= "" then
    return ns.Err("/sop ranks, /sop ranks <n> on||off, /sop ranks follow")
  end
  local cur, count = Current()
  if count == 0 then return ns.Print("Not in a guild, or its ranks aren't known yet.") end
  ns.Print("Guild ranks (ticked count as guild leaders):")
  for i = 0, count - 1 do print(("  %s %d. %s"):format(ns.IsLeaderRank(i) and "[x]" or "[ ]", i + 1, cur[i] or "?")) end
  print("  /sop ranks <n> on||off, /sop ranks follow (after the guild's ranks moved)")
end
ns.HELP[#ns.HELP + 1] = "/sop ranks - which guild ranks count as guild leaders"

table.insert(ns.LOGIN, function() C_Timer.After(10, ns.CheckRanks) end)
local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "GUILD_RANKS_UPDATE")
f:SetScript("OnEvent", function() ns.CheckRanks() end)
