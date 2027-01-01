-- "HEY!! IS THIS REALLY YOUR BEST?": shown when PASS M or PASS G (command window, ETC.) ended the
-- song. The rhythm is in Modules/PIU/PassScene.lua, the art in Graphics/Pass
-- (tools/make_pass_art.py). Its last tween sets how long the screen stays.
local Scene = ...                       -- () -> "break", "pass" or nil (PIU/StageBreak.Rules.lua)
local P = LoadModule("PIU/PassScene.lua")
local function G(File) return THEME:GetPathG("", "Pass/" .. File) end
local COLORS = { color("#5aff8c"), color("#28dcff"), color("#c8ff46"), color("#ffffff") }

local Started = false
local t = Def.ActorFrame {
    InitCommand=function(self) self:visible(false) end,
    StartTransitioningCommand=function(self)
        if Started or Scene() ~= "pass" then return end
        Started = true
        self:visible(true):playcommand("PassStart")
    end,

    Def.Sprite {
        Texture=G("Back"),
        PassStartCommand=function(self)
            self:Center():zoomto(SCREEN_WIDTH * 1.25, SCREEN_HEIGHT * 1.25):linear(P.LENGTH):zoomto(SCREEN_WIDTH * 1.02, SCREEN_HEIGHT * 1.02)
        end,
    },
}

-- Out-of-focus lights: they burst from the middle and then float
math.randomseed(7)
for i = 1, 30 do
    local Angle, Far = math.random() * math.pi * 2, 0.35 + math.random() * 0.75
    local X, Y = math.cos(Angle) * Far * SCREEN_WIDTH * 0.52, math.sin(Angle) * Far * SCREEN_HEIGHT * 0.55
    local Size, Alpha = 12 + math.random() ^ 2 * 62, 0.25 + math.random() * 0.45
    local DX, DY = (math.random() - 0.5) * 70, -20 - math.random() * 60
    t[#t + 1] = Def.Sprite {
        Texture=G("Light"),
        InitCommand=function(self) self:blend("BlendMode_Add"):diffuse(COLORS[i % #COLORS + 1]) end,
        PassStartCommand=function(self)
            self:xy(SCREEN_CENTER_X, SCREEN_CENTER_Y):zoomto(4, 4):diffusealpha(0.9):decelerate(0.55)
                :xy(SCREEN_CENTER_X + X, SCREEN_CENTER_Y + Y):zoomto(Size, Size):diffusealpha(Alpha)
                :linear(P.LENGTH - 0.55):addx(DX):addy(DY)
        end,
    }
end

local Words = Def.ActorFrame {
    InitCommand=function(self) self:Center():rotationz(P.TILT) end,
    -- a hit when the light cuts them, then they drift closer
    PassStartCommand=function(self)
        self:sleep(P.CUT):linear(0.03):addx(9):addy(-5):linear(0.03):addx(-15):addy(8):linear(0.04):addx(6):addy(-3)
            :linear(P.LENGTH - P.CUT - 0.1):zoom(1.05)
    end,
}
for i, Line in ipairs(P.LINES) do
    Words[#Words + 1] = Def.Sprite {
        Texture=G("Line " .. i),
        InitCommand=function(self) self:y(Line.Y):diffusealpha(0) end,
        PassStartCommand=function(self)
            self:zoom(1.9):sleep(Line.At):diffusealpha(0.2):accelerate(P.LAND):zoom(1):diffusealpha(1)
        end,
    }
    -- it flashes as it lands
    Words[#Words + 1] = Def.Sprite {
        Texture=G("Line " .. i),
        InitCommand=function(self) self:y(Line.Y):diffusealpha(0):blend("BlendMode_Add") end,
        PassStartCommand=function(self)
            self:sleep(Line.At + P.LAND):diffusealpha(1):decelerate(0.3):diffusealpha(0):zoom(1.08)
        end,
    }
end
Words[#Words + 1] = Def.Sprite {
    Texture=G("Slash"),
    InitCommand=function(self) self:blend("BlendMode_Add"):diffusealpha(0):rotationz(-14) end,
    PassStartCommand=function(self)
        self:zoomx(0.05):sleep(P.CUT - 0.06):diffusealpha(1):decelerate(0.12):zoomx(1.1):linear(0.35):zoomy(0.1):diffusealpha(0)
    end,
}
t[#t + 1] = Words

-- white at the cut of the play, a breath of light at the cut of the words, black at the end
t[#t + 1] = Def.Quad {
    PassStartCommand=function(self)
        self:FullScreen():diffuse(color("#e8fff0")):decelerate(0.5):diffusealpha(0):sleep(P.CUT - 0.5):diffusealpha(0.35):decelerate(0.25):diffusealpha(0)
    end,
}
t[#t + 1] = Def.Quad {
    InitCommand=function(self) self:FullScreen():diffuse(0, 0, 0, 0) end,
    PassStartCommand=function(self) self:sleep(P.FADE):linear(P.LENGTH - P.FADE):diffusealpha(1) end,
}

local function Hit(File, At)
    return Def.Sound {
        File=THEME:GetPathS("", File),
        PassStartCommand=function(self) self:sleep(At):queuecommand("Play") end,
        PlayCommand=function(self) self:play() end,
    }
end
t[#t + 1] = Hit("Pewwwww", 0)
t[#t + 1] = Hit("Boom", P.LINES[1].At + 0.06)
t[#t + 1] = Hit("Boom", P.CUT - 0.04)

return t
