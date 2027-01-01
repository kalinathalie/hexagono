-- Gameplay.Columns: the distance between the arrows. The engine's columns are 50 apart, but the
-- arrows of many noteskins are wider and each one covers the edge of the next. In the arcade the
-- distance is the width of the arrow: they touch. Pure Lua.
--
--   WIDE              visible width of the arrows of each noteskin wider than 50, measured on
--                     their images (the widest pair of neighbors); MOST: no more than this, for
--                     noteskins whose figures stick out of the arrow
--   Spacing(skin)     distance between two columns; "<skin>-coop" counts as the noteskin
--   Shift(skin, x)    how much the column at x has to move
local C = {}

local ENGINE = 50
C.MOST = 58
C.WIDE = {
    ["extra_mix-octo"] = 58, ["extra_mix-ufo"] = 58, ["nx2-horse"] = 58, ["extra_mix-dung"] = 58, ["nx2-personhee"] = 58,
    ["nx2-sheep"] = 58, ["jonathan"] = 58, ["extra_mix-ice"] = 58, ["extra_mix-moon"] = 57, ["infinity"] = 56,
    ["rio"] = 56, ["slime"] = 55.3, ["default-drum"] = 55.3, ["default-drum_p1"] = 55.3, ["default-drum_p2"] = 55.3,
    ["default-drum_p3"] = 55.3, ["jump"] = 55, ["nx2-dog"] = 54.7, ["nxa"] = 53.3, ["xsanity"] = 53.2,
    ["xs_default"] = 53.2, ["sanityrhythmpro"] = 53.2, ["sanityrhythm"] = 53.2, ["sanitybasic"] = 53.2, ["sanityp1"] = 53.2,
    ["sanityp2"] = 53.2, ["sanityp3"] = 53.2, ["sanityp4"] = 53.2, ["sanityp5"] = 53.2, ["extra_mix-ultraman"] = 53,
    ["extra_mix-dj"] = 53, ["rebirth"] = 52.7, ["ez"] = 52.7, ["double_per_p1"] = 52.7, ["double_per_p2"] = 52.7,
    ["double_per_p3"] = 52.7, ["psp_5"] = 52, ["nx2"] = 52, ["nx2-interference"] = 52, ["nx2-ice"] = 52,
    ["nx2-fire"] = 52, ["hns_1"] = 52, ["extra_new"] = 52, ["extra_mix"] = 52, ["canon"] = 52,
    ["basic_mode"] = 52, ["missile"] = 51.3, ["default-light"] = 51.3, ["psp_3"] = 51, ["psp_4"] = 51,
    ["pro"] = 51, ["extra_mix-snow"] = 51,
}

function C.Spacing(Skin)
    local Name = tostring(Skin or ""):lower():gsub("%-coop%d?$", "")
    return C.WIDE[Name] or ENGINE
end

function C.Shift(Skin, X)
    return X * (C.Spacing(Skin) / ENGINE - 1)
end

return C
