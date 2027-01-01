-- The combo of Phoenix 2: the COMBO label with the number under it (tools/make_gameplay_art.py).
-- It moves with the judgment, as in the arcade's video: in 20% larger, settled in 0.07 s, dimmed
-- while nothing else is hit, and out stretched sideways. Missed notes in a row count in red.
-- The player is drawn at 1.5x: 2/3 of the art's size is its size on the screen.
local ShowComboAt = THEME:GetMetric("Combo", "ShowComboAt")
local Size = 2 / 3
local LabelY, NumberY = -12, 12        -- from the frame's center (metrics.ini, ComboTransformCommand)

-- y grows with the zoom, so the label and the number spread from the frame's center
local function Hit(self, Y, Color)
    self:stoptweening():visible(true):diffuse(Color):diffusealpha(1)
        :zoom(1.2 * Size):y(1.2 * Y):linear(0.07):zoom(Size):y(Y)
        :linear(0.4):diffusealpha(0.7):accelerate(0.2):diffusealpha(0):zoomx(1.5 * Size):zoomy(0.35 * Size)
end

return Def.ActorFrame {
    Def.Sprite { Name="Label", Texture=THEME:GetPathG("", "Gameplay/Combo label"), InitCommand=function(self) self:visible(false) end },
    Def.BitmapText { Name="Number", Font="Combo numbers", InitCommand=function(self) self:visible(false) end },

    ComboCommand=function(self, params)
        local Label, Number = self:GetChild("Label"), self:GetChild("Number")
        local Count = params.Misses or params.Combo
        if not Count or Count < ShowComboAt then
            Label:visible(false)
            Number:visible(false)
            return
        end
        local Tint = params.Misses and color("#ff3b3b") or Color.White
        Number:settext(string.format("%03d", Count))
        Hit(Label, LabelY, Tint)
        Hit(Number, NumberY, Tint)
    end,
}
