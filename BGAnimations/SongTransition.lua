local BasicMode = getenv("IsBasicMode")
local Row = LoadModule("Select.ChartRow.lua")
-- frames of Select/Balls, as in the song select's row
local BallFrame = { single = 0, double = 1, singlep = 2, doublep = 3, half = 5, coop = 6 }

local ChartLabels = {
    "NEW",
    "ANOTHER",
    "PRO",
    "TRAIN",
    "QUEST",
    "UCS",
    "HIDDEN",
    "INFINITY",
    "JUMP",
}

local t = Def.ActorFrame {
    Def.Quad {
        OnCommand=function(self) self:playcommand("Refresh") end,
        StartTransitioningCommand=function(self) self:playcommand("Refresh") end,

        RefreshCommand=function(self)
            if SCREENMAN:GetTopScreen():GetNextScreenName() ~= "ScreenSelectProfile" then
                self:FullScreen():diffuse(Color.Black)
            else
                self:visible(false)
            end
        end
    },

    Def.Sprite {
        OnCommand=function(self) self:playcommand("Refresh") end,
        StartTransitioningCommand=function(self) self:playcommand("Refresh") end,

        RefreshCommand=function(self)
            if SCREENMAN:GetTopScreen():GetNextScreenName() ~= "ScreenSelectProfile" then
                if GAMESTATE:GetCurrentSong() then
                    local Path = SongArtPath(GAMESTATE:GetCurrentSong())
                    if Path and FILEMAN:DoesFileExist(Path) then
                        self:Load(Path):scale_or_crop_background()
                    else
                        self:Load(THEME:GetPathG("Common", "fallback background")):scale_or_crop_background()
                    end
                end
            else
                self:Load(nil)
            end
        end
    },
}

for pn in ivalues(GAMESTATE:GetHumanPlayers()) do
    local PlayerDirection = (pn == PLAYER_2 and 1 or -1)

    t[#t+1] = Def.ActorFrame {
        Def.ActorFrame {
            OnCommand=function(self)
                self:xy(pn == PLAYER_2 and SCREEN_RIGHT - 144 or 144, SCREEN_BOTTOM - 64):playcommand("Refresh")
            end,

            StartTransitioningCommand=function(self) self:playcommand("Refresh") end,

            RefreshCommand=function(self)
                if GAMESTATE:GetCurrentSong() and GAMESTATE:GetCurrentSteps(pn) and
                SCREENMAN:GetTopScreen():GetNextScreenName() ~= "ScreenSelectProfile" then
                    self:visible(true)

                    local Song = GAMESTATE:GetCurrentSong()
                    local Chart = GAMESTATE:GetCurrentSteps(pn)
                    local ChartType = ToEnumShortString(ToEnumShortString(Chart:GetStepsType()))
                    local ChartAuthor = Chart:GetAuthorCredit()
                    if ChartAuthor == "" then ChartAuthor = "Unknown" end

                    local Info = Row.Info(Chart)
                    self:GetChild("Ball"):setstate(BallFrame[Row.Style(Info).Name] or BallFrame.coop)
                    self:GetChild("Meter"):settext(Row.LevelText(Info))
                    self:GetChild("Credit"):settext(ChartAuthor)
                    self:GetChild("Difficulty"):settext(BasicMode and BasicChartLabel(Chart) or FullModeChartLabel(Chart))

                    local ChartLabelIndex = 0
                    for Index, String in pairs(ChartLabels) do
                        if string.find(ToUpper(Chart:GetDescription()), String) then
                            ChartLabelIndex = Index
                        end
                    end

                    if ChartLabelIndex ~= 0 then
                        self:GetChild("Label"):visible(not BasicMode):setstate(ChartLabelIndex - 1)
                    else
                        self:GetChild("Label"):visible(false)
                    end
                else
                    self:visible(false)
                end
            end,

            Def.Sprite {
                Name="Frame",
                Texture=THEME:GetPathG("", "UI/Step artist"),
            },

            Def.Sprite {
                Name="FrameLabel",
                Texture=THEME:GetPathG("", "UI/Step artist label"),
                InitCommand=function(self) self:xy(-38 * PlayerDirection, -13) end
            },

            Def.Sprite {
                Name="Ball",
                Texture=THEME:GetPathG("", "Select/Balls"),
                InitCommand=function(self)
                    self:xy(86 * PlayerDirection, 0):zoom(1.25):animate(false)
                end
            },

            Def.BitmapText {
                Name="Meter",
                Font="Ball digits",
                InitCommand=function(self)
                    self:xy(86 * PlayerDirection, 3):zoom(1.3)
                end
            },

            Def.Sprite {
                Name="Label",
                Texture=THEME:GetPathG("", "DifficultyDisplay/Labels"),
                InitCommand=function(self)
                    self:xy(86 * PlayerDirection, 27):visible(false):animate(false)
                end
            },
            
            Def.BitmapText {
                Font="Montserrat extrabold 20px",
                Name="Difficulty",
                InitCommand=function(self)
                    self:xy(86 * PlayerDirection, -22):visible(true):zoom(0.6):maxwidth(76):shadowlength(2):skewx(-0.1)
                end
            },

            Def.BitmapText {
                Name="Credit",
                Font="Montserrat semibold 20px",
                InitCommand=function(self)
                    self:xy(-38 * PlayerDirection, 9)
                    :vertspacing(-8)
                    :wrapwidthpixels(150)
                    :maxheight(32)
                    :maxwidth(150)
                end
            }
        }
    }
end

-- If the screen is transitioning in attract mode, we don't need to show all of this
return (GAMESTATE:IsDemonstration() and Def.Actor{} or t)
