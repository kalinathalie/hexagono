LastGroupMainIndex = 0
LastGroupSubIndex = 0
LastSongIndex = 0

-- ETC. of the command window (Modules/XSCW.Categories.lua): kept for the songs of a game, not in the
-- profile, so nobody finds a forgotten PASS days later. PIUPass[pn]: "M", "G" or nil
PIUPass = {}
SongsByTitle = false

function OptionNameString(str)
    return THEME:GetString('OptionNames',str)
end

-- Unfortunately, some settings persist with the machine profile even after a credit,
-- so we will reset all custom mods we have to avoid any weird situations
function ResetLuaMods(pn)
	LastGroupMainIndex = 0
	LastGroupSubIndex = 0
	LastSongIndex = 0
    PIUPass[pn] = nil
    SongsByTitle = false
    local CarryJudgment = LoadModule("Config.Load.lua")("CarryJudgment", "Save/OutFoxPrefs.ini")
    local ProfileDir = "Save/MachineProfile/OutFoxPrefsForPlayerp" .. string.sub(pn,-1) .. "/OutFoxPrefs.ini"
    LoadModule("Config.Save.lua")("AutoVelocity", tostring(200), ProfileDir)
    LoadModule("Config.Save.lua")("AutoVelocityType", tostring(false), ProfileDir)
    LoadModule("Config.Save.lua")("JudgeOffset", 0, ProfileDir)
    LoadModule("Config.Save.lua")("ScreenFilter", 0, ProfileDir)
    LoadModule("Config.Save.lua")("ScreenFilterColor", 2, ProfileDir)
    LoadModule("Config.Save.lua")("ScreenFilterSize", "Full", ProfileDir)
    LoadModule("Config.Save.lua")("MeasureCounter", tostring(false), ProfileDir)
    LoadModule("Config.Save.lua")("MeasureCounterDivisions", 12, ProfileDir)
    LoadModule("Config.Save.lua")("JudgmentItems", tostring(false), ProfileDir)
    LoadModule("Config.Save.lua")("ScoreDisplay", tostring(false), ProfileDir)
    LoadModule("Config.Save.lua")("SongProgress", tostring(false), ProfileDir)
    LoadModule("Config.Save.lua")("ProLifebar", tostring(false), ProfileDir)
	LoadModule("Config.Save.lua")("GroupMainIndex", 0, ProfileDir)
	LoadModule("Config.Save.lua")("GroupSubIndex", 0, ProfileDir)
	LoadModule("Config.Save.lua")("SongIndex", 0, ProfileDir)
    if IsArcade() or (CarryJudgment == false) then
        LoadModule("Config.Save.lua")("SmartTimings",tostring("Pump Normal"),"Save/OutFoxPrefs.ini")
    end
end

-- Ensure that speed mods are accurate
function GameArrowSpacing()
    if IsGame("pump") or IsGame("piu") then
        return 60
    else
        -- Dunno what other modes might use but this is default
        return 64
    end
end

-- Lua Timing currently does not change these parameters, so the best we can do is
-- look at the current mode on boot up and change to the proper values
TimingMode = LoadModule("Config.Load.lua")("SmartTimings","Save/OutFoxPrefs.ini") or "Unknown"

function ComboContinue()
    local Continue = {
        dance = GAMESTATE:GetPlayMode() == "PlayMode_Oni" and "TapNoteScore_W2" or "TapNoteScore_W3",
        pump = string.find(TimingMode, "Pump") and "TapNoteScore_W2" or "TapNoteScore_W3",
        ['be-mu'] = "TapNoteScore_W3",
        kb7 = "TapNoteScore_W3",
        para = "TapNoteScore_W4"
    }
  return Continue[GAMESTATE:GetCurrentGame():GetName()] or "TapNoteScore_W3"
end

function ComboMaintain()
    local Maintain = {
        dance = "TapNoteScore_W3",
        pump = string.find(TimingMode, "Pump") and "TapNoteScore_W3" or "TapNoteScore_W4",
        ['be-mu'] = "TapNoteScore_W3",
        kb7 = "TapNoteScore_W3",
        para = "TapNoteScore_W4"
    }
  return Maintain[GAMESTATE:GetCurrentGame():GetName()] or "TapNoteScore_W3"
end

LoadModule("Row.Prefs.lua")(LoadModule("Options.Prefs.lua"))

-- Operator option "CPU AutoPlay" (Modules/Gameplay.CpuAutoPlay.lua): the engine's CPU plays
-- every song, for viewing only. ScreenGameplay reads the engine's AutoPlay preference for
-- every joined player; the title screen sets it both ways, so turning the option off puts
-- the game back to normal there (the engine saves the preference when it exits).
function CpuAutoPlayOn()
    return LoadModule("Config.Load.lua")("CpuAutoPlay", "Save/OutFoxPrefs.ini") == true
end
-- The song's background at screen size (tools/make_thumbs.py) when the file is larger,
-- else the file itself; nil when it has none
function SongArtPath(Song)
    if not Song then return nil end
    local Art = LoadModule("Select.Wheel.lua").ArtPath(Song:GetSongDir(), THEME:GetCurThemeName())
    if Art and FILEMAN:DoesFileExist(Art) then return Art end
    return Song:GetBackgroundPath()
end

-- A hidden up-right note of a noteskin, for the noteskin icons and previews (ActorProxy
-- targets). Loaded when it is first asked for, into the screen's NoteSkinIcons frame (see
-- its decorations): loading one of every noteskin took the song select 1.4 s each time it
-- opened. nil when the screen has no such frame or the noteskin is gone.
function NoteSkinIcon(Name)
    local Screen = SCREENMAN:GetTopScreen()
    local Holder = Screen and Screen:GetChild("NoteSkinIcons")
    if not Holder or not Name or Name == "" then return nil end
    local Key = "NS" .. string.lower(Name)
    local Icon = Holder:GetChild(Key)
    if not Icon and NOTESKIN:DoesNoteSkinExist(Name) then
        Holder:AddChild(function()
            return NOTESKIN:LoadActorForNoteSkin("UpRight", "Tap Note", Name) .. {
                Name=Key, InitCommand=function(self) self:visible(false) end,
            }
        end)
        Icon = Holder:GetChild(Key)
    end
    return Icon
end

-- One gate for the pad in every menu screen (Modules/Pad.Gate.lua): a first press that
-- repeats the same panel of the same player too soon is not taken; releases and repeats
-- pass. gap: see Pad.Gate, for a screen that counts quick taps. Gameplay does not use it
-- (the engine's InputDebounceTime covers a bouncing pad).
local MenuGate = LoadModule("Pad.Gate.lua")
local MenuGateState = MenuGate.New()

-- What the pad's panels do over the sessions, for setting those times (Modules/Pad.Stats.lua):
-- counted in every menu and in gameplay, written to Save/PadStats.ini when a screen ends
local PadStats = LoadModule("Pad.Stats.lua")
local PadStatsFile = "Save/PadStats.ini"
local PadStatsState
function PadStatsEvent(Place, event)
    if not PadStatsState then
        local Text
        if FILEMAN:DoesFileExist(PadStatsFile) then
            local File = RageFileUtil.CreateRageFile()
            if File:Open(PadStatsFile, 1) then Text = File:Read() File:Close() end
            File:destroy()
        end
        PadStatsState = PadStats.New(Text)
    end
    PadStats.Event(PadStatsState, Place, event, GetTimeSinceStart())
end
function PadStatsWrite()
    if not PadStatsState or not PadStatsState.Dirty then return end
    PadStatsState.Dirty = false
    local File = RageFileUtil.CreateRageFile()
    if File:Open(PadStatsFile, 2) then File:Write(PadStats.Text(PadStatsState)) File:Close() end
    File:destroy()
end

function MenuPressAccepted(event, gap)
    PadStatsEvent("menu", event)
    return MenuGate.AcceptEvent(MenuGateState, event, GetTimeSinceStart(), gap)
end

function ApplyCpuAutoPlay()
    local Want = LoadModule("Gameplay.CpuAutoPlay.lua").Controller(CpuAutoPlayOn())
    if PREFSMAN:GetPreference("AutoPlay") == Want then return end
    -- the enum name; Preferences.ini writes the short one ("Cpu"), tried if the long one fails
    if not pcall(PREFSMAN.SetPreference, PREFSMAN, "AutoPlay", Want) then
        PREFSMAN:SetPreference("AutoPlay", (Want:gsub("^PlayerController_", "")))
    end
end

-- Co-op charts: each player's notes in their own color (Modules/Gameplay.Coop.lua). Right
-- before the song starts, a player on a co-op chart gets the co-op version of their own
-- noteskin ("<noteskin>-coop", made by pi/assets/coop_noteskins.py); the gameplay screen
-- gives the noteskin back as soon as its notes are loaded, so the profile never keeps the
-- co-op one. A noteskin without a co-op version stays as it is.
local CoopSaved = {}
function ApplyCoopNoteSkins()
    local Coop = LoadModule("Gameplay.Coop.lua")
    for _, pn in ipairs(GAMESTATE:GetHumanPlayers()) do
        local Steps = GAMESTATE:GetCurrentSteps(pn)
        local Players = Steps and Steps.GetNumCoOpPlayers and Steps:GetNumCoOpPlayers() or 0
        if Steps and Coop.IsCoop(Players, Steps:GetDescription()) then
            local Options = GAMESTATE:GetPlayerState(pn):GetPlayerOptions("ModsLevel_Preferred")
            local Current = Options:NoteSkin()
            local Target = Coop.SkinFor(Current)
            if Target and not Coop.IsGenerated(Current) and NOTESKIN:DoesNoteSkinExist(Target) then
                CoopSaved[pn] = Current
                Options:NoteSkin(Target)
            end
        end
    end
end
function RestoreCoopNoteSkins()
    for pn, Skin in pairs(CoopSaved) do
        GAMESTATE:GetPlayerState(pn):GetPlayerOptions("ModsLevel_Preferred"):NoteSkin(Skin)
        CoopSaved[pn] = nil
    end
end


function ChartTypeToColor(Chart)
    local ChartMeter = Chart:GetMeter()
    local ChartDescription = Chart:GetDescription()
    local ChartType = ToEnumShortString(ToEnumShortString(Chart:GetStepsType()))

    if getenv("IsBasicMode") then
        if ChartType == "Double" then
            return color("#21db30")
        elseif ChartMeter <= 2 then
            return color("#209be3")
        elseif ChartMeter <= 4 then
            return color("#fff700")
        elseif ChartMeter <= 7 then
            return color("#ff3636")
        else
            return color("#d317e8")
        end
    else
        if ChartType == "Single" then
            if string.find(ChartDescription, "SP") then
                return Color.HoloDarkPurple
            else
                return color("#ff871f")
            end
        elseif ChartType == "Halfdouble" then
            return color("#d91854")
        elseif ChartType == "Double" then
            ChartDescription:gsub("[%p%c%s]", "")
            if string.find(ToUpper(ChartDescription), "DP") or
            string.find(ToUpper(ChartDescription), "COOP") then
                if ChartMeter == 99 then
                    return Color.Yellow
                else
                    return Color.HoloDarkBlue
                end
            else
                return color("#21db30")
            end
        elseif ChartType == "Couple" then
            return Color.HoloDarkBlue
        elseif ChartType == "Routine" then
            return Color.Yellow
        else
            return color("#9199D4")
        end
    end
end

function BasicChartLabel(Chart)
    local ChartMeter = Chart:GetMeter()
    local ChartType = ToEnumShortString(ToEnumShortString(Chart:GetStepsType()))

    if ChartType == "Double" then
        return THEME:GetString("BasicMode", "Double")
    elseif ChartMeter <= 2 then
        return THEME:GetString("BasicMode", "Easy")
    elseif ChartMeter <= 4 then
        return THEME:GetString("BasicMode", "Normal")
    elseif ChartMeter <= 7 then
        return THEME:GetString("BasicMode", "Hard")
    else
        return THEME:GetString("BasicMode", "Very Hard")
    end
end

function FullModeChartLabel(Chart)
    local ChartMeter = Chart:GetMeter()
    local ChartDescription = Chart:GetDescription()
    local ChartType = ToEnumShortString(ToEnumShortString(Chart:GetStepsType()))

    if ChartType == "Single" then
        if string.find(ChartDescription, "SP") then
            return "SINGLE P."
        else
            return "SINGLE"
        end
    elseif ChartType == "Halfdouble" then
        return "H. DOUBLE"
    elseif ChartType == "Double" then
        ChartDescription:gsub("[%p%c%s]", "")
        if string.find(ToUpper(ChartDescription), "DP") or
        string.find(ToUpper(ChartDescription), "COOP") then
            if ChartMeter == 99 then
                return "CO-OP"
            else
                return "DOUBLE P."
            end
        else
            return "DOUBLE"
        end
    elseif ChartType == "Couple" then
        return "DOUBLE P."
    elseif ChartType == "Routine" then
        return "CO-OP"
    else
        return ""
    end
end

function IsAnniversary()
    if MonthOfYear() == 4 and DayOfMonth() == 19 then return true end
    return false
end

-- Thank you Luizsan
function GameName()
	local game = ToUpper(GAMESTATE:GetCurrentGame():GetName())
	local temp1 = string.sub(string.lower(game), 2)
	local text = string.gsub(ToUpper(game),ToUpper(temp1),temp1)
	return text
end

function ShortType(steps)
    if steps then
        return string.gsub( ToEnumShortString(steps:GetStepsType()), GameName().."_","")
    else
        return nil
    end
end

-- Thank you, Accelerator and DDR SN3 team!
-- These functions are a port of Delta NEX Rebirth and https://github.com/Inorizushi/DDR-X3/blob/master/Scripts/Starter.lua, please credit them if you want to put it in your theme

local function GetOrCreateChild(tab, field, kind)
    kind = kind or 'table'
    local out
    if not tab[field] then
        if kind == 'table' then
            out = {}
        elseif kind == 'number' then
            out = 0
        elseif kind == 'boolean_df' or kind == 'boolean' then
            out = false
        elseif kind == 'boolean_dt' then
            out = true
        else
            error("GetOrCreateChild: I don't know a default value for type "..kind)
        end
        tab[field] = out
    else out = tab[field] end
    return out
end

local function SortCharts(a, b)
    if a:GetStepsType() == b:GetStepsType() then
        return a:GetMeter() < b:GetMeter()
    else
        return a:GetStepsType() > b:GetStepsType()
    end
end

function ChartRange(chart, a, b)
    if chart:GetMeter() >= a and chart:GetMeter() <= b then
        return true
    end
    return false
end

function FormatScore(n) -- Credit to http://richard.warburton.it
	local left,num,right = string.match(n,'^([^%d]*%d)(%d*)(.-)$')
	return left..(num:reverse():gsub('(%d%d%d)','%1.'):reverse())..right
end

local outputPath = THEME:GetCurrentThemeDirectory() .. "Other/SongManager PreferredSongs.txt"
local isolatePattern = "/([^/]+)/?$" -- In English, "everything after the last forward slash unless there is a terminator"
local combineFormat = "%s/%s"

function AssembleBasicMode()
    if not (SONGMAN and GAMESTATE) then
        Warn("SONGMAN or GAMESTATE were not ready! Aborting!")
        return
    end
    
    Trace("Creating Basic Mode song list...")
    local set = {}

    -- Populate the groups
    for i, song in pairs(SONGMAN:GetAllSongs()) do
        local steps = song:GetStepsByStepsType('StepsType_Pump_Single')
        table.sort(steps, SortCharts)
        if #steps >= 3 then
            if (ChartRange(steps[1], 1, 2) and ChartRange(steps[2], 3, 4) and ChartRange(steps[3], 5, 7) or
                (ChartRange(steps[1], 3, 4) and ChartRange(steps[2], 5, 7) and ChartRange(steps[3], 8, 9))) then
                local shortSongDir = string.match(song:GetSongDir(),isolatePattern)
                local groupName = song:GetGroupName()
                local groupTbl = GetOrCreateChild(set, groupName)
                table.insert(groupTbl,
                    string.format(combineFormat, groupName, shortSongDir))
            end
        end
    end

    -- Sort all the groups and collect their names, then sort that too
    local groupNames = {}
    for groupName, group in pairs(set) do
        if next(group) == nil then
            set[groupName] = nil
        else
            table.sort(group)
            table.insert(groupNames, groupName)
        end
    end
    table.sort(groupNames)
    Trace("Group names sorted")

    -- Then, let's make a representation of our eventual file in memory.
    local outputLines = {}
    for _, groupName in ipairs(groupNames) do
        --table.insert(outputLines, "---"..groupName)
        for _, path in ipairs(set[groupName]) do
            table.insert(outputLines, 1, path)
        end
    end
    Trace("Output lines populated")

    -- Now, slam it all out to disk.
    local fHandle = RageFileUtil.CreateRageFile()
    -- The mode is Write+FlushToDiskOnClose
    Trace("Opening list file at: " .. outputPath)
    fHandle:Open(outputPath, 10)
    Trace("Writing to file...")
    fHandle:Write(table.concat(outputLines,'\n'))
    Trace("Closing file...")
    fHandle:Close()
    fHandle:destroy()
    Trace("Done!")
end

-- Where song select opens (category, group, song), saved for each player.
-- At the start of a new game (HexagonoNewGame, set by the title screen) it is a
-- random song of the newest version (Modules/Select.StartSong.lua). After a song it is
-- the song just played (the engine's current song), found by itself: the saved
-- positions are list positions, and the lists change (with the number of players, for
-- one), and the player who chose may not be the master player. It looks in each
-- player's saved group first, master first, then the song's version group. The choice
-- is saved for every player, so the wheel and the group wheel, which both call this
-- while the screen loads, open on the same song.
HexagonoNewGame = HexagonoNewGame or false
local function PlayerPrefs(pn) return CheckIfUserOrMachineProfile(string.sub(pn, -1) - 1) .. "/OutFoxPrefs.ini" end
local function SavePosition(Main, Sub, Song)
    for _, pn in ipairs(GAMESTATE:GetHumanPlayers()) do
        LoadModule("Config.Save.lua")("GroupMainIndex", Main, PlayerPrefs(pn))
        LoadModule("Config.Save.lua")("GroupSubIndex", Sub, PlayerPrefs(pn))
        LoadModule("Config.Save.lua")("SongIndex", Song, PlayerPrefs(pn))
    end
end
function SelectStartPosition()
    local Start = LoadModule("Select.StartSong.lua")
    local Master = GAMESTATE:GetMasterPlayerNumber()
    local function Get(Key, pn) return tonumber(LoadModule("Config.Load.lua")(Key, PlayerPrefs(pn or Master))) end
    if HexagonoNewGame then
        HexagonoNewGame = false
        local Main, Sub, Song = Start.Pick(GroupsList, math.random)
        if Main then SavePosition(Main, Sub, Song) end
    else
        local Played = GAMESTATE:GetCurrentSong()
        if Played then
            local Candidates = {}
            local Players = { Master }
            for _, pn in ipairs(GAMESTATE:GetHumanPlayers()) do
                if pn ~= Master then Players[#Players + 1] = pn end
            end
            for _, pn in ipairs(Players) do
                local Main, Sub = Get("GroupMainIndex", pn), Get("GroupSubIndex", pn)
                if Main and Sub then Candidates[#Candidates + 1] = { Main, Sub } end
            end
            local Main, Sub, Song = Start.Locate(GroupsList, Candidates, Played:GetSongDir(),
                function(S) return S:GetSongDir() end)
            if Main then
                SavePosition(Main, Sub, Song)
                return Main, Sub, Song
            end
        end
    end
    return Get("GroupMainIndex"), Get("GroupSubIndex"), Get("SongIndex")
end
