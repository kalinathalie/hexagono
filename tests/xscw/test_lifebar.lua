-- Gameplay.LifeBar: what the Phoenix 2 life bar shows for a life value.
local Bar = LoadModule("Gameplay.LifeBar.lua")

Test("LifeBar.Fill: the part of the bar that is lit", function()
    CheckEq(Bar.Fill(0), 0, "empty"); CheckEq(Bar.Fill(0.5), 0.5, "half"); CheckEq(Bar.Fill(1), 1, "full")
    CheckEq(Bar.Fill(1.9), 1, "the gauge goes past 1 (overflow): still full"); CheckEq(Bar.Fill(-0.1), 0, "never negative")
    CheckEq(Bar.Fill(nil), 0.5, "the song starts at half")
end)

Test("LifeBar.State: danger, full, or neither", function()
    CheckEq(Bar.State(0), "danger", "empty"); CheckEq(Bar.State(0.33), "danger", "a third"); CheckEq(Bar.State(0.34), "normal", "just over")
    CheckEq(Bar.State(0.99), "normal", "almost"); CheckEq(Bar.State(1), "full", "full"); CheckEq(Bar.State(2), "full", "overflow")
end)

Test("LifeBar.Overflow: how much of the hidden reserve is filled, by the chart's level", function()
    CheckEq(Bar.Overflow(1, 20), 0, "none at 1")
    CheckEq(Bar.Overflow(0.4, 20), 0, "none below")
    CheckEq(Bar.Overflow(1 + 20 * 20 * 3 / 1000, 20), 1, "level 20: 1200 over 1000")
    CheckEq(Bar.Overflow(1.6, 20), 0.5, "half of it")
    CheckEq(Bar.Overflow(9, 20), 1, "never past full")
    CheckEq(Bar.Overflow(1 + 2.7, 99), 1, "co-op and levels over 30: 2700")
end)

Test("LifeBar.EndX: where the life ends, from the bar's center, for each side", function()
    CheckEq(Bar.EndX(0, 372, -1), -186, "P1 empty: the left end"); CheckEq(Bar.EndX(1, 372, -1), 186, "P1 full: the right end")
    CheckEq(Bar.EndX(0, 372, 1), 186, "P2 empty: the right end"); CheckEq(Bar.EndX(0.5, 372, 1), 0, "P2 half: the middle")
end)
