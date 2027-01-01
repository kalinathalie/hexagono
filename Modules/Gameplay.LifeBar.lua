-- Gameplay.LifeBar: what the Phoenix 2 life bar shows for a life value (Modules/PIU/
-- Gameplay.Life.lua: 0..1, and past 1 a hidden reserve that grows with the chart's level).
-- Pure Lua.
--
--   Fill(life) -> 0..1 of the bar that is lit
--   State(life) -> "danger" | "normal" | "full"
--   Overflow(life, level) -> 0..1 of the reserve (option "Pro Lifebar")
--   EndX(fill, width, side) -> x of the end of the life from the bar's center; side -1: player 1,
--       filling from the left; 1: player 2, from the right
local Bar = {}

Bar.DANGER = 0.33

function Bar.Fill(Life)
    return math.max(0, math.min(1, tonumber(Life) or 0.5))
end

function Bar.State(Life)
    local Fill = Bar.Fill(Life)
    if Fill >= 1 then return "full" end
    return Fill <= Bar.DANGER and "danger" or "normal"
end

function Bar.Overflow(Life, Level)
    local Reserve = Level > 30 and 2.7 or Level * Level * 3 / 1000
    if Reserve <= 0 then return 0 end
    return math.max(0, math.min(1, math.floor(((tonumber(Life) or 0) - 1) / Reserve * 1e6 + 0.5) / 1e6))
end

function Bar.EndX(Fill, Width, Side)
    return -Side * (Fill - 0.5) * Width
end

return Bar
