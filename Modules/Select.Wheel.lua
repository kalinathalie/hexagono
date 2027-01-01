-- Select.Wheel: geometry of the jacket wheel on the song select screen (and of
-- the group cards, which reuse SlotVisible). Pure Lua, no engine calls.
--
--   Position(Offset) -> X, Zoom, Turn
--       Offset = slot distance from the selected item, measured on Phoenix 2: the jackets hang on
--       a curved wall, so the neighbours are the smallest and the next ones come nearer; Turn is
--       their rotation around the vertical axis, in degrees
--   BallY(X) -> how much lower a difficulty ball hangs at X from the center: they form an arc
--   SlotVisible(Offset, Count) -> bool
--       false for slots that would repeat a song when the list is shorter than the wheel
--   Counter(Index, Total) -> "036/139"
--   ImageKind(HasJacket, HasBanner) -> "jacket" | "banner" | "none"
--   ThumbPath(SongDir, ThemeName) -> "/Themes/<theme>/Thumbs/<pack>/<song>.jpg" | nil
--       sharp 400x300 thumbnail made by tools/make_thumbs.py from the song's background
--   StripPath(SongDir, ThemeName) -> the same under Thumbs/_strips: 616x346 preview strip of songs
--       without a preview video
--   ArtPath(SongDir, ThemeName) -> the same under Thumbs/_art: 1280x720 copy of a larger background
--   PREVIEW_DELAY   seconds on a song before its music and video load: longer than a held panel
--       rests on a song and than quick steps, so only the song the player stops on is loaded
--   VIDEO_DELAY     the same for the video, after the music was read: the video opens in the
--       thread that draws, and reading both at once makes the SD card slower for it
--   SHARPEN_DELAY, SHARPEN_STAGGER   the sharp thumbnails, before that, one after the other
--   ClipPath(SongDir, ThemeName) -> Thumbs/_clips/<pack>/<song>.mp4, the light copy of the preview
--       video (tools/make_clips.py), which opens without freezing the screen
--   IsVideo(Path) -> bool   some songs have a (huge) image as their preview "video"

local Wheel = {}

Wheel.PREVIEW_DELAY = 0.6
Wheel.VIDEO_DELAY = 0.85
Wheel.SHARPEN_DELAY, Wheel.SHARPEN_STAGGER = 0.3, 0.04

local X_AT, ZOOM_AT = { 227, 436, 648, 860 }, { 0.82, 0.88, 0.94, 1.0 }
local TURN_AT = { 24, 31, 35, 38 }

function Wheel.Position(Offset)
    if Offset == 0 then return 0, 1, 0 end
    local Dist = math.min(math.abs(Offset), #X_AT)
    local Sign = Offset < 0 and -1 or 1
    return Sign * X_AT[Dist], ZOOM_AT[Dist], Sign * TURN_AT[Dist]
end

function Wheel.BallY(X)
    return 16 * (X / 460) ^ 2
end

-- With N items and wrap-around, offsets -floor((N-1)/2) .. N-1-floor((N-1)/2)
-- show every item exactly once; anything outside repeats an item.
function Wheel.SlotVisible(Offset, Count)
    if Count < 1 then return false end
    local Left = math.floor((Count - 1) / 2)
    local Right = Count - 1 - Left
    return Offset >= -Left and Offset <= Right
end

function Wheel.Counter(Index, Total)
    return string.format("%03d/%03d", Index, Total)
end

function Wheel.ImageKind(HasJacket, HasBanner)
    if HasJacket then return "jacket" end
    if HasBanner then return "banner" end
    return "none"
end

-- "/Songs/<pack>/<song>/" (any top folder) -> "/Themes/<theme>/Thumbs/<pack>/<song>.jpg"
local function Made(SongDir, ThemeName, Folder, Ext)
    if not SongDir or SongDir == "" then return nil end
    local Rest = SongDir:gsub("/+$", ""):gsub("^/?[^/]+", "")
    if Rest == "" then return nil end
    return "/Themes/" .. ThemeName .. "/Thumbs" .. Folder .. Rest .. (Ext or ".jpg")
end
function Wheel.ThumbPath(SongDir, ThemeName) return Made(SongDir, ThemeName, "") end
function Wheel.StripPath(SongDir, ThemeName) return Made(SongDir, ThemeName, "/_strips") end
function Wheel.ArtPath(SongDir, ThemeName) return Made(SongDir, ThemeName, "/_art") end
function Wheel.ClipPath(SongDir, ThemeName) return Made(SongDir, ThemeName, "/_clips", ".mp4") end

local VIDEO = { mpg = true, mpeg = true, mp4 = true, avi = true, mkv = true, webm = true, mov = true, ogv = true, flv = true, wmv = true, m4v = true }
function Wheel.IsVideo(Path)
    local Ext = Path and Path:match("%.([^./]+)$")
    return Ext ~= nil and VIDEO[Ext:lower()] == true
end

return Wheel
