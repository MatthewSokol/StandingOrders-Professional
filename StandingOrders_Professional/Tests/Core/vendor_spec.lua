-- Offline specs for Core/Vendor (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Vendor")
local Vendor = _G.ns.Vendor

local COARSE_THREAD, FELCLOTH, NEW_THING = 2320, 14256, 99999

describe("Vendor.Is", function()
  it("knows common vendor reagents and what's been seen at merchants", function()
    assert.is_true(Vendor.Is(COARSE_THREAD))
    assert.is_false(Vendor.Is(FELCLOTH))
    assert.is_false(Vendor.Is(NEW_THING, {}))
    assert.is_true(Vendor.Is(NEW_THING, { [NEW_THING] = 50 }))
  end)
end)

describe("Vendor.Cost", function()
  it("adds up the vendor items with a known price", function()
    local copper, unknown = Vendor.Cost({ [COARSE_THREAD] = 3, [FELCLOTH] = 8, [NEW_THING] = 2 }, { [COARSE_THREAD] = 10, [NEW_THING] = 50 })
    assert.equals(130, copper)
    assert.is_false(unknown)
  end)
  it("says when a vendor item's price isn't known yet", function()
    local copper, unknown = Vendor.Cost({ [COARSE_THREAD] = 3 }, {})
    assert.equals(0, copper)
    assert.is_true(unknown)
  end)
end)

describe("Vendor.Money", function()
  it("reads like the game's money", function()
    assert.equals("1g 20s 5c", Vendor.Money(12005))
    assert.equals("30s", Vendor.Money(3000))
    assert.equals("0c", Vendor.Money(0))
  end)
end)
