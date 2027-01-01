-- Pad.Gate: a menu press that repeats the same panel of the same player too soon is
-- dropped (a bouncing panel, or a double press the arcade does not take).

Test("Pad.Gate: a center press repeated within 0.25 s is dropped, after it is taken", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    CheckEq(Gate.Accept(G, "P1", "Center", 10.00), true, "first press")
    CheckEq(Gate.Accept(G, "P1", "Center", 10.10), false, "0.10 s later: dropped")
    CheckEq(Gate.Accept(G, "P1", "Center", 10.24), false, "0.24 s later: dropped")
    CheckEq(Gate.Accept(G, "P1", "Center", 10.26), true, "0.26 s later: taken")
end)

Test("Pad.Gate: other panels need 0.12 s", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    CheckEq(Gate.Accept(G, "P1", "DownLeft", 5.00), true, "first")
    CheckEq(Gate.Accept(G, "P1", "DownLeft", 5.08), false, "0.08 s: dropped")
    CheckEq(Gate.Accept(G, "P1", "DownLeft", 5.13), true, "0.13 s: taken")
end)

Test("Pad.Gate: a dropped press does not move the window", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    Gate.Accept(G, "P1", "Center", 1.00)
    Gate.Accept(G, "P1", "Center", 1.20)                       -- dropped
    CheckEq(Gate.Accept(G, "P1", "Center", 1.26), true, "0.26 s after the taken press")
end)

Test("Pad.Gate: another panel or another player is not held back", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    Gate.Accept(G, "P1", "Center", 3.00)
    CheckEq(Gate.Accept(G, "P1", "UpLeft", 3.01), true, "another panel")
    CheckEq(Gate.Accept(G, "P2", "Center", 3.01), true, "the other player")
end)

Test("Pad.Gate: the same press seen by every handler of a screen is taken by all", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    CheckEq(Gate.Accept(G, "P1", "Center", 7.0000), true, "first handler")
    CheckEq(Gate.Accept(G, "P1", "Center", 7.0003), true, "second handler, microseconds later")
    CheckEq(Gate.Accept(G, "P1", "Center", 7.0040), true, "a slow handler, 4 ms later")
    CheckEq(Gate.Accept(G, "P1", "Center", 7.1000), false, "a real second press 0.1 s later")
end)

Test("Pad.Gate: keyboard Start counts like center; a clock going back does not lock", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    Gate.Accept(G, "P1", "Start", 2.00)
    CheckEq(Gate.Accept(G, "P1", "Start", 2.20), false, "Start: 0.25 s too")
    CheckEq(Gate.Accept(G, "P1", "Start", 1.00), true, "time went back (a new clock): taken")
end)

Test("Pad.Gate.AcceptEvent: the decision rides on the event, so every handler agrees", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    local E = { PlayerNumber = "P1", button = "Center", type = "InputEventType_FirstPress" }
    CheckEq(Gate.AcceptEvent(G, E, 10.00), true, "first handler takes it")
    CheckEq(Gate.AcceptEvent(G, E, 10.20), true, "a slow later handler, same event: still taken")
    local E2 = { PlayerNumber = "P1", button = "Center", type = "InputEventType_FirstPress" }
    CheckEq(Gate.AcceptEvent(G, E2, 10.10), false, "a new press 0.1 s later: dropped")
    CheckEq(Gate.AcceptEvent(G, E2, 10.30), false, "and every handler drops it")
end)

Test("Pad.Gate.AcceptEvent: releases and repeats pass; a key without button uses GameButton", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    CheckEq(Gate.AcceptEvent(G, { PlayerNumber = "P1", button = "Center", type = "InputEventType_Release" }, 1.0), true, "release")
    CheckEq(Gate.AcceptEvent(G, { PlayerNumber = "P1", button = "Center", type = "InputEventType_Repeat" }, 1.0), true, "repeat")
    Gate.AcceptEvent(G, { PlayerNumber = "P1", GameButton = "Select", type = "InputEventType_FirstPress" }, 2.0)
    CheckEq(Gate.AcceptEvent(G, { PlayerNumber = "P1", GameButton = "Back", type = "InputEventType_FirstPress" }, 2.05), true,
        "two different keys without button are not one key")
    CheckEq(Gate.AcceptEvent(G, nil, 3.0), true, "no event")
end)

Test("Pad.Gate: a screen may ask for its own gap", function()
    local Gate = LoadModule("Pad.Gate.lua")
    local G = Gate.New()
    CheckEq(Gate.Accept(G, "P1", "Center", 1.00, 0.12), true, "first")
    CheckEq(Gate.Accept(G, "P1", "Center", 1.08, 0.12), false, "0.08 s: dropped")
    CheckEq(Gate.Accept(G, "P1", "Center", 1.15, 0.12), true, "0.15 s: taken with a 0.12 s gap")
    CheckEq(Gate.Accept(G, "P1", "Center", 1.30), false, "0.15 s again, without it: center's 0.25 s")
    local E = { PlayerNumber = "P2", button = "Center", type = "InputEventType_FirstPress" }
    Gate.AcceptEvent(G, E, 5.00, 0.12)
    local E2 = { PlayerNumber = "P2", button = "Center", type = "InputEventType_FirstPress" }
    CheckEq(Gate.AcceptEvent(G, E2, 5.15, 0.12), true, "the same through an event")
end)

Test("Pad.Gate: the red panels change menus, so they need center's 0.25 s", function()
    local Gate = LoadModule("Pad.Gate.lua")
    for _, Panel in ipairs({ "UpLeft", "UpRight" }) do
        local G = Gate.New()
        CheckEq(Gate.Accept(G, "P1", Panel, 1.00), true, Panel .. ": first")
        CheckEq(Gate.Accept(G, "P1", Panel, 1.20), false, Panel .. ": 0.20 s later, dropped")
        CheckEq(Gate.Accept(G, "P1", Panel, 1.27), true, Panel .. ": 0.27 s later, taken")
    end
end)
