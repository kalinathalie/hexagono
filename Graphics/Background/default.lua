-- Background of every menu screen but the song select, which has its own: one still image
-- (tools/make_select_art.py), a single layer for the Pi's GPU.
return Def.ActorFrame {
    Def.Sprite {
        Texture=THEME:GetPathG("", "Background/Menu"),
        InitCommand=function(self) self:xy(SCREEN_CENTER_X, SCREEN_CENTER_Y):zoomto(SCREEN_WIDTH, SCREEN_HEIGHT) end,
    },
}
