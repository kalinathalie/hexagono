-- Pad.Gate: drops a menu press that repeats the same panel of the same player too soon,
-- as the arcade does: a panel that bounces, or a double press, does not count twice.
-- Pure Lua; the theme keeps one gate for all its menu screens (Scripts/04 Main.lua).
--
--   New() -> gate
--   Accept(gate, pn, button, now, gap) -> boolean   now: seconds (GetTimeSinceStart);
--       gap: seconds this screen wants between presses, instead of the panel's own
--   AcceptEvent(gate, event, now, gap) -> boolean   an engine input event: only first presses
--       are judged; the decision is written on the event, which the engine hands to every
--       input callback of the screen, so they all agree however slow one of them is
--
-- Center (and the keyboard's Start) and the red panels, which change menus, need GAPS
-- seconds between presses; the blue ones, which scroll, DEFAULT. A dropped press does not
-- move the window. Without the mark on the event, a repeat closer than SAME to the taken
-- press counts as that same press.
local Gate = {}

Gate.GAPS = { Center = 0.25, Start = 0.25, MenuStart = 0.25, UpLeft = 0.25, UpRight = 0.25 }
Gate.DEFAULT = 0.12
Gate.SAME = 0.015
Gate.MARK = "HexagonoPadGate"

function Gate.New()
    return { Last = {} }
end

function Gate.Accept(G, pn, button, now, gap)
    local Key = tostring(pn) .. "|" .. tostring(button)
    local Last = G.Last[Key]
    if Last and now >= Last then
        local Dt = now - Last
        if Dt < Gate.SAME then return true end
        if Dt < (gap or Gate.GAPS[button] or Gate.DEFAULT) then return false end
    end
    G.Last[Key] = now
    return true
end

function Gate.AcceptEvent(G, event, now, gap)
    if type(event) ~= "table" or event.type ~= "InputEventType_FirstPress" then return true end
    if event[Gate.MARK] ~= nil then return event[Gate.MARK] end
    local Ok = Gate.Accept(G, event.PlayerNumber or event.controller, event.button or event.GameButton, now, gap)
    event[Gate.MARK] = Ok
    return Ok
end

return Gate
