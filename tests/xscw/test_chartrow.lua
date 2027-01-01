-- Select.ChartRow: the single row of difficulty bubbles (slots, scrolling, colors).

local Row = LoadModule("Select.ChartRow.lua")
local function C(t, m, d) return { Type = t, Meter = m, Description = d or "" } end

Test("ChartRow.MeterText pads to two digits and marks 99", function()
    CheckEq(Row.MeterText(5), "05", "05"); CheckEq(Row.MeterText(17), "17", "17"); CheckEq(Row.MeterText(99), "??", "99")
end)

Test("ChartRow.Kind colors plain singles red and plain doubles green; SP, DP, co-op and half-double keep the theme colors", function()
    CheckEq(Row.Kind(C("Single", 17)), "single", "S"); CheckEq(Row.Kind(C("Single", 17, "SP")), "other", "SP")
    CheckEq(Row.Kind(C("Double", 22)), "double", "D"); CheckEq(Row.Kind(C("Double", 99, "COOP x2")), "other", "coop")
    CheckEq(Row.Kind(C("Double", 20, "DP")), "other", "DP"); CheckEq(Row.Kind(C("Halfdouble", 12)), "other", "HD")
    CheckEq(Row.Kind(C("Single", 10, "S10 NEW")), "single", "label without SP")
end)

Test("ChartRow.Style picks the XSanity ball frames by chart type", function()
    local function S(c) local s = Row.Style(c) return s.Ball .. "/" .. s.Big end
    CheckEq(S(C("Single", 17)), "0/0", "single red / SINGLE")
    CheckEq(S(C("Single", 17, "SP")), "2/1", "single performance purple / SINGLE P")
    CheckEq(S(C("Halfdouble", 12)), "5/2", "half-double cyan / HALF DOUBLE")
    CheckEq(S(C("Double", 22)), "1/3", "double green / DOUBLE")
    CheckEq(S(C("Double", 20, "DP")), "3/4", "double performance blue / DOUBLE P")
    CheckEq(S(C("Double", 99, "COOP x2")), "4/5", "co-op yellow / CO-OP")
    CheckEq(S(C("Double", 99, "DP")), "4/5", "DP at 99 is the co-op chart")
    CheckEq(Row.EmptyBall, 7, "empty slot is the black ball")
    CheckEq(Row.Style(C("Single", 5)).Name, "single", "name single"); CheckEq(Row.Style(C("Double", 9, "DP")).Name, "doublep", "name DP")
    CheckEq(Row.Style(C("Halfdouble", 9)).Name, "half", "name HD"); CheckEq(Row.Style(C("Double", 99, "COOP")).Name, "coop", "name co-op")
end)

Test("ChartRow.MainIndex follows the enabled player who moved last, so the cursor stays visible", function()
    local Index = { P1 = 3, P2 = 14 }
    CheckEq(Row.MainIndex(Index, { P1 = true, P2 = false }, nil), 3, "P2 not playing is ignored")
    CheckEq(Row.MainIndex(Index, { P1 = true, P2 = true }, "P1"), 3, "last mover P1")
    CheckEq(Row.MainIndex(Index, { P1 = true, P2 = true }, "P2"), 14, "last mover P2")
    CheckEq(Row.MainIndex(Index, { P1 = true, P2 = true }, nil), 14, "no mover: the farthest, as before")
    CheckEq(Row.MainIndex(Index, { P1 = false, P2 = false }, nil), 1, "nobody enabled")
    local S = Row.Slots({ C("Single",1), C("Single",2), C("Single",3), C("Single",4), C("Single",5), C("Single",6), C("Single",7),
        C("Double",8), C("Double",9), C("Double",10), C("Double",11), C("Double",12), C("Double",13), C("Double",14) }, 3, 10)
    CheckEq(S.Items[3].Index, 3, "P1 cursor visible in slot 3")
end)

Test("ChartRow.Slots fills 10 slots and scrolls for 14 charts", function()
    local Charts = {}
    for i = 1, 14 do Charts[i] = C(i <= 8 and "Single" or "Double", i) end
    local S = Row.Slots(Charts, 1, 10)
    CheckEq(S.Offset, 0, "no offset"); CheckEq(S.Items[1].Index, 1, "first"); CheckEq(S.Items[10].Index, 10, "tenth")
    CheckEq(S.MoreLeft, false, "no left"); CheckEq(S.MoreRight, true, "right")
    S = Row.Slots(Charts, 12, 10)
    CheckEq(S.Offset, 3, "offset 3"); CheckEq(S.Items[9].Index, 12, "cursor visible"); CheckEq(S.MoreLeft, true, "left")
    S = Row.Slots(Charts, 14, 10)
    CheckEq(S.Offset, 4, "offset 4"); CheckEq(S.Items[10].Index, 14, "last visible"); CheckEq(S.MoreRight, false, "no right")
    S = Row.Slots({ C("Single", 3) }, 1, 10)
    CheckEq(S.Items[1].Index, 1, "one chart"); CheckEq(S.Items[2].Chart, nil, "empty slot"); CheckEq(#S.Items, 10, "always 10 slots")
end)

Test("ChartRow.Move steps the cursor, stops or wraps at the ends, and never moves in READY", function()
    CheckEq(Row.Move(3, 5, -1, false, false), 2, "left")
    CheckEq(Row.Move(3, 5, 1, false, false), 4, "right")
    CheckEq(Row.Move(1, 5, -1, false, false), nil, "left on the first, no wrap: stays")
    CheckEq(Row.Move(5, 5, 1, false, false), nil, "right on the last, no wrap: stays")
    CheckEq(Row.Move(1, 5, -1, true, false), 5, "left on the first, wrap: the last")
    CheckEq(Row.Move(5, 5, 1, true, false), 1, "right on the last, wrap: the first")
    CheckEq(Row.Move(3, 5, -1, false, true), nil, "READY: left does nothing")
    CheckEq(Row.Move(3, 5, 1, true, true), nil, "READY: right does nothing, even with wrap")
    CheckEq(Row.Move(1, 0, 1, true, false), nil, "no charts: stays")
end)

Test("ChartRow.CanStart: the song starts only with every player who joined on READY", function()
    CheckEq(Row.CanStart({ P1 = true }, { "P1" }), true, "one player on READY")
    CheckEq(Row.CanStart({ P1 = false }, { "P1" }), false, "one player, not READY")
    CheckEq(Row.CanStart({ P1 = true, P2 = false }, { "P1", "P2" }), false, "two players, only P1 READY")
    CheckEq(Row.CanStart({ P1 = true }, { "P1", "P2" }), false, "two players, P2 never confirmed")
    CheckEq(Row.CanStart({ P1 = true, P2 = true }, { "P1", "P2" }), true, "both READY")
    CheckEq(Row.CanStart({ P1 = true }, {}), false, "nobody joined")
end)

Test("ChartRow.LevelText: a co-op chart shows its number of players, as in Phoenix", function()
    local function Coop(Desc, Players) return { Type = "Double", Meter = 99, Description = Desc, Players = Players } end
    CheckEq(Row.LevelText(Coop("DP COOP 2P")), "x2", "from the description")
    CheckEq(Row.LevelText(Coop("UCS DP COOP 3P")), "x3", "three players")
    CheckEq(Row.LevelText(Coop("DP COOP 2P", 4)), "x2", "the description wins over the engine's count")
    CheckEq(Row.LevelText(Coop("DP3", 3)), "x3", "the engine's count")
    CheckEq(Row.LevelText(Coop("DP", 1)), "??", "nobody knows")
    CheckEq(Row.LevelText({ Type = "Double", Meter = 20, Description = "" }), "20", "a plain double")
    CheckEq(Row.LevelText({ Type = "Single", Meter = 99, Description = "S1 QUEST", Players = 1 }), "??", "an unrated single")
end)

Test("ChartRow.Info reads the engine's Steps", function()
    local function Steps(Type, Extra)
        local S = { GetStepsType = function() return Type end, GetMeter = function() return 7 end, GetDescription = function() return "d" end }
        for k, v in pairs(Extra or {}) do S[k] = v end
        return S
    end
    CheckEq(Row.Info(Steps("StepsType_Pump_Single")).Type, "Single", "single")
    CheckEq(Row.Info(Steps("StepsType_Pump_Halfdouble")).Type, "Halfdouble", "half-double")
    CheckEq(Row.Info(Steps("StepsType_Pump_Double", { GetNumCoOpPlayers = function() return 3 end })).Players, 3, "co-op players")
    CheckEq(Row.Info(Steps("StepsType_Pump_Double")).Players, nil, "an engine without them")
end)
