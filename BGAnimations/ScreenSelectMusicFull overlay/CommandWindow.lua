-- The command window of Phoenix 2, opened by the pad code "OpenOpList" and used with the pad
-- only: the blue panels move, the center enters or applies, the red ones go back or close.
-- Three kinds of boxes, one over the other: the value (where there is one), the options and the
-- categories, and the explanation under them. The logic is in Modules/XSCW.State.lua and
-- XSCW.Categories.lua, the places in XSCW.Layout.lua, the art in Graphics/Command
-- (tools/make_command_art.py); this file draws and routes the input.
--
-- It emits the same messages as the engine options list (OptionsListOpened/Closed/Start) with
-- XSWindow = true, so the wheel, the group wheel, the chart list and the mod icons behave as
-- they already do.

local MenuButtonsOnly = PREFSMAN:GetPreference("OnlyDedicatedMenuButtons")
local NewState = LoadModule("XSCW.State.lua")
local BuildCategories = LoadModule("XSCW.Categories.lua")
local Layout = LoadModule("XSCW.Layout.lua")

local function G(File) return THEME:GetPathG("", "Command/" .. File) end
local function Text(Key) return THEME:GetString("XSCommandWindow", Key) end
local function PrefsFile(pn)
    return CheckIfUserOrMachineProfile(string.sub(pn, -1) - 1) .. "/OutFoxPrefs.ini"
end
local function PlayerOpts(pn)
    return GAMESTATE:GetPlayerState(pn):GetPlayerOptions("ModsLevel_Preferred")
end

-- PlayerOptions accessor per mod name used by the categories
local ModMethod = {
    expand = "Expand", randomspeed = "RandomSpeed", boost = "Boost", brake = "Brake",
    hidden = "Hidden", sudden = "Sudden", stealth = "Stealth", dark = "Dark", mini = "Mini",
}

local Deps = {
    GetAV = function(pn)
        return tonumber(LoadModule("Config.Load.lua")("AutoVelocity", PrefsFile(pn)))
    end,
    SetAV = function(pn, n)
        LoadModule("Config.Save.lua")("AutoVelocity", tostring(n), PrefsFile(pn))
        LoadModule("Player.SetSpeed.lua")(pn)
    end,
    GetAVType = function(pn)
        local T = LoadModule("Config.Load.lua")("AutoVelocityType", PrefsFile(pn))
        if T == "Auto" or T == "Constant" then return T end
        return false
    end,
    SetAVType = function(pn, t)
        LoadModule("Config.Save.lua")("AutoVelocityType", tostring(t), PrefsFile(pn))
        LoadModule("Player.SetSpeed.lua")(pn)
    end,
    GetMod = function(pn, name)
        local PO = PlayerOpts(pn)
        local Value = PO[ModMethod[name]](PO)
        return (tonumber(Value) or 0) > 0
    end,
    SetMod = function(pn, name, on)
        local PO = PlayerOpts(pn)
        PO[ModMethod[name]](PO, on and 1 or 0)
    end,
    GetNoteSkin = function(pn) return PlayerOpts(pn):NoteSkin() end,
    SetNoteSkin = function(pn, name) PlayerOpts(pn):NoteSkin(name) end,
    NoteSkinNames = LoadModule("Gameplay.Coop.lua").Choosable(NOTESKIN:GetNoteSkinNames()),
    -- Infinitesimal per-player preferences (screen filter etc.)
    GetPref = function(pn, key) return LoadModule("Config.Load.lua")(key, PrefsFile(pn)) end,
    SetPref = function(pn, key, value) LoadModule("Config.Save.lua")(key, value, PrefsFile(pn)) end,
    -- Timing windows: a machine preference read when gameplay starts
    GetJudge = function() return LoadModule("Config.Load.lua")("SmartTimings", "Save/OutFoxPrefs.ini") end,
    SetJudge = function(name) LoadModule("Config.Save.lua")("SmartTimings", name, "Save/OutFoxPrefs.ini") end,
    GetPass = function(pn) return PIUPass[pn] end,
    SetPass = function(pn, Which) PIUPass[pn] = Which end,
    GetByTitle = function() return SongsByTitle end,
    SetByTitle = function(On) SongsByTitle = On MESSAGEMAN:Broadcast("SongOrderChanged") end,
    Text = Text,
}

local Categories = BuildCategories(Deps)

local OFFSETS = { -2, -1, 0, 1, 2 }
local SILVER = { color("#ffffff"), color("#a9b2ae") }

local States = {}
local GroupWheelOpen = false

local function Wrap(Index, Count)
    if Count <= 0 then return 1 end
    return ((Index - 1) % Count) + 1
end

-- The engine reports the pad panels either by their pump names or by the
-- menu buttons they map to, depending on the input path; accept both.
local LowerDir = { DownLeft = -1, DownRight = 1, MenuLeft = -1, MenuRight = 1, Left = -1, Right = 1 }
local UpperButtons = { UpLeft = true, UpRight = true, MenuUp = true, MenuDown = true, Up = true, Back = true }
local CenterButtons = { Center = true, Start = true, MenuStart = true }

local function InputHandler(event)
    -- a repeat of the same panel too soon is dropped and swallowed (Modules/Pad.Gate.lua)
    if not MenuPressAccepted(event) then return true end
    local pn = event.PlayerNumber
    if not pn then return end
    local S = States[pn]
    if not S or not S.Open then return end
    if not S:Listens(event.type == "InputEventType_Release") then return true end

    local Frame = S.Frame
    local button = event.GameButton
    local menu = event.button
    local Press = event.type == "InputEventType_FirstPress"
    local Repeat = event.type == "InputEventType_Repeat"
    local Dir = LowerDir[button] or LowerDir[menu]

    if Dir and (Press or Repeat) then
        if S:Move(Dir) then
            Frame:playcommand("Moved", { Dir = Dir })
        end
    elseif (CenterButtons[button] or CenterButtons[menu]) and Press then
        local Result = S:Enter()
        if Result == "apply" then
            local Item = S:CurrentItem()
            if Item then
                Item.Apply(pn)
                MESSAGEMAN:Broadcast("OptionsListStart", { Player = pn, XSWindow = true })
                Frame:playcommand("Applied")
            end
        elseif Result == "enter" then
            Frame:playcommand("Entered")
        elseif Result == "close" then
            Frame:playcommand("CloseWindow")
        end
    elseif (UpperButtons[button] or UpperButtons[menu]) and Press then
        if S:Back() == "close" then
            Frame:playcommand("CloseWindow")
        else
            Frame:playcommand("Entered")
        end
    end
    -- Swallow everything from this player while the window is open
    return true
end

local t = Def.ActorFrame {
    OnCommand=function(self)
        SCREENMAN:GetTopScreen():AddInputCallback(InputHandler)
    end,
    OffCommand=function(self)
        for _, S in pairs(States) do S:CloseWindow() end
    end,

    OpenGroupWheelMessageCommand=function(self) GroupWheelOpen = true end,
    CloseGroupWheelMessageCommand=function(self) GroupWheelOpen = false end,

    Def.Sound { File=THEME:GetPathS("", "OpenCommandWindow"), XSCWOpenMessageCommand=function(self) self:play() end },
    Def.Sound { File=THEME:GetPathS("", "CloseCommandWindow"), XSCWCloseMessageCommand=function(self) self:play() end },
    Def.Sound { File=THEME:GetPathS("", "MoveCommandWindow"), XSCWMoveMessageCommand=function(self) self:play() end },
    Def.Sound { File=THEME:GetPathS("", "StartCommandWindow"), XSCWApplyMessageCommand=function(self) self:play() end },
}

-- A green box that lights up for a moment (Flash)
local function Box(Art)
    return Def.Sprite { Texture=G(Art) }, Def.Sprite {
        Name="Flash", Texture=G(Art .. " flash"),
        InitCommand=function(self) self:diffusealpha(0) end,
        FlashCommand=function(self) self:stoptweening():diffusealpha(1):decelerate(0.28):diffusealpha(0) end,
    }
end

-- Two boxes at the sides that hide what slides out of a row
local function Masks()
    local Out = Def.ActorFrame {}
    for _, Side in ipairs({ -1, 1 }) do
        Out[#Out + 1] = Def.Quad {
            InitCommand=function(self) self:halign(Side < 0 and 1 or 0):x(Side * (Layout.BOX_W / 2 - 2)):zoomto(120, Layout.ROW_H + 10):MaskSource() end,
        }
    end
    return Out
end

-- The yellow marks around the cursor: they come from outside and close on it
local function Brackets(X)
    local Out = Def.ActorFrame { Name="Brackets" }
    for _, Side in ipairs({ -1, 1 }) do
        Out[#Out + 1] = Def.Sprite {
            Texture=G("Bracket"),
            InitCommand=function(self) self:zoomx(-Side):x(Side * X) end,
            ShowCommand=function(self) self:stoptweening():x(Side * (X + 22)):diffusealpha(0):sleep(0.08):decelerate(0.14):x(Side * X):diffusealpha(1) end,
        }
    end
    return Out
end

local function OptionSlot(Off)
    return Def.ActorFrame {
        Name="Slot" .. Off,
        Def.Sprite { Name="Badge", Texture=G("Badge"), InitCommand=function(self) self:MaskDest() end },
        Def.Sprite { Name="On", Texture=G("Badge on"), InitCommand=function(self) self:MaskDest() end },
        Def.BitmapText {
            Name="Text", Font="Block",
            InitCommand=function(self) self:MaskDest():vertspacing(-15):diffusetopedge(SILVER[1]):diffusebottomedge(SILVER[2]) end,
        },
        Def.ActorProxy { Name="Skin", InitCommand=function(self) self:zoom(0.6) end },
    }
end

local function LabelSlot(Off)
    return Def.Sprite { Name="Slot" .. Off, Texture=G("Labels"), InitCommand=function(self) self:animate(false):MaskDest() end }
end

local function Row(Name, Slot, BracketX)
    local Base, Flash = Box("Row")
    local Items = Def.ActorFrame { Name="Items" }
    for _, Off in ipairs(OFFSETS) do Items[#Items + 1] = Slot(Off) end
    return Def.ActorFrame { Name=Name, Base, Flash, Masks(), Items, Brackets(BracketX) }
end

-- Long words get narrower, but never thin and tall
local function FitText(self, Label)
    local Lines = Label:find(" ", 1, true) and 2 or 1
    self:settext((string.upper(Label):gsub(" ", "\n")))
    local Wide = math.min(0.74, 48 / math.max(1, self:GetWidth()))
    self:zoomx(Wide):zoomy(math.min(Lines == 2 and 0.5 or 0.74, Wide * 1.5))
end

for pn in ivalues(GAMESTATE:GetHumanPlayers()) do
    local S = NewState(Categories, pn)
    States[pn] = S

    local OpenX = pn == PLAYER_1 and Layout.X or SCREEN_RIGHT - Layout.X
    local ClosedX = pn == PLAYER_1 and -Layout.W or SCREEN_RIGHT + Layout.W

    -- Fills the options around the cursor. Dir: they slide in from that side
    local function DrawOptions(self, Dir, Grow)
        local Category = S:CurrentCategory()
        local Items, IsSkin = Category.Items or {}, Category.Kind == "noteskin"
        local Shown = Layout.Shown(#Items)
        for _, Off in ipairs(OFFSETS) do
            local Slot = self:GetChild("Slot" .. Off)
            local Item = Shown[Off] and Items[Wrap(S.Item + Off, #Items)] or nil
            Slot:stoptweening():visible(Item ~= nil)
            if Item then
                local Active = Item.IsActive(pn)
                local Shade = Layout.Shade(Active, Off == 0, Item.Action)
                local Label, Skin = Slot:GetChild("Text"), Slot:GetChild("Skin")
                Slot:GetChild("On"):visible(Active or (Item.Action == true and Off == 0))
                Label:visible(not IsSkin)
                Skin:visible(false)
                if IsSkin then
                    -- a noteskin is not cut by the masks: the ones outside the box stay hidden
                    local Target = math.abs(Off) < 2 and NoteSkinIcon(Item.Label) or nil
                    if Target then Skin:SetTarget(Target):visible(true) end
                else
                    FitText(Label, Item.Label)
                    Label:diffusealpha(1):diffusetopedge(SILVER[1]):diffusebottomedge(SILVER[2])
                end
                Slot:diffuse(Shade, Shade, Shade, 1):zoom(1)
                if Dir then
                    Slot:x(Layout.Option(Off + Dir)):linear(Layout.SLIDE):x(Layout.Option(Off))
                elseif Grow then
                    Slot:x(Layout.Option(Off)):zoom(0):sleep(0.08):decelerate(0.16):zoom(1)
                else
                    Slot:x(Layout.Option(Off))
                end
            end
        end
    end

    local function DrawLabels(self, Dir)
        for _, Off in ipairs(OFFSETS) do
            local Slot = self:GetChild("Slot" .. Off):stoptweening()
            local X, Zoom = Layout.Label(Off)
            local Shade = Off == 0 and 1 or 0.78
            Slot:setstate(Wrap(S.Cat + Off, #Categories) - 1)
            if Dir then
                local X0, Zoom0 = Layout.Label(Off + Dir)
                Slot:x(X0):zoomx(Zoom0):linear(Layout.SLIDE)
            end
            Slot:x(X):zoomx(Zoom):diffuse(Shade, Shade, Shade, 1)
        end
    end

    local function DrawText(self)
        local Category, Item = S:CurrentCategory(), S:CurrentItem()
        local Desc = Item and Item.Description or Category.Description or ""
        if Item and Category.Kind == "noteskin" then
            Desc = string.upper(Item.Label) .. ("\n%d/%d"):format(S.Item, #Category.Items)
        end
        self:GetChild("Text"):GetChild("Words"):settext(Desc)
        local Value = self:GetChild("Value")
        if Category.Value then
            Value:GetChild("Caption"):settext(Category.Caption)
            Value:GetChild("Number"):settext(string.upper(Category.Value(pn)))
        end
    end

    local TextBase, TextFlash = Box("Text")
    local ValueBase, ValueFlash = Box("Row")
    t[#t + 1] = Def.ActorFrame {
        InitCommand=function(self)
            S.Frame = self
            self:xy(ClosedX, Layout.Y):visible(false)
        end,

        -- also while choosing the difficulty, never while the group wheel is open; the chart
        -- list ignores the pad while the window is open (OptionsListOpened)
        CodeMessageCommand=function(self, params)
            if params.PlayerNumber ~= pn then return end
            if params.Name ~= "OpenOpList" or MenuButtonsOnly then return end
            if S.Open or GroupWheelOpen then return end
            self:playcommand("OpenWindow")
        end,

        OpenWindowCommand=function(self)
            S:OpenWindow()
            MESSAGEMAN:Broadcast("OptionsListOpened", { Player = pn, XSWindow = true })
            MESSAGEMAN:Broadcast("XSCWOpen")
            self:visible(true):stoptweening():linear(0.15):x(OpenX):queuecommand("Landed")
            self:playcommand("Place", { Now = true })
        end,
        LandedCommand=function(self) self:playcommand("FlashAll") end,
        -- the whole window lights up, then its boxes
        FlashAllCommand=function(self)
            self:GetChild("Light"):playcommand("Flash")
            for _, Name in ipairs({ "Value", "Options", "Cats", "Text" }) do self:GetChild(Name):GetChild("Flash"):playcommand("Flash") end
            self:GetChild(S.Level == "item" and "Options" or "Cats"):GetChild("Brackets"):playcommand("Show")
        end,

        CloseWindowCommand=function(self)
            S:CloseWindow()
            MESSAGEMAN:Broadcast("OptionsListClosed", { Player = pn, XSWindow = true })
            MESSAGEMAN:Broadcast("XSCWClose")
            self:stoptweening():linear(0.15):x(ClosedX):queuecommand("Hide")
        end,
        HideCommand=function(self) if not S.Open then self:visible(false) end end,

        -- the boxes go to their places for the level; the options open from the middle
        PlaceCommand=function(self, params)
            local AtItems = S.Level == "item"
            local Rows = Layout.Rows(S.Level, S:CurrentCategory().Value ~= nil)
            local Time = params and params.Now and 0 or 0.12
            local Cats, Options, Value = self:GetChild("Cats"), self:GetChild("Options"), self:GetChild("Value")
            Cats:stoptweening():decelerate(Time):y(Rows.Cats)
            Cats:GetChild("Brackets"):visible(not AtItems)
            Options:visible(Rows.Items ~= nil)
            if Rows.Items then Options:stoptweening():y(Rows.Items):diffusealpha(0):sleep(0.06):linear(0.08):diffusealpha(1) end
            Value:visible(Rows.Value ~= nil)
            if Rows.Value then Value:stoptweening():y(Rows.Value):diffusealpha(0):sleep(0.06):linear(0.08):diffusealpha(1) end
            DrawLabels(Cats:GetChild("Items"))
            if AtItems then DrawOptions(Options:GetChild("Items"), nil, true) end
            DrawText(self)
        end,

        EnteredCommand=function(self)
            MESSAGEMAN:Broadcast("XSCWMove")
            self:playcommand("Place"):playcommand("FlashAll")
        end,
        MovedCommand=function(self, params)
            MESSAGEMAN:Broadcast("XSCWMove")
            local Name = S.Level == "item" and "Options" or "Cats"
            local Moving = self:GetChild(Name);
            (S.Level == "item" and DrawOptions or DrawLabels)(Moving:GetChild("Items"), params.Dir)
            Moving:GetChild("Flash"):playcommand("Flash")
            self:GetChild("Text"):GetChild("Flash"):playcommand("Flash")
            DrawText(self)
        end,
        AppliedCommand=function(self)
            MESSAGEMAN:Broadcast("XSCWApply")
            if S.Level == "item" then
                DrawOptions(self:GetChild("Options"):GetChild("Items"))
                self:GetChild("Options"):GetChild("Items"):GetChild("Slot0"):stoptweening():zoom(1.18):decelerate(0.15):zoom(1)
                self:GetChild("Options"):GetChild("Flash"):playcommand("Flash")
                self:GetChild("Value"):GetChild("Number"):playcommand("Pop")
                self:GetChild("Value"):GetChild("Flash"):playcommand("Flash")
            else
                self:playcommand("FlashAll")
            end
            DrawText(self)
        end,

        Def.Sprite { Texture=G("Panel") },
        Def.Sprite {
            Name="Light", Texture=G("Panel flash"),
            InitCommand=function(self) self:blend("BlendMode_Add"):diffusealpha(0) end,
            FlashCommand=function(self) self:stoptweening():diffusealpha(0.9):decelerate(0.22):diffusealpha(0) end,
        },
        Def.BitmapText {
            Font="Block", Text="COMMAND",
            InitCommand=function(self) self:y(Layout.TITLE_Y):zoom(0.84):maxwidth(146 / 0.84):diffusebottomedge(color("#e4eee8")) end,
        },
        Def.ActorFrame {
            Name="Value",
            ValueBase, ValueFlash,
            Def.BitmapText { Name="Caption", Font="Block", InitCommand=function(self) self:y(-15):zoom(0.42):maxwidth(210 / 0.42) end },
            Def.BitmapText {
                Name="Number", Font="Block",
                InitCommand=function(self) self:y(6):zoom(0.9):maxwidth(210 / 0.9):diffusetopedge(SILVER[1]):diffusebottomedge(color("#b4b9c4")) end,
                PopCommand=function(self) self:stoptweening():zoom(1.06):decelerate(0.15):zoom(0.9) end,
            },
        },
        Row("Options", OptionSlot, Layout.BRACKET.item),
        Row("Cats", LabelSlot, Layout.BRACKET.cat),
        Def.ActorFrame {
            Name="Text", InitCommand=function(self) self:y(Layout.TEXT_Y) end,
            TextBase, TextFlash,
            Def.BitmapText {
                Name="Words", Font="Montserrat semibold 20px",
                InitCommand=function(self) self:zoom(0.76):wrapwidthpixels(218 / 0.76):maxheight(54 / 0.76):vertspacing(-3):shadowlength(1) end,
            },
        },
    }
end

return t
