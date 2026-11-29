-- Offline specs for Core/Names (Mechanic sandbox.test, or `node tools/run.js specs`).
_G.ns = _G.ns or {}
require("Core.Names")
local Names = _G.ns.Names

describe("Names.Clean", function()
  it("trims, squeezes spaces and capitalizes the first letter", function()
    assert.equals("Bob smith", Names.Clean("  bob   smith "))
  end)
  it("leaves the rest of the name as typed", function()
    assert.equals("Bob McAllister", Names.Clean("bob McAllister"))
  end)
  it("returns nil for an empty name", function()
    assert.is_nil(Names.Clean("   "))
    assert.is_nil(Names.Clean(nil))
  end)
end)

describe("Names.Full", function()
  it("adds the surname on Forever", function()
    local full, first = Names.Full("Aldren", "Brightwater", true)
    assert.equals("Aldren Brightwater", full)
    assert.equals("Aldren", first)
  end)
  it("ignores the second value (the realm) on other clients", function()
    assert.equals("Aldren", (Names.Full("Aldren", "Stormrage", false)))
  end)
  it("doesn't add the surname twice", function()
    assert.equals("Aldren Brightwater", (Names.Full("Aldren Brightwater", "Brightwater", true)))
  end)
  it("handles a missing surname", function()
    assert.equals("Aldren", (Names.Full("Aldren", "", true)))
    assert.equals("Aldren", (Names.Full("Aldren", nil, true)))
  end)
end)

local function chars()
  return {
    Forever = {
      ["Bank Keeper"] = { faction = "Horde", class = "MAGE", full = true },
      ["Aldren Brightwater"] = { faction = "Horde", class = "MAGE", full = true },
    },
    ["Argent Dawn"] = { ["Alli Ance"] = { faction = "Alliance", full = true } },
  }
end

describe("Names.Find", function()
  it("finds an alt by full name, case-insensitively", function()
    local rec, key, n = Names.Find(chars(), "Forever", "bank keeper")
    assert.is_not_nil(rec)
    assert.equals("Forever", key)
    assert.equals("Bank Keeper", n)
  end)
  it("finds an alt on another realm by Name-Realm, ignoring spaces in the realm", function()
    local rec, key = Names.Find(chars(), "Forever", "Alli Ance-ArgentDawn")
    assert.is_not_nil(rec)
    assert.equals("Argent Dawn", key)
  end)
  it("doesn't match a first name alone", function()
    assert.is_nil(Names.Find(chars(), "Forever", "Bank"))
  end)
  it("doesn't match someone else", function()
    assert.is_nil(Names.Find(chars(), "Forever", "Random Player"))
  end)
end)


describe("Names.RulesetOf", function()
  it("reads the ruleset from a Forever server name", function()
    assert.equals("PvP", Names.RulesetOf("CAMWOW EU4 Realm 4 PvP"))
    assert.equals("RP-PvP", Names.RulesetOf("CAMWOWEU5Realm4RPPvP"))
    assert.equals("RP-PvE", Names.RulesetOf("Testrealm RP"))
    assert.equals("Hardcore", Names.RulesetOf("Server 2 Hardcore"))
    assert.is_nil(Names.RulesetOf(""))
  end)
end)

describe("Names.Regroup", function()
  local function db()
    return {
      chars = { ["Server 1 PvP"] = { ["Bank Keeper"] = { seen = 5 } }, [""] = { ["Aldren Brightwater"] = { seen = 9 }, Other = {} } },
      list = { { realm = "Server 1 PvP", crafter = "Bank Keeper" }, { realm = "", crafter = "Aldren Brightwater" }, { realm = "", crafter = "Other" } },
      transit = { ["Server 1 PvP|Bank Keeper"] = { { token = "a" } }, ["|Aldren Brightwater"] = { { token = "b" } } },
    }
  end
  it("moves a realm that ends with the ruleset whole, and only this character from an empty realm", function()
    local d = db()
    Names.Regroup(d, "PvP", "Server 2 PvP", "Aldren Brightwater")
    assert.is_not_nil(d.chars.PvP["Bank Keeper"])
    assert.is_not_nil(d.chars.PvP["Aldren Brightwater"])
    assert.is_not_nil(d.chars[""].Other)
    assert.equals("PvP", d.list[1].realm)
    assert.equals("PvP", d.list[2].realm)
    assert.equals("", d.list[3].realm)
    assert.equals("a", d.transit["PvP|Bank Keeper"][1].token)
    assert.equals("b", d.transit["PvP|Aldren Brightwater"][1].token)
    assert.is_nil(d.transit["|Aldren Brightwater"])
  end)
  it("leaves other rulesets alone", function()
    local d = db()
    Names.Regroup(d, "PvE", "Server 3 PvE", "Nobody Here")
    assert.equals("Server 1 PvP", d.list[1].realm)
  end)
end)
