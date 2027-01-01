-- Footer of every screen, in the arcade's block letters: FREE PLAY, or the credits in pay mode
return Def.BitmapText {
    Font="Block",
    InitCommand=function(self) self:xy(SCREEN_CENTER_X, SCREEN_BOTTOM - 14):zoom(0.62):queuecommand("Refresh") end,
    CoinInsertedMessageCommand=function(self) self:queuecommand("Refresh") end,
    RefreshCommand=function(self)
        local Free = GAMESTATE:IsEventMode() or GAMESTATE:GetCoinMode() ~= "CoinMode_Pay"
        self:settext(ToUpper(Free and THEME:GetString("ScreenSelectMusicFull", "FreePlay")
            or string.format(THEME:GetString("ScreenSelectMusicFull", "Credits"), GAMESTATE:GetCoins())))
    end,
}
