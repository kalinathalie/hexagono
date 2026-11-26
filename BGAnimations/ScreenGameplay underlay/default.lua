local TimingMode = LoadModule("Config.Load.lua")("SmartTimings","Save/OutFoxPrefs.ini") or "Unknown"
local Scoring = LoadModule("Config.Load.lua")("ScoringSystem", "Save/OutFoxPrefs.ini") or "Old"

-- the notes are loaded by now: the player's own noteskin goes back to the profile
-- (a co-op chart was switched to the co-op one, Scripts/04 Main.lua)
local t = Def.ActorFrame { OnCommand=function(self) RestoreCoopNoteSkins() end }

if LoadModule("Config.Load.lua")("StarField","Save/OutFoxPrefs.ini") then
    t[#t+1] = Def.ActorFrame {
        LoadActor("StarField.lua")
    }
end

t[#t+1] = Def.ActorFrame {
    LoadActor("ScreenFilter.lua")
}

for pn in ivalues(GAMESTATE:GetHumanPlayers()) do
    local NPSData = LoadModule("Chart.Density.lua")(pn)
    NPSData:GenerateData()
    
    t[#t+1] = Def.ActorFrame {
        LoadModule("PIU/Gameplay." .. Scoring .. "Score.lua")(pn),
        LoadActor("NameBadge.lua", pn)
    }
    
    if LoadModule("Config.Load.lua")("MeasureCounter",CheckIfUserOrMachineProfile(string.sub(pn,-1)-1).."/OutFoxPrefs.ini") then
        t[#t+1] = Def.ActorFrame { LoadActor("MeasureCount.lua", {Player = pn, NoteData = NPSData}) }
    end
    
    -- 40 misses in a row by every player end the song (an empty life bar only breaks the grade)
    t[#t+1] = LoadModule("PIU/Gameplay.StageBreak.lua")(pn)

    if string.find(TimingMode, "Pump") then
        t[#t+1] = Def.ActorFrame { LoadModule("PIU/Gameplay.Life.lua")(pn) }
    end
end

return t
