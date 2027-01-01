-- Select.SongOrder: the order of the wheel's songs: the group's own, or by title (ETC. > TITLE in
-- the command window). Pure Lua.
--
--   List(Songs, ByTitle, Before) -> Songs, or a copy sorted with Before(a, b). A list is sorted
--       once: the same copy comes back every time
--   Index(List, Song) -> the song's place in the list, 1 when it is not there
local Order = {}

local Sorted = setmetatable({}, { __mode = "k" })

function Order.List(Songs, ByTitle, Before)
    if not ByTitle then return Songs end
    if not Sorted[Songs] then
        local Copy = {}
        for i, Song in ipairs(Songs) do Copy[i] = Song end
        table.sort(Copy, Before)
        Sorted[Songs] = Copy
    end
    return Sorted[Songs]
end

function Order.Index(List, Song)
    for i, Other in ipairs(List) do
        if Other == Song then return i end
    end
    return 1
end

return Order
