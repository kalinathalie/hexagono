-- Select.Voices: the announcer says the name of the group card the wheel stops on
-- (Sounds/Voice/<name>.ogg). Pure Lua.
--
--   For(Category, SubName) -> file name without extension, or nil: most cards have no line.
--       Category and SubName as in Select.GroupCards (Category nil: the card of a category)
--   SoundIn(Files) -> the first sound of a list of file names, or nil. Song packs may bring the
--       announcer's line for their version in <pack>/info
--   PackDir(SongDir) -> the pack's folder, from the folder of one of its songs
--   DimTime(Category) -> seconds the music stays down for a line of that category
--   Files() -> the file names, in order
--   DELAY   seconds the wheel must stay on a card: passing by is silent. Nor does it speak while a
--       blue panel is held, which starts to scroll after half a second
local Voices = {}

Voices.DELAY = 0.35

local CATEGORIES = { ["Group"] = "Series Zone", ["Single"] = "Difficulty Zone Single", ["Double"] = "Difficulty Zone Double" }
local LINES = {
    ["Genre"] = { ["ORIGINAL"] = "Original", ["K-POP"] = "K-Pop", ["WORLD MUSIC"] = "World Music", ["J-MUSIC"] = "J-Music", ["XROSS"] = "Xross" },
    ["Special"] = { ["Remix"] = "Remix", ["Full Song"] = "Full Song", ["Shortcut"] = "Shortcut", ["Co-op"] = "Co-op" },
}

function Voices.For(Category, SubName)
    local Lines = CATEGORIES
    if Category then Lines = LINES[Category] end
    return Lines and SubName and Lines[SubName] or nil
end

function Voices.SoundIn(Files)
    for _, Name in ipairs(Files or {}) do
        local Ext = Name:lower():match("%.(%w+)$")
        if Ext == "ogg" or Ext == "mp3" or Ext == "wav" then return Name end
    end
    return nil
end

function Voices.DimTime(Category)
    return LINES[Category or ""] and 1 or 2.2
end

function Voices.PackDir(SongDir)
    return tostring(SongDir or ""):match("^(.+/)[^/]+/$")
end

function Voices.Files()
    local Out = {}
    for _, Name in pairs(CATEGORIES) do Out[#Out + 1] = Name end
    for _, Lines in pairs(LINES) do
        for _, Name in pairs(Lines) do Out[#Out + 1] = Name end
    end
    table.sort(Out)
    return Out
end

return Voices
