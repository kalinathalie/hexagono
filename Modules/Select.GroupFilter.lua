-- Select.GroupFilter: the groups the song select offers. Pure Lua.
--
--   Playable(groups, isPlayable) -> groups   a copy with only the songs isPlayable(song)
--       accepts, without the groups and categories this empties. A song is in about ten
--       groups (version, genre, letter, one per level...): it is asked about once.
--   ForPlayers(groups, numPlayers) -> groups
--       With two players (versus, one pad each) Double and Half-Double charts are
--       not playable, and co-op charts are for one player: the Double and
--       Half-Double categories and the Special "Co-op" group are removed.
--       Categories left without groups are removed. The list is changed in place.

local Filter = {}

local TWO_PLAYER_HIDDEN = { ["Double"] = true, ["Half-Double"] = true }

local function CopyBut(Table, Key, Value)
    local Out = {}
    for k, v in pairs(Table) do Out[k] = v end
    Out[Key] = Value
    return Out
end

function Filter.Playable(groups, isPlayable)
    local Known, Out = {}, {}
    for _, Main in ipairs(groups) do
        local SubGroups = {}
        for _, Sub in ipairs(Main.SubGroups) do
            local Songs = {}
            for _, Song in ipairs(Sub.Songs) do
                if Known[Song] == nil then Known[Song] = isPlayable(Song) and true or false end
                if Known[Song] then Songs[#Songs + 1] = Song end
            end
            if #Songs > 0 then SubGroups[#SubGroups + 1] = CopyBut(Sub, "Songs", Songs) end
        end
        if #SubGroups > 0 then Out[#Out + 1] = CopyBut(Main, "SubGroups", SubGroups) end
    end
    return Out
end

function Filter.ForPlayers(groups, numPlayers)
    if numPlayers < 2 then return groups end
    for i = #groups, 1, -1 do
        local Main = groups[i]
        if TWO_PLAYER_HIDDEN[Main.Name] then
            table.remove(groups, i)
        else
            for j = #Main.SubGroups, 1, -1 do
                if Main.SubGroups[j].Name == "Co-op" then table.remove(Main.SubGroups, j) end
            end
            if #Main.SubGroups == 0 then table.remove(groups, i) end
        end
    end
    return groups
end

return Filter
