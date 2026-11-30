-- Offline specs for Core/Requests (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Requests")
local Requests = _G.ns.Requests

local FELCLOTH, RUNECLOTH = 14256, 14047
local function req(key, group, added, items, crafter)
  return { key = key, group = group, added = added, items = items or { [FELCLOTH] = 4 }, crafter = crafter or key }
end
local function keys(list) local t = {} for i, r in ipairs(list) do t[i] = r.key end return table.concat(t, " ") end

describe("Requests.Classify", function()
  it("puts direct requests first, then your characters, friends, the guild", function()
    assert.equals("direct", Requests.Classify({ forMe = true, friend = true }))
    assert.equals("self_guild", Requests.Classify({ own = true, sameGuild = true }))
    assert.equals("self_other", Requests.Classify({ own = true }))
    assert.equals("guild_friend", Requests.Classify({ friend = true, guildmate = true }))
    assert.equals("friend", Requests.Classify({ friend = true }))
    assert.equals("guild_crafter", Requests.Classify({ guildmate = true, guildCrafter = true }))
    assert.equals("guild", Requests.Classify({ guildmate = true }))
    assert.equals("other", Requests.Classify({}))
  end)
end)

describe("Requests.Sort", function()
  local function list()
    return { req("g-old", "guild", 100), req("d", "direct", 50), req("g-new", "guild", 300), req("f", "friend", 200) }
  end
  it("strict group order, newest first within a group (LIFO)", function()
    assert.equals("d f g-new g-old", keys(Requests.Sort(list(), "lifo")))
  end)
  it("oldest first within a group (FIFO)", function()
    assert.equals("d f g-old g-new", keys(Requests.Sort(list(), "fifo")))
  end)
  it("a dragged request keeps its place, and new requests land by the rules", function()
    local l = Requests.Sort(list(), "lifo")
    local custom = { ["g-old"] = Requests.MoveScore(l, 4, 1) } -- drag the last to the top
    assert.equals("g-old d f g-new", keys(Requests.Sort(list(), "lifo", custom)))
    local more = list()
    more[#more + 1] = req("d2", "direct", 400)
    assert.equals("g-old d2 d f g-new", keys(Requests.Sort(more, "lifo", custom)))
  end)
  it("moves down between neighbours too", function()
    local l = Requests.Sort(list(), "lifo")
    local custom = { d = Requests.MoveScore(l, 1, 3) }
    assert.equals("f g-new d g-old", keys(Requests.Sort(list(), "lifo", custom)))
  end)
end)

describe("Requests.Allocate", function()
  it("fills in order, and only accepted requests", function()
    local l = Requests.Sort({ req("a", "direct", 1, { [FELCLOTH] = 8 }), req("b", "friend", 1, { [FELCLOTH] = 6, [RUNECLOTH] = 2 }),
      req("c", "guild", 1, { [FELCLOTH] = 2 }) }, "lifo")
    local out = Requests.Allocate(l, function(r) return r.key ~= "c" end, { [FELCLOTH] = 10, [RUNECLOTH] = 5 })
    assert.equals("full", l[1].cover)
    assert.equals("part", l[2].cover)
    assert.equals(2, l[2].give[FELCLOTH])
    assert.equals("rejected", l[3].cover)
    assert.equals(8, out.a[FELCLOTH])
    assert.equals(2, out.b[FELCLOTH])
    assert.equals(2, out.b[RUNECLOTH])
    assert.is_nil(out.c)
  end)
  it("says none when the bags hold nothing it needs", function()
    local l = { req("a", "direct", 1) }
    Requests.Allocate(l, function() return true end, {})
    assert.equals("none", l[1].cover)
  end)
end)
