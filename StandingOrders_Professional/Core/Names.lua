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

return Names
