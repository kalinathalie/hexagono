-- Select.Wheel: geometry of the jacket wheel, position counter, image choice,
-- and which slots are shown when a list is shorter than the wheel.

local Wheel = LoadModule("Select.Wheel.lua")

Test("Wheel.Counter pads position and total", function()
    CheckEq(Wheel.Counter(36, 139), "036/139", "pad"); CheckEq(Wheel.Counter(7, 9), "007/009", "small")
end)

Test("Wheel.Position: a curved wall, as in Phoenix 2: the neighbors smaller, then larger toward the sides", function()
    local x, z, turn = Wheel.Position(0)
    CheckEq(x, 0, "center x"); CheckEq(z, 1, "center zoom"); CheckEq(turn, 0, "facing the player")
    x, z, turn = Wheel.Position(1); CheckEq(x, 227, "right neighbor"); CheckEq(z, 0.82, "the farthest"); Check(turn ~= 0, "turned")
    local lx, lz, lturn = Wheel.Position(-1); CheckEq(lx, -227, "left neighbor"); CheckEq(lz, z, "same size"); CheckEq(lturn, -turn, "turned the other way")
    x, z = Wheel.Position(2); CheckEq(x, 436, "second"); CheckEq(z, 0.88, "nearer")
    x, z = Wheel.Position(-3); CheckEq(x, -648, "third, half off-screen"); CheckEq(z, 0.94, "nearer still")
    x = Wheel.Position(4); CheckEq(x, 860, "hidden slot")
end)

Test("Wheel.BallY: the difficulty balls hang in an arc, lower toward the sides", function()
    CheckEq(Wheel.BallY(0), 0, "center"); CheckEq(Wheel.BallY(460), 16, "right end"); CheckEq(Wheel.BallY(-460), 16, "left end")
    CheckEq(Wheel.BallY(230), 4, "halfway: a quarter of the drop")
end)

Test("Wheel.SlotVisible hides repeated items when the list is shorter than the wheel", function()
    CheckEq(Wheel.SlotVisible(0, 1), true, "one song: center only")
    CheckEq(Wheel.SlotVisible(1, 1), false, "one song: no right")
    CheckEq(Wheel.SlotVisible(-1, 1), false, "one song: no left")
    CheckEq(Wheel.SlotVisible(1, 2), true, "two songs: right")
    CheckEq(Wheel.SlotVisible(-1, 2), false, "two songs: no left")
    CheckEq(Wheel.SlotVisible(-1, 3), true, "three: left"); CheckEq(Wheel.SlotVisible(2, 3), false, "three: no +2")
    CheckEq(Wheel.SlotVisible(2, 4), true, "four: +2"); CheckEq(Wheel.SlotVisible(-2, 4), false, "four: no -2")
    CheckEq(Wheel.SlotVisible(-4, 9), true, "full list"); CheckEq(Wheel.SlotVisible(4, 140), true, "long list")
end)

Test("Wheel.ImageKind prefers jacket, then banner, then nothing", function()
    CheckEq(Wheel.ImageKind(true, true), "jacket", "j"); CheckEq(Wheel.ImageKind(false, true), "banner", "b"); CheckEq(Wheel.ImageKind(false, false), "none", "n")
end)

Test("Wheel.ThumbPath maps a song folder to its thumbnail in the theme's Thumbs folder", function()
    CheckEq(Wheel.ThumbPath("/Songs/17 - PHOENIX 2/19040 - Digitalis/", "Infinitesimal"),
        "/Themes/Infinitesimal/Thumbs/17 - PHOENIX 2/19040 - Digitalis.jpg", "songs folder")
    CheckEq(Wheel.ThumbPath("/AdditionalSongs/Pack/Song", "Infinitesimal"),
        "/Themes/Infinitesimal/Thumbs/Pack/Song.jpg", "additional folder, no trailing slash")
    CheckEq(Wheel.ThumbPath("", "Infinitesimal"), nil, "empty dir")
    CheckEq(Wheel.ThumbPath(nil, "Infinitesimal"), nil, "no dir")
end)

Test("Wheel: preview strip and screen-size art live beside the thumbnails; only real videos are videos", function()
    local Wheel = LoadModule("Select.Wheel.lua")
    CheckEq(Wheel.StripPath("/Songs/16 - PHOENIX/1720 - Dancing/", "T"), "/Themes/T/Thumbs/_strips/16 - PHOENIX/1720 - Dancing.jpg", "strip")
    CheckEq(Wheel.ArtPath("/Songs/RISE/Entrance - ICE/", "T"), "/Themes/T/Thumbs/_art/RISE/Entrance - ICE.jpg", "art")
    CheckEq(Wheel.StripPath("", "T"), nil, "no folder, no strip")
    CheckEq(Wheel.ArtPath(nil, "T"), nil, "no folder, no art")
    CheckEq(Wheel.ClipPath("/Songs/14 - XX/1653 - Adios/", "T"), "/Themes/T/Thumbs/_clips/14 - XX/1653 - Adios.mp4", "light copy of the preview video")
    for _, P in ipairs({ "/Songs/a/b/1_P.mpg", "/Songs/a/b/BGA.MP4", "x.avi", "x.webm" }) do CheckEq(Wheel.IsVideo(P), true, P) end
    for _, P in ipairs({ "/Songs/a/b/1720.png", "x.JPG", "x.jpeg", "", "noextension" }) do CheckEq(Wheel.IsVideo(P), false, P) end
    CheckEq(Wheel.IsVideo(nil), false, "no path")
end)

Test("Wheel.PREVIEW_DELAY: a song loads its music and video only when the player stops on it", function()
    local Wheel = LoadModule("Select.Wheel.lua")
    local Hold, Rate = nil, nil
    for Line in io.lines("metrics.ini") do
        if Line:match("^%[ScreenSelectMusicFull%]") then Hold = "here" elseif Line:match("^%[") and Hold == "here" then break end
        if Hold then
            Hold = tonumber(Line:match("^RepeatDelay=([%d%.]+)")) or Hold
            Rate = tonumber(Line:match("^RepeatRate=([%d%.]+)")) or Rate
        end
        if type(Hold) == "number" and Rate then break end
    end
    -- the longest time a held panel rests on one song is the wait before it repeats
    Check(Wheel.PREVIEW_DELAY > Hold, "longer than the wait of a held panel")
    Check(Wheel.PREVIEW_DELAY > 1 / Rate, "longer than each repeat")
    Check(Wheel.PREVIEW_DELAY > 0.5, "longer than the pace of quick steps, about two a second")
    Check(Wheel.PREVIEW_DELAY < 1, "but the song does start")
    Check(Wheel.VIDEO_DELAY >= Wheel.PREVIEW_DELAY + 0.2, "the video opens once the music was read: both at once make the card seek between them")
    Check(Wheel.SHARPEN_DELAY + 3 * Wheel.SHARPEN_STAGGER < Wheel.PREVIEW_DELAY, "the sharp covers come before, not in the same frames")
end)
