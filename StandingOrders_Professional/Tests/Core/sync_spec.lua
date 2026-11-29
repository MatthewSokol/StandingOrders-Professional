-- Offline specs for Core/Sync (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Sync")
local Sync = _G.ns.Sync

local FELCLOTH, RUNECLOTH, ROBE = 14256, 14047, 18560
local function list(n)
  local items = {}
  for i = 1, n do items[1000 + i] = { n = i, r = ROBE } end
  return { ["Aldren Brightwater"] = items }
end
local function assemble(msgs, now)
  local A, out = Sync.NewAssembler(), nil
  for _, m in ipairs(msgs) do out = A:Add(Sync.Parse(m), now or 100) or out end
  return out
end

describe("Sync.Encode and Parse", function()
  it("round-trips a list", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP",
      { ["Aldren Brightwater"] = { [FELCLOTH] = { n = 14, r = ROBE }, [RUNECLOTH] = { n = 3 } } })
    assert.equals(2, #msgs)
    local l = assemble(msgs)
    assert.equals("abc1", l.owner)
    assert.equals("PvP", l.ruleset)
    assert.equals(14, l.crafters["Aldren Brightwater"][FELCLOTH].n)
    assert.equals(ROBE, l.crafters["Aldren Brightwater"][FELCLOTH].r)
    assert.is_nil(l.crafters["Aldren Brightwater"][RUNECLOTH].r)
  end)

  it("keeps every message under the size limit, splitting long lists", function()
    local msgs = Sync.Encode("abc1", 500, "Horde", "PvP", list(40))
    assert.truthy(#msgs > 2)
    for _, m in ipairs(msgs) do assert.truthy(#m <= Sync.MAX_LEN, #m) end
    local l = assemble(msgs)
    local n = 0
    for _ in pairs(l.crafters["Aldren Brightwater"]) do n = n + 1 end
    assert.equals(40, n)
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
    for i = 1, 12 do crafters["Crafter" .. string.char(64 + i) .. "x"] = { [FELCLOTH] = { n = 1 } } end
    local l = assemble(Sync.Encode("abc1", 500, "Horde", "PvP", crafters))
    local n = 0
    for _ in pairs(l.crafters) do n = n + 1 end
    assert.equals(Sync.MAX_CRAFTERS, n)
  end)
end)

describe("Sync.Store, Needs and Subtract", function()
  local function l(owner, stamp, t, faction, ruleset, n)
    return { owner = owner, stamp = stamp, t = t, faction = faction, ruleset = ruleset,
      crafters = { ["Aldren Brightwater"] = { [FELCLOTH] = { n = n, r = ROBE } } } }
  end

  it("keeps the newest list per account", function()
    local cache = {}
    assert.is_true(Sync.Store(cache, l("a", 2, 10, "Horde", "PvP", 5)))
    assert.is_false(Sync.Store(cache, l("a", 1, 11, "Horde", "PvP", 9)))
    assert.equals(5, cache.a.crafters["Aldren Brightwater"][FELCLOTH].n)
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
    assert.is_nil(Sync.Needs(cache, "Horde", "PvP", "me", 150, 3600)["Aldren Brightwater"][FELCLOTH])
  end)
end)
