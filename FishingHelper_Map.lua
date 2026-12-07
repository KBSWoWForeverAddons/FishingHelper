local addonName, addonTable = ...
local FH = addonTable[1]
FH.UI = FH.UI or {}

-------------------------------------------------------------------------------
-- Zone Fishing Skill Database
-- "neverMiss": Effective Fishing skill required to achieve 0% getaway rate
--              (never miss catching a fish) in the zone.
-- "minSkill":  Minimum skill required to cast a line.
-- "tier":      Standard progression bracket.
-- "notable":   Notable fish and rewards in this tier/zone.
-- "note":      Specific sub-zone or coastal exceptions.
-------------------------------------------------------------------------------
local ZONE_DATA = {
    -- ========================================================================
    -- KALIMDOR
    -- ========================================================================
    -- Tier 1: Starting Zones (25 Skill to Never Miss)
    [1411] = { name = "Durotar", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [1412] = { name = "Mulgore", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [1438] = { name = "Teldrassil", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },

    -- Tier 2: Capital Cities & Lvl 10–20 Zones (75 Skill to Never Miss)
    [1413] = { name = "The Barrens", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Deviate Fish (Oasis pools), Sagefish, Bristle Whisker Catfish" },
    [1439] = { name = "Darkshore", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Sagefish, Oily Blackmouth (Coast)", note = "Coastal waters require 150 to never miss." },
    [1454] = { name = "Orgrimmar", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Old Crafty (Achievement), Raw Longjaw Mud Snapper" },
    [1456] = { name = "Thunder Bluff", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Raw Brilliant Smallfish, Longjaw Mud Snapper" },
    [1457] = { name = "Darnassus", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Raw Brilliant Smallfish, Longjaw Mud Snapper" },

    -- Tier 3: Lvl 20–30 Zones (150 Skill to Never Miss)
    [1440] = { name = "Ashenvale", neverMiss = 150, minSkill = 55, tier = "Tier 3 (Lvl 20–30)", notable = "Bristle Whisker Catfish, Oily Blackmouth, Firefin Snapper" },
    [1442] = { name = "Stonetalon Mountains", neverMiss = 150, minSkill = 55, tier = "Tier 3 (Lvl 20–30)", notable = "Bristle Whisker Catfish, Raw Mithril Head Trout" },

    -- Tier 4: Lvl 30–40 Zones (225 Skill to Never Miss)
    [1441] = { name = "Thousand Needles", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Mithril Head Trout, Greater Sagefish" },
    [1443] = { name = "Desolace", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Mithril Head Trout, Big Iron Fishing Pole (Shellfish)" },
    [1445] = { name = "Dustwallow Marsh", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Mithril Head Trout, Nat Pagle (Artisan Quest)" },

    -- Tier 5: Lvl 40–50 Zones (300 Skill to Never Miss)
    [1444] = { name = "Feralas", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Lvl 40–50)", notable = "Raw Glossy Mightfish, Stonescale Eel, Raw Redgill", note = "Jademir Lake requires 425 to never miss." },
    [1446] = { name = "Tanaris", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Lvl 40–50)", notable = "Raw Glossy Mightfish, Stonescale Eel, Firefin Snapper" },
    [1448] = { name = "Felwood", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Lvl 40–50)", notable = "Raw Nightfin Snapper, Raw Sunscale Salmon, Raw Redgill" },
    [1449] = { name = "Un'Goro Crater", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Lvl 40–50)", notable = "Raw Nightfin Snapper, Raw Sunscale Salmon, Raw Redgill" },
    [1450] = { name = "Moonglade", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Lvl 40–50)", notable = "Raw Nightfin Snapper, Raw Sunscale Salmon" },

    -- Tier 6: Lvl 50–60 Zones (330 to 425 Skill to Never Miss)
    [1447] = {
        name = "Azshara",
        neverMiss = 300,
        neverMissMax = 425,
        neverMissDisplay = "300–425",
        minSkill = 205,
        tier = "Tier 6 (Lvl 50–60)",
        notable = "Winter Squid, Large Raw Mightfish, Raw Glossy Mightfish, Stonescale Eel",
        note = "Inland waters: 300 to never miss. Bay of Storms / ocean coast: 425 to never miss (330 min to cast)."
    },
    [1451] = { name = "Silithus", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Lvl 50–60)", notable = "Raw Whitescale Salmon, Raw Nightfin Snapper, Raw Sunscale Salmon" },
    [1452] = { name = "Winterspring", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Lvl 50–60)", notable = "Winter Squid, Raw Whitescale Salmon, Raw Nightfin Snapper" },

    -- ========================================================================
    -- EASTERN KINGDOMS
    -- ========================================================================
    -- Tier 1: Starting Zones (25 Skill to Never Miss)
    [1429] = { name = "Elwynn Forest", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [1426] = { name = "Dun Morogh", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [1420] = { name = "Tirisfal Glades", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },

    -- Tier 2: Capital Cities & Lvl 10–20 Zones (75 Skill to Never Miss)
    [1432] = { name = "Loch Modan", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Loch Frenzy, Sagefish, Bristle Whisker Catfish" },
    [1436] = { name = "Westfall", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Sagefish, Oily Blackmouth (Coast)", note = "Coastal waters require 150 to never miss." },
    [1421] = { name = "Silverpine Forest", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Sagefish, Oily Blackmouth (Coast)", note = "Coastal waters require 150 to never miss." },
    [1453] = { name = "Stormwind City", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Bristle Whisker Catfish, Longjaw Mud Snapper" },
    [1455] = { name = "Ironforge", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Old Ironjaw (Achievement), Bristle Whisker Catfish" },
    [1458] = { name = "Undercity", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Bristle Whisker Catfish, Longjaw Mud Snapper" },

    -- Tier 3: Lvl 20–30 Zones (150 Skill to Never Miss)
    [1431] = { name = "Duskwood", neverMiss = 150, minSkill = 55, tier = "Tier 3 (Lvl 20–30)", notable = "Bristle Whisker Catfish, Mithril Head Trout" },
    [1433] = { name = "Redridge Mountains", neverMiss = 150, minSkill = 55, tier = "Tier 3 (Lvl 20–30)", notable = "Bristle Whisker Catfish, Mithril Head Trout" },
    [1437] = { name = "Wetlands", neverMiss = 150, minSkill = 55, tier = "Tier 3 (Lvl 20–30)", notable = "Bristle Whisker Catfish, Oily Blackmouth, Firefin Snapper" },
    [1424] = { name = "Hillsbrad Foothills", neverMiss = 150, minSkill = 55, tier = "Tier 3 (Lvl 20–30)", notable = "Bristle Whisker Catfish, Oily Blackmouth, Firefin Snapper" },

    -- Tier 4: Lvl 30–40 Zones (225 Skill to Never Miss)
    [1434] = { name = "Stranglethorn Vale", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Oily Blackmouth, Speckled Tastyfish (Extravaganza)", note = "Jaguero Isle requires 300 to never miss." },
    [1435] = { name = "Swamp of Sorrows", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Mithril Head Trout" },
    [1417] = { name = "Arathi Highlands", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Mithril Head Trout" },
    [1418] = { name = "Badlands", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Firefin Snapper, Mithril Head Trout" },
    [1416] = { name = "Alterac Mountains", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Lvl 30–40)", notable = "Greater Sagefish, Mithril Head Trout" },

    -- Tier 5: Lvl 40–50 Zones (300 Skill to Never Miss)
    [1425] = { name = "The Hinterlands", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Lvl 40–50)", notable = "Raw Glossy Mightfish, Stonescale Eel, Raw Redgill" },
    [1422] = {
        name = "Western Plaguelands",
        neverMiss = 300,
        neverMissMax = 425,
        neverMissDisplay = "300–425",
        minSkill = 205,
        tier = "Tier 6 (Lvl 50–60)",
        notable = "Nightfin Snapper, Plagueland Trout, Sunscale Salmon",
        note = "Inland waters: 300 to never miss. Scholomance: 425 to never miss."
    },

    -- Tier 6: Lvl 50–60 Zones (425 Skill to Never Miss, 330 min to cast)
    [1423] = { name = "Eastern Plaguelands", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Lvl 50–60)", notable = "Raw Whitescale Salmon, Raw Nightfin Snapper, Plagueland Trout" },
    [1428] = { name = "Burning Steppes", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Lvl 50–60)", notable = "Raw Whitescale Salmon, Raw Nightfin Snapper" },
    [1430] = { name = "Deadwind Pass", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Lvl 50–60)", notable = "Raw Whitescale Salmon, Raw Nightfin Snapper" },

    -- ========================================================================
    -- FOREVER CUSTOM ZONES
    -- ========================================================================
    [2521] = { name = "Zephras Isle", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [2548] = { name = "Riverglades", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Mid-level Region)", notable = "Mithril Head Trout, Greater Sagefish" },

    -- ========================================================================
    -- THE BURNING CRUSADE (TBC) / STARTING AREAS
    -- ========================================================================
    [1941] = { name = "Eversong Woods", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [1942] = { name = "Ghostlands", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Sagefish, Oily Blackmouth (Coast)", note = "Coastal waters require 150 to never miss." },
    [1943] = { name = "Silvermoon City", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Bristle Whisker Catfish, Longjaw Mud Snapper" },
    [1954] = { name = "Azuremyst Isle", neverMiss = 25, minSkill = 1, tier = "Tier 1 (Starting Zone)", notable = "Brilliant Smallfish, Longjaw Mud Snapper" },
    [1955] = { name = "Bloodmyst Isle", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Lvl 10–20)", notable = "Sagefish, Oily Blackmouth (Coast)", note = "Coastal waters require 150 to never miss." },
    [1956] = { name = "The Exodar", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Capital City)", notable = "Bristle Whisker Catfish, Longjaw Mud Snapper" },
    [1949] = { name = "Hellfire Peninsula", neverMiss = 375, minSkill = 280, tier = "Outland (Tier 7)", notable = "Barbed Gill Trout, Zangar Trout" },
    [1950] = { name = "Zangarmarsh", neverMiss = 400, minSkill = 305, tier = "Outland (Tier 7)", notable = "Sporefish, Zangar Trout, Figスイーツ", note = "Western Zangarmarsh requires 450 to never miss." },
    [1946] = { name = "Terokkar Forest", neverMiss = 450, minSkill = 355, tier = "Outland (Tier 8)", notable = "Golden Darter, Mr. Pinchy (Highland)", note = "Highland Lakes require 500 to never miss." },
    [1947] = { name = "Nagrand", neverMiss = 375, minSkill = 280, tier = "Outland (Tier 7)", notable = "Icefin Bluefish, Figfish", note = "Mountain Lakes require 490 to never miss." },
    [1951] = { name = "Blade's Edge Mountains", neverMiss = 475, minSkill = 380, tier = "Outland (Tier 8)", notable = "Furious Crawdad, Golden Darter" },
    [1952] = { name = "Netherstorm", neverMiss = 475, minSkill = 380, tier = "Outland (Tier 8)", notable = "Netherfin, Furious Crawdad" },
    [1948] = { name = "Shadowmoon Valley", neverMiss = 375, minSkill = 280, tier = "Outland (Tier 7)", notable = "Barbed Gill Trout, Icefin Bluefish" },
    [1953] = { name = "Shattrath City", neverMiss = 450, minSkill = 355, tier = "Outland (Capital)", notable = "Golden Darter, Daily Fishing Quest" },
    [1957] = { name = "Isle of Quel'Danas", neverMiss = 500, minSkill = 405, tier = "Outland (Endgame)", notable = "Bloated Sunscale Salmon, Sunspring Carp" },

    -- ========================================================================
    -- WRATH OF THE LICH KING (WotLK)
    -- ========================================================================
    [114] = { name = "Borean Tundra", neverMiss = 475, minSkill = 380, tier = "Northrend (Tier 9)", notable = "Borean Man O' War, Musselback Sculpin" },
    [115] = { name = "Dragonblight", neverMiss = 475, minSkill = 380, tier = "Northrend (Tier 9)", notable = "Dragonfin Angelfish, Glassfin Snapper" },
    [116] = { name = "Grizzly Hills", neverMiss = 475, minSkill = 380, tier = "Northrend (Tier 9)", notable = "Dark Herring, Glacial Salmon" },
    [117] = { name = "Howling Fjord", neverMiss = 475, minSkill = 380, tier = "Northrend (Tier 9)", notable = "Dark Herring, Fangtooth Herring" },
    [119] = { name = "Sholazar Basin", neverMiss = 525, minSkill = 430, tier = "Northrend (Tier 10)", notable = "Nettlefish, Glacial Salmon" },
    [120] = { name = "The Storm Peaks", neverMiss = 525, minSkill = 430, tier = "Northrend (Tier 10)", notable = "Sewer Carp, Moonglow Cuttlefish" },
    [121] = { name = "Zul'Drak", neverMiss = 525, minSkill = 430, tier = "Northrend (Tier 10)", notable = "Musselback Sculpin, Nettlefish" },
    [123] = { name = "Wintergrasp", neverMiss = 525, minSkill = 430, tier = "Northrend (Tier 10)", notable = "Glacial Salmon, Deepsea Monsterbelly" },
    [125] = { name = "Dalaran", neverMiss = 525, minSkill = 430, tier = "Northrend (Capital)", notable = "Titanium Seal of Dalaran, Giant Sewer Rat" },
    [127] = { name = "Crystalsong Forest", neverMiss = 525, minSkill = 430, tier = "Northrend (Tier 10)", notable = "Glassfin Snapper" },
}

-- Normalized name lookup for fallbacks across client locales/sub-zones
local ZONE_DATA_BY_NAME = {}

local function NormalizeName(name)
    if not name then return "" end
    local clean = name:lower():gsub("[^%a%d]", "")
    return clean
end

-- Pre-populate ZONE_DATA_BY_NAME from ZONE_DATA
for _, data in pairs(ZONE_DATA) do
    if data.name then
        local key = NormalizeName(data.name)
        ZONE_DATA_BY_NAME[key] = data
    end
end

-- Additional name aliases, sub-zones, dungeons, and Forever custom zones
local ADDITIONAL_ALIASES = {
    -- Classic Dungeons & Battlegrounds
    ["wailingcaverns"]              = { name = "Wailing Caverns", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Dungeon)", notable = "Deviate Fish" },
    ["thedeadmines"]                = { name = "The Deadmines", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Dungeon)", notable = "Sagefish, Bristle Whisker Catfish" },
    ["deadmines"]                   = { name = "The Deadmines", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Dungeon)", notable = "Sagefish, Bristle Whisker Catfish" },
    ["blackfathomdeeps"]            = { name = "Blackfathom Deeps", neverMiss = 75, minSkill = 1, tier = "Tier 2 (Dungeon)", notable = "Sagefish, Bristle Whisker Catfish" },
    ["scarletmonastery"]            = { name = "Scarlet Monastery", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Dungeon)", notable = "Mithril Head Trout, Firefin Snapper" },
    ["maraudon"]                    = { name = "Maraudon", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Dungeon)", notable = "Raw Redgill, Nightfin Snapper" },
    ["sunkentemple"]                = { name = "Sunken Temple", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Dungeon)", notable = "Raw Redgill, Nightfin Snapper" },
    ["thetempleofatalhakkar"]       = { name = "The Temple of Atal'Hakkar", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Dungeon)", notable = "Raw Redgill, Nightfin Snapper" },
    ["templeofatalhakkar"]          = { name = "The Temple of Atal'Hakkar", neverMiss = 300, minSkill = 205, tier = "Tier 5 (Dungeon)", notable = "Raw Redgill, Nightfin Snapper" },
    ["scholomance"]                 = { name = "Scholomance", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Dungeon)", notable = "Plagueland Trout, 29 Pound Salmon" },
    ["stratholme"]                  = { name = "Stratholme", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Dungeon)", notable = "Plagueland Trout, 29 Pound Salmon" },
    ["zulgurub"]                    = { name = "Zul'Gurub", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Raid)", notable = "Gahz'ranka (Mudskunk Lure), Zulian Mudskunk" },
    ["alteracvalley"]               = { name = "Alterac Valley", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Battleground)", notable = "Alterac Frenzy" },
    ["arathibasin"]                 = { name = "Arathi Basin", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Battleground)", notable = "Mithril Head Trout" },
    ["blackmorass"]                 = { name = "The Black Morass", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Dungeon)", notable = "Barbed Gill Trout" },
    ["theblackmorass"]              = { name = "The Black Morass", neverMiss = 425, minSkill = 330, tier = "Tier 6 (Dungeon)", notable = "Barbed Gill Trout" },
    ["oldhillsbradfoothills"]       = { name = "Old Hillsbrad Foothills", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Dungeon)", notable = "Mithril Head Trout" },
    ["cavernsoftimeoldhillsbradfoothills"] = { name = "Old Hillsbrad Foothills", neverMiss = 225, minSkill = 130, tier = "Tier 4 (Dungeon)", notable = "Mithril Head Trout" },

    -- Common variants & short forms
    ["barrens"]                     = ZONE_DATA[1413],
    ["hinterlands"]                 = ZONE_DATA[1425],
    ["ungoro"]                      = ZONE_DATA[1449],
    ["ungorocrater"]                = ZONE_DATA[1449],
    ["northernstranglethorn"]       = ZONE_DATA[1434],
    ["thecapeofstranglethorn"]      = ZONE_DATA[1434],
    ["capeofstranglethorn"]         = ZONE_DATA[1434],
    ["stranglethorn"]               = ZONE_DATA[1434],
    ["stormwind"]                   = ZONE_DATA[1453],
    ["exodar"]                      = ZONE_DATA[1956],
    ["silvermoon"]                  = ZONE_DATA[1943],
    ["thunderbluff"]                = ZONE_DATA[1456],
    ["ironforgecity"]               = ZONE_DATA[1455],
    ["cityofironforge"]             = ZONE_DATA[1455],
    ["orgrimmarcity"]               = ZONE_DATA[1454],
    ["bladesedge"]                  = ZONE_DATA[1951],
    ["bladesedgemountains"]         = ZONE_DATA[1951],
    ["hrothgarslanding"]            = { name = "Hrothgar's Landing", neverMiss = 525, minSkill = 430, tier = "Northrend (Tier 10)", notable = "Moonglow Cuttlefish" },
}

for k, v in pairs(ADDITIONAL_ALIASES) do
    if not ZONE_DATA_BY_NAME[k] then
        ZONE_DATA_BY_NAME[k] = v
    end
end

-------------------------------------------------------------------------------
-- Helper: Get Player Fishing Skill
-------------------------------------------------------------------------------
local function GetPlayerFishingSkill()
    if FH and FH.GetFishingSkill then
        return FH:GetFishingSkill()
    end

    -- Method 1: GetProfessions / GetProfessionInfo (Modern / Classic Forever)
    if GetProfessions and GetProfessionInfo then
        local ok, p1, p2, archaeology, fishing, cooking, firstAid = pcall(GetProfessions)
        if ok then
            local indexes = { fishing, p1, p2, cooking, firstAid, archaeology }
            for _, idx in pairs(indexes) do
                if type(idx) == "number" then
                    local cOK, name, _, rank, maxRank, _, _, _, modifier = pcall(GetProfessionInfo, idx)
                    if cOK and name and (name == "Fishing" or name:lower():find("fish")) then
                        local base = tonumber(rank) or 0
                        local mod = tonumber(modifier) or 0
                        return base + mod, base, mod, tonumber(maxRank) or 0
                    end
                end
            end
        end
    end

    -- Method 2: GetSkillLineInfo (Classic Era / Vanilla)
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank, _, modifier, maxRank = GetSkillLineInfo(i)
            if not header and name and (name == "Fishing" or name:lower():find("fish")) then
                local base = tonumber(rank) or 0
                local mod = tonumber(modifier) or 0
                return base + mod, base, mod, tonumber(maxRank) or 0
            end
        end
    end

    return 0, 0, 0, 0
end

-------------------------------------------------------------------------------
-- Helper: Get Fishing Data for Current Map
-------------------------------------------------------------------------------
local function GetMapFishingData()
    if not WorldMapFrame then return nil, nil end

    local mapID = nil
    if WorldMapFrame.GetMapID then
        mapID = WorldMapFrame:GetMapID()
    end
    if not mapID and WorldMapFrame.mapID then
        mapID = WorldMapFrame.mapID
    end

    local mapInfo = nil
    if mapID and C_Map and C_Map.GetMapInfo then
        mapInfo = C_Map.GetMapInfo(mapID)
    end

    -- If map is a continent (type 2), world (type 1), or cosmic (type 0),
    -- do not display a single zone's fishing skill.
    if mapInfo and Enum and Enum.UIMapType then
        if mapInfo.mapType == Enum.UIMapType.Continent or
           mapInfo.mapType == Enum.UIMapType.World or
           mapInfo.mapType == Enum.UIMapType.Cosmic then
            return nil, mapInfo and mapInfo.name
        end
    end

    -- 1. Check by numeric mapID
    if mapID and ZONE_DATA[mapID] then
        return ZONE_DATA[mapID], mapInfo and mapInfo.name or ZONE_DATA[mapID].name
    end

    -- 2. Check by zone name from mapInfo
    if mapInfo and mapInfo.name then
        local cleanName = NormalizeName(mapInfo.name)
        if ZONE_DATA_BY_NAME[cleanName] then
            return ZONE_DATA_BY_NAME[cleanName], mapInfo.name
        end
    end

    -- 3. Check by parent map if this is a subzone
    if mapInfo and mapInfo.parentMapID and ZONE_DATA[mapInfo.parentMapID] then
        return ZONE_DATA[mapInfo.parentMapID], mapInfo.name
    end

    -- 4. Check active NavBar button text
    if WorldMapFrame.NavBar and WorldMapFrame.NavBar.navList then
        local navBar = WorldMapFrame.NavBar
        local lastBtn = navBar.navList[#navBar.navList]
        if lastBtn and lastBtn:IsShown() then
            local btnText = lastBtn:GetText() or (lastBtn.text and lastBtn.text:GetText())
            if btnText and btnText ~= "" then
                local cleanBtn = NormalizeName(btnText)
                if ZONE_DATA_BY_NAME[cleanBtn] then
                    return ZONE_DATA_BY_NAME[cleanBtn], btnText
                end
            end
        end
    end

    -- 5. Fallback for WorldMapZoneDropDown
    if WorldMapZoneDropDown and WorldMapZoneDropDown:IsShown() and UIDropDownMenu_GetText then
        local dropText = UIDropDownMenu_GetText(WorldMapZoneDropDown)
        if dropText and dropText ~= "" then
            local cleanDrop = NormalizeName(dropText)
            if ZONE_DATA_BY_NAME[cleanDrop] then
                return ZONE_DATA_BY_NAME[cleanDrop], dropText
            end
        end
    end

    return nil, mapInfo and mapInfo.name
end

-------------------------------------------------------------------------------
-- UI Frame: Fishing Level Indicator on World Map
-------------------------------------------------------------------------------
local indicator = nil

local function CreateWorldMapIndicator()
    if indicator then return indicator end
    if not WorldMapFrame then return nil end

    local parentFrame = (WorldMapFrame.NavBar) or (WorldMapFrame.BorderFrame) or WorldMapFrame

    indicator = CreateFrame("Button", "FishingHelperWorldMapIndicator", parentFrame)
    indicator:SetHeight(22)
    indicator:SetFrameStrata("HIGH")
    indicator:SetFrameLevel(parentFrame:GetFrameLevel() + 5)
    indicator:SetClampedToScreen(true)

    -- Decorative rune title-bar chrome (shown on standard WorldMapFrame above the map)
    local decor = CreateFrame("Frame", nil, indicator, BackdropTemplateMixin and "BackdropTemplate" or nil)
    decor:SetAllPoints(indicator)
    decor:SetFrameLevel(indicator:GetFrameLevel())
    if decor.SetBackdrop then
        decor:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        decor:SetBackdropColor(0.05, 0.08, 0.14, 0.94)
        decor:SetBackdropBorderColor(0.82, 0.66, 0.32, 0.95)
    end

    -- Subtle inner arcane/water shimmer along the top edge
    local topGlow = decor:CreateTexture(nil, "ARTWORK")
    topGlow:SetHeight(2)
    topGlow:SetPoint("TOPLEFT", decor, "TOPLEFT", 24, -4)
    topGlow:SetPoint("TOPRIGHT", decor, "TOPRIGHT", -24, -4)
    topGlow:SetColorTexture(0.35, 0.78, 0.95, 0.35)

    -- Left rune medallion + glow
    local leftGlow = decor:CreateTexture(nil, "ARTWORK")
    leftGlow:SetSize(24, 24)
    leftGlow:SetPoint("LEFT", decor, "LEFT", 5, 0)
    leftGlow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    leftGlow:SetBlendMode("ADD")
    leftGlow:SetVertexColor(0.35, 0.85, 1.0, 0.45)

    local leftRune = decor:CreateTexture(nil, "OVERLAY")
    leftRune:SetSize(16, 16)
    leftRune:SetPoint("CENTER", leftGlow, "CENTER", 0, 0)
    leftRune:SetTexture("Interface\\Icons\\INV_Misc_Rune_01")
    leftRune:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    leftRune:SetVertexColor(0.55, 0.9, 1.0, 0.95)

    -- Right rune medallion + glow
    local rightGlow = decor:CreateTexture(nil, "ARTWORK")
    rightGlow:SetSize(24, 24)
    rightGlow:SetPoint("RIGHT", decor, "RIGHT", -5, 0)
    rightGlow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    rightGlow:SetBlendMode("ADD")
    rightGlow:SetVertexColor(0.35, 0.85, 1.0, 0.45)

    local rightRune = decor:CreateTexture(nil, "OVERLAY")
    rightRune:SetSize(16, 16)
    rightRune:SetPoint("CENTER", rightGlow, "CENTER", 0, 0)
    rightRune:SetTexture("Interface\\Icons\\INV_Misc_Rune_06")
    rightRune:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    rightRune:SetVertexColor(0.55, 0.9, 1.0, 0.95)

    decor:Hide()
    indicator.decor = decor

    -- Content container above decor
    local content = CreateFrame("Frame", nil, indicator)
    content:SetAllPoints(indicator)
    content:SetFrameLevel(indicator:GetFrameLevel() + 2)
    indicator.content = content

    -- Fish icon
    local icon = content:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", content, "LEFT", 0, 0)
    icon:SetTexture("Interface\\Icons\\Trade_Fishing")
    indicator.icon = icon

    -- Text
    local text = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    text:SetJustifyH("LEFT")
    indicator.text = text

    -- Tooltip script
    indicator:SetScript("OnEnter", function(self)
        if not self.data then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT", 0, -2)
        GameTooltip:ClearLines()

        local zoneTitle = self.zoneName or (self.data and self.data.name) or "Current Zone"
        GameTooltip:AddLine(zoneTitle, 1, 0.82, 0)

        if self.data.tier then
            GameTooltip:AddLine(self.data.tier, 0.7, 0.7, 0.7)
        end

        local displayNeverMiss = self.data.neverMissDisplay or tostring(self.data.neverMiss)
        GameTooltip:AddDoubleLine(
            "Skill to Never Miss:",
            string.format("|cffffffff%s|r", displayNeverMiss),
            0.9, 0.9, 0.9, 1, 1, 1
        )

        if self.data.minSkill then
            GameTooltip:AddDoubleLine(
                "Minimum to Cast:",
                string.format("|cffffffff%d|r", self.data.minSkill),
                0.9, 0.9, 0.9, 1, 1, 1
            )
        end

        local totalSkill, baseSkill, modSkill, maxRank, potentialSkill = GetPlayerFishingSkill()
        if FH and FH.GetPotentialFishingSkill then
            local potInfo = FH:GetPotentialFishingSkill()
            if potInfo then
                totalSkill = potInfo.currentTotal or totalSkill
                baseSkill = potInfo.base or baseSkill
                modSkill = potInfo.currentMod or modSkill
                potentialSkill = potInfo.potentialTotal or totalSkill
            end
        end
        potentialSkill = potentialSkill or totalSkill

        local skillText
        if modSkill > 0 then
            skillText = string.format("%d (%d+%d)", totalSkill, baseSkill, modSkill)
        else
            skillText = string.format("%d", totalSkill)
        end

        local checkSkill = self.data.neverMissMax or self.data.neverMiss
        local function GetZoneStatusColor(skillVal)
            if skillVal >= checkSkill then
                return 0.1, 1.0, 0.1
            elseif skillVal >= self.data.neverMiss then
                return 0.5, 0.9, 0.2
            elseif skillVal >= (self.data.minSkill or 1) then
                return 1.0, 0.7, 0.1
            end
            return 1.0, 0.2, 0.2
        end

        local statusText, statusR, statusG, statusB
        if totalSkill >= checkSkill then
            statusText = "Guaranteed Catch (0% getaways)"
            statusR, statusG, statusB = 0.1, 1.0, 0.1
        elseif totalSkill >= self.data.neverMiss then
            statusText = "Guaranteed in Inland Waters (Ocean/Coast may get away)"
            statusR, statusG, statusB = 0.5, 0.9, 0.2
        elseif totalSkill >= (self.data.minSkill or 1) then
            local needed = self.data.neverMiss - totalSkill
            statusText = string.format("Getaways Possible (Need +%d skill)", needed)
            statusR, statusG, statusB = 1.0, 0.7, 0.1
        else
            local needed = (self.data.minSkill or 1) - totalSkill
            statusText = string.format("Cannot Fish (Need +%d skill)", needed)
            statusR, statusG, statusB = 1.0, 0.2, 0.2
        end

        GameTooltip:AddDoubleLine("Your Fishing Skill:", skillText, 0.9, 0.9, 0.9, statusR, statusG, statusB)
        if potentialSkill > totalSkill then
            local potR, potG, potB = GetZoneStatusColor(potentialSkill)
            GameTooltip:AddDoubleLine("Max with Setup:", string.format("%d (+%d available)", potentialSkill, potentialSkill - totalSkill), 0.9, 0.9, 0.9, potR, potG, potB)
        end
        GameTooltip:AddLine("Status: " .. statusText, statusR, statusG, statusB)

        if self.data.notable then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("|cffffd200Notable Fish & Rewards:|r " .. self.data.notable, 1, 1, 1, true)
        end

        if self.data.note then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("|cff71d5ffNote:|r " .. self.data.note, 1, 0.82, 0.4, true)
        end

        GameTooltip:AddLine(" ")
        if self.isTitleBar then
            GameTooltip:AddLine("<Click to toggle Fishing Helper | Drag to move map>", 0.5, 0.5, 0.5)
        else
            GameTooltip:AddLine("<Click to toggle Fishing Helper>", 0.5, 0.5, 0.5)
        end
        GameTooltip:Show()
    end)

    indicator:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    -- Click interaction
    indicator:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    indicator:SetScript("OnClick", function(self, button)
        if FH.UI and FH.UI.frame then
            if FH.UI.frame:IsShown() then
                FH.UI.frame:Hide()
            else
                FH.UI.frame:Show()
            end
        end
    end)

    -- Dragging the rune title bar moves the standard WorldMapFrame
    indicator:SetScript("OnDragStart", function(self)
        if not self.isTitleBar or not WorldMapFrame then return end
        if WorldMapFrame.IsMaximized and WorldMapFrame:IsMaximized() then return end
        if WorldMapFrame.IsProtected and WorldMapFrame:IsProtected()
           and InCombatLockdown and InCombatLockdown() then
            return
        end
        GameTooltip:Hide()
        pcall(WorldMapFrame.SetMovable, WorldMapFrame, true)
        pcall(WorldMapFrame.SetClampedToScreen, WorldMapFrame, true)
        pcall(WorldMapFrame.SetUserPlaced, WorldMapFrame, true)
        local ok = pcall(WorldMapFrame.StartMoving, WorldMapFrame)
        if ok then
            self.isMovingMap = true
        end
    end)

    local function StopMapDrag(self)
        if self.isMovingMap and WorldMapFrame then
            self.isMovingMap = false
            pcall(WorldMapFrame.StopMovingOrSizing, WorldMapFrame)
        end
    end
    indicator:SetScript("OnDragStop", StopMapDrag)
    indicator:SetScript("OnHide", StopMapDrag)

    return indicator
end

-------------------------------------------------------------------------------
-- Update Indicator Content & Position
-------------------------------------------------------------------------------
local QueueUpdate
local hookedLeatrixHolders = setmetatable({}, { __mode = "k" })

local function IsSecretValue(val)
    return issecretvalue and issecretvalue(val)
end

local function SafeGetFrameLevel(frame, fallback)
    if not frame or not frame.GetFrameLevel then return fallback or 0 end
    local ok, level = pcall(frame.GetFrameLevel, frame)
    if ok and type(level) == "number" and not IsSecretValue(level) then
        return level
    end
    return fallback or 0
end

local function SafeGetFrameStrata(frame, fallback)
    if not frame or not frame.GetFrameStrata then return fallback or "HIGH" end
    local ok, strata = pcall(frame.GetFrameStrata, frame)
    if ok and type(strata) == "string" and not IsSecretValue(strata) then
        return strata
    end
    return fallback or "HIGH"
end

local function IsLeatrixSimpleMapEnabled()
    return type(_G.LeaMapsDB) == "table" and _G.LeaMapsDB["SimpleMapFrame"] == "On"
end

local function GetLeatrixSimpleTitleFrame()
    if not WorldMapFrame or not WorldMapFrame.BorderFrame then return nil end
    local closeBtn = WorldMapFrame.BorderFrame.CloseButton
    if not closeBtn or not closeBtn.GetPoint then return nil end

    local ok, _, relTo = pcall(closeBtn.GetPoint, closeBtn, 1)
    if ok and relTo and not IsSecretValue(relTo)
       and relTo ~= WorldMapFrame and relTo ~= WorldMapFrame.BorderFrame
       and relTo.IsShown then
        local shownOk, isShown = pcall(relTo.IsShown, relTo)
        if shownOk and isShown then
            return relTo
        end
    end
    return nil
end

local function FindLeatrixZoneMenuHolder(titleFrame, excludeFrame)
    if not titleFrame or not titleFrame.GetChildren then return nil, false end

    local ok, children = pcall(function() return { titleFrame:GetChildren() } end)
    if not ok or type(children) ~= "table" then return nil, false end

    for _, child in ipairs(children) do
        if child and child ~= excludeFrame and child.GetChildren then
            local subOk, subChildren = pcall(function() return { child:GetChildren() } end)
            if subOk and type(subChildren) == "table" then
                local buttonCount = 0
                for _, sub in ipairs(subChildren) do
                    if sub and sub.IsObjectType then
                        local typeOk, isBtn = pcall(sub.IsObjectType, sub, "Button")
                        if typeOk and isBtn then
                            buttonCount = buttonCount + 1
                        end
                    end
                end
                if buttonCount >= 2 then
                    local shownOk, isShown = pcall(child.IsShown, child)
                    return child, (shownOk and isShown) or false
                end
            end
        end
    end

    return nil, false
end

local function UpdateMapFishingSkill()
    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end

    local ind = CreateWorldMapIndicator()
    if not ind then return end

    if FH.db and FH.db.showMapIndicator == false then
        ind:Hide()
        return
    end

    local data, zoneName = GetMapFishingData()
    if not data then
        ind:Hide()
        ind.data = nil
        ind.zoneName = nil
        return
    end

    ind.data = data
    ind.zoneName = zoneName

    -- Format display string
    local playerSkill = GetPlayerFishingSkill()
    local potentialSkill = playerSkill
    if FH and FH.GetPotentialFishingSkill then
        local potInfo = FH:GetPotentialFishingSkill()
        if potInfo then
            playerSkill = potInfo.currentTotal or playerSkill
            potentialSkill = potInfo.potentialTotal or playerSkill
        end
    end

    local checkSkill = data.neverMissMax or data.neverMiss
    local function GetSkillColor(skillVal)
        if skillVal >= checkSkill then
            return "|cff20ff20" -- Green: guaranteed catch everywhere in zone
        elseif skillVal >= data.neverMiss then
            return "|cff71d5ff" -- Light Blue: guaranteed in base/inland waters
        elseif skillVal >= (data.minSkill or 1) then
            return "|cffffa500" -- Orange: can fish, but getaways possible
        end
        return "|cffff4040" -- Red: cannot fish or far below
    end

    local skillColor = GetSkillColor(playerSkill)
    local potColor = GetSkillColor(potentialSkill)

    local simpleMap = IsLeatrixSimpleMapEnabled()
    local neverMissString = data.neverMissDisplay or tostring(data.neverMiss)
    local displayText
    if data.minSkill then
        displayText = string.format("|cffffd200Fishing:|r %s%d|r |cff71d5ff(%s Never Miss)|r", skillColor, data.minSkill, neverMissString)
    else
        displayText = string.format("|cffffd200Fishing:|r %s%s|r |cff71d5ff(Never Miss)|r", skillColor, neverMissString)
    end

    -- Standard map rune title bar has plenty of room to also show current / max setup skill
    if not simpleMap then
        displayText = displayText .. string.format("  |cff777777|||r  |cffffd200Skill:|r %s%d|r|cffaaaaaa/|r%s%d|r", skillColor, playerSkill, potColor, potentialSkill)
    end
    ind.text:SetText(displayText)

    local contentWidth = ind.icon:GetWidth() + 4 + ind.text:GetStringWidth()

    -- Anchor & style
    ind:ClearAllPoints()
    ind.icon:ClearAllPoints()

    local anchored = false

    -- Case 1: Leatrix Maps "Simple map frame"
    -- Leatrix hides WorldMapFrame.NavBar and renders a compact 22px title bar
    -- directly above WorldMapFrame.ScrollContainer at HIGH strata / level ~2000+.
    if simpleMap then
        ind.isTitleBar = false
        ind:RegisterForDrag()
        if ind.decor then ind.decor:Hide() end
        ind:SetHeight(22)
        ind:SetWidth(contentWidth + 8)
        ind.icon:SetPoint("LEFT", ind.content, "LEFT", 0, 0)

        local titleFrame = GetLeatrixSimpleTitleFrame()
        ind:SetParent(WorldMapFrame)
        if ind.decor then ind.decor:SetFrameLevel(ind:GetFrameLevel()) end
        if ind.content then ind.content:SetFrameLevel(ind:GetFrameLevel() + 2) end

        if titleFrame then
            local titleStrata = SafeGetFrameStrata(titleFrame, "HIGH")
            local titleLevel = SafeGetFrameLevel(titleFrame, SafeGetFrameLevel(WorldMapFrame, 0) + 2000)
            ind:SetFrameStrata(titleStrata)
            ind:SetFrameLevel(math.min(titleLevel + 10, 9999))
            if ind.content then ind.content:SetFrameLevel(math.min(ind:GetFrameLevel() + 2, 9999)) end

            local holder, holderShown = FindLeatrixZoneMenuHolder(titleFrame, ind)
            if holder and not hookedLeatrixHolders[holder] and holder.HookScript then
                hookedLeatrixHolders[holder] = true
                holder:HookScript("OnShow", QueueUpdate)
                holder:HookScript("OnHide", QueueUpdate)
            end

            if holder and holderShown then
                ind:SetPoint("LEFT", holder, "RIGHT", 10, 0)
                anchored = true
            else
                -- Zone menus hidden (ShowZoneMenu == "Off" or non-standard map):
                -- place inside the left side of the title bar, clearing the quest count
                -- ("25/25" at LEFT + 8..12) while staying left of the centered zone title.
                ind:SetPoint("LEFT", titleFrame, "LEFT", 52, 0)
                anchored = true
            end
        elseif WorldMapFrame.ScrollContainer then
            -- Pre-layout fallback before Leatrix's first SetFrameLayout pass finishes
            local baseLevel = SafeGetFrameLevel(WorldMapFrame, 0)
            ind:SetFrameStrata("HIGH")
            ind:SetFrameLevel(math.min(baseLevel + 2010, 9999))
            if ind.content then ind.content:SetFrameLevel(math.min(ind:GetFrameLevel() + 2, 9999)) end
            local questShown = QuestMapFrame and QuestMapFrame:IsShown()
            local rightOffset = questShown and -32 or -92
            ind:SetPoint("BOTTOMRIGHT", WorldMapFrame.ScrollContainer, "TOPRIGHT", rightOffset, 0)
            anchored = true
        end
    end

    -- Case 2: Standard WorldMapFrame — render as a runic title bar above the map
    if not anchored then
        ind.isTitleBar = true
        ind:RegisterForDrag("LeftButton")
        ind:SetParent(WorldMapFrame)
        local baseLevel = SafeGetFrameLevel(WorldMapFrame, 0)
        ind:SetFrameStrata("HIGH")
        ind:SetFrameLevel(math.min(baseLevel + 20, 9999))
        if ind.decor then
            ind.decor:SetFrameLevel(ind:GetFrameLevel())
            ind.decor:Show()
        end
        if ind.content then
            ind.content:SetFrameLevel(math.min(ind:GetFrameLevel() + 2, 9999))
        end

        ind:SetHeight(28)
        ind:SetWidth(contentWidth + 68)
        ind.icon:SetPoint("LEFT", ind.content, "LEFT", 34, 0)

        local isMaximized = WorldMapFrame.IsMaximized and WorldMapFrame:IsMaximized()
        if isMaximized then
            ind:SetPoint("TOP", WorldMapFrame, "TOP", 0, -4)
        else
            ind:SetPoint("BOTTOM", WorldMapFrame, "TOP", 0, -1)
        end
    end

    ind:Show()
end

local updatePending = false
QueueUpdate = function()
    UpdateMapFishingSkill()
    if C_Timer and C_Timer.After and not updatePending then
        updatePending = true
        C_Timer.After(0, function()
            updatePending = false
            UpdateMapFishingSkill()
        end)
    end
end
FH.UI.UpdateMapFishingSkill = QueueUpdate

-------------------------------------------------------------------------------
-- Initialization & Event Hooking
-------------------------------------------------------------------------------
local isHooked = false

local function InitWorldMapHooks()
    if isHooked or not WorldMapFrame then return end
    isHooked = true

    WorldMapFrame:HookScript("OnShow", QueueUpdate)

    if WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", QueueUpdate)
    end

    if WorldMapFrame.SetMapID then
        hooksecurefunc(WorldMapFrame, "SetMapID", QueueUpdate)
    end

    if WorldMapFrame.OnFrameSizeChanged then
        hooksecurefunc(WorldMapFrame, "OnFrameSizeChanged", QueueUpdate)
    end

    if QuestMapFrame and QuestMapFrame.HookScript then
        QuestMapFrame:HookScript("OnShow", QueueUpdate)
        QuestMapFrame:HookScript("OnHide", QueueUpdate)
    end

    if WorldMapFrame.NavBar and WorldMapFrame.NavBar.Refresh then
        hooksecurefunc(WorldMapFrame.NavBar, "Refresh", QueueUpdate)
    end

    if _G.NavBar_Refresh then
        hooksecurefunc("NavBar_Refresh", function(navBar)
            if navBar == (WorldMapFrame and WorldMapFrame.NavBar) then
                QueueUpdate()
            end
        end)
    end

    if _G.WorldMapZoneDropDown_Update then
        hooksecurefunc("WorldMapZoneDropDown_Update", QueueUpdate)
    end

    -- If map is currently showing, trigger update
    if WorldMapFrame:IsShown() then
        QueueUpdate()
    end
end

local eventWatcher = CreateFrame("Frame")
eventWatcher:RegisterEvent("ADDON_LOADED")
eventWatcher:RegisterEvent("PLAYER_LOGIN")
eventWatcher:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventWatcher:RegisterEvent("ZONE_CHANGED")
eventWatcher:RegisterEvent("ZONE_CHANGED_INDOORS")
eventWatcher:RegisterEvent("SKILL_LINES_CHANGED")
eventWatcher:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventWatcher:RegisterUnitEvent("UNIT_AURA", "player")

eventWatcher:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == "Blizzard_WorldMap" or arg1 == addonName then
            InitWorldMapHooks()
        end
    elseif event == "PLAYER_LOGIN" then
        InitWorldMapHooks()
    else
        if WorldMapFrame and WorldMapFrame:IsShown() then
            QueueUpdate()
        end
    end
end)

-- Direct check in case WorldMapFrame is already loaded
if WorldMapFrame then
    InitWorldMapHooks()
end
