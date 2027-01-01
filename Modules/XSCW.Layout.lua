-- XSCW.Layout: places of the command window, measured on a Phoenix 2 video (1920x1080, in
-- theme pixels from the center of the window). Pure Lua.
--
--   Rows(Level, HasValue) -> { Cats, Items, Value }   y of each box; nil when it is not shown.
--       Level "cat": only the categories, in the middle. "item": the options above them and,
--       when the category has a value (HasValue), that one on top
--   Option(Pos) -> x                  an option at Pos places from the cursor (-2..2, or between)
--   Label(Pos) -> x, zoomx            a category's name: pressed to half its width at the sides
--   Shown(Count) -> { Pos = true }    places that are filled with so many options
--   Shade(Active, AtCursor, Action) -> brightness of an option. Action: it does something each
--       time (+100), so it is never "on"
local L = {
    W = 263, H = 307,          -- the lit window
    X = 203, Y = 250,          -- its center for player 1; mirrored for player 2
    BOX_W = 232, ROW_H = 52, TEXT_H = 61,
    TITLE_Y = -131, TEXT_Y = 106,
    BADGE_W = 56, LABEL_W = 99,
    BRACKET = { item = 37, cat = 47 },
    SLIDE = 0.13,
}

function L.Rows(Level, HasValue)
    if Level ~= "item" then return { Cats = -25 } end
    if HasValue then return { Value = -87.5, Items = -25, Cats = 38 } end
    return { Items = -71, Cats = 15.5 }
end

function L.Option(Pos) return Pos * 75 end

function L.Label(Pos)
    local Far, Sign = math.abs(Pos), Pos < 0 and -1 or 1
    if Far <= 1 then return Pos * 80, 1 - 0.46 * Far end
    return Sign * (80 + (Far - 1) * 66), 0.54
end

function L.Shown(Count)
    local Order, Out = { 0, 1, -1, 2, -2 }, {}
    for i = 1, math.min(#Order, math.max(0, Count)) do Out[Order[i]] = true end
    -- with four options the fifth place would repeat one, but out of the box, where it only
    -- shows while sliding
    if Count >= 4 then Out[-2] = true end
    return Out
end

function L.Shade(Active, AtCursor, Action)
    if Active then return 1 end
    if Action then return AtCursor and 1 or 0.66 end
    return AtCursor and 0.62 or 0.42
end

return L
