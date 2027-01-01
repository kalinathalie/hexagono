-- The life bar of Phoenix 2: a rainbow that fills from the outer end (red) toward the center,
-- over navy blue, in a dark frame with green lines, and a blue light that leaves the end of the
-- life on every beat. Art by tools/make_gameplay_art.py; sizes from the official gameplay video.
local pn = ...
local Bar = LoadModule("Gameplay.LifeBar.lua")
local TimingMode = LoadModule("Config.Load.lua")("SmartTimings", "Save/OutFoxPrefs.ini") or "Unknown"
local Scoring = LoadModule("Config.Load.lua")("ScoringSystem", "Save/OutFoxPrefs.ini") or "Old"
local ShouldReverse = LoadModule("Config.Load.lua")("LifePositionBelow", "Save/OutFoxPrefs.ini")
local Prefs = CheckIfUserOrMachineProfile(string.sub(pn, -1) - 1) .. "/OutFoxPrefs.ini"
local ScoreDisplay = LoadModule("Config.Load.lua")("ScoreDisplay", Prefs)
local SongProgress = LoadModule("Config.Load.lua")("SongProgress", Prefs)
local UsesPump = string.find(TimingMode, "Pump") ~= nil
local ProLifebar = LoadModule("Config.Load.lua")("ProLifebar", Prefs) and UsesPump

local Side = pn == PLAYER_2 and 1 or -1
local IsDouble = GAMESTATE:GetCurrentStyle():GetStyleType() == "StyleType_OnePlayerTwoSides"
-- the frame art is 386 x 36 with a hole of 372 x 19; in double the bar is about twice as long
local FrameW, FrameH, Border = IsDouble and 746 or 386, 36, 7
local LifeW, LifeH = FrameW - Border * 2, 19
local IsReverse = GAMESTATE:GetPlayerState(pn):GetCurrentPlayerOptions():Reverse() > 0 and ShouldReverse
local Hidden = IsReverse and 100 or -100
local Level = GAMESTATE:GetCurrentSteps(pn):GetMeter()

local State = nil

local t = Def.ActorFrame {
    InitCommand=function(self) self:addy(Hidden) end,
    OnCommand=function(self) self:easeoutexpo(1):addy(-Hidden):playcommand("Refresh", { Player = pn, Life = 0.5 }) end,

    -- Sent by the Pump gauge (Modules/PIU/Gameplay.Life.lua), whose life is not the engine's
    UpdateLifeMessageCommand=function(self, params) self:playcommand("Refresh", params) end,
    -- Without a Pump timing mode the engine's own life counts
    LifeChangedMessageCommand=function(self, params)
        if not UsesPump then self:playcommand("Refresh", { Player = params.Player, Life = params.LifeMeter:GetLife() }) end
    end,

    RefreshCommand=function(self, params)
        if not params or params.Player ~= pn then return end
        local Fill = Bar.Fill(params.Life)
        self:GetChild("Life"):stoptweening():linear(0.1):cropright(1 - Fill)
        self:GetChild("Cursor"):stoptweening():linear(0.1):x(Bar.EndX(Fill, LifeW, Side))
        if ProLifebar then
            self:GetChild("Reserve"):stoptweening():linear(0.1):cropright(1 - Bar.Overflow(params.Life, Level))
        end
        local New = Bar.State(params.Life)
        if New ~= State then
            State = New
            self:GetChild("Danger"):visible(New == "danger")
            self:GetChild("Full"):visible(New == "full")
            self:GetChild("Cursor"):visible(New ~= "full")
        end
    end,

    Def.Sprite { Texture=THEME:GetPathG("", "Gameplay/Life empty"), InitCommand=function(self) self:zoomto(LifeW, LifeH) end },
    Def.Quad {
        Name="Danger",
        InitCommand=function(self)
            self:zoomto(LifeW, LifeH):diffuse(color("#ff1e1e")):visible(false)
                :diffuseshift():effectcolor1(color("1,0.1,0.1,0.55")):effectcolor2(color("1,0.1,0.1,0")):effectclock("beat")
        end,
    },
    -- drawn from the left; player 2's is mirrored
    Def.Sprite {
        Name="Life", Texture=THEME:GetPathG("", "Gameplay/Life fill"),
        InitCommand=function(self) self:zoomto(LifeW, LifeH):rotationy(Side == 1 and 180 or 0):cropright(0.5) end,
    },
    -- full life: a white shine on the beat
    Def.Quad {
        Name="Full",
        InitCommand=function(self)
            self:zoomto(LifeW, LifeH):blend("BlendMode_Add"):visible(false)
                :diffuseshift():effectcolor1(color("1,1,1,0.35")):effectcolor2(color("1,1,1,0")):effectclock("beat")
        end,
    },
    Def.Quad {
        Name="Reserve",
        InitCommand=function(self)
            self:zoomto(LifeW, 4):y(LifeH / 2 - 2):rotationy(Side == 1 and 180 or 0):diffuse(color("1,1,1,0.9")):cropright(1):visible(ProLifebar and true or false)
        end,
    },

    -- the frame: both ends as drawn, the straight middle stretched to the bar's length
    Def.Sprite { Texture=THEME:GetPathG("", "Gameplay/Life frame"), InitCommand=function(self) self:x(-FrameW / 2 + 48):customtexturerect(0, 0, 96 / 386, 1):zoomto(96, FrameH) end },
    Def.Sprite { Texture=THEME:GetPathG("", "Gameplay/Life frame"), InitCommand=function(self) self:customtexturerect(96 / 386, 0, 290 / 386, 1):zoomto(FrameW - 192, FrameH) end },
    Def.Sprite { Texture=THEME:GetPathG("", "Gameplay/Life frame"), InitCommand=function(self) self:x(FrameW / 2 - 48):customtexturerect(290 / 386, 0, 1, 1):zoomto(96, FrameH) end },

    Def.Sprite {
        Name="Cursor", Texture=THEME:GetPathG("", "Gameplay/Life cursor"),
        InitCommand=function(self)
            self:blend("BlendMode_Add"):bounce():effectmagnitude(-Side * 34, 0, 0):effectclock("beat")
        end,
    },

    Def.BitmapText {
        Font="Montserrat semibold 20px",
        InitCommand=function(self)
            self:xy(FrameW / 2 - Border - 4, 0):zoom(0.7):halign(1):diffuse(Color.White):shadowlength(1)
        end,
        JudgmentMessageCommand=function(self, params)
            if pn == params.Player and ScoreDisplay == "Percent" then
                local PSS = STATSMAN:GetCurStageStats():GetPlayerStageStats(pn)
                local Total = PSS:GetCurrentPossibleDancePoints()
                self:settext(Total ~= 0 and (math.floor(PSS:GetActualDancePoints() / Total * 10000) / 100 .. "%") or "0%")
            end
        end,
        UpdateScoreMessageCommand=function(self, params)
            if pn == params.Player and ScoreDisplay == "Score" then
                self:settext(Scoring == "New" and FormatScore(params.Score) or params.Score)
            end
        end,
    },
}

if SongProgress then
    t[#t+1] = Def.SongMeterDisplay {
        InitCommand=function(self) self:SetStreamWidth(LifeW):y(FrameH / 2 + 2) end,
        Stream=Def.Quad { InitCommand=function(self) self:zoomto(384, 2):diffuse(Color.Yellow) end },
    }
end

return t
