-- Select.GroupHold: what a red (upper) panel does in the open group wheel. A step held a
-- little too long must not act twice: the step that opened the wheel, or that moved the
-- focus to the categories, does nothing more until the panel is pressed again.
local PRESS, REPEAT = "InputEventType_FirstPress", "InputEventType_Repeat"

Test("Select.GroupHold: the step that opened the wheel does not also move to the categories", function()
    local Hold = LoadModule("Select.GroupHold.lua")
    local S = Hold.New()
    -- the press itself opened the wheel (an engine code), so only its repeats arrive here
    for i = 1, 30 do
        CheckEq(Hold.Upper(S, "P1", REPEAT, false, true), nil, "repeat " .. i)
    end
end)

Test("Select.GroupHold: a new press moves to the categories, and holding it does not leave", function()
    local Hold = LoadModule("Select.GroupHold.lua")
    local S = Hold.New()
    CheckEq(Hold.Upper(S, "P1", PRESS, false, true), "focus", "press: to the categories")
    for i = 1, 30 do
        CheckEq(Hold.Upper(S, "P1", REPEAT, true, true), nil, "repeat " .. i .. " of that same press")
    end
end)

Test("Select.GroupHold: on the categories, a press held for 15 repeats leaves", function()
    local Hold = LoadModule("Select.GroupHold.lua")
    local S = Hold.New()
    CheckEq(Hold.Upper(S, "P1", PRESS, true, true), "press", "press")
    for i = 1, 14 do
        CheckEq(Hold.Upper(S, "P1", REPEAT, true, true), "tick", "repeat " .. i)
        CheckEq(S.Ticks, i, "ticks")
    end
    CheckEq(Hold.Upper(S, "P1", REPEAT, true, true), "exit", "the 15th leaves")
    CheckEq(Hold.Upper(S, "P1", REPEAT, true, true), nil, "only once")
end)

Test("Select.GroupHold: letting go starts over", function()
    local Hold = LoadModule("Select.GroupHold.lua")
    local S = Hold.New()
    Hold.Upper(S, "P1", PRESS, true, true)
    for _ = 1, 10 do Hold.Upper(S, "P1", REPEAT, true, true) end
    Hold.Release(S, "P1")
    CheckEq(S.Ticks, 0, "ticks back to zero")
    CheckEq(Hold.Upper(S, "P1", REPEAT, true, true), nil, "a repeat without a press does nothing")
    CheckEq(Hold.Upper(S, "P1", PRESS, true, true), "press", "a new press")
    CheckEq(Hold.Upper(S, "P1", REPEAT, true, true), "tick", "counts again")
    CheckEq(S.Ticks, 1, "from one")
end)

Test("Select.GroupHold: in pay mode holding never leaves; the other player's hold is not mine", function()
    local Hold = LoadModule("Select.GroupHold.lua")
    local S = Hold.New()
    CheckEq(Hold.Upper(S, "P1", PRESS, true, false), nil, "pay mode: nothing")
    CheckEq(Hold.Upper(S, "P1", REPEAT, true, false), nil, "nor held")
    S = Hold.New()
    Hold.Upper(S, "P1", PRESS, true, true)
    CheckEq(Hold.Upper(S, "P2", REPEAT, true, true), nil, "P2 did not press on the categories")
end)

Test("metrics.ini: in the song selection a held panel repeats only after half a second", function()
    local Section, Delay = nil, {}
    for Line in io.lines("metrics.ini") do
        Section = Line:match("^%[(.-)%]") or Section
        local Value = Line:match("^RepeatDelay=([%d%.]+)")
        if Value then Delay[Section] = tonumber(Value) end
    end
    CheckEq(Delay.ScreenSelectMusicFull, 0.5, "ScreenSelectMusicFull")
    CheckEq(Delay.ScreenSelectMusicBasic, 0.5, "ScreenSelectMusicBasic")
end)
