-- Select.Charts: which of a song's charts the difficulty row offers.
local Charts = LoadModule("Select.Charts.lua")

local function Chart(Type, Meter, Description)
    return {
        GetStepsType = function() return "StepsType_Pump_" .. Type end,
        GetMeter = function() return Meter end,
        GetDescription = function() return Description or "" end,
    }
end
local function Names(List)
    local t = {}
    for i, C in ipairs(List) do t[i] = C:GetStepsType():gsub("StepsType_Pump_", "") .. C:GetMeter() .. C:GetDescription() end
    return table.concat(t, ",")
end
local ALL = { UCS = true, QUEST = true, HIDDEN = true }

Test("Charts.List: singles first, then doubles, by level; couple and routine never", function()
    local List = { Chart("Double", 12), Chart("Single", 9), Chart("Routine", 99), Chart("Single", 3), Chart("Couple", 5), Chart("Halfdouble", 7) }
    CheckEq(Names(Charts.List(List, "", ALL)), "Single3,Single9,Halfdouble7,Double12", "order")
    CheckEq(#List, 6, "the song's own list is left alone")
end)

Test("Charts.List: the Co-op group offers only co-op charts, whatever comes last", function()
    -- a routine chart at the end used to be removed and then looked at again: an error
    local List = { Chart("Single", 9), Chart("Double", 99, "DP COOP 2P"), Chart("Double", 15), Chart("Double", 99, "DP COOP 3P"), Chart("Routine", 99, "x") }
    CheckEq(Names(Charts.List(List, "Co-op", ALL)), "Double99DP COOP 2P,Double99DP COOP 3P", "only co-op")
    CheckEq(#Charts.List(List, "All Tunes", ALL), 4, "elsewhere all of them, but the routine")
end)

Test("Charts.List: hidden kinds go away unless nothing else is left", function()
    local List = { Chart("Single", 9), Chart("Single", 10, "UCS 1"), Chart("Single", 11, "s15 quest"), Chart("Single", 12, "HIDDEN") }
    CheckEq(Names(Charts.List(List, "", { UCS = false, QUEST = false, HIDDEN = false })), "Single9", "all three hidden")
    CheckEq(#Charts.List(List, "", { UCS = false, QUEST = true, HIDDEN = true }), 3, "only UCS hidden")
    CheckEq(#Charts.List({ Chart("Single", 10, "UCS 1") }, "", { UCS = false, QUEST = true, HIDDEN = true }), 1, "only UCS charts: shown anyway")
end)

Test("Charts.List: a song with only couple or routine charts keeps its list (the screen needs one)", function()
    CheckEq(#Charts.List({ Chart("Routine", 99) }, "", ALL), 1, "the routine chart stays")
    CheckEq(#Charts.List({}, "", ALL), 0, "no charts")
end)
