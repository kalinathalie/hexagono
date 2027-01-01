-- XSCW.Categories: content and actions of the graphical command window.
-- Pure Lua: every engine/theme access goes through Deps so the module can
-- be unit tested outside OutFox.
--
-- Deps:
--   GetAV(pn) -> number|nil          SetAV(pn, n)
--   GetAVType(pn) -> false|"Auto"|"Constant"   SetAVType(pn, t)
--   GetMod(pn, name) -> bool         SetMod(pn, name, on)
--   GetNoteSkin(pn) -> string        SetNoteSkin(pn, name)
--   NoteSkinNames -> list of strings
--   Text(key) -> string               (strings from [XSCommandWindow])
--
--   GetPref(pn, key) -> value          SetPref(pn, key, value)   (Infinitesimal prefs)
--   GetJudge() -> timing mode name     SetJudge(name)   (machine-wide, both players)
--   GetPass(pn) -> "M"|"G"|nil         SetPass(pn, v)   (until the game ends)
--   GetByTitle() -> bool               SetByTitle(on)   (the wheel's order, both players)
--
-- Returns a list of categories, in the order of Graphics/Command/Labels:
--   { Name, Kind ("items"|"noteskin"|"action"), Label, Description,
--     Items = { { Label, Description, Apply(pn), IsActive(pn), Action } }, DefaultItem(pn),
--     Value(pn) and Caption: what is shown in its own box above the options,
--     Apply(pn): only the action category (Reset) }
--   Action: the option does something each time it is used, so it is never on

local AV_MIN, AV_MAX, AV_DEFAULT = 100, 999, 200

local function Clamp(n)
    if n < AV_MIN then return AV_MIN end
    if n > AV_MAX then return AV_MAX end
    return n
end

return function(Deps)
    local function CurrentAV(pn)
        return tonumber(Deps.GetAV(pn)) or AV_DEFAULT
    end

    local function ModItem(Label, ModName, DescKey)
        return {
            Label = Label,
            Description = Deps.Text(DescKey),
            Apply = function(pn) Deps.SetMod(pn, ModName, not Deps.GetMod(pn, ModName)) end,
            IsActive = function(pn) return Deps.GetMod(pn, ModName) end,
        }
    end

    -- ===================== SPEED =====================
    local Speed = {
        Name = "Speed", Kind = "items",
        Label = Deps.Text("Speed"), Description = Deps.Text("Speed_Desc"),
        Items = {},
    }
    for i = 1, 6 do
        local Target = i * 100
        Speed.Items[#Speed.Items + 1] = {
            Label = i .. "x",
            Description = Deps.Text("Speed_Fixed"):format(i .. "x"),
            Apply = function(pn) Deps.SetAV(pn, Target); Deps.SetAVType(pn, false) end,
            IsActive = function(pn) return Deps.GetAVType(pn) == false and CurrentAV(pn) == Target end,
        }
    end
    for _, Step in ipairs({ { "+0.25", 25 }, { "+0.5", 50 } }) do
        Speed.Items[#Speed.Items + 1] = {
            Label = Step[1],
            Description = Deps.Text("Speed_Increment"):format(Step[1]), Action = true,
            Apply = function(pn) Deps.SetAV(pn, Clamp(CurrentAV(pn) + Step[2])) end,
            IsActive = function(pn) return false end,
        }
    end
    Speed.Items[#Speed.Items + 1] = ModItem("EW", "expand", "Speed_EW")
    Speed.Items[#Speed.Items + 1] = ModItem("RV", "randomspeed", "Speed_RV")
    -- PIU auto velocity: speed relative to the song BPM, so BPM/scroll gimmicks still show.
    -- The engine's constant mode (CMod) flattens them; it stays available as an explicit choice.
    Speed.Items[#Speed.Items + 1] = {
        Label = "AV",
        Description = Deps.Text("Speed_AV"),
        Apply = function(pn) Deps.SetAVType(pn, "Auto") end,
        IsActive = function(pn) return Deps.GetAVType(pn) == "Auto" end,
    }
    Speed.Items[#Speed.Items + 1] = ModItem("AC", "boost", "Speed_AC")
    Speed.Items[#Speed.Items + 1] = ModItem("DC", "brake", "Speed_DC")
    Speed.DefaultItem = function(pn)
        local Type = Deps.GetAVType(pn)
        if Type == false then return math.max(1, math.min(6, math.floor(CurrentAV(pn) / 100))) end
        for i, Item in ipairs(Speed.Items) do
            if Item.Label == "AV" and Type == "Auto" then return i end
        end
        return 1
    end

    -- ================= AUTO VELOCITY =================
    local AutoVelocity = {
        Name = "AutoVelocity", Kind = "items",
        Label = Deps.Text("AutoVelocity"), Description = Deps.Text("AutoVelocity_Desc"),
        Items = {},
        Value = function(pn) return tostring(CurrentAV(pn)) end, Caption = Deps.Text("AutoVelocity_Caption"),
    }
    for i, Step in ipairs({ 100, 10, 1, -1, -10, -100 }) do
        AutoVelocity.Items[#AutoVelocity.Items + 1] = {
            Label = (Step > 0 and "+" or "") .. Step,
            Description = Deps.Text(Step > 0 and "AutoVelocity_Up" or "AutoVelocity_Down"):format(math.abs(Step)), Action = true,
            Apply = function(pn)
                Deps.SetAV(pn, Clamp(CurrentAV(pn) + Step))
                -- AV steps leave the multiplier mode; an explicit Constant choice is kept
                if Deps.GetAVType(pn) == false then Deps.SetAVType(pn, "Auto") end
            end,
            IsActive = function(pn) return false end,
        }
    end
    for _, Kind in ipairs({ { "Auto", "Auto" }, { "Constant", "Constant" } }) do
        AutoVelocity.Items[#AutoVelocity.Items + 1] = {
            Label = Deps.Text(Kind[1]),
            Description = Deps.Text("AutoVelocity_" .. Kind[1]),
            Apply = function(pn) Deps.SetAVType(pn, Kind[2]) end,
            IsActive = function(pn) return Deps.GetAVType(pn) == Kind[2] end,
        }
    end
    AutoVelocity.DefaultItem = function(pn) return 1 end

    -- ==================== DISPLAY ====================
    local Display = {
        Name = "Display", Kind = "items",
        Label = Deps.Text("Display"), Description = Deps.Text("Display_Desc"),
        Items = {},
    }
    Display.Items[#Display.Items + 1] = ModItem("V", "hidden", "Display_V")
    Display.Items[#Display.Items + 1] = ModItem("AP", "sudden", "Display_AP")
    Display.Items[#Display.Items + 1] = ModItem("NS", "stealth", "Display_NS")
    Display.Items[#Display.Items + 1] = ModItem("FD", "dark", "Display_FD")
    Display.Items[#Display.Items + 1] = ModItem("MI", "mini", "Display_MI")

    -- Screen filter levels (Infinitesimal preference, 0 = off); exclusive,
    -- applying the active one again turns the filter off.
    local function CurrentFilter(pn)
        return tonumber(Deps.GetPref(pn, "ScreenFilter")) or 0
    end
    for _, BGA in ipairs({
        { "BGA OFF", 1, "Display_BGAOff" },
        { "BGA DARK", 0.8, "Display_BGADark" },
        { "BGA PARTIAL", 0.5, "Display_BGAPartial" },
    }) do
        local Level = BGA[2]
        Display.Items[#Display.Items + 1] = {
            Label = BGA[1],
            Description = Deps.Text(BGA[3]),
            Apply = function(pn)
                local NewLevel = CurrentFilter(pn) == Level and 0 or Level
                Deps.SetPref(pn, "ScreenFilter", NewLevel)
                Deps.SetPref(pn, "ScreenFilterSize", "Full")
                -- 2 = plain black; the theme default (1) tints the bottom with the player color
                Deps.SetPref(pn, "ScreenFilterColor", 2)
            end,
            IsActive = function(pn) return CurrentFilter(pn) == Level end,
        }
    end
    Display.DefaultItem = function(pn) return 1 end

    -- =================== NOTE SKIN ===================
    local NoteSkin = {
        Name = "NoteSkin", Kind = "noteskin",
        Label = Deps.Text("NoteSkin"), Description = Deps.Text("NoteSkin_Desc"),
        Items = {},
    }
    for _, SkinName in ipairs(Deps.NoteSkinNames or {}) do
        NoteSkin.Items[#NoteSkin.Items + 1] = {
            Label = SkinName,
            Description = NoteSkin.Description,
            Apply = function(pn) Deps.SetNoteSkin(pn, SkinName) end,
            IsActive = function(pn)
                return string.lower(tostring(Deps.GetNoteSkin(pn))) == string.lower(SkinName)
            end,
        }
    end
    NoteSkin.DefaultItem = function(pn)
        local Current = string.lower(tostring(Deps.GetNoteSkin(pn)))
        for i, Item in ipairs(NoteSkin.Items) do
            if string.lower(Item.Label) == Current then return i end
        end
        return 1
    end

    -- ===================== JUDGE =====================
    -- The K-Pump timing windows of the theme (the SmartTimings preference). It is a
    -- machine setting, so both players share it; a new game goes back to NJ.
    local Judge = {
        Name = "Judge", Kind = "items",
        Label = Deps.Text("Judge"), Description = Deps.Text("Judge_Desc"),
        Items = {},
    }
    local JudgeModes = {   -- badge, timing mode
        { "EJ", "Pump Easy" }, { "NJ", "Pump Normal" }, { "HJ", "Pump Hard" }, { "VJ", "Pump Very Hard" },
    }
    for _, Mode in ipairs(JudgeModes) do
        Judge.Items[#Judge.Items + 1] = {
            Label = Mode[1],
            Description = Deps.Text("Judge_" .. Mode[1]),
            Apply = function(pn) Deps.SetJudge(Mode[2]) end,
            IsActive = function(pn) return Deps.GetJudge() == Mode[2] end,
        }
    end
    Judge.DefaultItem = function(pn)
        for i, Mode in ipairs(JudgeModes) do
            if Deps.GetJudge() == Mode[2] then return i end
        end
        return 2
    end

    -- ================== JUDGE TIMING ==================
    -- Per-player offset of the judgment in ms (JudgeOffset preference): positive
    -- judges later, for players who step late. Applied by Options.SmartTiming.
    local OFFSET_LIMIT = 100
    local function CurrentOffset(pn) return tonumber(Deps.GetPref(pn, "JudgeOffset")) or 0 end
    local JudgeTiming = {
        Name = "JudgeTiming", Kind = "items",
        Label = Deps.Text("JudgeTiming"), Description = Deps.Text("JudgeTiming_Desc"),
        Items = {},
        Caption = Deps.Text("JudgeTiming_Caption"),
        Value = function(pn)
            local Offset = CurrentOffset(pn)
            return (Offset > 0 and "+" or "") .. Offset .. " ms"
        end,
    }
    for _, Step in ipairs({ -10, -1, 0, 1, 10 }) do
        JudgeTiming.Items[#JudgeTiming.Items + 1] = {
            Label = (Step > 0 and "+" or "") .. Step,
            Description = Deps.Text(Step == 0 and "JudgeTiming_Reset" or (Step > 0 and "JudgeTiming_Later" or "JudgeTiming_Earlier")):format(math.abs(Step)),
            Action = Step ~= 0 or nil,
            Apply = function(pn)
                local Offset = Step == 0 and 0 or math.max(-OFFSET_LIMIT, math.min(OFFSET_LIMIT, CurrentOffset(pn) + Step))
                Deps.SetPref(pn, "JudgeOffset", Offset)
            end,
            IsActive = function(pn) return Step == 0 and CurrentOffset(pn) == 0 end,
        }
    end
    JudgeTiming.DefaultItem = function(pn) return 3 end

    -- ===================== ETC. ======================
    -- As in the arcade: the order of the songs, and PASS, which ends the song early for who
    -- wants to try again (Modules/PIU/StageBreak.Rules.lua). One PASS at a time.
    local function Pass(Which)
        return {
            Label = "PASS " .. Which, Description = Deps.Text("Etc_Pass" .. Which),
            Apply = function(pn) Deps.SetPass(pn, Deps.GetPass(pn) ~= Which and Which or nil) end,
            IsActive = function(pn) return Deps.GetPass(pn) == Which end,
        }
    end
    local Etc = {
        Name = "Etc", Kind = "items", Label = Deps.Text("Etc"), Description = Deps.Text("Etc_Desc"),
        Items = {
            { Label = "TITLE", Description = Deps.Text("Etc_Title"),
                Apply = function(pn) Deps.SetByTitle(not Deps.GetByTitle()) end,
                IsActive = function(pn) return Deps.GetByTitle() == true end },
            Pass("M"), Pass("G"),
        },
        DefaultItem = function(pn) return 1 end,
    }

    -- ===================== RESET =====================
    local Reset = {
        Name = "Reset", Kind = "action", Label = Deps.Text("Reset"), Description = Deps.Text("Reset_Desc"),
        Apply = function(pn)
            for _, Mod in ipairs({ "expand", "randomspeed", "boost", "brake", "hidden", "sudden", "stealth", "dark", "mini" }) do Deps.SetMod(pn, Mod, false) end
            Deps.SetPref(pn, "ScreenFilter", 0)
            Deps.SetPref(pn, "JudgeOffset", 0)
            Deps.SetNoteSkin(pn, "default")
            Deps.SetJudge("Pump Normal")
            Deps.SetPass(pn, nil)
            if Deps.GetByTitle() then Deps.SetByTitle(false) end
            Deps.SetAV(pn, AV_DEFAULT)
            Deps.SetAVType(pn, false)
        end,
    }

    -- The order of Phoenix 2, where Reset stands before Speed. Closing is done with the upper
    -- pad panels, so there is no Exit category.
    return { Speed, AutoVelocity, Display, NoteSkin, Judge, JudgeTiming, Etc, Reset }
end
