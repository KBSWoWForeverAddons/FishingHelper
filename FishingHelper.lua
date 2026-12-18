local addonName, addonTable = ...
local FH = {}
addonTable[1] = FH
_G["FishingHelper"] = FH

FH.castFishingBinding = "CLICK FishingHelperMainButton:LeftButton"
_G["BINDING_HEADER_FISHINGHELPER"] = "Fishing Helper"
_G["BINDING_NAME_" .. FH.castFishingBinding] = "Fishing Helper: Cast Fishing"
_G["BINDING_NAME_CLICK FishingHelperStopButton:LeftButton"] = "Fishing Helper: Stop Fishing"

-- Default database
local defaultDB = {
    framePosition = { point = "CENTER", relativePoint = "CENTER", xOfs = 0, yOfs = 0 },
    outfit = {
        [1] = nil,  -- Head (INVSLOT_HEAD)
        [10] = nil, -- Hands (INVSLOT_HANDS)
        [8] = nil,  -- Feet (INVSLOT_FEET)
        [16] = nil, -- Main Hand (INVSLOT_MAINHAND)
    },
    lureID = nil,
    foodID = nil,
    foodFilterFishingOnly = true,
    lureReplaceSeconds = 20,
    equipFishingPole = true,
    castAndReel = false,
    showMapIndicator = true,
    savedGear = {}, -- Used to restore previous gear
    minimapPos = 45 -- Minimap button angle in degrees
}

-- Known Fishing Spell IDs across WoW versions (Classic, TBC, Retail, WoW Forever)
local FISHING_SPELL_IDS = {
    [7620] = true,
    [7731] = true,
    [7732] = true,
    [18248] = true,
    [33095] = true,
    [131474] = true,
    [131476] = true,
}

local rawGetSpellInfo = _G.GetSpellInfo

local function GetSpellDetails(spellIDOrName)
    if not spellIDOrName then return nil, nil end
    local name, icon

    if type(spellIDOrName) == "number" then
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, spellIDOrName)
            if ok and info then
                name = info.name
                icon = info.iconID or info.originalIconID
            end
        end
        if not name and rawGetSpellInfo then
            local ok, n, _, i = pcall(rawGetSpellInfo, spellIDOrName)
            if ok and n then
                name = n
                icon = i
            end
        end
    elseif type(spellIDOrName) == "string" then
        if rawGetSpellInfo then
            local ok, n, _, i = pcall(rawGetSpellInfo, spellIDOrName)
            if ok and n then
                name = n
                icon = i
            end
        end
        if not name then
            -- Modern client (WoW Forever / 11.0+) where GetSpellInfo requires numeric ID
            if spellIDOrName == "Fishing" then
                local n, i = GetSpellDetails(7620)
                name = n or spellIDOrName
                icon = i
            else
                name = spellIDOrName
            end
        end
    end

    return name, icon
end

-- Global shim for GetSpellInfo if nil on modern clients
if _G.GetSpellInfo == nil then
    _G.GetSpellInfo = function(spell)
        if not spell then return nil end
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, spell)
            if ok and info then
                return info.name, nil, info.iconID or info.originalIconID
            end
        end
        if spell == "Fishing" then
            local name, icon = GetSpellDetails(7620)
            if name then
                return name, nil, icon
            end
        end
        return nil
    end
end

local function IsFishingSpellCast(unit, ...)
    if unit ~= "player" then return false end
    for i = 1, select("#", ...) do
        local val = select(i, ...)
        if type(val) == "number" and FISHING_SPELL_IDS[val] then
            return true
        end
        if type(val) == "number" then
            local name = GetSpellDetails(val)
            if name and (name == "Fishing" or name:lower():find("fishing")) then
                return true
            end
        elseif type(val) == "string" and (val == "Fishing" or val:lower():find("fishing")) then
            return true
        end
    end
    return false
end

local function IsLureSpellCast(unit, ...)
    if unit ~= "player" or not FH.db or not FH.db.lureID then return false end
    local lureID = FH.db.lureID
    local lureName = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(lureID)
    if not lureName and C_Item and C_Item.GetItemNameByID then
        lureName = C_Item.GetItemNameByID(lureID)
    end
    if not lureName then return false end

    for i = 1, select("#", ...) do
        local val = select(i, ...)
        if type(val) == "number" then
            local name = GetSpellDetails(val)
            if name and name == lureName then
                return true
            end
        elseif type(val) == "string" and val == lureName then
            return true
        end
    end
    return false
end

local function GetItemNameOrID(itemIDOrLink)
    if not itemIDOrLink then return nil end
    local name
    if C_Item and C_Item.GetItemInfo then
        name = C_Item.GetItemInfo(itemIDOrLink)
    end
    if not name and _G.GetItemInfo then
        name = _G.GetItemInfo(itemIDOrLink)
    end
    if not name and C_Item and C_Item.GetItemNameByID and type(itemIDOrLink) == "number" then
        name = C_Item.GetItemNameByID(itemIDOrLink)
    end
    if name then
        return name
    end

    local itemID
    if type(itemIDOrLink) == "number" then
        itemID = itemIDOrLink
    elseif type(itemIDOrLink) == "string" then
        itemID = tonumber(itemIDOrLink:match("item:(%d+)"))
    end

    if itemID then
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        end
        return "item:" .. itemID
    end

    -- If it's a plain string (not a hyperlink), return it as a last resort
    if type(itemIDOrLink) == "string" and not itemIDOrLink:find("|") then
        return itemIDOrLink
    end

    return nil
end

local function GetItemIconSafe(itemID)
    if not itemID then return nil end
    local icon
    if C_Item and C_Item.GetItemIconByID then
        icon = C_Item.GetItemIconByID(itemID)
    end
    if not icon and C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, instantIcon = C_Item.GetItemInfoInstant(itemID)
        icon = instantIcon
    end
    if not icon and _G.GetItemIcon then
        icon = _G.GetItemIcon(itemID)
    end
    return icon
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("UPDATE_BINDINGS")
frame:RegisterEvent("BAG_UPDATE")
frame:RegisterEvent("BAG_UPDATE_DELAYED")
frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
frame:RegisterEvent("SKILL_LINES_CHANGED")
frame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
frame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
frame:RegisterEvent("UNIT_SPELLCAST_START")
frame:RegisterEvent("UNIT_SPELLCAST_STOP")
frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
frame:RegisterEvent("UNIT_SPELLCAST_FAILED")
frame:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
if frame.RegisterUnitEvent then
    frame:RegisterUnitEvent("UNIT_AURA", "player")
    frame:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
else
    frame:RegisterEvent("UNIT_AURA")
    frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
end

local function IsSecretValue(val)
    return issecretvalue and issecretvalue(val)
end

local hasReelBinding = false
local updatingReelBindings = false

function FH:UpdateReelBindings()
    if updatingReelBindings or InCombatLockdown() then return end
    local shouldReel = self.db and self.db.castAndReel and self.isChannelingFishing
    if not shouldReel and not hasReelBinding then return end

    updatingReelBindings = true
    if hasReelBinding then
        ClearOverrideBindings(frame)
        hasReelBinding = false
    end
    if shouldReel then
        for _, key in ipairs({ GetBindingKey(self.castFishingBinding) }) do
            SetOverrideBinding(frame, true, key, "INTERACTTARGET")
            hasReelBinding = true
        end
    end
    updatingReelBindings = false
end

function FH:IsForever()
    if WOW_PROJECT_ID then
        if WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
            return true
        end
        if WOW_PROJECT_ID == 18 then
            return true
        end
    end
    if GetBuildInfo then
        local _, _, _, interfaceVersion = GetBuildInfo()
        if type(interfaceVersion) == "number" and interfaceVersion >= 16000 and interfaceVersion < 17000 then
            return true
        end
    end
    return false
end

local validFishingFoods = {
    [6316]  = true, -- Loch Frenzy Delight
    [5476]  = true, -- Fillet of Frenzy
    [4593]  = true, -- Bristle Whisker Catfish
    [4594]  = true, -- Rockscale Cod
    [13930] = true, -- Filet of Redgill
    [8957]  = true, -- Spinefin Halibut
}

local function TooltipDataHasFishing(tooltipData)
    if not tooltipData or type(tooltipData) ~= "table" or not tooltipData.lines then
        return false, false
    end
    local hasReadableText = false
    for _, line in ipairs(tooltipData.lines) do
        if line then
            for _, field in ipairs({ line.leftText, line.rightText }) do
                if type(field) == "string" and not IsSecretValue(field) and field ~= "" then
                    hasReadableText = true
                    if field:lower():find("fishing", 1, true) then
                        return true, true
                    end
                end
            end
        end
    end
    return false, hasReadableText
end

function FH:IsFishingFood(itemID)
    if not itemID then return false end
    if validFishingFoods[itemID] then return true end
    if C_Item and C_Item.GetItemInfoInstant and C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, itemID)
        if ok and classID == 0 and subclassID == 5 then
            local tipOk, tooltipData = pcall(C_TooltipInfo.GetItemByID, itemID)
            if tipOk and tooltipData then
                local hasFishing = TooltipDataHasFishing(tooltipData)
                if hasFishing then return true end
            end
        end
    end
    return false
end

function FH:IsAnyFood(itemID)
    if not itemID then return false end
    if self:IsFishingFood(itemID) then return true end

    local ok, classID, subclassID
    if C_Item and C_Item.GetItemInfoInstant then
        ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, itemID)
    elseif _G.GetItemInfoInstant then
        ok, _, _, _, _, _, classID, subclassID = pcall(_G.GetItemInfoInstant, itemID)
    end
    if not ok or classID ~= 0 or subclassID ~= 5 then
        return false
    end

    if C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local tipOk, tooltipData = pcall(C_TooltipInfo.GetItemByID, itemID)
        if tipOk and type(tooltipData) == "table" and tooltipData.lines then
            for _, line in ipairs(tooltipData.lines) do
                if line then
                    for _, field in ipairs({ line.leftText, line.rightText }) do
                        if type(field) == "string" and not IsSecretValue(field) and field ~= "" then
                            local lower = field:lower()
                            if lower:find("well fed", 1, true)
                                or lower:find("if you spend at least", 1, true)
                                or lower:find("also increases", 1, true)
                                or lower:find("increases your", 1, true)
                                or lower:find("increase your", 1, true)
                                or lower:find("for %d+ min")
                                or lower:find("for %d+ hour")
                            then
                                return true
                            end
                        end
                    end
                end
            end
        end
    end

    return false
end

FH.foodBuffDirty = true

function FH:GetFoodBuffState(forceRefresh)
    if InCombatLockdown and InCombatLockdown() then
        return false, false, nil
    end

    local curFoodID = self.db and self.db.foodID
    local now = GetTime and GetTime() or 0
    if not forceRefresh and not self.foodBuffDirty and self._cachedFoodAt
        and (now - self._cachedFoodAt) < 5.0 and self._cachedFoodID == curFoodID then
        return self._cachedFoodBuff, self._cachedFoodEating, self._cachedFoodExp
    end

    local hasFishingFoodBuff = false
    local isEating = false
    local wellFedExp = nil
    local activeWellFed = forceRefresh and {}

    for i = 1, 40 do
        local auraName, expTime
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, auraData = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not auraData then break end
            if type(auraData.name) == "string" and not IsSecretValue(auraData.name) then
                auraName = auraData.name
            end
            if type(auraData.expirationTime) == "number" and not IsSecretValue(auraData.expirationTime) then
                expTime = auraData.expirationTime
            end
        elseif UnitBuff then
            local ok, name, _, _, _, _, expirationTime = pcall(UnitBuff, "player", i)
            if not ok or not name then break end
            if type(name) == "string" and not IsSecretValue(name) then
                auraName = name
            end
            if type(expirationTime) == "number" and not IsSecretValue(expirationTime) then
                expTime = expirationTime
            end
        else
            break
        end

        if auraName == "Food" or auraName == "Food & Drink" then
            isEating = true
        elseif auraName == "Well Fed" then
            local isFishingWellFed = false
            local hasFishing = false
            local configuredIsFishingFood = self.db and self.db.foodID and self:IsFishingFood(self.db.foodID)

            if C_TooltipInfo then
                local tipOk, tooltipData
                if C_TooltipInfo.GetUnitBuff then
                    tipOk, tooltipData = pcall(C_TooltipInfo.GetUnitBuff, "player", i)
                elseif C_TooltipInfo.GetUnitAura then
                    tipOk, tooltipData = pcall(C_TooltipInfo.GetUnitAura, "player", i, "HELPFUL")
                end
                if tipOk and tooltipData then
                    local hasReadable
                    hasFishing, hasReadable = TooltipDataHasFishing(tooltipData)
                    if hasReadable and configuredIsFishingFood then
                        isFishingWellFed = hasFishing
                    else
                        isFishingWellFed = true
                    end
                else
                    isFishingWellFed = true
                end
            else
                isFishingWellFed = true
            end

            if activeWellFed and expTime and expTime > 0 then
                activeWellFed[expTime] = activeWellFed[expTime] or hasFishing
            end

            if isFishingWellFed then
                hasFishingFoodBuff = true
                wellFedExp = expTime
            end
        end
    end

    self._cachedFoodBuff = hasFishingFoodBuff
    self._cachedFoodEating = isEating
    self._cachedFoodExp = wellFedExp
    self._cachedFoodID = curFoodID
    self._cachedFoodAt = now
    self.foodBuffDirty = false

    return hasFishingFoodBuff, isEating, wellFedExp, activeWellFed
end

local function GetFoodCount(itemID)
    return (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID)) or (GetItemCount and GetItemCount(itemID)) or 0
end

function FH:TrackSelectedFoodUse(itemID)
    if not self.db or self.db.foodID ~= itemID or (InCombatLockdown and InCombatLockdown()) then return end

    self.lastEatingTime = nil
    self.pendingFoodUse = { itemID = itemID, count = GetFoodCount(itemID), time = GetTime() }
end

function FH:CheckFoodBuffTransition(silent)
    if not self:IsForever() or (InCombatLockdown and InCombatLockdown()) then return end

    local _, isEating, _, activeWellFed = self:GetFoodBuffState(true)
    local previousWellFed = self.activeWellFed
    self.activeWellFed = activeWellFed

    local now = GetTime()
    if silent then
        self.lastEatingTime = nil
        self.pendingFoodUse = nil
    elseif isEating then
        self.lastEatingTime = now
    end

    local foodUse = self.pendingFoodUse
    if foodUse and (now - foodUse.time >= 25 or foodUse.itemID ~= self.db.foodID) then
        self.pendingFoodUse = nil
        foodUse = nil
    end

    local shouldAlert = false
    if not silent and previousWellFed and self.lastEatingTime and now - self.lastEatingTime < 25 then
        for expiration, isFishingBuff in pairs(activeWellFed) do
            if previousWellFed[expiration] == nil
                and (isFishingBuff or (foodUse and GetFoodCount(foodUse.itemID) < foodUse.count))
            then
                shouldAlert = true
                break
            end
        end
    end

    if shouldAlert then
        self.lastEatingTime = nil
        self.pendingFoodUse = nil

        print("|cFF00FF00Fishing Helper:|r Food buff applied!")
        if RaidNotice_AddMessage and RaidWarningFrame then
            local color = (ChatTypeInfo and ChatTypeInfo["RAID_WARNING"]) or { r = 1, g = 0.82, b = 0 }
            pcall(RaidNotice_AddMessage, RaidWarningFrame, "Food Buff Applied!", color)
        elseif UIErrorsFrame and UIErrorsFrame.AddMessage then
            UIErrorsFrame:AddMessage("Food Buff Applied!", 0.2, 1.0, 0.2)
        end

        if PlaySound then
            local soundID = (SOUNDKIT and (SOUNDKIT.READY_CHECK or SOUNDKIT.IG_QUEST_LIST_COMPLETE)) or 8960
            pcall(PlaySound, soundID, "Master")
        end
    end

    if not silent and self.UpdateMacro then
        self:UpdateMacro()
    end
end

function FH:OpenKeybindingsMenu()
    if InCombatLockdown and InCombatLockdown() then
        print("|cFFFF0000Fishing Helper:|r Cannot open Keybindings during combat.")
        return
    end
    if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
        Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID)
    elseif SettingsPanel and SettingsPanel.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
        SettingsPanel:OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID)
    elseif KeyBindingFrame_LoadUI then
        KeyBindingFrame_LoadUI()
        ShowUIPanel(KeyBindingFrame)
    elseif KeyBindingFrame then
        ShowUIPanel(KeyBindingFrame)
    end
end

-- Slash command
SLASH_FISHINGHELPER1 = "/fh"
SLASH_FISHINGHELPER2 = "/fishinghelper"
function SlashCmdList.FISHINGHELPER(msg, editbox)
    msg = (msg or ""):match("^%s*(.-)%s*$"):lower()
    if msg == "minimap" or msg == "reset" then
        if FH.db then FH.db.minimapPos = 45 end
        if FH.UI and FH.UI.CreateMinimapButton then
            FH.UI:CreateMinimapButton()
        end
        if FH.UI and FH.UI.UpdateMinimapButton then
            FH.UI:UpdateMinimapButton()
        end
        print("|cFF00FF00FishingHelper|r: Minimap button position reset to default (45°).")
    elseif msg == "wowbind" or msg == "wowkeybind" then
        FH:OpenKeybindingsMenu()
    else
        if FH.UI and FH.UI.frame then
            if FH.UI.frame:IsShown() then
                FH.UI.frame:Hide()
            else
                FH.UI.frame:Show()
            end
        end
    end
end

-- Addon Compartment Callbacks for WoW Forever
function FishingHelper_OnAddonCompartmentClick(addonName, buttonName)
    if FH.UI and FH.UI.frame then
        if FH.UI.frame:IsShown() then
            FH.UI.frame:Hide()
        else
            FH.UI.frame:Show()
        end
    end
end

function FishingHelper_OnAddonCompartmentEnter(addonName, button)
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:AddLine("Fishing Helper")
    GameTooltip:AddLine("Click to toggle UI.", 1, 1, 1)
    GameTooltip:Show()
end

function FishingHelper_OnAddonCompartmentLeave(addonName, button)
    GameTooltip:Hide()
end

local validPoles = {
    [19970] = true, -- Arcanite Fishing Pole
    [25978] = true, -- Seth's Graphite Fishing Pole
    [6367]  = true, -- Big Iron Fishing Pole
    [19022] = true, -- Nat Pagle's Extreme Angler FC-5000
    [4598]  = true, -- Goblin fishing pole
    [6365]  = true, -- Strong Fishing Pole
    [6366]  = true, -- Darkwood Fishing Pole
    [6256]  = true, -- Fishing Pole
    [12225] = true, -- Blump Family Fishing Pole
}

function FH:IsFishingPole(itemID)
    if not itemID then return false end
    if validPoles[itemID] then return true end
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, itemEquipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
        if itemEquipLoc == "INVTYPE_FISHINGPOLE" then return true end
        if classID == 2 and subclassID == 20 then return true end
    end
    if C_Item and C_Item.GetItemInfo then
        local _, _, _, _, _, _, itemSubType, _, itemEquipLoc = C_Item.GetItemInfo(itemID)
        if itemEquipLoc == "INVTYPE_FISHINGPOLE" then return true end
        if itemSubType == "Fishing Pole" or itemSubType == "Fishing Poles" then return true end
    elseif _G.GetItemInfo then
        local _, _, _, _, _, _, itemSubType, _, itemEquipLoc = _G.GetItemInfo(itemID)
        if itemEquipLoc == "INVTYPE_FISHINGPOLE" then return true end
        if itemSubType == "Fishing Pole" or itemSubType == "Fishing Poles" then return true end
    end
    return false
end

local LURE_SKILL_BONUSES = {
    [6533]  = 100, -- Aquadynamic Fish Attractor
    [34861] = 100, -- Sharpened Fish Hook
    [7307]  = 75,  -- Flesh Eating Worm
    [6811]  = 75,  -- Aquadynamic Fish Lens
    [6532]  = 75,  -- Bright Baubles
    [6530]  = 50,  -- Nightcrawlers
    [6529]  = 25,  -- Shiny Bauble
    [6522]  = 25,  -- Shiny Bauble
}

local LURE_NAME_BONUSES = {
    ["aquadynamic fish attractor"] = 100,
    ["sharpened fish hook"]        = 100,
    ["flesh eating worm"]          = 75,
    ["aquadynamic fish lens"]      = 75,
    ["bright baubles"]             = 75,
    ["nightcrawlers"]              = 50,
    ["shiny bauble"]               = 25,
}

local scanTooltip = nil
local function GetScanTooltip()
    if scanTooltip then return scanTooltip end
    scanTooltip = CreateFrame("GameTooltip", "FishingHelperScanTooltip", nil, "GameTooltipTemplate")
    scanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
    return scanTooltip
end

local function GetTooltipLines(kind, arg1, arg2)
    local lines = {}

    if C_TooltipInfo then
        local ok, tooltipData
        if kind == "inventory" and C_TooltipInfo.GetInventoryItem then
            ok, tooltipData = pcall(C_TooltipInfo.GetInventoryItem, "player", arg1)
        elseif kind == "bag" and C_TooltipInfo.GetBagItem then
            ok, tooltipData = pcall(C_TooltipInfo.GetBagItem, arg1, arg2)
        elseif kind == "item" and C_TooltipInfo.GetItemByID then
            ok, tooltipData = pcall(C_TooltipInfo.GetItemByID, arg1)
        end
        if ok and type(tooltipData) == "table" and tooltipData.lines then
            for _, line in ipairs(tooltipData.lines) do
                if line then
                    for _, field in ipairs({ line.leftText, line.rightText }) do
                        if type(field) == "string" and not IsSecretValue(field) and field ~= "" then
                            table.insert(lines, field)
                        end
                    end
                end
            end
            if #lines > 0 then
                return lines
            end
        end
    end

    local tip = GetScanTooltip()
    tip:ClearLines()
    if kind == "inventory" then
        tip:SetInventoryItem("player", arg1)
    elseif kind == "bag" then
        tip:SetBagItem(arg1, arg2)
    elseif kind == "item" then
        tip:SetItemByID(arg1)
    end

    local numLines = tip:NumLines() or 0
    for i = 1, numLines do
        local left = _G["FishingHelperScanTooltipTextLeft" .. i]
        if left and left.GetText then
            local text = left:GetText()
            if type(text) == "string" and not IsSecretValue(text) and text ~= "" then
                table.insert(lines, text)
            end
        end
        local right = _G["FishingHelperScanTooltipTextRight" .. i]
        if right and right.GetText then
            local text = right:GetText()
            if type(text) == "string" and not IsSecretValue(text) and text ~= "" then
                table.insert(lines, text)
            end
        end
    end

    return lines
end

local function MatchFishingBonusInText(lower, mode)
    local val = lower:match("%+(%d+)%s+fishing")
        or lower:match("fishing%s+skill%s*:?%s*%+(%d+)")
        or lower:match("fishing%s*:?%s*%+(%d+)")
        or lower:match("fishing%s+skill%s+by%s+(%d+)")
        or lower:match("fishing%s+by%s+(%d+)")
    if not val and (mode == "lure" or mode == "food") then
        val = lower:match("(%d+)%s+fishing%s+skill")
            or lower:match("(%d+)%s+fishing")
    end
    return tonumber(val)
end

local function ParseFishingBonusFromLines(lines, mode)
    if not lines then return 0 end
    local total = 0

    for _, text in ipairs(lines) do
        local lower = text:lower()
        local skip = false

        if lower == "" or lower:find("requires", 1, true) or lower:find("need ", 1, true) then
            skip = true
        elseif mode == "gear" then
            if lower:match("^use:") then
                skip = true
            elseif lower:find("%(%d+%s*min%)") or lower:find("%(%d+%s*sec%)") or lower:find("%(%d+%s*hour%)") then
                skip = true
            end
        end

        if not skip and lower:find("fishing", 1, true) then
            local num = MatchFishingBonusInText(lower, mode)
            if num and num > 0 then
                if mode == "gear" then
                    total = total + num
                else
                    return num
                end
            end
        end
    end

    return total
end

local function FindItemInBags(itemID)
    if not itemID then return nil, nil end
    local numBags = (NUM_BAG_SLOTS or 4) + (NUM_REAGENTBAG_SLOTS or 0)
    for bag = 0, numBags do
        local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag))
            or (_G.GetContainerNumSlots and _G.GetContainerNumSlots(bag))
            or 0
        for slot = 1, numSlots do
            local id = (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot))
                or (_G.GetContainerItemID and _G.GetContainerItemID(bag, slot))
            if id == itemID then
                return bag, slot
            end
        end
    end
    return nil, nil
end

local function GetItemOrBagTooltipLines(itemID)
    if not itemID then return {} end
    local bag, slot = FindItemInBags(itemID)
    if bag and slot then
        return GetTooltipLines("bag", bag, slot)
    end
    return GetTooltipLines("item", itemID)
end

local function GetGearSlotBonus(slotID, itemID)
    if not itemID then return 0 end
    local equippedID = GetInventoryItemID("player", slotID)
    if equippedID == itemID then
        return ParseFishingBonusFromLines(GetTooltipLines("inventory", slotID), "gear")
    end
    local bag, slot = FindItemInBags(itemID)
    if bag and slot then
        return ParseFishingBonusFromLines(GetTooltipLines("bag", bag, slot), "gear")
    end
    return ParseFishingBonusFromLines(GetTooltipLines("item", itemID), "gear")
end

local function GetEquippedSlotBonus(slotID)
    local equippedID = GetInventoryItemID("player", slotID)
    if not equippedID then return 0 end
    return ParseFishingBonusFromLines(GetTooltipLines("inventory", slotID), "gear")
end

local function HasActiveMainHandLure()
    local equippedMainHand = GetInventoryItemID("player", 16)
    local hasPoleEquipped = equippedMainHand ~= nil and (
        FH:IsFishingPole(equippedMainHand)
        or (FH.db and FH.db.outfit and FH.db.outfit[16] and equippedMainHand == FH.db.outfit[16])
    )
    if not hasPoleEquipped then
        return false
    end

    if C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local mh = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND or 16)
        if mh and (mh.remainingTimeMs == nil or mh.remainingTimeMs > 0) then
            return true
        end
    elseif GetWeaponEnchantInfo then
        local hasMainHandEnchant = GetWeaponEnchantInfo()
        if hasMainHandEnchant then
            return true
        end
    end
    return false
end

local function GetActiveMainHandLureBonus(apiMod, currentGearMod, currentFoodMod)
    if not HasActiveMainHandLure() then
        return 0
    end

    local lines = GetTooltipLines("inventory", INVSLOT_MAINHAND or 16)
    for _, text in ipairs(lines) do
        local lower = text:lower()
        local isTempEnchant = lower:find("%(%d+%s*min%)")
            or lower:find("%(%d+%s*sec%)")
            or lower:find("%(%d+%s*hour%)")
        if isTempEnchant then
            if lower:find("fishing", 1, true) then
                local num = MatchFishingBonusInText(lower, "lure")
                if num and num > 0 then
                    return num
                end
            end
            for lureName, bonus in pairs(LURE_NAME_BONUSES) do
                if lower:find(lureName, 1, true) then
                    return bonus
                end
            end
        end
    end

    if FH.db and FH.db.lureID then
        local configuredBonus = LURE_SKILL_BONUSES[FH.db.lureID]
            or ParseFishingBonusFromLines(GetItemOrBagTooltipLines(FH.db.lureID), "lure")
            or 0
        if configuredBonus > 0 and (apiMod or 0) > 0 then
            if (apiMod or 0) >= configuredBonus or ((apiMod or 0) - (currentFoodMod or 0)) >= configuredBonus then
                return configuredBonus
            end
        end
    end

    return math.max(0, (apiMod or 0) - (currentGearMod or 0) - (currentFoodMod or 0))
end

function FH:GetActiveFoodBonus()
    if not self:IsForever() then
        return 0
    end

    local hasBuff = self:GetFoodBuffState()
    if not hasBuff then
        return 0
    end

    for i = 1, 40 do
        local auraName
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, auraData = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not auraData then break end
            if type(auraData.name) == "string" and not IsSecretValue(auraData.name) then
                auraName = auraData.name
            end
        elseif UnitBuff then
            local ok, name = pcall(UnitBuff, "player", i)
            if not ok or not name then break end
            if type(name) == "string" and not IsSecretValue(name) then
                auraName = name
            end
        else
            break
        end

        if auraName == "Well Fed" then
            local lines = {}
            if C_TooltipInfo then
                local tipOk, tooltipData
                if C_TooltipInfo.GetUnitBuff then
                    tipOk, tooltipData = pcall(C_TooltipInfo.GetUnitBuff, "player", i)
                elseif C_TooltipInfo.GetUnitAura then
                    tipOk, tooltipData = pcall(C_TooltipInfo.GetUnitAura, "player", i, "HELPFUL")
                end
                if tipOk and type(tooltipData) == "table" and tooltipData.lines then
                    for _, line in ipairs(tooltipData.lines) do
                        if line then
                            for _, field in ipairs({ line.leftText, line.rightText }) do
                                if type(field) == "string" and not IsSecretValue(field) and field ~= "" then
                                    table.insert(lines, field)
                                end
                            end
                        end
                    end
                end
            end

            if #lines == 0 then
                local tip = GetScanTooltip()
                tip:ClearLines()
                if tip.SetUnitBuff then
                    pcall(tip.SetUnitBuff, tip, "player", i)
                elseif tip.SetUnitAura then
                    pcall(tip.SetUnitAura, tip, "player", i, "HELPFUL")
                end
                local numLines = tip:NumLines() or 0
                for lineIdx = 1, numLines do
                    local left = _G["FishingHelperScanTooltipTextLeft" .. lineIdx]
                    if left and left.GetText then
                        local text = left:GetText()
                        if type(text) == "string" and not IsSecretValue(text) and text ~= "" then
                            table.insert(lines, text)
                        end
                    end
                end
            end

            local bonus = ParseFishingBonusFromLines(lines, "food")
            if bonus and bonus > 0 then
                return bonus
            end
        end
    end

    if self.db and self.db.foodID then
        local fallbackBonus = ParseFishingBonusFromLines(GetItemOrBagTooltipLines(self.db.foodID), "food")
        if fallbackBonus and fallbackBonus > 0 then
            return fallbackBonus
        end
    end

    return 0
end

function FH:GetFishingSkill()
    local foundBase, foundMod, foundMax

    -- Method 1: GetProfessions / GetProfessionInfo (Modern / Classic Forever)
    if GetProfessions and GetProfessionInfo then
        local ok, p1, p2, archaeology, fishing, cooking, firstAid = pcall(GetProfessions)
        if ok then
            local indexes = { fishing, p1, p2, cooking, firstAid, archaeology }
            for _, idx in pairs(indexes) do
                if type(idx) == "number" then
                    local cOK, name, _, rank, maxRank, _, _, _, modifier = pcall(GetProfessionInfo, idx)
                    if cOK and name and (name == "Fishing" or name:lower():find("fish")) then
                        foundBase = tonumber(rank) or 0
                        foundMod = tonumber(modifier) or 0
                        foundMax = tonumber(maxRank) or 0
                        if foundMod ~= 0 then
                            return foundBase + foundMod, foundBase, foundMod, foundMax
                        end
                        break
                    end
                end
            end
        end
    end

    -- Method 2: GetSkillLineInfo (Classic Era / TBC, or modifier fallback)
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank, _, modifier, maxRank = GetSkillLineInfo(i)
            if not header and name and (name == "Fishing" or name:lower():find("fish")) then
                local base = tonumber(rank) or 0
                local mod = tonumber(modifier) or 0
                local maxR = tonumber(maxRank) or 0
                if foundBase then
                    if mod ~= 0 then
                        return foundBase + mod, foundBase, mod, foundMax
                    end
                else
                    return base + mod, base, mod, maxR
                end
            end
        end
    end

    if foundBase then
        return foundBase + foundMod, foundBase, foundMod, foundMax
    end

    return 0, 0, 0, 0
end

function FH:GetPotentialFishingSkill()
    local total, base, mod, maxRank = self:GetFishingSkill()
    local missingItems = {}

    local currentGearMod = 0
    local potentialGearMod = 0
    local equipPole = (not self.db) or (self.db.equipFishingPole ~= false)
    local slots = {
        { 16, "Pole" },
        { 1,  "Hat" },
        { 10, "Gloves" },
        { 8,  "Boots" },
    }
    for _, entry in ipairs(slots) do
        local slotID, category = entry[1], entry[2]
        local eqBonus = GetEquippedSlotBonus(slotID)
        currentGearMod = currentGearMod + eqBonus

        local configuredID = self.db and self.db.outfit and self.db.outfit[slotID]
        if configuredID and (slotID ~= 16 or equipPole) then
            local cfgBonus = GetGearSlotBonus(slotID, configuredID)
            potentialGearMod = potentialGearMod + cfgBonus
            local equippedID = GetInventoryItemID("player", slotID)
            local delta = cfgBonus - eqBonus
            if equippedID ~= configuredID and delta > 0 then
                table.insert(missingItems, {
                    category = category,
                    name = GetItemNameOrID(configuredID) or category,
                    bonus = delta,
                    itemID = configuredID,
                })
            end
        else
            potentialGearMod = potentialGearMod + eqBonus
        end
    end

    local isForever = self:IsForever()
    local currentFoodMod = self:GetActiveFoodBonus()
    local foodID = isForever and self.db and self.db.foodID or nil
    local foodName = foodID and (GetItemNameOrID(foodID) or "Food") or nil
    local configuredFoodBonus = foodID and ParseFishingBonusFromLines(GetItemOrBagTooltipLines(foodID), "food") or 0
    local potentialFoodMod = math.max(currentFoodMod, configuredFoodBonus)
    if potentialFoodMod > currentFoodMod and foodID then
        table.insert(missingItems, {
            category = "Food",
            name = foodName,
            bonus = potentialFoodMod - currentFoodMod,
            itemID = foodID,
        })
    end

    local currentLureMod = GetActiveMainHandLureBonus(mod, currentGearMod, currentFoodMod)
    local lureID = self.db and self.db.lureID or nil
    local lureName = lureID and (GetItemNameOrID(lureID) or "Lure") or nil
    local configuredLureBonus = 0
    if lureID then
        configuredLureBonus = LURE_SKILL_BONUSES[lureID]
            or ParseFishingBonusFromLines(GetItemOrBagTooltipLines(lureID), "lure")
            or 0
    end
    local potentialLureMod = math.max(currentLureMod, configuredLureBonus)
    if potentialLureMod > currentLureMod and lureID then
        table.insert(missingItems, {
            category = "Lure",
            name = lureName,
            bonus = potentialLureMod - currentLureMod,
            itemID = lureID,
        })
    end

    local accountedCurrentMod = currentGearMod + currentFoodMod + currentLureMod
    local otherMod = math.max(0, mod - accountedCurrentMod)
    local effectiveCurrentMod = accountedCurrentMod + otherMod
    local effectiveCurrentTotal = base + effectiveCurrentMod

    local gearDelta = math.max(0, potentialGearMod - currentGearMod)
    local foodDelta = math.max(0, potentialFoodMod - currentFoodMod)
    local lureDelta = math.max(0, potentialLureMod - currentLureMod)
    local missingDelta = gearDelta + foodDelta + lureDelta

    return {
        base = base,
        maxRank = maxRank,
        currentMod = effectiveCurrentMod,
        currentTotal = effectiveCurrentTotal,
        potentialMod = effectiveCurrentMod + missingDelta,
        potentialTotal = effectiveCurrentTotal + missingDelta,
        missingDelta = missingDelta,
        missingItems = missingItems,
        currentGearMod = currentGearMod,
        potentialGearMod = potentialGearMod,
        currentFoodMod = currentFoodMod,
        potentialFoodMod = potentialFoodMod,
        currentLureMod = currentLureMod,
        potentialLureMod = potentialLureMod,
        otherMod = otherMod,
        showFood = isForever or currentFoodMod > 0 or potentialFoodMod > 0,
        lureName = lureName,
        foodName = foodName,
    }
end

function FH:Initialize()
    if not FishingHelperDB then
        FishingHelperDB = CopyTable(defaultDB)
    end
    -- Ensure all keys exist
    for k, v in pairs(defaultDB) do
        if FishingHelperDB[k] == nil then
            FishingHelperDB[k] = type(v) == "table" and CopyTable(v) or v
        end
    end
    self.db = FishingHelperDB

    self.updateTimer = 0
    frame:SetScript("OnUpdate", function(self, elapsed)
        FH.updateTimer = FH.updateTimer + elapsed
        if FH.updateTimer > 0.5 then
            FH.updateTimer = 0
            if FH.UpdateMacro then
                FH:UpdateMacro()
            end
            local isFishing = FH:IsWearingFishingGear()
            if isFishing ~= FH.lastIsFishing then
                FH.lastIsFishing = isFishing
                if FH.UpdateStopMacro then
                    FH:UpdateStopMacro()
                end
            elseif isFishing and FH.UI and FH.UI.stopButton then
                local currentMacro = FH.UI.stopButton:GetAttribute("macrotext")
                if not currentMacro or currentMacro == "" then
                    if FH.UpdateStopMacro then
                        FH:UpdateStopMacro()
                    end
                end
            end
            if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
                local hasLure = HasActiveMainHandLure()
                if hasLure ~= FH.lastHadMainHandLure then
                    FH.lastHadMainHandLure = hasLure
                    FH.UI:UpdateSkillDisplay()
                end
            end
        end
    end)

    self.volumeSaved = false
    self.autoLootSaved = false

    print("|cFF00FF00Fishing Helper|r loaded! Type /fh to toggle the frame.")
end

function FH:EnhanceVolume()
    if self.volumeSaved then return end
    self.oldMasterVolume = GetCVar("Sound_MasterVolume")
    self.oldSFXVolume = GetCVar("Sound_SFXVolume")

    SetCVar("Sound_MasterVolume", "1.0")
    SetCVar("Sound_SFXVolume", "1.0")
    self.volumeSaved = true
end

function FH:RestoreVolume()
    if not self.volumeSaved then return end
    SetCVar("Sound_MasterVolume", self.oldMasterVolume or "1.0")
    SetCVar("Sound_SFXVolume", self.oldSFXVolume or "1.0")
    self.volumeSaved = false
end

function FH:EnableAutoLoot()
    if self.autoLootSaved then return end
    self.oldAutoLoot = GetCVar("autoLootDefault")
    if self.oldAutoLoot ~= "1" then
        SetCVar("autoLootDefault", "1")
        self.autoLootSaved = true
    end
end

function FH:RestoreAutoLoot()
    if not self.autoLootSaved then return end
    SetCVar("autoLootDefault", self.oldAutoLoot or "0")
    self.autoLootSaved = false
end

function FH:IsWearingFishingGear()
    if not self.db or not self.db.outfit then return false end
    local equipPole = (self.db.equipFishingPole ~= false)
    for slot, itemID in pairs(self.db.outfit) do
        local slotNum = tonumber(slot)
        if slotNum and itemID and (slotNum ~= 16 or equipPole) then
            local currentID = GetInventoryItemID("player", slotNum)
            if currentID and currentID == itemID then
                return true
            end
        end
    end
    return false
end

function FH:TrackNormalGear()
    if InCombatLockdown() or not self.db or not self.db.outfit then return end
    if self:IsWearingFishingGear() then return end

    local equipPole = (self.db.equipFishingPole ~= false)
    self.db.savedGear = self.db.savedGear or {}

    -- Track current gear for all configured outfit slots
    for slot, itemID in pairs(self.db.outfit) do
        local slotNum = tonumber(slot)
        if slotNum and itemID and (slotNum ~= 16 or equipPole) then
            local currentID = GetInventoryItemID("player", slotNum)
            if currentID and currentID ~= itemID then
                local link = GetInventoryItemLink("player", slotNum)
                self.db.savedGear[slotNum] = link or currentID
            elseif not currentID then
                -- Player has nothing equipped in this slot
                self.db.savedGear[slotNum] = nil
            end
        end
    end

    -- Also track off-hand (slot 17) if main-hand (slot 16) is a fishing slot
    if equipPole and self.db.outfit[16] then
        local currentMH = GetInventoryItemID("player", 16)
        if currentMH and currentMH ~= self.db.outfit[16] then
            local offhandID = GetInventoryItemID("player", 17)
            if offhandID then
                local offhandLink = GetInventoryItemLink("player", 17)
                self.db.savedGear[17] = offhandLink or offhandID
            else
                self.db.savedGear[17] = nil
            end
        end
    end
end

function FH:SaveCurrentGear()
    if InCombatLockdown() or not self.db or not self.db.outfit then return end

    local equipPole = (self.db.equipFishingPole ~= false)
    self.db.savedGear = self.db.savedGear or {}
    for slot, itemID in pairs(self.db.outfit) do
        local slotNum = tonumber(slot)
        if slotNum and itemID and (slotNum ~= 16 or equipPole) then
            local currentID = GetInventoryItemID("player", slotNum)
            if currentID and currentID ~= itemID then
                local link = GetInventoryItemLink("player", slotNum)
                self.db.savedGear[slotNum] = link or currentID
            end
        end
    end

    if equipPole and self.db.outfit[16] then
        local currentMH = GetInventoryItemID("player", 16)
        if currentMH and currentMH ~= self.db.outfit[16] then
            local offhandID = GetInventoryItemID("player", 17)
            if offhandID then
                local offhandLink = GetInventoryItemLink("player", 17)
                self.db.savedGear[17] = offhandLink or offhandID
            else
                self.db.savedGear[17] = nil
            end
        end
    end

    self:UpdateStopMacro()
    self:UpdateMacro()
end

function FH:UpdateStopMacro()
    if InCombatLockdown() or not self.UI or not self.UI.stopButton then return end

    local isFishing = self:IsWearingFishingGear()
    local equipPole = (self.db and self.db.equipFishingPole ~= false)
    local lines = {}

    if isFishing and self.db and self.db.savedGear then
        local sortedSlots = {}
        for slot, item in pairs(self.db.savedGear) do
            local slotNum = tonumber(slot)
            if slotNum and item and (equipPole or (slotNum ~= 16 and slotNum ~= 17)) then
                table.insert(sortedSlots, slotNum)
            end
        end
        table.sort(sortedSlots)

        for _, slot in ipairs(sortedSlots) do
            local item = self.db.savedGear[slot]
            if item then
                local name = GetItemNameOrID(item)
                if name then
                    table.insert(lines, "/equipslot " .. slot .. " " .. name)
                end
            end
        end
    end

    local macrotext = #lines > 0 and table.concat(lines, "\n") or ""
    if self.currentStopMacroText == macrotext then
        return
    end

    self.UI.stopButton:SetAttribute("type", "macro")
    self.UI.stopButton:SetAttribute("type*", "macro")
    self.UI.stopButton:SetAttribute("macrotext", macrotext)
    self.UI.stopButton:SetAttribute("macrotext*", macrotext)
    self.currentStopMacroText = macrotext
end

function FH:UpdateMacro()
    if InCombatLockdown() then return end
    if not self.UI or not self.UI.mainButton then return end

    local equipPole = (self.db.equipFishingPole ~= false)
    local needEquip = false
    local itemsToEquip = {}
    local anyOutfitConfigured = false
    local tooltipItem = nil

    -- Check outfit
    for slot, itemID in pairs(self.db.outfit) do
        local slotNum = tonumber(slot)
        if itemID and slotNum and (slotNum ~= 16 or equipPole) then
            anyOutfitConfigured = true
            local equippedID = GetInventoryItemID("player", slotNum)
            if equippedID ~= itemID then
                needEquip = true
                local name = GetItemNameOrID(itemID)
                if name then
                    table.insert(itemsToEquip, "/equipslot " .. slotNum .. " " .. name)
                    if not tooltipItem then tooltipItem = name end
                end
            end
        end
    end

    local function ApplyMacro(macroStr, icon, tooltip)
        if self.currentMacroText == macroStr and self.currentMacroIcon == icon and self.currentMacroTooltip == tooltip then
            return
        end
        self.UI.mainButton:SetAttribute("type", "macro")
        self.UI.mainButton:SetAttribute("type*", "macro")
        self.UI.mainButton:SetAttribute("macrotext", macroStr)
        self.UI.mainButton:SetAttribute("macrotext*", macroStr)
        if self.UI.mainButton.icon then
            self.UI.mainButton.icon:SetTexture(icon)
        elseif self.UI.mainButton.SetItemButtonTexture then
            self.UI.mainButton:SetItemButtonTexture(icon)
        end

        local idx = GetMacroIndexByName("FishHelper")
        if idx > 0 then
            local mText = macroStr
            if tooltip then
                mText = "#showtooltip " .. tooltip .. "\n" .. macroStr
            else
                mText = "#showtooltip\n" .. macroStr
            end
            local _, _, body = GetMacroInfo(idx)
            if body ~= mText then
                EditMacro(idx, "FishHelper", "INV_Misc_QuestionMark", mText)
            end
        end
        self.currentMacroText = macroStr
        self.currentMacroIcon = icon
        self.currentMacroTooltip = tooltip
    end

    if needEquip then
        -- Add the script call to save gear right before we equip
        table.insert(itemsToEquip, 1, "/run FishingHelper:SaveCurrentGear()")
        local macroStr = table.concat(itemsToEquip, "\n")
        ApplyMacro(macroStr, "Interface\\Icons\\INV_Chest_Cloth_17", tooltipItem)
        return
    end

    local equippedMainHand = GetInventoryItemID("player", 16)
    local hasPoleEquipped = equippedMainHand ~= nil and (
        self:IsFishingPole(equippedMainHand)
        or (equipPole and self.db.outfit[16] and equippedMainHand == self.db.outfit[16])
    )

    -- We are equipped, so we enable auto loot.
    if anyOutfitConfigured or hasPoleEquipped then
        self:EnableAutoLoot()
    end

    -- Outfit is equipped. Check Fishing Food (WoW Forever only, before Lure).
    if self:IsForever() and self.db.foodID and hasPoleEquipped then
        local foodID = self.db.foodID
        local hasBuff, isEating = self:GetFoodBuffState()
        if not hasBuff then
            local foodName = GetItemNameOrID(foodID)
            local foodIcon = GetItemIconSafe(foodID) or "Interface\\Icons\\INV_Misc_Food_15"

            if isEating then
                local macroStr = '/run UIErrorsFrame:AddMessage("Fishing Helper: Eating food, waiting for buff...", 1, 0.82, 0)'
                ApplyMacro(macroStr, foodIcon, foodName)
                return
            else
                local foodCount = GetFoodCount(foodID)
                if foodName and foodCount > 0 then
                    ApplyMacro("/run FishingHelper:TrackSelectedFoodUse(" .. foodID .. ")\n/use " .. foodName, foodIcon, foodName)
                    return
                end
            end
        end
    end

    -- Check Lure.
    local lureID = self.db.lureID
    local recentlySucceeded = self.lastLureSuccess and (GetTime() - self.lastLureSuccess < 2.0)
    if lureID and hasPoleEquipped and not self.isApplyingLure and not recentlySucceeded then
        local name = GetItemNameOrID(lureID)
        local itemCount = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(lureID) or (GetItemCount and GetItemCount(lureID)) or 0
        if name and itemCount > 0 then
            local hasMainHandEnchant, mainHandExpiration
            if C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
                local mh = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND or 16)
                if mh then
                    hasMainHandEnchant = true
                    mainHandExpiration = mh.remainingTimeMs
                end
            elseif GetWeaponEnchantInfo then
                hasMainHandEnchant, mainHandExpiration = GetWeaponEnchantInfo()
            end

            local replaceSec = tonumber(self.db.lureReplaceSeconds)
            if replaceSec == nil then replaceSec = 20 end
            replaceSec = math.max(0, replaceSec)

            local needsLure = not hasMainHandEnchant
            if not needsLure and replaceSec > 0 and mainHandExpiration and mainHandExpiration <= (replaceSec * 1000) then
                needsLure = true
            end

            if needsLure then
                local macroStr = "/use " .. name .. "\n/use 16"
                local lureIcon = GetItemIconSafe(lureID) or "Interface\\Icons\\INV_Misc_QuestionMark"
                ApplyMacro(macroStr, lureIcon, name)
                return
            end
        end
    end

    -- Ready to fish
    local fishSpellName, icon = GetSpellDetails(7620)
    fishSpellName = fishSpellName or "Fishing"
    if not icon then icon = "Interface\\Icons\\Trade_Fishing" end
    ApplyMacro("/cast " .. fishSpellName, icon, fishSpellName)
end

local function ExtractItemID(val)
    if type(val) == "number" then return val end
    if type(val) == "string" then
        return tonumber(val:match("item:(%d+)")) or tonumber(val)
    end
    return nil
end

local function IsTrackedFishingItem(itemID)
    if type(itemID) ~= "number" or not FH.db then return false end
    if ExtractItemID(FH.db.lureID) == itemID or ExtractItemID(FH.db.foodID) == itemID then
        return true
    end
    if type(FH.db.outfit) == "table" then
        for _, v in pairs(FH.db.outfit) do
            if ExtractItemID(v) == itemID then return true end
        end
    end
    if type(FH.db.savedGear) == "table" then
        for _, v in pairs(FH.db.savedGear) do
            if ExtractItemID(v) == itemID then return true end
        end
    end
    return false
end

local skillUpdatePending = false
local function ScheduleSkillDisplayUpdate(delay)
    if not (FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay) then
        return
    end
    if skillUpdatePending then return end
    if C_Timer and C_Timer.After then
        skillUpdatePending = true
        C_Timer.After(delay or 0.3, function()
            skillUpdatePending = false
            if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
                FH.UI:UpdateSkillDisplay()
            end
        end)
    end
end

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local loadedAddon = ...
        if loadedAddon == addonName then
            FH:Initialize()
            if FH.UI and FH.UI.Initialize then
                FH.UI:Initialize()
            end
            self:UnregisterEvent("ADDON_LOADED")
            FH:TrackNormalGear()
            FH:UpdateMacro()
            FH:UpdateStopMacro()

            -- Hook Stop Button Click for AutoLoot and Volume Restore
            if FH.UI and FH.UI.stopButton then
                FH.UI.stopButton:HookScript("OnClick", function()
                    FH:RestoreAutoLoot()
                    FH:RestoreVolume()
                end)
            end
        end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        local name, _, _, _, _, _, _, spellID = UnitChannelInfo("player")
        if not IsSecretValue(name) and not IsSecretValue(spellID) then
            FH.isChannelingFishing = IsFishingSpellCast("player", name, spellID)
        end
        FH:UpdateReelBindings()
        FH.foodBuffDirty = true
        if FH.UI and FH.UI.CreateMinimapButton then
            FH.UI:CreateMinimapButton()
        end
        if FH.UI and FH.UI.UpdateMinimapButton then
            FH.UI:UpdateMinimapButton()
        end
        FH:TrackNormalGear()
        if FH.CheckFoodBuffTransition then FH:CheckFoodBuffTransition(true) end
        if FH.UpdateMacro then FH:UpdateMacro() end
        if FH.UpdateStopMacro then FH:UpdateStopMacro() end
        if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
            FH.UI:UpdateSkillDisplay()
            ScheduleSkillDisplayUpdate(0.3)
        end
        if event == "PLAYER_LOGIN" then
            self:UnregisterEvent("PLAYER_LOGIN")
        end
    elseif event == "UPDATE_BINDINGS" then
        FH:UpdateReelBindings()
    elseif event == "SKILL_LINES_CHANGED" then
        if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
            FH.UI:UpdateSkillDisplay()
            ScheduleSkillDisplayUpdate(0.3)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        FH:UpdateReelBindings()
        FH.foodBuffDirty = true
        FH:TrackNormalGear()
        FH:CheckFoodBuffTransition(true)
        if FH.UpdateMacro then FH:UpdateMacro() end
        if FH.UpdateStopMacro then FH:UpdateStopMacro() end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        local slotID = ...
        if slotID == 16 then
            local currentItemID = GetInventoryItemID("player", 16)
            local equipPole = (FH.db and FH.db.equipFishingPole ~= false)
            local isConfiguredPole = equipPole and FH.db and FH.db.outfit and FH.db.outfit[16] and currentItemID == FH.db.outfit[16]
            if not (FH:IsFishingPole(currentItemID) or isConfiguredPole) then
                FH:RestoreAutoLoot()
            end
        end

        FH:TrackNormalGear()

        if FH.UpdateMacro then
            FH:UpdateMacro()
            FH:UpdateStopMacro()
        end
        if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
            FH.UI:UpdateSkillDisplay()
            ScheduleSkillDisplayUpdate(0.3)
        end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        local itemID = ...
        if not IsTrackedFishingItem(itemID) then return end
        if FH.UpdateMacro then FH:UpdateMacro() end
        if FH.UpdateStopMacro then FH:UpdateStopMacro() end
        if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() then
            if FH.UI.UpdateAllIcons then FH.UI:UpdateAllIcons() end
            if FH.UI.UpdateSkillDisplay then
                FH.UI:UpdateSkillDisplay()
                ScheduleSkillDisplayUpdate(0.3)
            end
        end
    elseif event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() then
            if FH.UI.UpdateLureCount then
                FH.UI:UpdateLureCount()
            end
            if FH.UI.UpdateFoodCount then
                FH.UI:UpdateFoodCount()
            end
            if event == "BAG_UPDATE_DELAYED" and FH.UI.UpdateSkillDisplay then
                FH.UI:UpdateSkillDisplay()
            end
        end
    elseif event == "UNIT_AURA" then
        local unitTarget = ...
        if unitTarget == "player" then
            FH.foodBuffDirty = true
            if FH.CheckFoodBuffTransition then
                FH:CheckFoodBuffTransition(false)
            end
            if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
                FH.UI:UpdateSkillDisplay()
            end
        end
    elseif event == "UNIT_INVENTORY_CHANGED" then
        local unitTarget = ...
        if unitTarget == "player" and FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
            FH.UI:UpdateSkillDisplay()
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
        local unitTarget = ...
        if unitTarget == "player" and IsFishingSpellCast(unitTarget, select(2, ...)) then
            FH.isChannelingFishing = true
            FH:UpdateReelBindings()
            FH:EnhanceVolume()
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local unitTarget = ...
        if unitTarget == "player" and (FH.isChannelingFishing or IsFishingSpellCast(unitTarget, select(2, ...))) then
            FH.isChannelingFishing = false
            FH:UpdateReelBindings()
            C_Timer.After(1, function()
                if not FH.isChannelingFishing then
                    FH:RestoreVolume()
                end
            end)
        end
    elseif event == "UNIT_SPELLCAST_START" then
        local unitTarget = ...
        if unitTarget == "player" and IsLureSpellCast(unitTarget, select(2, ...)) then
            FH.isApplyingLure = true
            FH.lastLureSuccess = nil
            FH:UpdateMacro()
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unitTarget = ...
        if unitTarget == "player" and IsLureSpellCast(unitTarget, select(2, ...)) then
            FH.lastLureSuccess = GetTime()
            if FH.UI and FH.UI.frame and FH.UI.frame:IsShown() and FH.UI.UpdateSkillDisplay then
                FH.UI:UpdateSkillDisplay()
                ScheduleSkillDisplayUpdate(0.5)
            end
        end
    elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
        local unitTarget = ...
        if unitTarget == "player" and IsLureSpellCast(unitTarget, select(2, ...)) then
            FH.lastLureSuccess = nil
        end
    elseif event == "UNIT_SPELLCAST_STOP" then
        local unitTarget = ...
        if unitTarget == "player" then
            FH.isApplyingLure = false
            FH:UpdateMacro()
        end
    end
end)
