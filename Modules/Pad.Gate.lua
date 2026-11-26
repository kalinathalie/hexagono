-- Pad.Gate: drops a menu press that repeats the same panel of the same player too soon,
-- as the arcade does: a panel that bounces, or a double press, does not count twice.
-- Pure Lua; the theme keeps one gate for all its menu screens (Scripts/04 Main.lua).
--
--   New() -> gate
--   Accept(gate, pn, button, now) -> boolean   now: seconds (GetTimeSinceStart)
--
-- Center (and the keyboard's Start) needs GAPS seconds between presses, the other
-- panels DEFAULT. A dropped press does not move the window. Every input callback of a
-- screen sees one press within microseconds, so a repeat closer than SAME to the taken
-- press is that same press and is taken again.
local Gate = {}

Gate.GAPS = { Center = 0.25, Start = 0.25, MenuStart = 0.25 }
Gate.DEFAULT = 0.12
Gate.SAME = 0.005

function Gate.New()
    return { Last = {} }
end

function Gate.Accept(G, pn, button, now)
    local Key = tostring(pn) .. "|" .. tostring(button)
    local Last = G.Last[Key]
    if Last and now >= Last then
        local Dt = now - Last
        if Dt < Gate.SAME then return true end
        if Dt < (Gate.GAPS[button] or Gate.DEFAULT) then return false end
    end
    G.Last[Key] = now
    return true
end

return Gate
