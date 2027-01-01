-- PIU/StageBreak.Rules: the arcade's stage break, as rules. Pure Lua.
--
--   MISSES                                          40 misses in a row break a player
--   ShouldBreak(missCombo, failSetting, controller, already) -> boolean
--       true on the miss that reaches MISSES, for a player that has not broken yet, whose
--       fail setting is not off and who is not on the engine's perfect autoplay. It holds
--       after the life bar emptied too (that fails the stage but the song goes on).
--   AllBroke(players, marks) -> boolean
--       every player who joined is marked broken (marks[pn]); this ends the song, plays
--       the "HEY! WHY DON'T YOU JUST GET UP AND DANCE MAN?" animation and skips the score
--       screen. A song that only ended with an empty life bar does neither.
--   Silence(screen)                                 the song's music goes quiet: the engine
--       ends the play but lets the music run until the screen is gone
local R = {}

R.MISSES = 40

function R.ShouldBreak(MissCombo, FailSetting, Controller, Already)
    if Already then return false end
    if Controller == "PlayerController_Autoplay" then return false end
    if FailSetting == "FailType_Off" then return false end
    return (tonumber(MissCombo) or 0) >= R.MISSES
end

function R.AllBroke(Players, Marks)
    if not Players or #Players == 0 or not Marks then return false end
    for _, pn in ipairs(Players) do
        if not Marks[pn] then return false end
    end
    return true
end

function R.Silence(Screen)
    local Sound = Screen.GetSound and Screen:GetSound()
    if Sound then Sound:volume(0) end
end

return R
