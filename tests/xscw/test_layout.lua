-- XSCW.Layout: places of the command window.
local L = LoadModule("XSCW.Layout.lua")

Test("Layout.Rows: one, two or three boxes over the explanation, none on top of another", function()
    CheckEq(L.Rows("cat", true).Items, nil, "choosing a category: only the categories"); CheckEq(L.Rows("cat").Cats, -25, "in the middle")
    CheckEq(L.Rows("item", false).Value, nil, "no value")
    for _, HasValue in ipairs({ false, true }) do
        local R = L.Rows("item", HasValue)
        local Last = L.TITLE_Y + 10
        for _, Name in ipairs({ "Value", "Items", "Cats" }) do
            if R[Name] then
                Check(R[Name] - L.ROW_H / 2 > Last, Name .. " starts under the one above"); Last = R[Name] + L.ROW_H / 2
            end
        end
        Check(L.TEXT_Y - L.TEXT_H / 2 > Last, "the explanation is under all of them"); Check(L.TEXT_Y + L.TEXT_H / 2 < L.H / 2, "and inside the window")
    end
end)

Test("Layout.Option and Label: three inside the box, the next ones wait outside", function()
    for _, Pos in ipairs({ -1, 0, 1 }) do
        Check(math.abs(L.Option(Pos)) + L.BADGE_W / 2 < L.BOX_W / 2, "option " .. Pos)
        local X, Zoom = L.Label(Pos); Check(math.abs(X) + L.LABEL_W * Zoom / 2 < L.BOX_W / 2, "name " .. Pos)
    end
    for _, Pos in ipairs({ -2, 2 }) do
        Check(math.abs(L.Option(Pos)) - L.BADGE_W / 2 > L.BOX_W / 2, "option " .. Pos)
        local X, Zoom = L.Label(Pos); Check(math.abs(X) - L.LABEL_W * Zoom / 2 > L.BOX_W / 2, "name " .. Pos)
    end
    local X0, Z0 = L.Label(0); local X1 = L.Label(1)
    CheckEq(X0, 0, "centered"); CheckEq(Z0, 1, "whole"); Check(L.LABEL_W / 2 < X1 - L.LABEL_W * 0.54 / 2 + 1, "the middle name does not touch the side ones")
end)

Test("Layout.Shown: no option twice in the box", function()
    local function Places(n) local S, Out = L.Shown(n), {} for P = -2, 2 do if S[P] then Out[#Out + 1] = P end end return table.concat(Out, ",") end
    CheckEq(Places(0), "", "none"); CheckEq(Places(1), "0", "one"); CheckEq(Places(2), "0,1", "two"); CheckEq(Places(3), "-1,0,1", "three")
    CheckEq(Places(4), "-2,-1,0,1,2", "four: all, for the slide"); CheckEq(Places(85), "-2,-1,0,1,2", "many")
end)

Test("Layout.Shade: what is on is lit wherever it is; the cursor is clearer than its neighbors", function()
    CheckEq(L.Shade(true, false, false), 1, "on, at the side"); Check(L.Shade(false, true, false) < 1, "off under the cursor is not lit")
    Check(L.Shade(false, true, false) > L.Shade(false, false, false), "cursor over side"); CheckEq(L.Shade(false, true, true), 1, "a step is ready to be used")
end)
