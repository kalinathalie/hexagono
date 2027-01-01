-- Pad.Stats: how soon each panel of the pad is pressed again after it was let go. A foot takes
-- more than about 40 ms; a bad contact is back in less. Kept in Save/PadStats.ini over the
-- sessions, so the times that drop a bounce (Modules/Pad.Gate.lua, InputDebounceTime) can be
-- set from what the pad really does, and a failing sensor found. Pure Lua.
--
--   New(text) -> stats                        text: what Text returned before, or nil
--   Event(stats, place, event, now) -> bool   an engine input event; true when it counted. Only
--       presses and releases of the pad (any device but the keyboard), once per event; place: "menu" or "song"
--   Press(stats, place, pn, button, now), Release(stats, pn, button, now)
--   Text(stats) -> one line per panel: place.player.panel=presses,<25,<40,<60,<90,<130,<180 (ms)
local Stats = {}

Stats.BINS = { 0.025, 0.040, 0.060, 0.090, 0.130, 0.180 }
local MARK = "HexagonoPadStat"

function Stats.New(Text)
    local S = { Rows = {}, Up = {}, Dirty = false }
    for Line in tostring(Text or ""):gmatch("[^\r\n]+") do
        local Key, List = Line:match("^(%a+%.P%d%.%a+)=([%d,]+)$")
        local Row = {}
        for N in (List or ""):gmatch("%d+") do Row[#Row + 1] = tonumber(N) end
        if Key and #Row == #Stats.BINS + 1 then S.Rows[Key] = Row end
    end
    return S
end

function Stats.Press(S, Place, pn, Button, Now)
    local Key = Place .. "." .. pn .. "." .. Button
    local Row = S.Rows[Key]
    if not Row then
        Row = { 0 }
        for i = 1, #Stats.BINS do Row[i + 1] = 0 end
        S.Rows[Key] = Row
    end
    Row[1] = Row[1] + 1
    local Up = S.Up[pn .. Button]
    if Up and Now >= Up then
        for i, Limit in ipairs(Stats.BINS) do
            if Now - Up < Limit then Row[i + 1] = Row[i + 1] + 1 break end
        end
    end
    S.Up[pn .. Button] = nil
    S.Dirty = true
end

function Stats.Release(S, pn, Button, Now)
    S.Up[pn .. Button] = Now
end

function Stats.Event(S, Place, event, Now)
    if type(event) ~= "table" or event[MARK] then return false end
    local Device = event.DeviceInput and tostring(event.DeviceInput.device) or ""
    if Device == "" or Device:find("Key", 1, true) then return false end
    local pn, Button = tostring(event.PlayerNumber):match("P%d$"), event.button
    if not pn or not Button then return false end
    if event.type == "InputEventType_FirstPress" then Stats.Press(S, Place, pn, Button, Now)
    elseif event.type == "InputEventType_Release" then Stats.Release(S, pn, Button, Now)
    else return false end
    event[MARK] = true
    return true
end

function Stats.Text(S)
    local Keys = {}
    for Key in pairs(S.Rows) do Keys[#Keys + 1] = Key end
    table.sort(Keys)
    for i, Key in ipairs(Keys) do Keys[i] = Key .. "=" .. table.concat(S.Rows[Key], ",") end
    return table.concat(Keys, "\n") .. "\n"
end

return Stats
