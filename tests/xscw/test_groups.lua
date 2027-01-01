-- Select.GroupCards and GroupInfo: card kind/title/image and the description line.

local Cards = LoadModule("Select.GroupCards.lua")

Test("GroupCards classifies and titles subgroups", function()
    CheckEq(Cards.Kind("Group", "14 - XX"), "version", "version"); CheckEq(Cards.Title("Group", "14 - XX"), "XX", "strip number")
    CheckEq(Cards.Title("Group", "01 - 1ST~3RD"), "1ST~3RD", "strip number 2")
    CheckEq(Cards.Kind("Single", "Single 17"), "level", "level"); CheckEq(Cards.Title("Single", "Single 17"), "S17", "S17")
    CheckEq(Cards.Title("Double", "Double 22"), "D22", "D22"); CheckEq(Cards.Title("Half-Double", "Half-Double 10"), "HD10", "HD10")
    CheckEq(Cards.Kind("Title", "A"), "letter", "letter"); CheckEq(Cards.Title("Title", "#"), "#", "#")
    CheckEq(Cards.Kind("Artist", "B"), "letter", "artist letter")
    CheckEq(Cards.Kind("Special", "Co-op"), "special", "special"); CheckEq(Cards.Title("Special", "All Tunes"), "All Tunes", "special title")
    CheckEq(Cards.Kind(nil, "Group"), "category", "category"); CheckEq(Cards.Title(nil, "Half-Double"), "Half-Double", "category title")
    CheckEq(Cards.Image("Group", "14 - XX", "/Songs/14 - XX/banner.png"), "/Songs/14 - XX/banner.png", "banner")
    CheckEq(Cards.Image("Single", "Single 17", "/x.png"), nil, "no image for levels")
    CheckEq(Cards.Image("Group", "14 - XX", ""), nil, "empty banner path")
end)

Test("Genres group songs by #GENRE in the Phoenix channel order", function()
    local Genres = LoadModule("Select.Genres.lua")
    CheckEq(Genres.Name("  k-pop "), "K-POP", "upper case, trimmed")
    CheckEq(Genres.Name(""), nil, "empty genre")
    CheckEq(Genres.Name(nil), nil, "no genre")
    local Songs = { { g = "WORLD MUSIC" }, { g = "Original" }, { g = "" }, { g = "XROSS" }, { g = "K-POP" },
        { g = "ORIGINAL" }, { g = "ROCK" }, { g = "J-MUSIC" }, { g = "AMBIENT" } }
    local Groups = Genres.Group(Songs, function(Song) return Song.g end)
    local Names = {}
    for i, G in ipairs(Groups) do Names[i] = G.Name end
    CheckEq(table.concat(Names, ","), "ORIGINAL,K-POP,WORLD MUSIC,J-MUSIC,XROSS,AMBIENT,ROCK", "Phoenix order, then others A-Z")
    CheckEq(#Groups[1].Songs, 2, "both ORIGINAL songs")
    CheckEq(Groups[1].Songs[1], Songs[2], "songs keep their order")
end)

Test("Genres leave out the Short Cut, Remix and Full Song versions, like the arcade", function()
    local Genres = LoadModule("Select.Genres.lua")
    local Normal, Full, Remix = { g = "K-POP" }, { g = "K-POP", v = true }, { g = "XROSS", v = true }
    local Groups = Genres.Group({ Normal, Full, Remix }, function(Song) return Song.g end, function(Song) return Song.v end)
    CheckEq(#Groups, 1, "a genre with only variants is gone")
    CheckEq(#Groups[1].Songs, 1, "only the normal version")
    CheckEq(Groups[1].Songs[1], Normal, "the normal song")
end)

Test("GroupCards and GroupInfo for genre groups", function()
    CheckEq(Cards.Kind("Genre", "K-POP"), "genre", "kind"); CheckEq(Cards.Title("Genre", "WORLD MUSIC"), "WORLD MUSIC", "title")
    CheckEq(Cards.PhoenixCard("Genre", "ORIGINAL"), "C_OT", "original")
    CheckEq(Cards.PhoenixCard("Genre", "K-POP"), "C_KP", "k-pop")
    CheckEq(Cards.PhoenixCard("Genre", "WORLD MUSIC"), "C_WM", "world music")
    CheckEq(Cards.PhoenixCard("Genre", "J-MUSIC"), "C_JM", "j-music")
    CheckEq(Cards.PhoenixCard("Genre", "XROSS"), "C_XR", "xross")
    CheckEq(Cards.PhoenixCard("Genre", "ROCK"), nil, "no card: text")
    CheckEq(Cards.PhoenixCard(nil, "Genre"), "CAT_GENRE", "category card")
    local Known = { ["Genre_K-POP"] = "Korean pop", Fallback_Genre = "%s songs" }
    local Info = LoadModule("GroupInfo.lua")(function(k) return Known[k] or "" end)
    CheckEq(Info.Describe("Genre", "K-POP"), "Korean pop", "known genre")
    CheckEq(Info.Describe("Genre", "ROCK"), "ROCK songs", "genre fallback")
end)

Test("GroupCards titles unrated and unnumbered level groups like the bubbles do", function()
    CheckEq(Cards.Title("Single", "Single 99"), "S??", "99 is unrated, as on the bubble")
    CheckEq(Cards.Title("Double", "Double ??"), "Double ??", "no digits: the name itself")
    CheckEq(Cards.Title("Half-Double", "Half-Double 07"), "HD07", "keeps the digits")
end)

Test("GroupInfo describes known groups and falls back", function()
    local Known = { ["Group_14 - XX"] = "Músicas do XX", ["Category_Double"] = "Charts double", Letter = "Por letra",
        Fallback_Version = "Músicas da versão %s", Fallback_Level = "Todas as músicas com chart %s" }
    local Info = LoadModule("GroupInfo.lua")(function(k) return Known[k] or "" end)
    CheckEq(Info.Describe("Group", "14 - XX"), "Músicas do XX", "known group")
    CheckEq(Info.Describe("Group", "99 - NOVA"), "Músicas da versão NOVA", "version fallback")
    CheckEq(Info.Describe("Single", "Single 17"), "Todas as músicas com chart SINGLE 17", "level fallback")
    CheckEq(Info.Describe("Title", "A"), "Por letra", "letter")
    CheckEq(Info.Describe(nil, "Double"), "Charts double", "category")
    CheckEq(Info.Describe("Special", "Co-op"), "Co-op", "special without string falls back to its name")
end)

Test("GroupCards.PhoenixCard maps groups to the Phoenix channel card files", function()
    CheckEq(Cards.PhoenixCard("Group", "16 - PHOENIX"), "C_PHOENIX", "version")
    CheckEq(Cards.PhoenixCard("Group", "01 - 1ST~3RD"), "C_LOGO1", "oldest version")
    CheckEq(Cards.PhoenixCard("Group", "17 - PHOENIX 2"), nil, "no card: banner fallback")
    CheckEq(Cards.PhoenixCard("Single", "Single 7"), "C_LV_07", "single level")
    CheckEq(Cards.PhoenixCard("Single", "Single 24"), "C_LV_24", "single 24 has its own card")
    CheckEq(Cards.PhoenixCard("Single", "Single 25"), "C_LV_25", "single 25")
    CheckEq(Cards.PhoenixCard("Single", "Single 26"), "C_LV_26", "single 26")
    CheckEq(Cards.PhoenixCard("Single", "Single 27"), "C_LV_24O", "27 and over")
    CheckEq(Cards.PhoenixCard("Single", "Single 99"), nil, "unrated")
    CheckEq(Cards.PhoenixCard("Double", "Double 12"), "C_DLV_12", "double level (cards renamed when copied)")
    CheckEq(Cards.PhoenixCard("Double", "Double 7"), "C_DLV_07", "two-digit names")
    CheckEq(Cards.PhoenixCard("Double", "Double 26"), "C_DLV_26", "double 26 has its own card")
    CheckEq(Cards.PhoenixCard("Double", "Double 27"), "C_DLV_27", "double 27")
    CheckEq(Cards.PhoenixCard("Double", "Double 28"), "C_DLV_28", "double 28")
    CheckEq(Cards.PhoenixCard("Double", "Double 29"), "C_DLV_26O", "29 and over")
    CheckEq(Cards.PhoenixCard("Double", "Double 3"), "C_DLV_03", "double 1-4: generated by tools/make_phoenix_cards.py")
    CheckEq(Cards.PhoenixCard("Double", "Double 1"), "C_DLV_01", "double 1")
    CheckEq(Cards.PhoenixCard("Double", "Double 99"), nil, "unrated double")
    CheckEq(Cards.PhoenixCard("Half-Double", "Half-Double 10"), "C_HDLV_10", "half-double level (generated)")
    CheckEq(Cards.PhoenixCard("Half-Double", "Half-Double 2"), "C_HDLV_02", "half-double low level")
    CheckEq(Cards.PhoenixCard("Half-Double", "Half-Double 27"), "C_HDLV_27", "half-double 27")
    CheckEq(Cards.PhoenixCard("Half-Double", "Half-Double 29"), "C_HDLV_26O", "half-double 29 and over")
    CheckEq(Cards.PhoenixCard("Half-Double", "Half-Double 99"), nil, "unrated half-double")
    CheckEq(Cards.PhoenixCard("Special", "All Tunes"), "C_ATUNES", "all tunes")
    CheckEq(Cards.PhoenixCard("Special", "Co-op"), "C_COOP", "co-op")
    CheckEq(Cards.PhoenixCard(nil, "Group"), "CAT_VERSIONS", "category: versions")
    CheckEq(Cards.PhoenixCard(nil, "Single"), "CAT_SINGLE", "category: single")
    CheckEq(Cards.PhoenixCard(nil, "Double"), "CAT_DOUBLE", "category: double")
    CheckEq(Cards.PhoenixCard(nil, "Half-Double"), "CAT_HALFDOUBLE", "category: half-double")
    CheckEq(Cards.PhoenixCard(nil, "Special"), "CAT_SPECIAL", "category: special")
    CheckEq(Cards.PhoenixCard(nil, "Title"), "CAT_TITLE", "category: title")
    CheckEq(Cards.PhoenixCard(nil, "Artist"), "CAT_ARTIST", "category: artist")
    CheckEq(Cards.PhoenixCard(nil, "Mood"), nil, "unknown category uses text")
end)

local Filter = LoadModule("Select.GroupFilter.lua")
local function G(names) local t = {} for i, n in ipairs(names) do t[i] = { Name = n, SubGroups = { { Name = n .. " 1" } } } end return t end

Test("GroupFilter: two players lose Double, Half-Double and the Co-op special group", function()
    local L = G({ "Special", "Group", "Single", "Half-Double", "Double" })
    L[1].SubGroups = { { Name = "All Tunes" }, { Name = "Co-op" }, { Name = "Remix" } }
    local Out = Filter.ForPlayers(L, 2)
    CheckEq(#Out, 3, "three categories left")
    CheckEq(Out[3].Name, "Single", "single stays")
    CheckEq(#Out[1].SubGroups, 2, "co-op removed from special"); CheckEq(Out[1].SubGroups[2].Name, "Remix", "remix stays")
end)

Test("GroupFilter: one player keeps everything", function()
    local L = G({ "Special", "Double" }); L[1].SubGroups = { { Name = "Co-op" } }
    local Out = Filter.ForPlayers(L, 1)
    CheckEq(#Out, 2, "both categories"); CheckEq(Out[1].SubGroups[1].Name, "Co-op", "co-op stays")
end)

Test("GroupFilter: a category left empty is removed", function()
    local L = G({ "Special", "Single" }); L[1].SubGroups = { { Name = "Co-op" } }
    local Out = Filter.ForPlayers(L, 2)
    CheckEq(#Out, 1, "special gone"); CheckEq(Out[1].Name, "Single", "single")
end)

Test("GroupCards.VersionBanner: a genre named like a version folder shows that folder's banner", function()
    local Groups = {
        { Name = "Special", SubGroups = { { Name = "RISE", Banner = "/wrong.png" } } },
        { Name = "Group", SubGroups = { { Name = "14 - XX", Banner = "/xx.png" }, { Name = "Rise", Banner = "/rise.png" }, { Name = "EMPTY", Banner = "" } } },
    }
    CheckEq(Cards.VersionBanner(Groups, "RISE"), "/rise.png", "same name, any case")
    CheckEq(Cards.VersionBanner(Groups, "XX"), "/xx.png", "without the folder's number")
    CheckEq(Cards.VersionBanner(Groups, "VARIETY"), nil, "no such version")
    CheckEq(Cards.VersionBanner(Groups, "EMPTY"), nil, "a version without banner")
    CheckEq(Cards.VersionBanner({}, "RISE"), nil, "no versions at all")
    CheckEq(Cards.PhoenixCard("Genre", "VARIETY"), "GEN_VARIETY", "variety has a generated card")
end)

Test("GroupFilter.Playable: only playable songs, no empty groups, each song asked once", function()
    local Filter = LoadModule("Select.GroupFilter.lua")
    local Asked = {}
    local function Playable(Song) Asked[Song] = (Asked[Song] or 0) + 1; return Song ~= "bad" and Song ~= "worse" end
    local Master = {
        { Name = "Special", SubGroups = { { Name = "All", Banner = "b", Songs = { "a", "bad", "c" } } } },
        { Name = "Empty 1", SubGroups = { { Name = "x", Songs = { "bad" } }, { Name = "y", Songs = { "worse" } } } },
        { Name = "Empty 2", SubGroups = { { Name = "x", Songs = { "bad" } } } },
        { Name = "Group", SubGroups = { { Name = "1", Songs = { "bad" } }, { Name = "2", Songs = { "worse" } }, { Name = "3", Songs = { "c", "a" } } } },
    }
    local Groups = Filter.Playable(Master, Playable)
    CheckEq(#Groups, 2, "the two empty categories in a row are both gone")
    CheckEq(Groups[1].Name .. Groups[2].Name, "SpecialGroup", "order kept")
    CheckEq(#Groups[2].SubGroups, 1, "both empty groups in a row are gone")
    CheckEq(Groups[2].SubGroups[1].Name, "3", "the one with songs stays")
    CheckEq(table.concat(Groups[1].SubGroups[1].Songs, ","), "a,c", "songs in order")
    CheckEq(Groups[1].SubGroups[1].Banner, "b", "the group's other fields")
    CheckEq(#Master[1].SubGroups[1].Songs, 3, "the master list is left alone")
    CheckEq(#Master, 4, "all its categories too")
    CheckEq(Asked.bad, 1, "each song is asked once, not once per group")
    Groups[1].SubGroups[1].Songs[1] = "z"
    CheckEq(Master[1].SubGroups[1].Songs[1], "a", "the lists are copies")
end)
