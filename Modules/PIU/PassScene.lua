-- PIU/PassScene: the rhythm of the scene shown when PASS M or PASS G ends a song, from a video of
-- the arcade: the play is cut, light bursts, the words come in line by line, a streak of light
-- cuts them and everything goes dark. Seconds from the start; Y in theme pixels from the middle
-- of the screen. Pure Lua. Drawn by BGAnimations/ScreenGameplay failed/Pass.lua.
return {
    LINES = { { At = 0.90, Y = -132 }, { At = 1.20, Y = -44 }, { At = 1.75, Y = 44 }, { At = 2.15, Y = 132 } },
    LAND = 0.14,       -- how long a line takes to land
    TILT = -5,
    CUT = 2.45,
    FADE = 3.70,
    LENGTH = 4.0,
}
