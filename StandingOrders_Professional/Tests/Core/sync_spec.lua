-- Offline specs for Core/Sync (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Alternates")
require("Core.Sync")
local Sync = _G.ns.Sync

local FELCLOTH, RUNECLOTH, ROBE = 14256, 14047, 18560
local function list(n)
  local items = {}
  for i = 1, n do items[i] = { id = 1000 + i, n = i, r = ROBE, a = 1700000000 + i } end
  return { ["Aldren Brightwater"] = items }
end
local function find(items, id) for _, it in ipairs(items) do if it.id == id then return it end end end
local function assemble(msgs, now)
  local A, out = Sync.NewAssembler(), nil
  for _, m in ipairs(msgs) do out = A:Add(Sync.Parse(m), now or 100) or out end
  return out
end

describe("Sync.Encode and Parse", function()
  it("round-trips a list", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP",
      { ["Aldren Brightwater"] = { { id = FELCLOTH, n = 14, r = ROBE, a = 1700000500, f = "Bank Keeper" }, { id = RUNECLOTH, n = 3 } } })
    assert.equals(2, #msgs)
    local l = assemble(msgs)
    assert.equals("abc1", l.owner)
    assert.equals("PvP", l.ruleset)
    local fel = find(l.crafters["Aldren Brightwater"], FELCLOTH)
    assert.equals(14, fel.n)
    assert.equals(ROBE, fel.r)
    assert.equals(1700000500, fel.a)
    assert.equals("Bank Keeper", fel.f)
    assert.is_nil(find(l.crafters["Aldren Brightwater"], RUNECLOTH).r)
  end)

  it("keeps every message under the size limit, splitting long lists", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP", list(40))
    assert.truthy(#msgs > 2)
    for _, m in ipairs(msgs) do assert.truthy(#m <= Sync.MAX_LEN, #m) end
    assert.equals(40, #assemble(msgs).crafters["Aldren Brightwater"])
  end)

  it("sends an empty list as a header with no parts", function()
    local msgs = Sync.Encode("abc1", 500, "Alliance", "PvE", {})
    assert.equals(1, #msgs)
    assert.is_not_nil(next(assemble(msgs)) and assemble(msgs).crafters)
  end)

  it("parses a request", function()
    assert.equals("Q", Sync.Parse(Sync.Request("abc1")).kind)
  end)

  it("refuses bad or hostile input", function()
    assert.is_nil(Sync.Parse("B^1^abc1^500^Horde^PvP^99"))            -- too many parts
    assert.is_nil(Sync.Parse("B^1^abc1^500^Martians^PvP^1"))          -- no such faction
    assert.is_nil(Sync.Parse("P^abc1^500^1^|cffff0000Evil|r^1:1:0"))  -- escape codes in a name
    assert.is_nil(Sync.Parse("P^abc1^500^1^Aldren^1:99999:0"))        -- silly count
    assert.is_nil(Sync.Parse("P^abc1^500^1^Aldren^x:1:0"))            -- not a number
    assert.is_nil(Sync.Parse("P^ab c^500^1^Aldren^1:1:0"))            -- odd owner
    assert.is_nil(Sync.Parse("P^abc1^500^1^Aldren^1:1:0:5:|cff00ff00X")) -- escape codes in who it's for
    assert.is_nil(Sync.Parse("P^abc1^500^1^Aldren^1:1:0:x"))          -- not a time
    assert.is_not_nil(Sync.Parse("P^abc1^500^1^Aldren^1:1:0"))        -- the short form still parses
    assert.is_nil(Sync.Parse(("x"):rep(300)))
    assert.is_nil(Sync.Parse("hello"))
  end)
end)

describe("Sync.NewAssembler", function()
  it("waits for every part, in any order", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP", list(40))
    local A = Sync.NewAssembler()
    for i = #msgs, 2, -1 do assert.is_nil(A:Add(Sync.Parse(msgs[i]), 100)) end
    assert.is_not_nil(A:Add(Sync.Parse(msgs[1]), 100))
  end)

  it("drops a list left unfinished for 30 seconds", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP", list(40))
    local A = Sync.NewAssembler()
    A:Add(Sync.Parse(msgs[1]), 100)
    for i = 2, #msgs do A:Add(Sync.Parse(msgs[i]), 200) end
    assert.is_nil(A:Add(Sync.Parse(msgs[#msgs]), 200))
  end)

  it("caps crafters per account", function()
    local crafters = {}
    for i = 1, 12 do crafters["Crafter" .. string.char(64 + i) .. "x"] = { { id = FELCLOTH, n = 1 } } end
    local l = assemble(Sync.Encode("abc1", 500, "Horde", "PvP", crafters))
    local n = 0
    for _ in pairs(l.crafters) do n = n + 1 end
    assert.equals(Sync.MAX_CRAFTERS, n)
  end)
end)

describe("Sync.Store, Needs and Subtract", function()
  local function l(owner, stamp, t, faction, ruleset, n)
    return { owner = owner, stamp = stamp, t = t, faction = faction, ruleset = ruleset,
      crafters = { ["Aldren Brightwater"] = { { id = FELCLOTH, n = n, r = ROBE } } } }
  end

  it("keeps the newest list per account", function()
    local cache = {}
    assert.is_true(Sync.Store(cache, l("a", 2, 10, "Horde", "PvP", 5)))
    assert.is_false(Sync.Store(cache, l("a", 1, 11, "Horde", "PvP", 9)))
    assert.equals(5, cache.a.crafters["Aldren Brightwater"][1].n)
  end)

  it("only offers needs of this faction and ruleset, not our own, not stale", function()
    local cache = {}
    Sync.Store(cache, l("a", 2, 100, "Horde", "PvP", 5))
    Sync.Store(cache, l("b", 2, 100, "Alliance", "PvP", 5))
    Sync.Store(cache, l("c", 2, 100, "Horde", "PvE", 5))
    Sync.Store(cache, l("me", 2, 100, "Horde", "PvP", 5))
    local needs = Sync.Needs(cache, "Horde", "PvP", "me", 150, 3600)
    assert.equals(5, needs["Aldren Brightwater"][FELCLOTH].n)
    assert.equals("a", needs["Aldren Brightwater"][FELCLOTH].owner)
    assert.is_nil(next(Sync.Needs(cache, "Horde", "PvP", "me", 100 + 7200, 3600)))
    assert.equals("me", Sync.Needs(cache, "Horde", "PvP", "a", 150, 3600)["Aldren Brightwater"][FELCLOTH].owner)
  end)

  it("counts down what we gave", function()
    local cache = {}
    Sync.Store(cache, l("a", 2, 100, "Horde", "PvP", 5))
    Sync.Subtract(cache, "Aldren Brightwater", { [FELCLOTH] = 3 })
    assert.equals(2, Sync.Needs(cache, "Horde", "PvP", "me", 150, 3600)["Aldren Brightwater"][FELCLOTH].n)
    Sync.Subtract(cache, "Aldren Brightwater", { [FELCLOTH] = 9 })
    local c = Sync.Needs(cache, "Horde", "PvP", "me", 150, 3600)["Aldren Brightwater"]
    assert.is_nil(c and c[FELCLOTH])
  end)
end)

describe("Sync.Requests", function()
  it("groups by crafter, recipe and customer, with when it was asked", function()
    local cache = {}
    Sync.Store(cache, { owner = "a", stamp = 2, t = 100, faction = "Horde", ruleset = "PvP", crafters = { ["Aldren Brightwater"] = {
      { id = FELCLOTH, n = 8, r = ROBE, a = 50, f = "Bank Keeper" }, { id = RUNECLOTH, n = 6, r = ROBE, a = 50, f = "Bank Keeper" },
      { id = FELCLOTH, n = 2, r = 999, a = 70 } } } })
    local reqs = Sync.Requests(cache, "Horde", "PvP", "me", 150, 3600)
    assert.equals(2, #reqs)
    local direct = reqs[1]["for"] and reqs[1] or reqs[2]
    assert.equals("Bank Keeper", direct["for"])
    assert.equals(50, direct.added)
    assert.equals(8, direct.items[FELCLOTH])
    assert.equals(6, direct.items[RUNECLOTH])
    assert.equals(10, Sync.Needs(cache, "Horde", "PvP", "me", 150, 3600)["Aldren Brightwater"][FELCLOTH].n)
  end)
end)

describe("Sync gold for vendor items", function()
  it("carries a direct request's gold instead of its vendor items", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP", { ["Aldren Brightwater"] = {
      { id = FELCLOTH, n = 2, r = ROBE, a = 5, f = "Bank Keeper" }, { id = 0, n = 12005, r = ROBE, a = 5, f = "Bank Keeper" } } })
    local cache = {}
    Sync.Store(cache, assemble(msgs, 100))
    local req = Sync.Requests(cache, "Horde", "PvP", "me", 150, 3600)[1]
    assert.equals(12005, req.gold)
    assert.is_nil(req.items[0])
    assert.equals(2, req.items[FELCLOTH])
  end)
end)

describe("Sync alternates", function()
  it("says a request takes ore for its bars", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP", { ["Aldren Brightwater"] = { { id = 2840, n = 12, r = 2738, a = 5, o = true } } })
    local cache = {}
    Sync.Store(cache, assemble(msgs, 100))
    local req = Sync.Requests(cache, "Horde", "PvP", "me", 150, 3600)[1]
    assert.equals(2770, req.alts[2840].id)
    assert.is_nil(req["for"])
  end)
end)
