-- Select.GroupHold: what a red (upper) panel does in the open group wheel. Pure Lua.
--
--   New() -> state                     state.Ticks: how long the exit hold is going (0..TICKS)
--   Upper(state, pn, type, onCategories, canExit) -> action
--       "focus"  a press on the groups: back to the categories
--       "press"  a press on the categories, where holding the panel leaves the screen
--       "tick"   that press still held (one engine repeat)
--       "exit"   held for TICKS repeats
--       nil      nothing
--   Release(state, pn)                 the panel was let go: starts over
--
-- Each step acts once: the repeats of the press that opened the wheel, or that moved to
-- the categories, do nothing, however long the foot stays on the panel.
local Hold = {}

Hold.TICKS = 15

function Hold.New()
    return { Ticks = 0, Armed = {} }
end

function Hold.Upper(S, pn, Type, OnCategories, CanExit)
    if Type == "InputEventType_Repeat" then
        if not S.Armed[pn] then return nil end
        S.Ticks = S.Ticks + 1
        if S.Ticks < Hold.TICKS then return "tick" end
        S.Armed[pn] = nil
        return "exit"
    end
    if not OnCategories then return "focus" end
    if not CanExit then return nil end
    S.Armed[pn] = true
    return "press"
end

function Hold.Release(S, pn)
    S.Ticks = 0
    S.Armed[pn] = nil
end

return Hold
