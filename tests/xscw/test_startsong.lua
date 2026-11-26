-- Select.StartSong: where song select opens at the start of a new game.

local Start = LoadModule("Select.StartSong.lua")

local function Groups()
    return {
        { Name = "Special", SubGroups = { { Name = "All Tunes", Songs = { 1, 2, 3 } } } },
        { Name = "Group", SubGroups = {
            { Name = "01 - 1ST~3RD", Songs = { "a", "b" } },
            { Name = "16 - PHOENIX", Songs = { "c" } },
            { Name = "17 - PHOENIX 2", Songs = { "d", "e", "f", "g" } },
            { Name = "Zz Custom Pack", Songs = { "h" } },
        } },
    }
end

Test("StartSong: the newest numbered version group, a random song in it", function()
    local M, S, I = Start.Pick(Groups(), function(n) return n end)
    CheckEq(M, 2, "versions category"); CheckEq(S, 3, "17 - PHOENIX 2, not the custom pack after it"); CheckEq(I, 4, "random index from 1..4")
    local _, _, I2 = Start.Pick(Groups(), function(n) return 1 end)
    CheckEq(I2, 1, "random 1")
end)

Test("StartSong: without numbered groups the last version group is used", function()
    local G = Groups(); G[2].SubGroups = { { Name = "Pack A", Songs = { 1 } }, { Name = "Pack B", Songs = { 1, 2 } } }
    local M, S = Start.Pick(G, function(n) return 1 end)
    CheckEq(M, 2, "versions"); CheckEq(S, 2, "last one")
end)

Test("StartSong: nothing to pick without a versions category or songs", function()
    CheckEq(Start.Pick({ { Name = "Special", SubGroups = { { Name = "All Tunes", Songs = { 1 } } } } }, math.random), nil, "no Group category")
    local G = Groups(); G[2].SubGroups[3].Songs = {}
    local M, S = Start.Pick(G, function(n) return 1 end)
    CheckEq(S, 2, "an empty newest group falls back to the next numbered one")
end)

Test("StartSong.Locate: back on the song just played, in the group a player was on", function()
    local G = {
        { Name = "Special", SubGroups = { { Name = "All Tunes", Songs = { "a", "b", "c", "d" } } } },
        { Name = "Group", SubGroups = { { Name = "01 - 1ST~3RD", Songs = { "a", "b" } }, { Name = "17 - PHOENIX 2", Songs = { "c", "d" } } } },
        { Name = "Single", SubGroups = { { Name = "Lv. 10", Songs = { "d", "b" } } } },
    }
    local function Id(s) return s end
    local M, S, I = Start.Locate(G, { { 3, 1 } }, "b", Id)
    CheckEq(M .. "/" .. S .. "/" .. I, "3/1/2", "in the level group the player was on")
    M, S, I = Start.Locate(G, { { 2, 1 }, { 3, 1 } }, "d", Id)
    CheckEq(M .. "/" .. S .. "/" .. I, "3/1/1", "not in the first player's group: the other player's")
    M, S, I = Start.Locate(G, { { 2, 1 } }, "d", Id)
    CheckEq(M .. "/" .. S .. "/" .. I, "2/2/2", "in neither: its version group")
    M, S, I = Start.Locate(G, { { 9, 9 }, { 1, 7 } }, "c", Id)
    CheckEq(M .. "/" .. S .. "/" .. I, "2/2/1", "saved groups that no longer exist are skipped")
    M, S, I = Start.Locate(G, {}, "z", Id)
    CheckEq(M, nil, "a song in no group: nil")
    M, S, I = Start.Locate(G, { { 1, 1 } }, nil, Id)
    CheckEq(M, nil, "no song: nil")
end)

Test("StartSong.Locate: a song only in a special group is found there", function()
    local G = {
        { Name = "Group", SubGroups = { { Name = "17 - PHOENIX 2", Songs = { "c" } } } },
        { Name = "Special", SubGroups = { { Name = "Shortcut", Songs = { "x", "y" } } } },
    }
    local M, S, I = Start.Locate(G, {}, "y", function(s) return s end)
    CheckEq(M .. "/" .. S .. "/" .. I, "2/1/2", "first group that has it")
end)
