-- Phoenix-style jacket wheel: 7 visible jackets in a row (the outer ones half
-- off-screen, plus one hidden slot on each side so every visible item slides),
-- the selected one larger in the center with yellow corner marks and the position
-- counter. When a song is chosen the wheel slides away (the difficulty row takes
-- its place). Input, busy state and messages are the same as before; images
-- come only from the engine image cache.
local Wheel = LoadModule("Select.Wheel.lua")
local Order = LoadModule("Select.SongOrder.lua")
local Art = LoadModule("Select.Art.lua")
local PickArt = Art("XSanity/SM-WHEELPICK")

local WheelSize = 9            -- 7 visible + 2 off-screen slots
local WheelCenter = 5
local ImageW, ImageH = 236, 177  -- 4:3, the shape of the song banners (_B.png 640x480)
local BandH = 30                 -- dark band with the title at the bottom of each jacket
local WheelY = 505
local Green = color("#3cff5c")

local Songs = {}
local Targets = {}

local ChartPreview = LoadModule("Config.Load.lua")("ChartPreview","Save/OutFoxPrefs.ini")

-- Not load anything if no group sorts are available (catastrophic event or no songs)
if next(GroupsList) == nil then
    AssembleGroupSorting()
    UpdateGroupSorting()

    if next(GroupsList) == nil then
        Warn("Groups list is currently inaccessible, halting music wheel!")
        return Def.Actor {}
    end
end

-- saved position, or a random newest-version song at the start of a new game (Scripts/04 Main.lua)
do
    local Main, Sub, Song = SelectStartPosition()
    LastGroupMainIndex, LastGroupSubIndex, LastSongIndex = Main or 1, Sub or 1, Song or 1
end
--reset LastGroup/Sub/Song if they were deleted since last session to avoid "attempt to index nil" crashes
if GroupsList[LastGroupMainIndex] == nil then
    LastGroupMainIndex = 1
    LastGroupSubIndex = 1
    LastSongIndex = 1
    Warn("ScreenSelectMusicFull underlay / MusicWheel.lua: LastGroupMainIndex no longer present, reset performed")
end
if GroupsList[LastGroupMainIndex].SubGroups[LastGroupSubIndex] == nil then
    LastGroupSubIndex = 1
    LastSongIndex = 1
    Warn("ScreenSelectMusicFull underlay / MusicWheel.lua: LastGroupSubIndex no longer present, reset performed")
end
if GroupsList[LastGroupMainIndex].SubGroups[LastGroupSubIndex].Songs == nil then
    LastSongIndex = 1
    Warn("ScreenSelectMusicFull underlay / MusicWheel.lua: LastSongIndex no longer present, reset performed")
end

local SongIndex = LastSongIndex > 0 and LastSongIndex or 1
local GroupMainIndex = LastGroupMainIndex > 0 and LastGroupMainIndex or 1
local GroupSubIndex = LastGroupSubIndex > 0 and LastGroupSubIndex or 1

local IsBusy = false

-- Tracks which players have the options list open, so Back closes the
-- list (handled in the overlay) instead of leaving the screen.
local OptionsOpen = { PlayerNumber_P1 = false, PlayerNumber_P2 = false }

-- the saved position is the one in the group's own order, whatever the wheel shows
local Group = GroupsList[GroupMainIndex].SubGroups[GroupSubIndex].Songs
if SongIndex > #Group then SongIndex = 1 end
Songs = Order.List(Group, SongsByTitle, SongTitleBefore)
SongIndex = Order.Index(Songs, Group[SongIndex])

-- Update Songs item targets
local function UpdateItemTargets(val)
    for i = 1, WheelSize do
        Targets[i] = val + i - WheelCenter
        -- Wrap to fit to Songs list size
        while Targets[i] > #Songs do Targets[i] = Targets[i] - #Songs end
        while Targets[i] < 1 do Targets[i] = Targets[i] + #Songs end
    end
end

local function InputHandler(event)
    -- a repeat of the same panel too soon is dropped and swallowed (Modules/Pad.Gate.lua)
    if not MenuPressAccepted(event) then return true end
    local pn = event.PlayerNumber
    if not pn then return end

    -- Don't want to move when releasing the button
    if event.type == "InputEventType_Release" then return end

    local button = event.GameButton

    -- If an unjoined player attempts to join and has enough credits, join them
    if (button == "Start" or button == "MenuStart" or button == "Center") and
        not GAMESTATE:IsSideJoined(pn) and GAMESTATE:GetCoins() >= GAMESTATE:GetCoinsNeededToJoin() then
        GAMESTATE:JoinPlayer(pn)
        -- The command above does not deduct credits so we'll do it ourselves
        GAMESTATE:InsertCoin(-(GAMESTATE:GetCoinsNeededToJoin()))
        MESSAGEMAN:Broadcast("PlayerJoined", { Player = pn })
    else
        -- To avoid control from a player that has not joined, filter the inputs out
        if pn == PLAYER_1 and not GAMESTATE:IsPlayerEnabled(PLAYER_1) then return end
        if pn == PLAYER_2 and not GAMESTATE:IsPlayerEnabled(PLAYER_2) then return end

        -- This player's command window owns their input while it is open
        if OptionsOpen[pn] then return end

        if not IsBusy then
            if button == "Left" or button == "MenuLeft" or button == "DownLeft" then
                SongIndex = SongIndex - 1
                if SongIndex < 1 then SongIndex = #Songs end

                GAMESTATE:SetCurrentSong(Songs[SongIndex])
                UpdateItemTargets(SongIndex)
                MESSAGEMAN:Broadcast("Scroll", { Direction = -1 })

            elseif button == "Right" or button == "MenuRight" or button == "DownRight" then
                SongIndex = SongIndex + 1
                if SongIndex > #Songs then SongIndex = 1 end

                GAMESTATE:SetCurrentSong(Songs[SongIndex])
                UpdateItemTargets(SongIndex)
                MESSAGEMAN:Broadcast("Scroll", { Direction = 1 })

            elseif button == "Start" or button == "MenuStart" or button == "Center" then
                -- Only the initial press chooses a song. Key repeats of the Center
                -- press that confirmed a group must not choose the first song of
                -- the new group.
                if event.type ~= "InputEventType_FirstPress" then return end

                -- Save this for later
                LastSongIndex = Order.Index(Group, Songs[SongIndex])
                LoadModule("Config.Save.lua")("SongIndex", LastSongIndex, CheckIfUserOrMachineProfile(string.sub(pn,-1)-1).."/OutFoxPrefs.ini")

                MESSAGEMAN:Broadcast("MusicWheelStart")

            elseif button == "Back" then
                if not (OptionsOpen[PLAYER_1] or OptionsOpen[PLAYER_2]) then
                    SCREENMAN:GetTopScreen():Cancel()
                end
            end
        end

        MESSAGEMAN:Broadcast("UpdateMusic")
    end
end

-- Loads the song image into a wheel item through the image cache (never a full PNG
-- decode) and returns the sharp thumbnail to swap in once the wheel rests, if any
local ThemeName = THEME:GetCurThemeName()
local function UpdateImage(self, Song)
    local Image = self:GetChild("Image")
    local Title = self:GetChild("Title")
    if not Song then
        Image:visible(false); Title:settext("")
        return nil
    end
    local Kind = Wheel.ImageKind(Song:HasJacket(), Song:HasBanner())
    if Kind == "jacket" then
        Image:visible(true):LoadFromCached("Jacket", Song:GetJacketPath()):scaletoclipped(ImageW, ImageH)
    elseif Kind == "banner" then
        Image:visible(true):LoadFromCached("Banner", Song:GetBannerPath()):scaletoclipped(ImageW, ImageH)
    else
        Image:visible(false)
    end
    Title:settext(Song:GetDisplayMainTitle())
    local Thumb = Wheel.ThumbPath(Song:GetSongDir(), ThemeName)
    if Thumb and FILEMAN:DoesFileExist(Thumb) then return Thumb end
    return nil
end

-- The cached images are at most 160 px wide; the 400x300 thumbnails (tools/make_thumbs.py)
-- are loaded only after the wheel rests, nearest the center first, one per few frames,
-- so scrolling never waits for a decode and only the songs you stop on take memory
local SharpenDelay, SharpenStagger = Wheel.SHARPEN_DELAY, Wheel.SHARPEN_STAGGER

local t = Def.ActorFrame {
    InitCommand=function(self)
        -- perspective for the side jackets, which are turned like a curved wall
        self:fov(60):vanishpoint(SCREEN_CENTER_X, WheelY)
        self:y(SCREEN_HEIGHT + 160)
        UpdateItemTargets(SongIndex)
    end,

    OnCommand=function(self)
        GAMESTATE:SetCurrentSong(Songs[SongIndex])
        SCREENMAN:GetTopScreen():AddInputCallback(InputHandler)
        self:easeoutexpo(1):y(0)
    end,

    OffCommand=function(self)
        self:stoptweening():easeoutexpo(1):y(SCREEN_HEIGHT + 160)
    end,

    -- Race condition workaround (yuck)
    MusicWheelStartMessageCommand=function(self) self:sleep(0.01):queuecommand("Confirm") end,
    ConfirmCommand=function(self) MESSAGEMAN:Broadcast("SongChosen") end,

    -- Phoenix transition: the wheel slides down out of view while the
    -- difficulty is chosen, and comes back when the song is unchosen
    SongChosenMessageCommand=function(self)
        self:playcommand("Busy"):stoptweening():easeoutexpo(0.4):y(SCREEN_HEIGHT - WheelY + 40):diffusealpha(0)
    end,
    SongUnchosenMessageCommand=function(self)
        self:playcommand("NotBusy"):stoptweening():easeoutexpo(0.4):y(0):diffusealpha(1)
    end,

    -- The pad code of the command window is six blue steps, left and right in turn. The last
    -- one opens the window instead of moving the wheel, so the other five leave it one song
    -- to the left: put it back (ChartDisplay.lua does the same for the charts)
    CodeMessageCommand=function(self, params)
        if params.Name ~= "OpenOpList" or IsBusy or not GAMESTATE:IsPlayerEnabled(params.PlayerNumber) then return end
        SongIndex = SongIndex % #Songs + 1
        GAMESTATE:SetCurrentSong(Songs[SongIndex])
        UpdateItemTargets(SongIndex)
        MESSAGEMAN:Broadcast("Scroll", { Direction = 1 })
    end,

    -- ETC. > TITLE of the command window: the same song, among its new neighbors
    SongOrderChangedMessageCommand=function(self)
        local Song = Songs[SongIndex]
        Songs = Order.List(Group, SongsByTitle, SongTitleBefore)
        SongIndex = Order.Index(Songs, Song)
        UpdateItemTargets(SongIndex)
        MESSAGEMAN:Broadcast("ForceUpdate")
    end,

    OptionsListOpenedMessageCommand=function(self, params) OptionsOpen[params.Player] = true end,
    OptionsListClosedMessageCommand=function(self, params) OptionsOpen[params.Player] = false end,

    OpenGroupWheelMessageCommand=function(self) IsBusy = true end,
    CloseGroupWheelMessageCommand=function(self, params)
        if params.Silent == false then
            -- Grab the new list of songs from the selected group
            Group = GroupsList[GroupIndex].SubGroups[SubGroupIndex].Songs
            Songs = Order.List(Group, SongsByTitle, SongTitleBefore)
            -- Reset back to the first song of the list
            SongIndex = 1
            GAMESTATE:SetCurrentSong(Songs[SongIndex])
        end
        UpdateItemTargets(SongIndex)
        MESSAGEMAN:Broadcast("ForceUpdate")
        self:sleep(0.01):queuecommand("NotBusy")
    end,

    BusyCommand=function(self) IsBusy = true end,
    NotBusyCommand=function(self) IsBusy = false end,

    -- Play song preview (thanks Luizsan), only once the player stops on a song
    Def.Actor {
        CurrentSongChangedMessageCommand=function(self)
            SOUND:StopMusic()
            self:stoptweening():sleep(Wheel.PREVIEW_DELAY):queuecommand("PlayMusic")
        end,

        PlayMusicCommand=function(self)
            local Song = GAMESTATE:GetCurrentSong()
            if Song then
                if ChartPreview then
                    local StepList = Song:GetAllSteps()
                    local FirstStep = StepList[1]
                    local Duration = FirstStep:GetChartLength()
                    SOUND:PlayMusicPart(Song:GetMusicPath(), Song:GetSampleStart(),
                    (Duration - Song:GetSampleStart()), 0, 1, false, false, false, Song:GetTimingData())
                else
                    SOUND:PlayMusicPart(Song:GetMusicPath(), Song:GetSampleStart(),
                    Song:GetSampleLength(), 0, 1, false, false, false, Song:GetTimingData())
                end
            end
        end
    },

    Def.Sound {
        File=THEME:GetPathS("MusicWheel", "change"),
        IsAction=true,
        ScrollMessageCommand=function(self) self:play() end
    },

    Def.Sound {
        File=THEME:GetPathS("Common", "Start"),
        IsAction=true,
        MusicWheelStartMessageCommand=function(self) self:play() end
    },
}

-- Wheel items. Slot i draws the song at Targets[i]; the slot index is rotated on
-- every scroll, so every item slides to its neighbour position. Only the hidden
-- slots at both ends (and the one that wrapped around, off-screen on both sides)
-- take new songs, so the visible row never pops.
for i = 1, WheelSize do
    local Pending = nil   -- sharp thumbnail waiting to replace this slot's cached image
    local Shown = nil     -- song this slot holds: a slot that only slid into the edge keeps its image
    local function Fill(self)
        local Song = Songs[Targets[i]]
        if Song and Song == Shown then return end
        Shown = Song
        Pending = UpdateImage(self, Song)
    end
    t[#t+1] = Def.ActorFrame{
        OnCommand=function(self)
            Fill(self)
            self:playcommand("Scroll", {Direction = 0})
        end,

        ForceUpdateMessageCommand=function(self)
            Fill(self)
            self:playcommand("Scroll", {Direction = 0})
        end,

        ScrollMessageCommand=function(self, param)
            self:stoptweening()
            local tween = param and param.Direction and math.abs(param.Direction) > 0
            local Previous = i

            -- Adjust and wrap slot index
            i = i - param.Direction
            while i > WheelSize do i = i - WheelSize end
            while i < 1 do i = i + WheelSize end

            local Wrapped = math.abs(i - Previous) > 1
            if i == 1 or i == WheelSize or Wrapped then
                Fill(self)
            elseif tween then
                self:easeoutexpo(0.3)
            end

            local Offset = i - WheelCenter
            local X, Zoom, Turn = Wheel.Position(Offset)
            local Center = (Offset == 0)
            self:xy(SCREEN_CENTER_X + X, WheelY):zoom(Zoom):rotationy(Turn)
            -- short lists: hide the slots that would repeat a song
            self:visible(Wheel.SlotVisible(Offset, #Songs))
            self:GetChild("Glow"):diffusealpha(Center and 0.55 or 0.25)
            self:GetChild("Border"):diffuse(Center and Green or color("#2fd14a")):diffusealpha(Center and 1 or 0.85)
            self:GetChild("Title"):visible(not Center)
            self:GetChild("Counter"):visible(Center)
            if Center then self:GetChild("Counter"):settext(Wheel.Counter(Targets[i], #Songs)) end
            if PickArt then self:GetChild("Pick"):visible(Center) end
            if Pending and math.abs(Offset) <= 3 then
                self:GetChild("Sharpen"):playcommand("Start", { Delay = SharpenDelay + math.abs(Offset) * SharpenStagger })
            end
        end,

        Def.Actor {
            Name="Sharpen",
            StartCommand=function(self, params) self:stoptweening():sleep(params.Delay):queuecommand("Swap") end,
            SwapCommand=function(self)
                if not Pending then return end
                self:GetParent():GetChild("Image"):visible(true):Load(Pending):scaletoclipped(ImageW, ImageH)
                Pending = nil
            end,
        },
        Def.Quad {
            Name="Glow",
            InitCommand=function(self) self:zoomto(ImageW + 22, ImageH + 22):diffuse(Green):diffusealpha(0.25) end,
        },
        Def.Quad {
            Name="Border",
            InitCommand=function(self) self:zoomto(ImageW + 8, ImageH + 8):diffuse(Green) end,
        },
        Def.Quad {
            InitCommand=function(self) self:zoomto(ImageW, ImageH):diffuse(color("#0b1220")) end,
        },
        Def.Sprite {
            Name="Image",
        },
        Def.Quad {
            InitCommand=function(self) self:y(ImageH / 2 - BandH / 2):zoomto(ImageW, BandH):diffuse(Color.Black):diffusealpha(0.72) end,
        },
        Def.BitmapText {
            Name="Title",
            Font="Montserrat semibold 20px",
            InitCommand=function(self) self:y(ImageH / 2 - BandH / 2):zoom(0.85):maxwidth((ImageW - 12) / 0.85):shadowlength(1) end,
        },
        Def.BitmapText {
            Name="Counter",
            Font="Block",
            InitCommand=function(self) self:y(ImageH / 2 - BandH / 2):zoom(0.62):diffuse(color("#ffe92e")):visible(false) end,
        },
    }
    if PickArt then
        -- yellow corner marks around the selected jacket (XSanity art)
        t[#t][#t[#t] + 1] = Def.Sprite {
            Name="Pick", Texture=PickArt,
            InitCommand=function(self)
                self:zoomto(ImageW + 44, ImageH + 40):visible(false)
                :pulse():effectmagnitude(1.03, 1, 1):effectperiod(0.8)
            end,
        }
    end
end

-- Phoenix: yellow arrows on both sides of the selected jacket, pointing outward.
-- Drawn after the jackets so they sit on top of the neighbours' edges.
local Yellow = color("#ffe600")
local function SideArrow(Dir)
    local W, H = 20, 56
    local function Triangle(Grow, Color)
        local w, h = W + Grow, H + Grow * 2
        return Def.ActorMultiVertex {
            InitCommand=function(self)
                self:SetDrawState{ Mode="DrawMode_Triangles" }
                self:SetVertices({
                    { { -Dir * w / 2, -h / 2, 0 }, Color },
                    { { Dir * w / 2, 0, 0 }, Color },
                    { { -Dir * w / 2, h / 2, 0 }, Color },
                })
            end,
        }
    end
    return Def.ActorFrame {
        InitCommand=function(self)
            self:x(Dir * (ImageW / 2 + 22)):bounce():effectmagnitude(Dir * 5, 0, 0):effectperiod(0.8)
        end,
        Triangle(8, { 1, 0.62, 0, 0.55 }),
        Triangle(0, Yellow),
    }
end
t[#t+1] = Def.ActorFrame {
    Name="CenterArrows",
    InitCommand=function(self) self:xy(SCREEN_CENTER_X, WheelY) end,
    SideArrow(-1),
    SideArrow(1),
}

return t
