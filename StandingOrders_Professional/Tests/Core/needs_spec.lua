-- Offline specs for Core/Needs (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Needs")
local Needs = _G.ns.Needs

-- Made-up recipe data in the shape the profession window gives.
local FELCLOTH, MOONCLOTH, RUNECLOTH, THREAD = 14256, 14342, 14047, 14341
local function robe(count, crafter)
  return {
    name = "Mooncloth Robe", count = count, crafter = crafter or "Aldren Brightwater",
    reagents = { { id = MOONCLOTH, n = 4, name = "Mooncloth" }, { id = RUNECLOTH, n = 6, name = "Runecloth" } },
    subs = { [MOONCLOTH] = { name = "Mooncloth", yield = 1, reagents = { { id = FELCLOTH, n = 2, name = "Felcloth" } } } },
  }
end

describe("Needs.Rows", function()
  it("expands a craftable reagent into its own materials", function()
    local rows = Needs.Rows(robe(1), {})
    assert.equals(2, #rows)
    assert.equals(FELCLOTH, rows[1].id)
    assert.equals(8, rows[1].need)
    assert.equals(RUNECLOTH, rows[2].id)
    assert.equals(6, rows[2].remaining)
  end)

  it("counts Mooncloth on hand before asking for Felcloth", function()
    local rows = Needs.Rows(robe(1), { [MOONCLOTH] = 3, [RUNECLOTH] = 2 })
    assert.equals(2, rows[1].need) -- one more Mooncloth to make
    assert.equals(4, rows[2].remaining)
  end)

  it("keeps a reagent without a known recipe as it is", function()
    local e = robe(2); e.subs = nil
    local rows = Needs.Rows(e, {})
    assert.equals(MOONCLOTH, rows[1].id)
    assert.equals(8, rows[1].need)
  end)

  it("uses the yield of the sub-recipe", function()
    local e = robe(1); e.subs[MOONCLOTH].yield = 2
    assert.equals(4, Needs.Rows(e, {})[1].need) -- 2 crafts x 2 Felcloth
  end)
end)

describe("Needs.Compute", function()
  it("shares one pool per crafter between entries", function()
    local out = Needs.Compute({ robe(1), robe(1) }, { ["Aldren Brightwater"] = { [RUNECLOTH] = 8 } })
    local rc = out["Aldren Brightwater"][RUNECLOTH]
    assert.equals(12, rc.need)
    assert.equals(4, rc.remaining)
    assert.equals(0, rc.rows[1].remaining)
    assert.equals(4, rc.rows[2].remaining)
  end)

  it("keeps crafters apart and leaves the pools alone", function()
    local pools = { ["Bank Keeper"] = { [RUNECLOTH] = 6 } }
    local out = Needs.Compute({ robe(1), robe(1, "Bank Keeper") }, pools)
    assert.equals(6, out["Aldren Brightwater"][RUNECLOTH].remaining)
    assert.equals(0, out["Bank Keeper"][RUNECLOTH].remaining)
    assert.equals(6, pools["Bank Keeper"][RUNECLOTH])
  end)

  it("wants only what's still missing", function()
    local out = Needs.Compute({ robe(1) }, { ["Aldren Brightwater"] = { [RUNECLOTH] = 6 } })
    assert.same({ [FELCLOTH] = 8 }, Needs.Wanted(out["Aldren Brightwater"]))
  end)
end)

describe("Needs.Plan", function()
  it("takes whole stacks, biggest first, and splits the last", function()
    local plan, sent = Needs.Plan({ [RUNECLOTH] = 25 }, {
      { bag = 0, slot = 1, id = RUNECLOTH, count = 20 }, { bag = 0, slot = 2, id = RUNECLOTH, count = 10 },
      { bag = 0, slot = 3, id = THREAD, count = 5 } }, 12)
    assert.equals(2, #plan)
    assert.equals(20, plan[1].take); assert.is_false(plan[1].split)
    assert.equals(5, plan[2].take); assert.is_true(plan[2].split)
    assert.same({ [RUNECLOTH] = 25 }, sent)
  end)

  it("stops at the attachment limit", function()
    local stacks = {}
    for i = 1, 5 do stacks[i] = { bag = 0, slot = i, id = FELCLOTH, count = 1 } end
    local plan, sent = Needs.Plan({ [FELCLOTH] = 5 }, stacks, 3)
    assert.equals(3, #plan)
    assert.equals(3, sent[FELCLOTH])
  end)

  it("plans nothing when nothing is wanted", function()
    assert.equals(0, #Needs.Plan({}, { { bag = 0, slot = 1, id = FELCLOTH, count = 4 } }, 12))
  end)
end)

describe("Needs.Transit", function()
  local letters = {
    { token = "a1", t = 100, items = { [FELCLOTH] = 4 } },
    { token = "b2", t = 100, items = { [FELCLOTH] = 2, [RUNECLOTH] = 6 } },
    { token = "c3", t = 100, items = { [RUNECLOTH] = 1 }, taken = true },
  }
  it("counts letters still on the way", function()
    local kept, totals = Needs.Transit(letters, 200, {}, 3600)
    assert.equals(2, #kept)
    assert.equals(6, totals[FELCLOTH])
    assert.equals(6, totals[RUNECLOTH])
  end)
  it("drops letters in the inbox and old ones", function()
    local kept = Needs.Transit(letters, 200, { a1 = true }, 3600)
    assert.equals(1, #kept)
    assert.equals(0, #(Needs.Transit(letters, 5000, {}, 3600)))
  end)
  it("reads the token from a subject", function()
    assert.equals("k3f9a", Needs.Token("Crafting materials [SOP:k3f9a]"))
    assert.is_nil(Needs.Token("Hello"))
  end)
end)
