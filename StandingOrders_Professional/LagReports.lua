-- Optional reports to LagLens (the lag snapshot recorder): what Professional did in each second, and its
-- state at a snapshot, so a hitch can be explained after logoff. Every call is guarded: without LagLens, or
-- with an older one, these helpers do nothing. Keys are our own constant words; never names or chat text.
local ADDON, ns = ...
local LL = LagLens
local now = GetTimePreciseSec

function ns.LagCount(key, n) if LL and LL.Count then LL.Count(ADDON, key, n) end end
function ns.LagMark(text) if LL and LL.Mark then LL.Mark(ADDON, text) end end
-- Time spent in our hooks on the game's own frames (the tooltip), which the profiler charges to the game.
function ns.LagStart() return LL and LL.Time and now and now() end
function ns.LagStop(t0) if t0 then LL.Time(ADDON, (now() - t0) * 1000) end end

-- The slowest needs rebuild of this 30 s bucket and the one before: the worst of the last 30 to 60 s.
local cur, curAt, prev, prevAt, bucket = 0, 0, 0, 0, 0
local function Roll(t) -- moves with time only: who reads, or when, changes nothing
  local b = math.floor(t / 30)
  if b == bucket then return end
  if b == bucket + 1 then prev, prevAt = cur, curAt else prev, prevAt = 0, 0 end
  cur, curAt, bucket = 0, 0, b
end
function ns.LagNeedsBuilt(ms)
  ns.LagCount("needs_rebuild", 1)
  local t = GetTime()
  Roll(t)
  if ms >= cur then cur, curAt = ms, t end
end

if LL and LL.Provide then
  LL.Provide(ADDON, function()
    local db, letters, shared = ns.db, 0, 0
    for _ in pairs(db and db.remote or {}) do shared = shared + 1 end
    for _, list in pairs(db and db.transit or {}) do letters = letters + #list end
    local t = GetTime(); Roll(t)
    local w, at = cur, curAt
    if prev > w then w, at = prev, prevAt end
    return {
      entries = #(db and db.list or {}),
      lettersOnTheWay = letters,
      sharedLists = shared,
      sendQueue = ns.ShareQueueLength and ns.ShareQueueLength() or 0,
      needsCached = ns.NeedsCached and ns.NeedsCached() or false,
      worstNeedsMs = at > 0 and math.floor(w * 10 + 0.5) / 10 or 0,
      worstNeedsAgo = at > 0 and math.floor(t - at) or -1,
      demo = ns.demo and true or false,
    }
  end)
end
