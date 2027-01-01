-- Select.SongOrder: the wheel's songs in the group's order or by title (ETC. > TITLE).
local Order = LoadModule("Select.SongOrder.lua")
local A, B, C = { t = "Bee" }, { t = "Adios" }, { t = "Canon D" }
local function Before(x, y) return x.t < y.t end

Test("SongOrder.List: the group's own list, or a copy by title", function()
    local Songs = { A, B, C }
    CheckEq(Order.List(Songs, false, Before), Songs, "the group's own list")
    local Sorted = Order.List(Songs, true, Before)
    CheckEq(Sorted[1], B, "Adios"); CheckEq(Sorted[2], A, "Bee"); CheckEq(Sorted[3], C, "Canon D"); CheckEq(#Sorted, 3, "all of them")
    CheckEq(Songs[1], A, "the group's list is not touched"); CheckEq(Order.List(Songs, true, Before), Sorted, "sorted once for each list")
    CheckEq(#Order.List({}, true, Before), 0, "empty group")
end)

Test("SongOrder.Index: where a song of one list is in the other", function()
    local Songs = { A, B, C }; local Sorted = Order.List(Songs, true, Before)
    CheckEq(Order.Index(Sorted, Songs[1]), 2, "Bee is the second by title"); CheckEq(Order.Index(Songs, Sorted[1]), 2, "and back")
    CheckEq(Order.Index(Songs, {}), 1, "a song that is not there: the first"); CheckEq(Order.Index(Songs, nil), 1, "none")
end)
