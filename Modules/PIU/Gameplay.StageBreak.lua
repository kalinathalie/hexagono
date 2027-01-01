--[[
    Arcade fail rules, for players whose fail setting is not Off (PIU/StageBreak.Rules.lua):
    - the life bar emptying does not stop the song but breaks the grade: the
      player runs on FailType_ImmediateContinue, so the engine marks the stage
      failed when the K-Pump gauge (Gameplay.Life.lua) reaches 0 and the score
      screen shows the broken (grey) grade;
    - 40 misses in a row (taps, hold checkpoints and let-go holds, as the engine's
      miss combo counts them) break the player: the fail type goes back to
      FailType_Immediate, the life is set to 0 and PIUStageBreak[pn] marks it, so
      the gauge does not refill it. When every player who joined has broken, the
      song ends here with SM_BeginFailed: the engine would not end it by itself
      once the life bar had already failed the stage. That message does not stop the
      music, so it is silenced first. The "failed" transition then plays the stage
      break animation and the score screen is skipped.
    - PASS M and PASS G (command window, ETC.) do the same with a limit the player chose:
      5 misses in the song, or an empty life bar (PIUPass[pn], Scripts/04 Main.lua).
    OutFox reads the FailOnMissCombo metric but does not act on it, hence this actor.
]]
local Rules = LoadModule("PIU/StageBreak.Rules.lua")

PIUStageBreak = PIUStageBreak or {}

local function SetFail(pn, FailType)
    local State = GAMESTATE:GetPlayerState(pn)
    for _, Level in ipairs({ "ModsLevel_Song", "ModsLevel_Current" }) do
        State:GetPlayerOptions(Level):FailSetting(FailType)
    end
end

return function(pn)
    local function Controller() return GAMESTATE:GetPlayerState(pn):GetPlayerController() end
    local function Break(Mark, Why)
        PIUStageBreak[pn] = Mark
        Trace("StageBreak: " .. ToEnumShortString(pn) .. " " .. Why)
        SetFail(pn, "FailType_Immediate")
        local Screen = SCREENMAN:GetTopScreen()
        local Player = Screen:GetChild("Player" .. ToEnumShortString(pn))
        if Player then Player:SetLife(0) end
        if Rules.AllBroke(GAMESTATE:GetHumanPlayers(), PIUStageBreak) then
            Trace("StageBreak: everyone broke, ending the song")
            Rules.Silence(Screen)
            Screen:PostScreenMessage("SM_BeginFailed", 0)
        end
    end

    return Def.Actor {
        InitCommand=function(self) PIUStageBreak[pn] = nil end,   -- new song
        OnCommand=function(self)
            local Options = GAMESTATE:GetPlayerState(pn):GetPlayerOptions("ModsLevel_Current")
            if Options:FailSetting() ~= "FailType_Off" then SetFail(pn, "FailType_ImmediateContinue") end
        end,
        JudgmentMessageCommand=function(self, params)
            if params.Player ~= pn then return end
            local Stats = STATSMAN:GetCurStageStats():GetPlayerStageStats(pn)
            local Misses = Stats:GetTapNoteScores("TapNoteScore_Miss") + Stats:GetTapNoteScores("TapNoteScore_CheckpointMiss")
            local Fail = GAMESTATE:GetPlayerState(pn):GetPlayerOptions("ModsLevel_Current"):FailSetting()
            if Rules.ShouldBreak(Stats:GetCurrentMissCombo(), Fail, Controller(), PIUStageBreak[pn]) then
                Break("break", "missed " .. Rules.MISSES .. " in a row")
            elseif PIUPass[pn] == "M" and Rules.ShouldPass("M", Misses, nil, Controller(), PIUStageBreak[pn]) then
                Break("pass", "PASS M: " .. Misses .. " misses")
            end
        end,
        -- the gauge of Gameplay.Life.lua
        UpdateLifeMessageCommand=function(self, params)
            if params.Player ~= pn or PIUPass[pn] ~= "G" then return end
            if Rules.ShouldPass("G", nil, params.Life, Controller(), PIUStageBreak[pn]) then Break("pass", "PASS G: the life bar is empty") end
        end,
    }
end
