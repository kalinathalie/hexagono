-- PIU/StageBreak.Rules: when a player breaks (40 misses in a row) and when the whole
-- stage does (every player who joined broke), which is what ends the song and plays
-- the "HEY! WHY DON'T YOU JUST GET UP AND DANCE MAN?" animation.

local R = LoadModule("PIU/StageBreak.Rules.lua")

Test("StageBreak.ShouldBreak: 40 misses in a row break, 39 do not", function()
    CheckEq(R.MISSES, 40, "the arcade's 40")
    CheckEq(R.ShouldBreak(39, "FailType_ImmediateContinue", "PlayerController_Human", false), false, "39")
    CheckEq(R.ShouldBreak(40, "FailType_ImmediateContinue", "PlayerController_Human", false), true, "40")
    CheckEq(R.ShouldBreak(55, "FailType_Immediate", "PlayerController_Human", false), true, "more than 40")
end)

Test("StageBreak.ShouldBreak: also after the life bar emptied (the stage already failed)", function()
    -- the life bar empties after a few misses and fails the stage; 40 misses still end the song
    CheckEq(R.ShouldBreak(40, "FailType_ImmediateContinue", "PlayerController_Human", false), true, "failed stage, 40 misses")
end)

Test("StageBreak.ShouldBreak: never twice, never with fail off or the old autoplay", function()
    CheckEq(R.ShouldBreak(40, "FailType_ImmediateContinue", "PlayerController_Human", true), false, "already broke")
    CheckEq(R.ShouldBreak(40, "FailType_Off", "PlayerController_Human", false), false, "fail off")
    CheckEq(R.ShouldBreak(40, "FailType_Immediate", "PlayerController_Autoplay", false), false, "autoplay")
    CheckEq(R.ShouldBreak(40, "FailType_Immediate", "PlayerController_Cpu", false), true, "the CPU can break")
    CheckEq(R.ShouldBreak(nil, "FailType_Immediate", "PlayerController_Human", false), false, "no count")
end)

Test("StageBreak.AllBroke: every player who joined broke", function()
    CheckEq(R.AllBroke({ "P1" }, { P1 = true }), true, "one player, broke")
    CheckEq(R.AllBroke({ "P1" }, {}), false, "one player, playing on")
    CheckEq(R.AllBroke({ "P1", "P2" }, { P1 = true }), false, "two players, one broke: the song goes on")
    CheckEq(R.AllBroke({ "P1", "P2" }, { P1 = true, P2 = true }), true, "two players, both broke")
    CheckEq(R.AllBroke({}, { P1 = true }), false, "nobody joined")
    CheckEq(R.AllBroke({ "P1" }, nil), false, "no marks yet")
end)

Test("StageBreak.Silence: the song's music goes quiet, the animation has its own sound", function()
    local Volume = 1
    local Sound = { volume = function(_, v) Volume = v end }
    R.Silence({ GetSound = function() return Sound end })
    CheckEq(Volume, 0, "the music's volume")
    -- an engine without GetSound, or a song with no music loaded, must not stop the break
    Check(pcall(R.Silence, {}), "no GetSound")
    Check(pcall(R.Silence, { GetSound = function() return nil end }), "no sound")
end)

-- ETC. > PASS M and PASS G of the command window
Test("StageBreak.ShouldPass: PASS M at five misses, wherever they are in the song", function()
    CheckEq(R.PASS_MISSES, 5, "the arcade's 5")
    CheckEq(R.ShouldPass("M", 4, 0.5, "PlayerController_Human", false), false, "4"); CheckEq(R.ShouldPass("M", 5, 0.5, "PlayerController_Human", false), true, "5")
    CheckEq(R.ShouldPass("M", 0, 0, "PlayerController_Human", false), false, "M does not look at the life bar")
end)

Test("StageBreak.ShouldPass: PASS G when the life bar is empty", function()
    CheckEq(R.ShouldPass("G", 30, 0.01, "PlayerController_Human", false), false, "almost"); CheckEq(R.ShouldPass("G", 3, 0, "PlayerController_Human", false), true, "empty")
    CheckEq(R.ShouldPass("G", 30, nil, "PlayerController_Human", false), false, "no life yet")
end)

Test("StageBreak.ShouldPass: never without a PASS, twice or on autoplay", function()
    CheckEq(R.ShouldPass(nil, 99, 0, "PlayerController_Human", false), false, "off"); CheckEq(R.ShouldPass("M", 5, 0, "PlayerController_Human", true), false, "already ended")
    CheckEq(R.ShouldPass("M", 5, 0, "PlayerController_Autoplay", false), false, "autoplay"); CheckEq(R.ShouldPass("M", nil, nil, "PlayerController_Human", false), false, "no counts yet")
end)

Test("StageBreak.Scene: what is shown when the song ends early", function()
    CheckEq(R.Scene({ "P1" }, { P1 = "break" }), "break", "40 misses in a row"); CheckEq(R.Scene({ "P1" }, { P1 = "pass" }), "pass", "PASS M or G")
    CheckEq(R.Scene({ "P1", "P2" }, { P1 = "pass", P2 = "pass" }), "pass", "both by PASS"); CheckEq(R.Scene({ "P1", "P2" }, { P1 = "pass", P2 = "break" }), "break", "one of them broke")
    CheckEq(R.Scene({ "P1", "P2" }, { P1 = "pass" }), nil, "the other is still playing"); CheckEq(R.Scene({ "P1" }, {}), nil, "the song ended by itself")
end)

-- The rhythm of the PASS scene
Test("PassScene: four lines, one after the other, all in before the cut and the end", function()
    local Scene = LoadModule("PIU/PassScene.lua"); local Last, LastY = 0, -999
    CheckEq(#Scene.LINES, 4, "HEY!! / IS THIS / REALLY / YOUR BEST?")
    for i, Line in ipairs(Scene.LINES) do
        Check(Line.At > Last, "line " .. i .. " after the one before"); Check(Line.Y > LastY, "and under it"); Last, LastY = Line.At, Line.Y
        local File = io.open("Graphics/Pass/Line " .. i .. " (doubleres).png", "rb"); Check(File ~= nil, "its art is there"); if File then File:close() end
    end
    Check(Scene.CUT >= Last + Scene.LAND, "the light cuts all of them"); Check(Scene.FADE > Scene.CUT + 0.8, "there is time to read"); Check(Scene.LENGTH > Scene.FADE and Scene.LENGTH <= 4.5, "and it is short")
end)
