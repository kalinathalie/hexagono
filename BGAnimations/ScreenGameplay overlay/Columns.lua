-- Moves the columns of a player's arrows apart when the noteskin is wider than the engine's
-- columns (Modules/Gameplay.Columns.lua): receptors, notes and explosions go together.
local pn = ...
local Columns = LoadModule("Gameplay.Columns.lua")

return Def.Actor {
    OnCommand=function(self)
        local Player = SCREENMAN:GetTopScreen():GetChild("Player" .. ToEnumShortString(pn))
        local Field = Player and Player:GetChild("NoteField")
        if not Field or not Field.get_column_actors then return end
        local Skin = GAMESTATE:GetPlayerState(pn):GetPlayerOptions("ModsLevel_Current"):NoteSkin()
        local Style = GAMESTATE:GetCurrentStyle()
        for i, Column in ipairs(Field:get_column_actors()) do
            Column:addx(Columns.Shift(Skin, Style:GetColumnInfo(pn, i).XOffset))
        end
    end,
}
