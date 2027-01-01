local ShouldReverse = LoadModule("Config.Load.lua")("LifePositionBelow","Save/OutFoxPrefs.ini")

local t = Def.ActorFrame {
    OnCommand=function(self) self:playcommand("UpdateDiscordInfo") end,
    CurrentSongChangedMessageCommand=function(self) self:playcommand("UpdateDiscordInfo") end,
    UpdateDiscordInfoCommand=function(self)
        local pn = GAMESTATE:GetMasterPlayerNumber()
        if GAMESTATE:GetCurrentSong() then
            local title = PREFSMAN:GetPreference("ShowNativeLanguage") and GAMESTATE:GetCurrentSong():GetDisplayMainTitle() or GAMESTATE:GetCurrentSong():GetTranslitFullTitle()
            local songname = title .. " - " .. GAMESTATE:GetCurrentSong():GetDisplayArtist()
            local state = GAMESTATE:IsDemonstration() and "Watching Song" or "Playing Song"
            GAMESTATE:UpdateDiscordProfile(GAMESTATE:GetPlayerDisplayName(pn))
            local stats = STATSMAN:GetCurStageStats()
            if not stats then
                return
            end
            local courselength = function()
                if GAMESTATE:IsCourseMode() then
                    if GAMESTATE:GetPlayMode() ~= "PlayMode_Endless" then
                        return GAMESTATE:GetCurrentCourse():GetDisplayFullTitle() .. " (Song " .. stats:GetPlayerStageStats(pn):GetSongsPassed()+1 .. " of " .. GAMESTATE:GetCurrentCourse():GetEstimatedNumStages() .. ")" or ""
                    end
                    return GAMESTATE:GetCurrentCourse():GetDisplayFullTitle() .. " (Song " .. stats:GetPlayerStageStats(pn):GetSongsPassed()+1 .. ")" or ""
                end
            end
            GAMESTATE:UpdateDiscordSongPlaying(GAMESTATE:IsCourseMode() and courselength() or state, songname, (GAMESTATE:GetCurrentSong():GetLastSecond() - GAMESTATE:GetCurMusicSeconds())/GAMESTATE:GetSongOptionsObject('ModsLevel_Song'):MusicRate())
        end
    end,
    
    LoadActor("StageCount"),

    -- Footer, as on the other screens: FREE PLAY, or the credits in pay mode
    Def.BitmapText {
        Font="Montserrat extrabold 20px",
        InitCommand=function(self) self:xy(SCREEN_CENTER_X, SCREEN_BOTTOM - 12):zoom(0.8):shadowlength(2):queuecommand("Refresh") end,
        CoinInsertedMessageCommand=function(self) self:queuecommand("Refresh") end,
        RefreshCommand=function(self)
            local Free = GAMESTATE:IsEventMode() or GAMESTATE:GetCoinMode() ~= "CoinMode_Pay"
            self:settext(Free and THEME:GetString("ScreenSelectMusicFull", "FreePlay")
                or string.format(THEME:GetString("ScreenSelectMusicFull", "Credits"), GAMESTATE:GetCoins()))
        end,
    },
}

-- the game's logo in the top right corner, as in the arcade (local art)
local Logo = LoadModule("Select.Art.lua")("Phoenix/Logo/PhoenixLogo")
if Logo then
    t[#t+1] = Def.Sprite {
        Texture=Logo,
        InitCommand=function(self) self:scaletofit(1092, 10, 1276, 92):diffusealpha(0) end,
        OnCommand=function(self) self:linear(0.5):diffusealpha(1) end,
    }
end

for pn in ivalues(GAMESTATE:GetHumanPlayers()) do
    -- glow on the receptors of the pressed panels, for any noteskin
    t[#t+1] = LoadActor("ReceptorGlow.lua", pn)
    -- notes the chart marks as hidden stay invisible (still judged)
    t[#t+1] = LoadActor("HiddenNotes.lua", pn)

    local IsDouble = (GAMESTATE:GetCurrentStyle():GetStyleType() == "StyleType_OnePlayerTwoSides")
    local IsCenter = (IsDouble or Center1Player() or GAMESTATE:GetIsFieldCentered(pn))
    local PosX = IsCenter and SCREEN_CENTER_X or THEME:GetMetric(Var "LoadingScreen", "Player" .. ToEnumShortString(pn) .. "OnePlayerOneSideX")
    
    local IsReverse = GAMESTATE:GetPlayerState(pn):GetCurrentPlayerOptions():Reverse() > 0 and ShouldReverse
    local PosY = IsReverse and SCREEN_BOTTOM - 40 or 27
    
    t[#t+1] = Def.ActorFrame {
        InitCommand=function(self)
            self:xy(PosX, PosY)
        end,
        
        LoadActor("LifeMeter", pn)
    }
end

return t
