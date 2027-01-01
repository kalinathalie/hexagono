-- Select.Charts: which of a song's charts the difficulty row offers, and in which order.
-- Pure Lua; a chart is anything with the engine's Steps methods GetStepsType, GetMeter and
-- GetDescription.
--
--   List(steps, groupName, show) -> charts   a new list; steps is left alone
--       show.UCS, show.QUEST, show.HIDDEN: false hides the charts with that word in the
--           description, unless the song has no other
--       groupName "Co-op": only the co-op charts
--       couple and routine charts never show (they crash the game), unless there is nothing
--           else: the screen needs a chart
--       singles, then half-doubles, then doubles, each by level; equals keep their order
local Charts = {}

local function Upper(Text) return string.upper(tostring(Text or "")) end

local function Keep(List, Want)
    local Out = {}
    for _, Chart in ipairs(List) do if Want(Chart) then Out[#Out + 1] = Chart end end
    return Out
end

function Charts.IsCoop(Chart)
    local Desc = Upper(Chart:GetDescription())
    return Upper(Chart:GetStepsType()) == "STEPSTYPE_PUMP_DOUBLE" and Chart:GetMeter() == 99
        and (Desc:find("DP", 1, true) ~= nil or Desc:find("COOP", 1, true) ~= nil)
end

local function Playable(Chart)
    local Type = Upper(Chart:GetStepsType())
    return not (Type:find("ROUTINE", 1, true) or Type:find("COUPLE", 1, true))
end

function Charts.List(Steps, GroupName, Show)
    local List = Keep(Steps, function() return true end)
    for _, Word in ipairs({ "UCS", "QUEST", "HIDDEN" }) do
        if Show[Word] == false then
            local Rest = Keep(List, function(Chart) return not Upper(Chart:GetDescription()):find(Word, 1, true) end)
            if #Rest > 0 then List = Rest end
        end
    end
    List = Keep(List, function(Chart) return Playable(Chart) and (GroupName ~= "Co-op" or Charts.IsCoop(Chart)) end)
    if #List == 0 then List = Keep(Steps, function() return true end) end

    local Place = {}
    for i, Chart in ipairs(List) do Place[Chart] = i end
    table.sort(List, function(a, b)
        local Ta, Tb = a:GetStepsType(), b:GetStepsType()
        if Ta ~= Tb then return Ta > Tb end
        if a:GetMeter() ~= b:GetMeter() then return a:GetMeter() < b:GetMeter() end
        return Place[a] < Place[b]
    end)
    return List
end

return Charts
