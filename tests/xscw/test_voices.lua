-- Select.Voices: which line of the announcer says the name of a group card.
local Voices = LoadModule("Select.Voices.lua")

Test("Voices.For: the genres and the special groups have a line", function()
    CheckEq(Voices.For("Genre", "K-POP"), "K-Pop", "k-pop"); CheckEq(Voices.For("Genre", "ORIGINAL"), "Original", "original")
    CheckEq(Voices.For("Genre", "WORLD MUSIC"), "World Music", "world music"); CheckEq(Voices.For("Genre", "J-MUSIC"), "J-Music", "j-music")
    CheckEq(Voices.For("Genre", "XROSS"), "Xross", "xross")
    CheckEq(Voices.For("Special", "Remix"), "Remix", "remix"); CheckEq(Voices.For("Special", "Full Song"), "Full Song", "full song")
    CheckEq(Voices.For("Special", "Shortcut"), "Shortcut", "short cut"); CheckEq(Voices.For("Special", "Co-op"), "Co-op", "co-op")
end)

Test("Voices.For: the other cards stay silent", function()
    for _, Card in ipairs({ { "Group", "14 - XX" }, { "Genre", "VARIETY" }, { "Genre", "RISE" }, { "Special", "All Tunes" }, { "Single", "Single 17" },
        { "Title", "K" }, { nil, "Genre" }, { nil, "Special" }, { nil, "Half-Double" }, { nil, "Title" }, { "Genre", nil }, { "Artist", "Remix" }, { "Group", "K-POP" } }) do
        CheckEq(Voices.For(Card[1], Card[2]), nil, tostring(Card[1]) .. " / " .. tostring(Card[2]))
    end
end)

Test("Voices.For: three of the categories have a line", function()
    CheckEq(Voices.For(nil, "Group"), "Series Zone", "versions"); CheckEq(Voices.For(nil, "Single"), "Difficulty Zone Single", "single")
    CheckEq(Voices.For(nil, "Double"), "Difficulty Zone Double", "double")
end)

Test("Voices.DimTime: the music stays down for the whole line: versions and categories are phrases", function()
    CheckEq(Voices.DimTime("Genre"), 1, "a word"); CheckEq(Voices.DimTime("Special"), 1, "a word")
    CheckEq(Voices.DimTime("Group"), 2.2, "a version"); CheckEq(Voices.DimTime(nil), 2.2, "a category")
end)

Test("Voices.SoundIn: the line that comes with a song pack, in its info folder", function()
    CheckEq(Voices.SoundIn({ "banner.png", "Sound.mp3" }), "Sound.mp3", "mp3"); CheckEq(Voices.SoundIn({ "sound.OGG" }), "sound.OGG", "any case")
    CheckEq(Voices.SoundIn({ "info.txt", "sound.mp3.bak" }), nil, "no sound"); CheckEq(Voices.SoundIn({}), nil, "empty folder"); CheckEq(Voices.SoundIn(nil), nil, "no folder")
end)

Test("Voices.PackDir: the folder of the pack, from one of its songs", function()
    CheckEq(Voices.PackDir("/Songs/14 - XX/1653 - Adios/"), "/Songs/14 - XX/", "songs"); CheckEq(Voices.PackDir("/AdditionalSongs/A/B/"), "/AdditionalSongs/A/", "another folder")
    CheckEq(Voices.PackDir(""), nil, "no folder"); CheckEq(Voices.PackDir(nil), nil, "nil")
end)

Test("Voices.Files: every line is listed once and exists in Sounds/Voice", function()
    local Files, Seen = Voices.Files(), {}
    CheckEq(#Files, 12, "count")
    for _, Name in ipairs(Files) do
        Check(not Seen[Name], "once: " .. Name); Seen[Name] = true
        local File = io.open("Sounds/Voice/" .. Name .. ".ogg", "rb")
        Check(File ~= nil, "Sounds/Voice/" .. Name .. ".ogg is there")
        if File then CheckEq(File:read(4), "OggS", Name .. " is an ogg") File:close() end
    end
end)

Test("Voices.DELAY: nobody speaks while a blue panel is held", function()
    local File = io.open("metrics.ini", "r"); local Metrics = File:read("*a"); File:close()
    local Rate = tonumber(Metrics:match("%[ScreenSelectMusicFull%].-RepeatRate=(%d+)"))
    Check(Voices.DELAY > 1 / Rate, "longer than the time between two cards of a held panel"); Check(Voices.DELAY > 1 / 3, "and between three steps a second"); Check(Voices.DELAY <= 0.4, "and still feels immediate")
end)
