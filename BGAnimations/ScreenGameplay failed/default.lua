-- PASS M and PASS G: Pass.lua. Stage break (40 misses in a row): the Phoenix 2 "HEY! WHY DON'T YOU JUST GET UP AND
-- DANCE MAN?" animation when its local video exists (pi/assets/stagebreak.py), else the
-- theme's own animation below. This is a transition loaded with the gameplay screen,
-- so it also gets the screen's own commands when the song starts (On, and Begin, which
-- the engine plays on every screen): the video, sound and fade use a command of their
-- own, StageBreakStart, played once when the transition starts and every player broke
-- (PIUStageBreak, PIU/StageBreak.Rules.lua). The engine also runs this transition when a
-- song ends with every life bar empty: then nothing shows and the score screen follows.

-- A broken play is not saved as a record, and nothing is while the operator's CPU AutoPlay
-- option is on (Modules/Gameplay.CpuAutoPlay.lua): the engine saves the stage's scores when
-- this transition ends, unless the song options say not to. Saving is set again when the
-- next gameplay screen loads.
local CpuAutoPlay = LoadModule("Gameplay.CpuAutoPlay.lua")
local Rules = LoadModule("PIU/StageBreak.Rules.lua")
local function AllBroke() return Rules.AllBroke(GAMESTATE:GetHumanPlayers(), PIUStageBreak) end
local function Scene() return Rules.Scene(GAMESTATE:GetHumanPlayers(), PIUStageBreak) end
local function SaveScores(Save)
    for _, Level in ipairs({ "ModsLevel_Song", "ModsLevel_Current" }) do
        GAMESTATE:GetSongOptionsObject(Level):SaveScore(Save)
    end
end
local function WithoutBrokenScores(Frame)
    return Def.ActorFrame {
        InitCommand=function() SaveScores(CpuAutoPlay.SaveScore(CpuAutoPlayOn(), false)) end,
        StartTransitioningCommand=function()
            local Broken = STATSMAN:GetCurStageStats():AllFailed() or AllBroke()
            if not CpuAutoPlay.SaveScore(CpuAutoPlayOn(), Broken) then SaveScores(false) end
        end,
        Frame,
        -- PASS M and PASS G have a scene of their own, loaded only when somebody has one on
        (PIUPass[PLAYER_1] or PIUPass[PLAYER_2]) and LoadActor("Pass", Scene) or Def.Actor {},
    }
end

local Video = PhoenixStageBreakVideo and PhoenixStageBreakVideo()
if Video then
    local Started = false
    return WithoutBrokenScores(Def.ActorFrame {
        StartTransitioningCommand=function(self)
            local Broke = Scene() == "break"
            Trace("StageBreak: StartTransitioning, scene: " .. tostring(Scene()) .. ", started before: " .. tostring(Started))
            if Started or not Broke then return end
            Started = true
            self:playcommand("StageBreakStart")
        end,
        Def.Sprite {
            StageBreakStartCommand=function(self)
                self:Load(Video.Video):Center():zoomto(SCREEN_WIDTH, SCREEN_HEIGHT)
                local Tex = self:GetTexture()
                if Tex then Tex:loop(false) Tex:position(0) end
                self:SetDecodeMovie(true)
            end,
        },
        Def.Sound { File=Video.Audio, StageBreakStartCommand=function(self) self:play() end },
        -- fades to black over the last 0.3 s, which also sets how long the screen lasts
        Def.Quad {
            InitCommand=function(self) self:FullScreen():diffuse(0, 0, 0, 0) end,
            StageBreakStartCommand=function(self) self:sleep(Video.Length - 0.3):linear(0.3):diffusealpha(1) end,
        },
    })
end

local Started = false
local t = Def.ActorFrame{
    -- only a stage break shows it; a song ended with empty life bars goes straight on
    InitCommand=function(self) self:visible(false) end,
    StartTransitioningCommand=function(self)
        if Started or Scene() ~= "break" then return end
        Started = true
        self:visible(true):playcommand("StageBreakStart")
    end,

    Def.Sprite {
        Texture=THEME:GetPathG("", "Gradient background"),
        StageBreakStartCommand=function(self)
            self:zoomto(SCREEN_WIDTH, SCREEN_HEIGHT):Center()
        end
    },

    Def.Sprite {
        Texture=THEME:GetPathG("", "ParticlesAndEffects/Stars1"),
        StageBreakStartCommand=function(self)
            self:zoom(0.1)
            :diffusealpha(0)
            :sleep(0.5)
            :Center()
            :diffusealpha(0.5)
            :decelerate(1)
            :zoom(0.4)
            :diffusealpha(0)
        end
    },

    Def.Sprite {
        Texture=THEME:GetPathG("", "ParticlesAndEffects/Stars2"),
        StageBreakStartCommand=function(self)
            self:zoom(0.1)
            :diffusealpha(0)
            :sleep(0.5)
            :Center()
            :diffusealpha(0.5)
            :decelerate(1)
            :zoom(0.5)
            :diffusealpha(0)
        end
    },

    Def.Sprite {
        Texture=THEME:GetPathG("", "ParticlesAndEffects/Stars3"),
        StageBreakStartCommand=function(self)
            self:zoom(0.1)
            :diffusealpha(0)
            :sleep(0.5)
            :Center()
            :diffusealpha(0.75)
            :decelerate(1)
            :zoom(0.6)
            :diffusealpha(0)
        end
    },

    Def.Sprite {
        Texture=THEME:GetPathG("", "ParticlesAndEffects/Circle"),
        StageBreakStartCommand=function(self)
            self:xy(SCREEN_CENTER_X, SCREEN_CENTER_Y-100)
            :diffusealpha(0)
            :sleep(0.5)
            :diffusealpha(0.1)
            :sleep(0.25)
            :zoom(0)
            :decelerate(5)
            :diffusealpha(1)
            :zoom(2)
        end
    },
    
    Def.Sprite {
        Texture=THEME:GetPathG("", "ParticlesAndEffects/Circle"),
        StageBreakStartCommand=function(self)
            self:xy(SCREEN_CENTER_X, SCREEN_CENTER_Y+50)
            :diffusealpha(0)
            :sleep(0.5)
            :diffusealpha(0.1)
            :sleep(0.85)
            :zoom(0)
            :decelerate(5)
            :diffusealpha(1)
            :zoom(2)
        end
    },

    Def.Sprite {
        Texture="Hey",
        StageBreakStartCommand=function(self)
            self:xy(SCREEN_CENTER_X, SCREEN_CENTER_Y-150)
            :diffusealpha(0)
            :shadowlength(3)
            :shadowcolor(0,0,0,0.25)
            :zoom(0.7)
            :sleep(0.5 + 0.25)
            :accelerate(0.25)
            :diffusealpha(1)
            :zoom(0.4)
        end
    },

    Def.Sprite {
        Texture="GetUpAndDanceMan",
        StageBreakStartCommand=function(self)
            self:xy(SCREEN_CENTER_X - 10, SCREEN_CENTER_Y+75)
            :diffusealpha(0)
            :shadowlength(3)
            :shadowcolor(0,0,0,0.25)
            :zoom(2)
            :sleep(0.5 + 0.85)
            :accelerate(0.25)
            :diffusealpha(1)
            :zoom(0.8)
        end
    },

    Def.Sound {
        File=THEME:GetPathS("", "Pewwwww"),
        StageBreakStartCommand=function(self)
            self:queuecommand("Play")
        end,
        PlayCommand=function(self) self:play() end
    },

    Def.Sound {
        File="Voice",
        StageBreakStartCommand=function(self)
            self:sleep(0.9)
            :queuecommand("Play")
        end,
        PlayCommand=function(self) self:play() end
    },

    Def.Sound {
        File=THEME:GetPathS("", "Boom"),
        StageBreakStartCommand=function(self)
            self:sleep(1.8)
            :queuecommand("Play")
        end,
        PlayCommand=function(self) self:play() end
    },
    
    Def.Quad {
        StageBreakStartCommand=function(self)
            self:zoomto(SCREEN_WIDTH, SCREEN_HEIGHT)
            :Center():diffuse(1,1,1,1)
            :accelerate(1)
            :diffusealpha(0)
        end
    },
    
    Def.Quad {
        StageBreakStartCommand=function(self)
            self:zoomto(SCREEN_WIDTH, SCREEN_HEIGHT)
            :Center():diffuse(0,0,0,0)
            :sleep(4)
            :decelerate(1)
            :diffusealpha(1)
        end
    }
}

return WithoutBrokenScores(t)
