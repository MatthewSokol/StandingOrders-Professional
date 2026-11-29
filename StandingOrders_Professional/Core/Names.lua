-- Core/Names: character-name logic with no WoW API calls (tested offline in Tests/Core/names_spec.lua; copied from Standing Orders: Mail).
-- WoW Forever names have a surname ("Bob Smith"), and mail needs the full name.

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Names = {}
ns.Names = Names

function Names.Trim(s) return (s or ""):match("^%s*(.-)%s*$") end

-- Trims, squeezes spaces and capitalizes an ASCII first letter: "bob  smith" -> "Bob smith".
-- Mail recipients aren't case sensitive, so the rest is left as typed. nil for an empty name.
function Names.Clean(s)
  s = Names.Trim(s):gsub("%s+", " ")
  if s == "" then return nil end
  return s:sub(1, 1):upper() .. s:sub(2)
end

-- "Argent Dawn" and "ArgentDawn" are the same realm.
function Names.SquashRealm(r) return ((r or ""):gsub("[%s%-']", "")):lower() end

-- The full name and first name from UnitName's two results. On Forever (surnames) the second result
-- is the surname; elsewhere it's the realm and is ignored. Some clients already include the surname.
function Names.Full(name, second, surnames)
  if surnames and type(second) == "string" and second ~= "" and not name:find(second, 1, true) then
    return name .. " " .. second, name
  end
  return name, name
end

-- The record when `name` ("Name", "Name Surname", either with "-Realm") is one of your characters,
-- plus its realm key and stored name. Case-insensitive.
function Names.Find(chars, realm, name)
  name = Names.Clean(name)
  if not (name and chars) then return nil end
  local base, other = name:match("^(.-)%-([^%-]+)$")
  base = base or name
  local key = realm
  if other and Names.SquashRealm(other) ~= Names.SquashRealm(realm) then
    key = nil
    for r in pairs(chars) do
      if Names.SquashRealm(r) == Names.SquashRealm(other) then key = r end
    end
  end
  local list = key and chars[key]
  if not list then return nil end
  for n, rec in pairs(list) do
    if n:lower() == base:lower() then return rec, key, n end
  end
end

-- Forever has rulesets, not realms: characters group by ruleset ("PvE", "PvP", "RP-PvE", "RP-PvP",
-- "Hardcore") and faction, and only those can mail or trade each other. Its realm names, when it gives one,
-- are internal server names that end with the ruleset and differ between characters of one ruleset. The
-- ruleset such a name ends with, or nil. (Same rules as Standing Orders: Mail.)
Names.RULESETS = { PvE = true, PvP = true, ["RP-PvE"] = true, ["RP-PvP"] = true, Hardcore = true }
function Names.RulesetOf(realmName)
  local s = Names.SquashRealm(realmName)
  if s == "" then return nil end
  if s:find("hardcore", 1, true) then return "Hardcore" end
  if s:sub(-5) == "rppvp" then return "RP-PvP" end
  if s:sub(-3) == "pvp" then return "PvP" end
  if s:sub(-5) == "rppve" or s:sub(-2) == "rp" then return "RP-PvE" end
  if s:sub(-3) == "pve" or s:sub(-6) == "normal" then return "PvE" end
end

-- Moves what earlier versions saved under a realm name to the ruleset 'group' when this character ('me',
-- on realm name 'realmName') logs in. A realm name that ends with this ruleset, or is this character's
-- own, moves whole; under an empty realm name only this character and its own entries move (the others
-- move when they log in). Never overwrites a newer record. db: { chars, list, transit }. Returns the count.
function Names.Regroup(db, group, realmName, me)
  if not (db and db.chars and group) then return 0 end
  local moved = 0
  local function whole(k)
    return k ~= group and not Names.RULESETS[k] and k ~= ""
      and (Names.RulesetOf(k) == group or Names.SquashRealm(k) == Names.SquashRealm(realmName))
  end
  local function mine(k, who) return k ~= group and (whole(k) or (k == "" and who == me)) end
  db.chars[group] = db.chars[group] or {}
  local into = db.chars[group]
  for k, list in pairs(db.chars) do
    if k ~= group then
      for name, rec in pairs(list) do
        if mine(k, name) then
          if not into[name] or (rec.seen or 0) > (into[name].seen or 0) then into[name] = rec end
          list[name] = nil
          moved = moved + 1
        end
      end
      if next(list) == nil then db.chars[k] = nil end
    end
  end
  for _, e in ipairs(db.list or {}) do
    if e.realm and mine(e.realm, e.crafter) then e.realm = group; moved = moved + 1 end
  end
  local todo = {}
  for key in pairs(db.transit or {}) do
    local k, crafter = key:match("^(.-)|(.+)$")
    if k and mine(k, crafter) then todo[#todo + 1] = { key, group .. "|" .. crafter } end
  end
  for _, t in ipairs(todo) do
    local list = db.transit[t[2]] or {}
    for _, l in ipairs(db.transit[t[1]]) do list[#list + 1] = l end
    db.transit[t[2]], db.transit[t[1]] = list, nil
  end
  return moved
end

return Names
