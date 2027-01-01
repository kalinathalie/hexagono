-- Select.Voices: the announcer says the name of the group card the wheel stops on
-- (Sounds/Voice/<name>.ogg). Pure Lua.
--
--   For(Category, SubName) -> file name without extension, or nil: most cards have no line.
--       Category and SubName as in Select.GroupCards
--   Files() -> the file names, in order
--   DELAY   seconds the wheel must stay on a card: passing by is silent. Nor does it speak while a
--       blue panel is held, which starts to scroll after half a second
local Voices = {}

Voices.DELAY = 0.35

local LINES = {
    ["Genre"] = { ["ORIGINAL"] = "Original", ["K-POP"] = "K-Pop", ["WORLD MUSIC"] = "World Music", ["J-MUSIC"] = "J-Music", ["XROSS"] = "Xross" },
    ["Special"] = { ["Remix"] = "Remix", ["Full Song"] = "Full Song", ["Shortcut"] = "Shortcut", ["Co-op"] = "Co-op" },
}

function Voices.For(Category, SubName)
    local Lines = Category and LINES[Category]
    return Lines and SubName and Lines[SubName] or nil
end

function Voices.Files()
    local Out = {}
    for _, Lines in pairs(LINES) do
        for _, Name in pairs(Lines) do Out[#Out + 1] = Name end
    end
    table.sort(Out)
    return Out
end

return Voices
