-- Select.StartSong: song select opens on a random song of the newest version
-- at the start of every new game. Pure Lua.
--
--   Pick(groups, random) -> mainIndex, subIndex, songIndex  (or nil)
--       groups = GroupsList; random(n) -> 1..n (math.random)
--       The newest version is the "Group" subgroup with the highest leading
--       number ("17 - PHOENIX 2"); custom packs without a number are skipped,
--       unless no group has one. Empty groups are skipped.
--   Locate(groups, candidates, key, keyOf) -> mainIndex, subIndex, songIndex  (or nil)
--       where song select opens after a song: the song played (key, compared with
--       keyOf(song)), in the first of the candidates {main, sub} (each player's saved
--       group) that has it, else its version group ("Group"), else any group.

local Start = {}

function Start.Pick(groups, random)
    for Main, Category in ipairs(groups or {}) do
        if Category.Name == "Group" then
            local Best, BestNumber = nil, -1
            for Sub, Group in ipairs(Category.SubGroups) do
                local Number = tonumber(tostring(Group.Name):match("^(%d+)"))
                if Number and #(Group.Songs or {}) > 0 and Number > BestNumber then Best, BestNumber = Sub, Number end
            end
            if not Best then
                for Sub = #Category.SubGroups, 1, -1 do
                    if #(Category.SubGroups[Sub].Songs or {}) > 0 then Best = Sub break end
                end
            end
            if not Best then return nil end
            return Main, Best, random(#Category.SubGroups[Best].Songs)
        end
    end
    return nil
end

local function IndexIn(Songs, Key, KeyOf)
    for i, Song in ipairs(Songs or {}) do
        if KeyOf(Song) == Key then return i end
    end
    return nil
end

function Start.Locate(groups, candidates, key, keyOf)
    if key == nil then return nil end
    groups = groups or {}
    for _, C in ipairs(candidates or {}) do
        local Category = groups[C[1]]
        local Group = Category and Category.SubGroups and Category.SubGroups[C[2]]
        local I = Group and IndexIn(Group.Songs, key, keyOf)
        if I then return C[1], C[2], I end
    end
    local Order = {}
    for Main, Category in ipairs(groups) do
        if Category.Name == "Group" then table.insert(Order, 1, Main) else Order[#Order + 1] = Main end
    end
    for _, Main in ipairs(Order) do
        for Sub, Group in ipairs(groups[Main].SubGroups or {}) do
            local I = IndexIn(Group.Songs, key, keyOf)
            if I then return Main, Sub, I end
        end
    end
    return nil
end

return Start
