-- Phoenix 2 top HUD of the select and result screens: the menu timer at the center and
-- each player's card beside it (P1 left, P2 right, mirrored), drawn after Phoenix 2
-- (tools/make_card_art.py; the timer, tools/make_timer.py):
--   timer       the engine timer still counts, hidden (metrics.ini), and its seconds are
--               shown here
--   avatar      inside a round yellow frame, at the outer end
--   title bar   brushed metal in the color of the player's rank (Select.Hud: gray at level
--               1 up to a rainbow at level 10000), with "LEVEL n" in white
--   name strip  white strip with the name; the lives (6 hearts) toward the timer
-- A side without a player shows a dark bar with "PRESS CENTER STEP" (or "INSERT
-- CREDIT" when credits are needed).
-- LoadActor("../SelectHud", { HideEmpty = true }) hides that side's card entirely
-- (the evaluation screen, where nobody can join).
local Opts = (...) or {}
local Hud = LoadModule("Select.Hud.lua")
local Art = LoadModule("Select.Art.lua")
local HeartArt = Art("XSanity/SM-HEARTS 2x1")

-- Geometry, in theme pixels measured on the Phoenix 2 video: u is the distance from the
-- timer box edge outward (the timer box spans 47 px each side of the center). The art covers
-- u -8..392 and y 2..68 (tools/make_card_art.py)
local Edge = 47
local ArtU, ArtY = (392 - 8) / 2, (2 + 68) / 2
local TitleU = 323         -- title bar and name: u 0 .. TitleU
local Hidden = -90         -- y offset while the HUD is off screen

local function Joined(pn) return GAMESTATE:IsHumanPlayer(pn) end

local function Card(pn)
    local Side = (pn == PLAYER_2) and 1 or -1      -- side of the timer this card sits on
    local function Piece(Art, Name)
        return Def.Sprite {
            Name=Name, Texture=THEME:GetPathG("", "UI/Player " .. Art),
            InitCommand=function(self) self:xy(Side * ArtU, ArtY):zoomx(-Side) end,
        }
    end
    local function Heart(k)
        local X, Y = Side * (18 + (k - 1) * 20), 46.5   -- k = 1 next to the timer
        if HeartArt then
            return Def.Sprite { Name="Heart" .. k, Texture=HeartArt,
                InitCommand=function(self) self:xy(X, Y):animate(false):setstate(0):zoom(0.7) end }
        end
        return Def.Sprite { Name="Heart" .. k, Texture=THEME:GetPathG("", "UI/Heart"),
            InitCommand=function(self) self:xy(X, Y):zoom(0.2) end }
    end

    local Player = Def.ActorFrame {
        Name="Player",
        Piece("bar", "Bar"),
        -- the avatar, under its frame (scaletocover also positions the sprite)
        Def.Sprite {
            Texture=LoadModule("Options.GetProfileData.lua")(pn)["Image"],
            InitCommand=function(self)
                local x0, x1 = Side * 325, Side * 388
                self:scaletocover(math.min(x0, x1), 6, math.max(x0, x1), 63.6)
            end,
        },
        Piece("card"),
        Def.BitmapText {
            Name="Title", Font="Montserrat extrabold 20px",
            InitCommand=function(self)
                self:xy(Side * TitleU / 2, 21.5):zoom(0.86):maxwidth((TitleU - 24) / 0.86)
                    :shadowlengthx(1.4):shadowlengthy(1.6):shadowcolor(color("0,0,0,0.95"))
            end,
        },
        Def.BitmapText {
            Name="Name", Font="Montserrat extrabold 20px",
            InitCommand=function(self) self:xy(Side * 229, 46.5):zoom(0.8):maxwidth(170 / 0.8):diffuse(color("#0c0e12")) end,
        },
    }
    for k = 1, 6 do Player[#Player + 1] = Heart(k) end

    return Def.ActorFrame {
        Name="Card" .. ToEnumShortString(pn),
        InitCommand=function(self) self:xy(SCREEN_CENTER_X + Side * Edge, Hidden):queuecommand("Refresh") end,
        OnCommand=function(self) self:easeoutexpo(0.5):y(0) end,
        OffCommand=function(self) self:stoptweening():easeoutexpo(0.5):y(Hidden) end,
        PlayerJoinedMessageCommand=function(self) self:queuecommand("Refresh") end,
        CoinInsertedMessageCommand=function(self) self:queuecommand("Refresh") end,
        CurrentSongChangedMessageCommand=function(self) self:queuecommand("Refresh") end,
        RefreshCommand=function(self)
            local On = Joined(pn)
            if Opts.HideEmpty then self:visible(On) end
            self:GetChild("Player"):visible(On)
            self:GetChild("Empty"):visible(not On)
            if not On then
                local Credit = GAMESTATE:GetCoins() >= GAMESTATE:GetCoinsNeededToJoin()
                self:GetChild("Empty"):GetChild("Text"):settext(THEME:GetString("ScreenSelectMusicFull", Credit and "PressCenterStep" or "InsertCredit"))
                return
            end
            local P = self:GetChild("Player")
            local Profile = PROFILEMAN:GetProfile(pn)
            local Name = Profile and Profile:GetDisplayName() or ""
            if Name == "" then Name = THEME:GetString("ProfileStats", "No Profile") end
            P:GetChild("Name"):settext(Name)
            local Level = Hud.Level(Profile and Profile:GetTotalDancePoints() or 0)
            P:GetChild("Title"):settext(ToUpper(THEME:GetString("ProfileStats", "Level") .. " " .. Level))
            local Bar = P:GetChild("Bar")
            Bar:stopeffect():diffuse(Hud.Color(Level))
            if Hud.Rainbow(Level) then Bar:rainbow():effectperiod(4) end
            local Left = GAMESTATE:IsEventMode() and 6 or GAMESTATE:GetNumStagesLeft(pn)
            for k = 1, 6 do
                local H = P:GetChild("Heart" .. k)
                if HeartArt then H:setstate(k <= Left and 0 or 1) else H:diffusealpha(k <= Left and 1 or 0.25) end
            end
        end,

        Player,

        -- Side without a player
        Def.ActorFrame {
            Name="Empty",
            Piece("empty"),
            Def.BitmapText {
                Name="Text",
                Font="Block",
                InitCommand=function(self)
                    self:xy(Side * TitleU / 2, 31.5):zoom(0.72):maxwidth((TitleU - 30) / 0.72)
                        :diffuseshift():effectcolor1(color("#ffffff")):effectcolor2(color("#7a8ba6")):effectperiod(1.6)
                end,
            },
        },
    }
end

-- The timer: the frame and its smoke (a second smoke fading in and out over it), and
-- the engine timer's seconds in the Phoenix-style digits. Sizes from the video: the
-- frame art spans 150 x 91 video pixels from y 2, the digits are 42 px tall at y 42.5.
local Timer = Def.ActorFrame {
    InitCommand=function(self)
        self:xy(SCREEN_CENTER_X, Hidden)
        local Digits, Last
        self:SetUpdateFunction(function(frame)
            Digits = Digits or frame:GetChild("Digits")
            local Screen = SCREENMAN:GetTopScreen()
            local Engine = Screen and Screen:GetChild("Timer")
            local Text = Hud.TimerText(Engine and Engine:GetSeconds() or nil)
            if Text ~= Last then
                Last = Text
                Digits:settext(Text)
            end
        end)
    end,
    OnCommand=function(self) self:easeoutexpo(0.5):y(0) end,
    OffCommand=function(self) self:stoptweening():easeoutexpo(0.5):y(Hidden) end,
    Def.Sprite { Texture=THEME:GetPathG("", "UI/Timer frame"),
        InitCommand=function(self) self:y(47.5 * 2 / 3):zoomto(100, 91 * 2 / 3) end },
    Def.Sprite { Texture=THEME:GetPathG("", "UI/Timer smoke"),
        InitCommand=function(self)
            self:y(47.5 * 2 / 3):zoomto(100, 91 * 2 / 3)
                :diffuseshift():effectcolor1(color("1,1,1,1")):effectcolor2(color("1,1,1,0")):effectperiod(4)
        end },
    Def.BitmapText { Name="Digits", Font="Timer digits", Text="99",
        InitCommand=function(self) self:y(42.5 * 2 / 3):zoom(28 / 86) end },
}

return Def.ActorFrame {
    Card(PLAYER_1),
    Card(PLAYER_2),
    Timer,
}
