-- Chart selection logic for the song select screen: builds the ordered list of
-- playable charts for the current song, keeps the per-player cursor, handles
-- the input while the song is chosen and sets the current steps. Drawing is
-- done by ChartRow.lua, which listens to the ChartRowChanged message
-- broadcast here with { Charts, Index = { [pn] = n }, Song, Chosen }.

local ChartIndex = { PlayerNumber_P1 = 1, PlayerNumber_P2 = 1 }
local PrevChartIndex = { PlayerNumber_P1 = 1, PlayerNumber_P2 = 1 }
local PlayerCanMove = { PlayerNumber_P1 = true, PlayerNumber_P2 = true }
local ConfirmStart = { PlayerNumber_P1 = false, PlayerNumber_P2 = false }

local ChartArray = nil
local SongIsChosen = false
local LastMover = nil -- player who moved the chart cursor last (nil after a song change)
-- When the song changes inside a level group ("Single 5", "Double 12", ...),
-- preselect the chart of that level instead of keeping the previous index.
local SnapToGroup = false

local LevelGroupTypes = { ["Single"] = "Single", ["Double"] = "Double", ["Half-Double"] = "Halfdouble" }

local function FindGroupLevelChart(Charts, GroupName)
    if not GroupName then return nil end
    local TypeName, Level = string.match(GroupName, "^(.-) (%d+)$")
    if not TypeName or not LevelGroupTypes[TypeName] then return nil end
    Level = tonumber(Level)
    for i, Chart in ipairs(Charts) do
        if ToEnumShortString(ToEnumShortString(Chart:GetStepsType())) == LevelGroupTypes[TypeName]
        and Chart:GetMeter() == Level then
            return i
        end
    end
    return nil
end

local CanWrap = LoadModule("Config.Load.lua")("WrapChartScroll", "Save/OutFoxPrefs.ini")
local ChartRowModel = LoadModule("Select.ChartRow.lua")

local Charts = LoadModule("Select.Charts.lua")

-- operator options: read once, not on every song
local Show = {}
for Word, Pref in pairs({ UCS = "ShowUCSCharts", QUEST = "ShowQuestCharts", HIDDEN = "ShowHiddenCharts" }) do
    Show[Word] = LoadModule("Config.Load.lua")(Pref, "Save/OutFoxPrefs.ini") ~= false
end

local function InputHandler(event)
    -- a repeat of the same panel too soon is dropped and swallowed (Modules/Pad.Gate.lua)
    if not MenuPressAccepted(event) then return true end
    local pn = event.PlayerNumber
    if not pn then return end

    -- To avoid control from a player that has not joined, filter the inputs out
    if pn == PLAYER_1 and not GAMESTATE:IsPlayerEnabled(PLAYER_1) then return end
    if pn == PLAYER_2 and not GAMESTATE:IsPlayerEnabled(PLAYER_2) then return end

    if SongIsChosen and PlayerCanMove[pn] then
        -- Filter out everything but button presses
        if event.type == "InputEventType_Repeat" or event.type == "InputEventType_Release" then return end

        local button = event.button
        local Left = button == "Left" or button == "MenuLeft" or button == "DownLeft"
        if Left or button == "Right" or button == "MenuRight" or button == "DownRight" then
            -- the blue panels move the cursor; in READY only red (take it back) and center count
            local New = ChartRowModel.Move(ChartIndex[pn], #ChartArray, Left and -1 or 1, CanWrap, ConfirmStart[pn])
            if not New then return end
            ChartIndex[pn] = New
            MESSAGEMAN:Broadcast("UpdateChartDisplay", { Player = pn })
            ConfirmStart[pn] = false

        elseif button == "UpLeft" or button == "UpRight" or button == "Up" then
            if ConfirmStart[pn] then
                -- READY: the upper panels only take the difficulty back
                ConfirmStart[pn] = false
                MESSAGEMAN:Broadcast("StepsUnchosen", { Player = pn })
            else
                -- choosing the difficulty: back to the wheel, nobody stays READY
                for _, p in ipairs({ PLAYER_1, PLAYER_2 }) do
                    if ConfirmStart[p] then MESSAGEMAN:Broadcast("StepsUnchosen", { Player = p }) end
                    ConfirmStart[p] = false
                end
                MESSAGEMAN:Broadcast("SongUnchosen")
            end

        elseif button == "Start" or button == "MenuStart" or button == "Center" then
            -- No song start while any command window is open
            if not (PlayerCanMove[PLAYER_1] and PlayerCanMove[PLAYER_2]) then return end
            if ConfirmStart[pn] then
                -- with two players, the song starts only once both are on READY
                if not ChartRowModel.CanStart(ConfirmStart, GAMESTATE:GetHumanPlayers()) then return end
                SongIsChosen = false

                -- Set these or else we crash.
                GAMESTATE:SetCurrentPlayMode("PlayMode_Regular")
                GAMESTATE:SetCurrentStyle(GAMESTATE:GetNumSidesJoined() > 1 and "versus" or string.lower(ShortType(GAMESTATE:GetCurrentSteps(pn))))
                ApplyCoopNoteSkins()
                SCREENMAN:GetTopScreen():StartTransitioningScreen("SM_GoToNextScreen")
            else
                MESSAGEMAN:Broadcast("StepsChosen", { Player = pn })
                ConfirmStart[pn] = true
            end
        end
    end
    return
end

local t = Def.ActorFrame {
    OnCommand=function(self)
        SCREENMAN:GetTopScreen():AddInputCallback(InputHandler)
        self:playcommand("Refresh")
    end,

    -- Prevent the chart list from moving when transitioning
    OffCommand=function(self)
        SongIsChosen = false
    end,

    -- This is done to workaround the loss of input when doing the command window pad code
    CodeMessageCommand=function(self, params)
        if params.Name == "OpenOpList" then
            local pn = params.PlayerNumber

            -- in READY the code's blue presses did not move the cursor, so nothing to make up
            if SongIsChosen and PlayerCanMove[pn] then
                local New = ChartRowModel.Move(ChartIndex[pn], #ChartArray, 1, CanWrap, ConfirmStart[pn])
                if not New then return end
                ChartIndex[pn] = New
                MESSAGEMAN:Broadcast("UpdateChartDisplay", { Player = pn })
            end
        end
    end,

    -- Update chart list; remember who moved the cursor so the row scrolls after that player
    UpdateChartDisplayMessageCommand=function(self, params) LastMover = params and params.Player or nil self:playcommand("Refresh") end,
    CurrentSongChangedMessageCommand=function(self) SnapToGroup = true LastMover = nil self:playcommand("Refresh") end,
    -- Group changed without the song changing (same first song): snap as well
    ForceUpdateMessageCommand=function(self) SnapToGroup = true LastMover = nil self:playcommand("Refresh") end,

    -- These are to control the visibility of the chart highlight.
    SongChosenMessageCommand=function(self) SongIsChosen = true self:playcommand("Refresh") end,
    SongUnchosenMessageCommand=function(self) SongIsChosen = false self:playcommand("Refresh") end,

    OptionsListOpenedMessageCommand=function(self, params) PlayerCanMove[params.Player] = false end,
    OptionsListClosedMessageCommand=function(self, params) PlayerCanMove[params.Player] = true end,

    RefreshCommand=function(self)
        ChartArray = nil
        local CurrentSong = GAMESTATE:GetCurrentSong()
        if CurrentSong then
            local CurGroupName = GroupsList[LastGroupMainIndex] ~= nil and
            GroupsList[LastGroupMainIndex].SubGroups[LastGroupSubIndex].Name or ""
            ChartArray = Charts.List(SongUtil.GetPlayableSteps(CurrentSong), CurGroupName, Show)

            -- Level groups: land on the chart of the group's level
            if SnapToGroup then
                local LevelIndex = FindGroupLevelChart(ChartArray, CurGroupName)
                if LevelIndex then
                    ChartIndex[PLAYER_1] = LevelIndex
                    ChartIndex[PLAYER_2] = LevelIndex
                end
            end
        end
        SnapToGroup = false

        if ChartArray then
            -- Correct player chart indexes to ensure they're not off limits
            if ChartIndex[PLAYER_1] < 1 then ChartIndex[PLAYER_1] = 1
            elseif ChartIndex[PLAYER_1] > #ChartArray then ChartIndex[PLAYER_1] = #ChartArray end

            if ChartIndex[PLAYER_2] < 1 then ChartIndex[PLAYER_2] = 1
            elseif ChartIndex[PLAYER_2] > #ChartArray then ChartIndex[PLAYER_2] = #ChartArray end

            -- Set the selected charts and broadcast a new message to avoid possible
            -- race conditions trying to obtain the currently selected chart.
            if GAMESTATE:IsPlayerEnabled(PLAYER_1) then
                GAMESTATE:SetCurrentSteps(PLAYER_1, ChartArray[ChartIndex[PLAYER_1]])
                if ChartIndex[PLAYER_1] ~= PrevChartIndex[PLAYER_1] then
                MESSAGEMAN:Broadcast("CurrentChartChanged", { Player = PLAYER_1 }) end
            end
            if GAMESTATE:IsPlayerEnabled(PLAYER_2) then
                GAMESTATE:SetCurrentSteps(PLAYER_2, ChartArray[ChartIndex[PLAYER_2]])
                if ChartIndex[PLAYER_2] ~= PrevChartIndex[PLAYER_2] then
                MESSAGEMAN:Broadcast("CurrentChartChanged", { Player = PLAYER_2 }) end
            end

            -- After we use the previous chart index, we update it in advance for the next refresh
            PrevChartIndex[PLAYER_1] = ChartIndex[PLAYER_1]
            PrevChartIndex[PLAYER_2] = ChartIndex[PLAYER_2]
        end

        MESSAGEMAN:Broadcast("ChartRowChanged", {
            Charts = ChartArray or {},
            Index = { [PLAYER_1] = ChartIndex[PLAYER_1], [PLAYER_2] = ChartIndex[PLAYER_2] },
            Song = CurrentSong,
            Chosen = SongIsChosen,
            Mover = LastMover,
        })
    end,

    Def.Sound {
        File=THEME:GetPathS("Common", "value"),
        IsAction=true,
        UpdateChartDisplayMessageCommand=function(self) self:play() end
    },
    Def.Sound {
        File=THEME:GetPathS("Common", "Start"),
        IsAction=true,
        StepsChosenMessageCommand=function(self) self:play() end
    }
}

return t
