-- Offline specs for Core/Alternates (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Alternates")
local Alternates = _G.ns.Alternates

local COPPER_BAR, COPPER_ORE, DARK_BAR, DARK_ORE, BRONZE_BAR = 2840, 2770, 11371, 11370, 2841

describe("Alternates.ForReagents", function()
  it("lists bars' ores only for a crafter with Mining", function()
    local reagents = { { id = COPPER_BAR, n = 4 }, { id = BRONZE_BAR, n = 2 } }
    assert.is_nil(Alternates.ForReagents(reagents, false))
    local alts = Alternates.ForReagents(reagents, true)
    assert.equals(COPPER_ORE, alts[COPPER_BAR].id)
    assert.is_nil(alts[BRONZE_BAR]) -- an alloy: no single ore
  end)
end)

describe("Alternates.Substitute", function()
  local alts = { [COPPER_BAR] = { id = COPPER_ORE, ratio = 1 }, [DARK_BAR] = { id = DARK_ORE, ratio = 8 } }
  it("sends bars first, then ore for the rest", function()
    local out = Alternates.Substitute({ [COPPER_BAR] = 10 }, { [COPPER_BAR] = 4, [COPPER_ORE] = 20 }, alts)
    assert.equals(4, out[COPPER_BAR])
    assert.equals(6, out[COPPER_ORE])
  end)
  it("sends whole bars' worth of ore at the ratio", function()
    local out = Alternates.Substitute({ [DARK_BAR] = 3 }, { [DARK_ORE] = 20 }, alts)
    assert.equals(16, out[DARK_ORE]) -- two bars' worth
    assert.equals(1, out[DARK_BAR])  -- one still asked for as a bar
  end)
  it("leaves items without an alternate alone", function()
    assert.same({ [BRONZE_BAR] = 2 }, Alternates.Substitute({ [BRONZE_BAR] = 2 }, {}, alts))
  end)
end)
