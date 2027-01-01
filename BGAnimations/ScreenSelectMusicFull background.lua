-- The stage of Phoenix 2's song select (tools/make_select_art.py): one still image under
-- everything, so the whole background costs the GPU a single layer. The preview covers the top.
return Def.ActorFrame {
    Def.Quad { InitCommand=function(self) self:FullScreen():diffuse(color("#05070d")) end },
    Def.Sprite {
        Texture=THEME:GetPathG("", "Select/Stage"),
        InitCommand=function(self) self:valign(0):xy(SCREEN_CENTER_X, 340) end,
    },
}
