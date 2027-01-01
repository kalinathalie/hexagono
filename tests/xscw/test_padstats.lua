-- Pad.Stats: counts how soon each panel is pressed again after it was let go, to tell a bad
-- contact from a fast step.
local Stats = LoadModule("Pad.Stats.lua")

Test("Pad.Stats: a panel pressed again right after it was let go is counted by the gap", function()
    local S = Stats.New()
    Stats.Press(S, "menu", "P1", "Center", 1.000); Stats.Release(S, "P1", "Center", 1.100)
    Stats.Press(S, "menu", "P1", "Center", 1.120)                       -- 20 ms: a bounce
    Stats.Release(S, "P1", "Center", 1.200); Stats.Press(S, "menu", "P1", "Center", 1.270)   -- 70 ms
    Stats.Release(S, "P1", "Center", 1.300); Stats.Press(S, "menu", "P1", "Center", 2.300)   -- a second: a new step
    local R = S.Rows["menu.P1.Center"]
    CheckEq(R[1], 4, "presses"); CheckEq(R[2], 1, "under 25 ms"); CheckEq(R[3], 0, "25 to 40"); CheckEq(R[4], 0, "40 to 60"); CheckEq(R[5], 1, "60 to 90")
end)

Test("Pad.Stats: panels, players and places are counted apart", function()
    local S = Stats.New()
    Stats.Press(S, "menu", "P1", "UpLeft", 1); Stats.Release(S, "P1", "UpLeft", 1.05); Stats.Press(S, "song", "P1", "UpLeft", 1.06)
    Stats.Press(S, "song", "P2", "UpLeft", 1.07)
    CheckEq(S.Rows["menu.P1.UpLeft"][1], 1, "menu"); CheckEq(S.Rows["song.P1.UpLeft"][2], 1, "the bounce belongs to where it happened")
    CheckEq(S.Rows["song.P2.UpLeft"][1], 1, "the other player"); CheckEq(S.Rows["song.P2.UpLeft"][2], 0, "has no bounce")
end)

Test("Pad.Stats: the text goes to a file and back, adding up over the sessions", function()
    local S = Stats.New()
    Stats.Press(S, "song", "P1", "Center", 1); Stats.Release(S, "P1", "Center", 1.1); Stats.Press(S, "song", "P1", "Center", 1.13)
    local Text = Stats.Text(S)
    Check(Text:find("song.P1.Center=2,0,1,0,0,0,0", 1, true), "a row per panel: " .. Text)
    local S2 = Stats.New(Text)
    Stats.Press(S2, "song", "P1", "Center", 50)
    CheckEq(S2.Rows["song.P1.Center"][1], 3, "presses added"); CheckEq(S2.Rows["song.P1.Center"][3], 1, "bounces kept")
    CheckEq(next(Stats.New("garbage\n=,\nx=a,b\n").Rows), nil, "a broken file starts over")
    CheckEq(next(Stats.New(nil).Rows), nil, "no file yet")
end)

Test("Pad.Stats.Event: only the pad's own presses and releases, each once", function()
    -- the reference pad is a keyboard to the engine: no device is left out
    local K = Stats.New()
    Check(Stats.Event(K, "song", { type = "InputEventType_FirstPress", PlayerNumber = "PlayerNumber_P1", button = "Center", DeviceInput = { device = "InputDevice_Key" } }, 1), "a pad seen as a keyboard")
    local S = Stats.New()
    local function E(Type, Device) return { type = "InputEventType_" .. Type, PlayerNumber = "PlayerNumber_P1", button = "Center", DeviceInput = { device = Device or "InputDevice_Joy1" } } end
    local First = E("FirstPress")
    Check(Stats.Event(S, "menu", First, 1), "counted"); Check(not Stats.Event(S, "menu", First, 1.001), "the same event in another handler: once")
    Stats.Event(S, "menu", E("Repeat"), 1.5); Stats.Event(S, "menu", E("Release"), 1.6)
    Stats.Event(S, "menu", nil, 2); Stats.Event(S, "menu", { type = "InputEventType_FirstPress" }, 2)
    CheckEq(S.Rows["menu.P1.Center"][1], 1, "the keyboard, repeats and odd events do not count")
    Stats.Event(S, "menu", E("FirstPress"), 1.63)
    CheckEq(S.Rows["menu.P1.Center"][3], 1, "30 ms after the release")
end)
