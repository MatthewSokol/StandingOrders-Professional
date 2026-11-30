-- Offline specs for Core/Ranks (node tools/run.js specs, or Mechanic's sandbox.test).
_G.ns = _G.ns or {}
require("Core.Ranks")
local Ranks = _G.ns.Ranks

local before = { [0] = "Guild Master", [1] = "Officer", [2] = "Crafter", [3] = "Member" }
local after = { [0] = "Guild Master", [1] = "Officer", [2] = "Officer Alt", [3] = "Crafter", [4] = "Member" }

describe("Ranks.Default", function()
  it("is the guild master and the officer rank", function()
    assert.same({ [0] = "Guild Master", [1] = "Officer" }, Ranks.Default(before))
  end)
end)

describe("Ranks.Changes", function()
  it("sees nothing while names and positions still match", function()
    assert.equals(0, #Ranks.Changes({ [0] = "Guild Master", [2] = "Crafter" }, before))
  end)
  it("sees a rank that moved when one was inserted above it", function()
    local ch = Ranks.Changes({ [0] = "Guild Master", [2] = "Crafter" }, after)
    assert.equals(1, #ch)
    assert.equals(3, ch[1].now)
    assert.equals("Officer Alt", ch[1].there)
    assert.equals("\"Crafter\" was rank 3 and is rank 4 now", Ranks.Describe(ch[1]))
  end)
  it("sees a renamed or removed rank", function()
    local renamed = Ranks.Changes({ [1] = "Officer" }, { [0] = "Guild Master", [1] = "Captain" })
    assert.equals("rank 2 was \"Officer\" and is \"Captain\" now", Ranks.Describe(renamed[1]))
    local gone = Ranks.Changes({ [3] = "Member" }, { [0] = "Guild Master" })
    assert.equals("\"Member\" (rank 4) is gone", Ranks.Describe(gone[1]))
  end)
end)

describe("Ranks.Follow", function()
  it("moves each chosen rank to where its name is now", function()
    assert.same({ [0] = "Guild Master", [3] = "Crafter" }, Ranks.Follow({ [0] = "Guild Master", [2] = "Crafter" }, after))
  end)
  it("drops a rank the guild no longer has", function()
    assert.same({ [0] = "Guild Master" }, Ranks.Follow({ [0] = "Guild Master", [5] = "Retired" }, after))
  end)
end)
