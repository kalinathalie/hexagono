-- PIU/StageBreak.Rules: the arcade's stage break, as rules. Pure Lua.
--
--   MISSES                                          40 misses in a row break a player
--   ShouldBreak(missCombo, failSetting, controller, already) -> boolean
--       true on the miss that reaches MISSES, for a player that has not broken yet, whose
--       fail setting is not off and who is not on the engine's perfect autoplay. It holds
--       after the life bar emptied too (that fails the stage but the song goes on).
--   PASS_MISSES, ShouldPass(pass, misses, life, controller, already) -> boolean
--       the PASS of the command window, for who wants to start again soon: "M" ends the play at
--       5 misses, wherever they are in the song, "G" when the life bar is empty. What follows is
--       a stage break. The player asked for it, so it does not depend on the fail setting
--   AllBroke(players, marks) -> boolean
--       every player who joined is marked broken (marks[pn]); this ends the song, plays
--       the "HEY! WHY DON'T YOU JUST GET UP AND DANCE MAN?" animation and skips the score
--       screen. A song that only ended with an empty life bar does neither.
--   Scene(players, marks) -> "break", "pass" or nil
--       what is shown at the end: marks[pn] is "break" (40 misses) or "pass". The PASS scene only
--       when nobody broke; nil while somebody plays on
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

R.PASS_MISSES = 5

function R.ShouldPass(Pass, Misses, Life, Controller, Already)
    if Already or Controller == "PlayerController_Autoplay" then return false end
    if Pass == "M" then return (tonumber(Misses) or 0) >= R.PASS_MISSES end
    if Pass == "G" then return (tonumber(Life) or 1) <= 0 end
    return false
end

function R.AllBroke(Players, Marks)
    if not Players or #Players == 0 or not Marks then return false end
    for _, pn in ipairs(Players) do
        if not Marks[pn] then return false end
    end
    return true
end

function R.Scene(Players, Marks)
    if not R.AllBroke(Players, Marks) then return nil end
    for _, pn in ipairs(Players) do
        if Marks[pn] ~= "pass" then return "break" end
    end
    return "pass"
end

function R.Silence(Screen)
    local Sound = Screen.GetSound and Screen:GetSound()
    if Sound then Sound:volume(0) end
end

return R
