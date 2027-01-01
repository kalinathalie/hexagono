-- Gameplay.Columns: how far apart the arrows stand, so that wide noteskins do not overlap.
local Columns = LoadModule("Gameplay.Columns.lua")

Test("Columns.Spacing: as far apart as the noteskin's arrows are wide", function()
    CheckEq(Columns.Spacing("infinity"), 56, "infinity"); CheckEq(Columns.Spacing("INFINITY"), 56, "any case"); CheckEq(Columns.Spacing("infinity-coop"), 56, "its co-op version")
    CheckEq(Columns.Spacing("nxa"), 53.3, "nxa"); CheckEq(Columns.Spacing("fiesta_2"), 50, "thin arrows stay where the engine puts them")
    CheckEq(Columns.Spacing("default"), 50, "default"); CheckEq(Columns.Spacing("somebody's own"), 50, "unknown"); CheckEq(Columns.Spacing(nil), 50, "none")
end)

Test("Columns.Shift: how much a column moves, from its place in the engine", function()
    CheckEq(Columns.Shift("infinity", 0), 0, "the middle stays"); Check(math.abs(Columns.Shift("infinity", 100) - 12) < 1e-9, "the outer ones go out"); Check(math.abs(Columns.Shift("infinity", -50) + 6) < 1e-9, "to both sides")
    CheckEq(Columns.Shift("default", 100), 0, "nothing to do")
    for Name, Width in pairs(Columns.WIDE) do Check(Width > 50 and Width <= Columns.MOST, Name); CheckEq(Name, Name:lower(), "lower case " .. Name) end
end)
