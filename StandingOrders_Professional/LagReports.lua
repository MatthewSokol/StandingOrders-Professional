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

-- The slowest needs rebuild in the last minute, kept without resetting on read.
local worst, worstAt = 0, 0
function ns.LagNeedsBuilt(ms)
  ns.LagCount("needs_rebuild", 1)
  local t = GetTime()
  if ms >= worst or t - worstAt > 60 then worst, worstAt = ms, t end
end

if LL and LL.Provide then
  LL.Provide(ADDON, function()
    local db, letters, shared = ns.db, 0, 0
    for _ in pairs(db and db.remote or {}) do shared = shared + 1 end
    for _, list in pairs(db and db.transit or {}) do letters = letters + #list end
    local age = GetTime() - worstAt
    return {
      entries = #(db and db.list or {}),
      lettersOnTheWay = letters,
      sharedLists = shared,
      sendQueue = ns.ShareQueueLength and ns.ShareQueueLength() or 0,
      needsCached = ns.NeedsCached and ns.NeedsCached() or false,
      worstNeedsMs = age <= 60 and math.floor(worst * 10 + 0.5) / 10 or 0,
      worstNeedsAgo = age <= 60 and math.floor(age) or -1,
      demo = ns.demo and true or false,
    }
  end)
end
