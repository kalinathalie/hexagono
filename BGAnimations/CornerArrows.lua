-- Corner arrows in the Phoenix layout: red BACK arrows at the top corners (they open the group
-- wheel, and turn grey while it is open), blue SHIFT arrows at the bottom corners (they move the
-- wheel). The art is tools/make_select_art.py's: 112 x 112, its tip 8 pixels from the corner, and
-- the arrow ends near x 103, clear of the player bars that start at x 148.
-- The slide-in runs on the outer frame and the pulse on an inner frame, so a pulse never
-- interrupts the slide.
local Edge = 56

local function Art(File, More)
    return Def.Sprite { Texture=THEME:GetPathG("", "CornerArrows/" .. File) } .. (More or {})
end

local function Arrow(Name, IsTop, IsRight)
    local X = IsRight and (SCREEN_RIGHT - Edge) or Edge
    local Y = IsTop and Edge or (SCREEN_BOTTOM - Edge)
    local OffX = X + (IsRight and 144 or -144)
    local OffY = Y + (IsTop and -144 or 144)
    local File = (IsTop and "top " or "bottom ") .. (IsRight and "right" or "left")
    local function Fade(Open, Closed)
        return {
            InitCommand=function(self) self:diffusealpha(Closed) end,
            OpenGroupWheelMessageCommand=function(self) self:stoptweening():linear(0.2):diffusealpha(Open) end,
            CloseGroupWheelMessageCommand=function(self) self:stoptweening():linear(0.2):diffusealpha(Closed) end,
        }
    end
    return Def.ActorFrame {
        Name=Name,
        InitCommand=function(self) self:xy(OffX, OffY) end,
        OnCommand=function(self) self:easeoutexpo(1):xy(X, Y) end,
        OffCommand=function(self) self:stoptweening():easeoutexpo(1):xy(OffX, OffY) end,

        Def.ActorFrame {
            Name="Pulse",
            PulseCommand=function(self) self:stoptweening():zoom(1.12):linear(0.25):zoom(1) self:GetChild("Flash"):playcommand("Flash") end,
            Art(File, IsTop and Fade(0, 1) or nil),
            IsTop and Art(File .. " grey", Fade(1, 0)) or Def.Actor {},
            -- lights up on a press
            Art(File, {
                Name="Flash",
                InitCommand=function(self) self:blend("BlendMode_Add"):visible(false) end,
                FlashCommand=function(self) self:stoptweening():visible(true):diffusealpha(0.8):linear(0.25):diffusealpha(0):queuecommand("Rest") end,
                RestCommand=function(self) self:visible(false) end,
            }),
        },
    }
end

return Def.ActorFrame {
    Arrow("BackLeft", true, false) .. {
        SongUnchosenMessageCommand=function(self) self:GetChild("Pulse"):playcommand("Pulse") end,
        OpenGroupWheelMessageCommand=function(self) self:GetChild("Pulse"):playcommand("Pulse") end,
    },
    Arrow("BackRight", true, true) .. {
        SongUnchosenMessageCommand=function(self) self:GetChild("Pulse"):playcommand("Pulse") end,
        OpenGroupWheelMessageCommand=function(self) self:GetChild("Pulse"):playcommand("Pulse") end,
    },
    Arrow("ShiftLeft", false, false) .. {
        ScrollMessageCommand=function(self, params) if params.Direction == -1 then self:GetChild("Pulse"):playcommand("Pulse") end end,
    },
    Arrow("ShiftRight", false, true) .. {
        ScrollMessageCommand=function(self, params) if params.Direction == 1 then self:GetChild("Pulse"):playcommand("Pulse") end end,
    },
}
