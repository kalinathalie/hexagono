-- The STAGE plate of Phoenix 2, between the two life bars. In double the bar takes the center: the
-- plate goes to its left, since the logo is on the right
local pn = GAMESTATE:GetMasterPlayerNumber()
local IsDouble = GAMESTATE:GetCurrentStyle():GetStyleType() == "StyleType_OnePlayerTwoSides"
local IsCenter = GAMESTATE:GetNumPlayersEnabled() == 1 and (IsDouble or Center1Player() or GAMESTATE:GetIsFieldCentered(pn))
local X = IsCenter and -((IsDouble and 746 or 386) / 2 + 52) or 0

return Def.ActorFrame {
    InitCommand=function(self) self:xy(SCREEN_CENTER_X + X, -60) end,
    OnCommand=function(self) self:easeoutexpo(1):y(28) end,
    Def.Sprite { Texture=THEME:GetPathG("", "Gameplay/Stage box") },
    Def.BitmapText {
        Font="PIUx boost sc num 60px",
        Text=string.format("%02d", GAMESTATE:GetCurrentStageIndex() + 1),
        InitCommand=function(self) self:y(6):zoom(0.62):diffuse(color("#f4fffb")):strokecolor(color("#2f8f72")) end,
    },
}
