local addonName, addonTable = ...
local FH = addonTable[1]
FH.UI = FH.UI or {}

local function SetButtonTexture(btn, texture)
    if btn.SetItemButtonTexture then
        btn:SetItemButtonTexture(texture)
    elseif _G.SetItemButtonTexture then
        _G.SetItemButtonTexture(btn, texture)
    end
    local texObj = btn.icon or _G[btn:GetName() .. "IconTexture"]
    if texObj and texObj.SetTexture then
        texObj:SetTexture(texture)
    end
end

local function ClearButtonTexture(btn)
    if btn.SetItemButtonTexture then
        btn:SetItemButtonTexture(nil)
    elseif _G.SetItemButtonTexture then
        _G.SetItemButtonTexture(btn, nil)
    end
    local texObj = btn.icon or _G[btn:GetName() .. "IconTexture"]
    if texObj and texObj.SetTexture then
        texObj:SetTexture(nil)
    end
end

local function GetItemEquipLoc(itemID)
    if not itemID then return nil end
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, loc = C_Item.GetItemInfoInstant(itemID)
        if loc then return loc end
    end
    if C_Item and C_Item.GetItemInfo then
        local _, _, _, _, _, _, _, _, loc = C_Item.GetItemInfo(itemID)
        if loc then return loc end
    end
    return nil
end

local validLures = {
    [6533]   = true, -- Aquadynamic Fish Attractor
    [34861]  = true, -- Sharpened Fish Hook
    [7307]   = true, -- Flesh Eating Worm
    [6811]   = true, -- Aquadynamic Fish Lens
    [6532]   = true, -- Bright Baubles
    [6530]   = true, -- Nightcrawlers
    [6529]   = true, -- Shiny Bauble
    [6522]   = true, -- Shiny Bauble
    [268880] = true, -- "Secret" Bait (WoW Forever)
}

local function IsFishingLure(itemID)
    if not itemID then return false end
    return validLures[itemID] or false
end

local function CreateItemSlot(parent, name, size, labelText, dbKey, slotID)
    local btn = CreateFrame("Button", name, parent)
    btn:SetSize(size, size)

    -- Background / Icon texture
    btn.icon = btn:CreateTexture(name .. "IconTexture", "BACKGROUND")
    btn.icon:SetAllPoints()

    -- Standard item slot border textures
    local normalTex = btn:CreateTexture(nil, "BORDER")
    normalTex:SetAllPoints()
    normalTex:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    btn:SetNormalTexture(normalTex)

    local pushedTex = btn:CreateTexture(nil, "ARTWORK")
    pushedTex:SetAllPoints()
    pushedTex:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    btn:SetPushedTexture(pushedTex)

    local highlightTex = btn:CreateTexture(nil, "HIGHLIGHT")
    highlightTex:SetAllPoints()
    highlightTex:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlightTex:SetBlendMode("ADD")
    btn:SetHighlightTexture(highlightTex)

    -- Label
    btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.label:SetPoint("BOTTOM", btn, "TOP", 0, 2)
    btn.label:SetText(labelText)

    -- Function to update icon
    btn.UpdateIcon = function(self)
        local currentID
        if slotID then
            currentID = FH.db.outfit[slotID]
        else
            currentID = FH.db[dbKey]
        end

        if currentID then
            local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(currentID)
            if not icon and C_Item and C_Item.GetItemInfoInstant then
                local _, _, _, _, instantIcon = C_Item.GetItemInfoInstant(currentID)
                icon = instantIcon
            end
            if not icon and _G.GetItemIcon then
                icon = _G.GetItemIcon(currentID)
            end
            SetButtonTexture(self, icon)
        else
            ClearButtonTexture(self)
        end
    end

    -- Handle Clicks / Drops
    btn:SetScript("OnReceiveDrag", function(self)
        local infoType, itemID, itemLink = GetCursorInfo()
        if infoType == "item" then
            if type(itemID) ~= "number" then
                if itemLink and C_Item and C_Item.GetItemInfoInstant then
                    itemID = C_Item.GetItemInfoInstant(itemLink)
                elseif tonumber(itemID) then
                    itemID = tonumber(itemID)
                end
            end
            if slotID then
                FH.db.outfit[slotID] = itemID
                if FH.TrackNormalGear then FH:TrackNormalGear() end
            else
                FH.db[dbKey] = itemID
            end
            ClearCursor()
            self:UpdateIcon()
            if FH.UpdateMacro then FH:UpdateMacro() end
            if FH.UpdateStopMacro then FH:UpdateStopMacro() end
            if FH.UI and FH.UI.UpdateLureCount then FH.UI:UpdateLureCount() end
            if FH.UI and FH.UI.UpdateFoodCount then FH.UI:UpdateFoodCount() end
            if FH.UI and FH.UI.UpdateSkillDisplay then FH.UI:UpdateSkillDisplay() end
        end
    end)

    btn:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            if slotID then
                FH.db.outfit[slotID] = nil
                if FH.db.savedGear then FH.db.savedGear[slotID] = nil end
            else
                FH.db[dbKey] = nil
            end
            self:UpdateIcon()
            if FH.UpdateMacro then FH:UpdateMacro() end
            if FH.UpdateStopMacro then FH:UpdateStopMacro() end
            if FH.UI and FH.UI.UpdateLureCount then FH.UI:UpdateLureCount() end
            if FH.UI and FH.UI.UpdateFoodCount then FH.UI:UpdateFoodCount() end
            if FH.UI and FH.UI.UpdateSkillDisplay then FH.UI:UpdateSkillDisplay() end
        else
            -- If cursor has item, act like receive drag
            local infoType = GetCursorInfo()
            if infoType == "item" then
                local dragHandler = self:GetScript("OnReceiveDrag")
                if dragHandler then dragHandler(self) end
            else
                -- Clicked without item, show popup
                if FH.UI and FH.UI.ShowItemPopup then
                    local filter
                    if slotID == 16 then
                        filter = function(itemID)
                            return FH:IsFishingPole(itemID)
                        end
                    elseif slotID == 1 then
                        filter = function(itemID)
                            return GetItemEquipLoc(itemID) == "INVTYPE_HEAD"
                        end
                    elseif slotID == 10 then
                        filter = function(itemID)
                            local loc = GetItemEquipLoc(itemID)
                            return loc == "INVTYPE_HAND" or loc == "INVTYPE_HANDS"
                        end
                    elseif slotID == 8 then
                        filter = function(itemID)
                            return GetItemEquipLoc(itemID) == "INVTYPE_FEET"
                        end
                    elseif dbKey == "lureID" then
                        filter = IsFishingLure
                    elseif dbKey == "foodID" then
                        filter = function(itemID)
                            if FH.db and FH.db.foodFilterFishingOnly == false then
                                return FH:IsAnyFood(itemID)
                            end
                            return FH:IsFishingFood(itemID)
                        end
                    end

                    if filter then
                        FH.UI:ShowItemPopup(self, filter, slotID, dbKey)
                    end
                end
            end
        end
    end)
    btn:RegisterForClicks("LeftButtonDown", "RightButtonDown")

    -- Tooltip
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local currentID = slotID and FH.db.outfit[slotID] or FH.db[dbKey]
        if currentID then
            GameTooltip:SetItemByID(currentID)
        else
            GameTooltip:SetText("Drop " .. labelText .. " here.\nRight-click to clear.")
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
    end)

    return btn
end

function FH.UI:Initialize()
    -- Main Frame
    local isForever = FH.IsForever and FH:IsForever()
    local frameWidth = isForever and 365 or 345
    self.frame = CreateFrame("Frame", "FishingHelperFrame", UIParent, "BasicFrameTemplateWithInset")
    self.frame:SetSize(frameWidth, 401)
    self.frame:SetFrameStrata("HIGH")
    self.frame:SetFrameLevel(10)
    self.frame:SetToplevel(true)
    self.frame:EnableKeyboard(false)
    self.frame:SetPropagateKeyboardInput(true)

    -- Register for Escape-to-close
    if UISpecialFrames then
        local alreadyRegistered = false
        for _, name in ipairs(UISpecialFrames) do
            if name == "FishingHelperFrame" then
                alreadyRegistered = true
                break
            end
        end
        if not alreadyRegistered then
            table.insert(UISpecialFrames, "FishingHelperFrame")
        end
    end

    self.frame:HookScript("OnMouseDown", function(f)
        if f.Raise then f:Raise() end
    end)

    local pos = FH.db.framePosition or { point = "CENTER", relativePoint = "CENTER", xOfs = 0, yOfs = 0 }
    self.frame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.xOfs, pos.yOfs)

    self.frame.title = self.frame:CreateFontString(nil, "OVERLAY")
    self.frame.title:SetFontObject("GameFontHighlight")
    local titleAnchor = self.frame.TitleBg or self.frame.TitleContainer or self.frame
    self.frame.title:SetPoint("LEFT", titleAnchor, "LEFT", 5, 0)
    self.frame.title:SetText("Fishing Helper")

    self.frame:SetMovable(true)
    self.frame:EnableMouse(true)
    self.frame:RegisterForDrag("LeftButton")
    self.frame:SetScript("OnDragStart", self.frame.StartMoving)
    self.frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, relativeTo, relativePoint, xOfs, yOfs = self:GetPoint()
        FH.db.framePosition = { point = point, relativePoint = relativePoint, xOfs = xOfs, yOfs = yOfs }
    end)

    -- Main Action Button (Secure)
    self.mainButton = CreateFrame("Button", "FishingHelperMainButton", self.frame, "SecureActionButtonTemplate")
    self.mainButton:SetSize(40, 40)
    self.mainButton:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 18, -32)
    self.mainButton:RegisterForClicks("AnyDown")
    self.mainButton:SetAttribute("type", "macro")
    self.mainButton:SetAttribute("type*", "macro")

    self.mainButton.icon = _G["FishingHelperMainButtonIconTexture"] or self.mainButton:CreateTexture("FishingHelperMainButtonIconTexture", "BACKGROUND")
    self.mainButton.icon:SetAllPoints()
    self.mainButton.icon:SetTexture("Interface\\Icons\\Trade_Fishing")

    local normalTex = self.mainButton:CreateTexture(nil, "BORDER")
    normalTex:SetAllPoints()
    normalTex:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    self.mainButton:SetNormalTexture(normalTex)

    local pushedTex = self.mainButton:CreateTexture(nil, "ARTWORK")
    pushedTex:SetAllPoints()
    pushedTex:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    self.mainButton:SetPushedTexture(pushedTex)

    local highlightTex = self.mainButton:CreateTexture(nil, "HIGHLIGHT")
    highlightTex:SetAllPoints()
    highlightTex:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlightTex:SetBlendMode("ADD")
    self.mainButton:SetHighlightTexture(highlightTex)

    self.mainButton:RegisterForDrag("LeftButton")
    self.mainButton:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then
            print("|cFFFF0000Fishing Helper:|r Cannot create macro in combat. Try again when out of combat.")
            return
        end
        local macroName = "FishHelper"
        local macroIndex = GetMacroIndexByName(macroName)

        local macroText = FH.currentMacroText or "/cast Fishing"
        local tooltip = FH.currentMacroTooltip or "Fishing"
        local fullText = "#showtooltip " .. tooltip .. "\n" .. macroText

        if macroIndex == 0 then
            macroIndex = CreateMacro(macroName, "INV_Misc_QuestionMark", fullText, true)    -- 1 for character specific
            if not macroIndex or macroIndex == 0 then
                macroIndex = CreateMacro(macroName, "INV_Misc_QuestionMark", fullText, nil) -- try global
            end
            if not macroIndex or macroIndex == 0 then
                print("|cFFFF0000Fishing Helper:|r You have no free macro slots!")
                return
            end
        else
            EditMacro(macroIndex, macroName, "INV_Misc_QuestionMark", fullText)
        end
        PickupMacro(macroName)
    end)

    -- Main Button Label
    local mbLabel = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mbLabel:SetPoint("LEFT", self.mainButton, "RIGHT", 10, 0)
    mbLabel:SetText("Drag this spell or\nbind a key to fish.")

    -- Open UI Macro Button (Draggable)
    self.openMacroButton = CreateFrame("Button", "FishingHelperOpenMacroButton", self.frame)
    self.openMacroButton:SetSize(40, 40)
    self.openMacroButton:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 18, -82)

    self.openMacroButton.icon = self.openMacroButton:CreateTexture("FishingHelperOpenMacroButtonIconTexture", "BACKGROUND")
    self.openMacroButton.icon:SetAllPoints()
    self.openMacroButton.icon:SetTexture("Interface\\Icons\\INV_Misc_Fish_02")

    local openNormalTex = self.openMacroButton:CreateTexture(nil, "BORDER")
    openNormalTex:SetAllPoints()
    openNormalTex:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    self.openMacroButton:SetNormalTexture(openNormalTex)

    local openPushedTex = self.openMacroButton:CreateTexture(nil, "ARTWORK")
    openPushedTex:SetAllPoints()
    openPushedTex:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    self.openMacroButton:SetPushedTexture(openPushedTex)

    local openHighlightTex = self.openMacroButton:CreateTexture(nil, "HIGHLIGHT")
    openHighlightTex:SetAllPoints()
    openHighlightTex:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    openHighlightTex:SetBlendMode("ADD")
    self.openMacroButton:SetHighlightTexture(openHighlightTex)

    local function PickupOpenMacro()
        if InCombatLockdown() then
            print("|cFFFF0000Fishing Helper:|r Cannot create macro in combat. Try again when out of combat.")
            return
        end
        local macroName = "FishHelperUI"
        local macroIcon = "INV_Misc_Fish_02"
        local fullText = "/fh"
        local macroIndex = GetMacroIndexByName(macroName)

        if macroIndex == 0 then
            macroIndex = CreateMacro(macroName, macroIcon, fullText, false) -- try global first
            if not macroIndex or macroIndex == 0 then
                macroIndex = CreateMacro(macroName, macroIcon, fullText, true) -- fallback to per-character
            end
            if not macroIndex or macroIndex == 0 then
                print("|cFFFF0000Fishing Helper:|r You have no free macro slots!")
                return
            end
        else
            EditMacro(macroIndex, macroName, macroIcon, fullText)
        end
        PickupMacro(macroName)
    end

    self.openMacroButton:RegisterForClicks("LeftButtonUp")
    self.openMacroButton:RegisterForDrag("LeftButton")
    self.openMacroButton:SetScript("OnDragStart", PickupOpenMacro)
    self.openMacroButton:SetScript("OnClick", PickupOpenMacro)
    self.openMacroButton:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
        GameTooltip:SetText("Open Fishing Helper Macro")
        GameTooltip:AddLine("Drag (or click) to place a global /fh macro on your action bar to toggle this window.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    self.openMacroButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local openMacroLabel = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    openMacroLabel:SetPoint("LEFT", self.openMacroButton, "RIGHT", 10, 0)
    openMacroLabel:SetText("Drag to bar to\nopen this window.")

    -- Fishing Skill Readout (Top Right)
    local skillBox = CreateFrame("Frame", "FishingHelperSkillBox", self.frame)
    skillBox:SetSize(154, 96)
    skillBox:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -14, -28)
    skillBox:EnableMouse(true)

    local skillBg = skillBox:CreateTexture(nil, "BACKGROUND")
    skillBg:SetAllPoints()
    skillBg:SetColorTexture(0, 0, 0, 0.25)

    local function CreateSkillRow(labelText, colorR, colorG, colorB)
        local row = {}
        row.label = skillBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.label:SetText(labelText)
        if colorR then
            row.label:SetTextColor(colorR, colorG, colorB)
        end

        row.curr = skillBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.curr:SetJustifyH("RIGHT")

        row.pot = skillBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.pot:SetJustifyH("RIGHT")
        return row
    end

    skillBox.headerRow = CreateSkillRow("Fishing", 1, 0.82, 0)
    skillBox.headerRow.curr:SetText("|cFF999999Curr|r")
    skillBox.headerRow.pot:SetText("|cFF999999Pot.|r")

    skillBox.baseRow  = CreateSkillRow("Base")
    skillBox.gearRow  = CreateSkillRow("Gear")
    skillBox.foodRow  = CreateSkillRow("Food")
    skillBox.lureRow  = CreateSkillRow("Lure")
    skillBox.otherRow = CreateSkillRow("Other")

    skillBox.divider = skillBox:CreateTexture(nil, "ARTWORK")
    skillBox.divider:SetHeight(1)
    skillBox.divider:SetColorTexture(0.6, 0.6, 0.6, 0.5)

    skillBox.totalRow = CreateSkillRow("Total", 1, 0.82, 0)

    skillBox:SetScript("OnEnter", function(box)
        FH.UI:ShowSkillTooltip(box)
    end)
    skillBox:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    self.skillBox = skillBox

    -- Stop Fishing Button
    self.stopButton = CreateFrame("Button", "FishingHelperStopButton", self.frame, "SecureActionButtonTemplate")
    self.stopButton:SetSize(125, 22)
    self.stopButton:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", 18, 12)
    self.stopButton:RegisterForClicks("AnyDown", "AnyUp")

    self.stopButton:SetNormalTexture("Interface\\Buttons\\UI-Panel-Button-Up")
    local nt = self.stopButton:GetNormalTexture()
    if nt then nt:SetTexCoord(0, 0.625, 0, 0.6875) end
    self.stopButton:SetPushedTexture("Interface\\Buttons\\UI-Panel-Button-Down")
    local pt = self.stopButton:GetPushedTexture()
    if pt then pt:SetTexCoord(0, 0.625, 0, 0.6875) end
    self.stopButton:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight", "ADD")
    local ht = self.stopButton:GetHighlightTexture()
    if ht then ht:SetTexCoord(0, 0.625, 0, 0.6875) end

    local stopText = self.stopButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    stopText:SetPoint("CENTER", 0, 1)
    self.stopButton:SetFontString(stopText)
    self.stopButton:SetText("Stop Fishing")

    -- WoW Keybindings Button
    local openWoWBindingsBtn = CreateFrame("Button", "FishingHelperOpenWoWBindingsButton", self.frame, "UIPanelButtonTemplate")
    openWoWBindingsBtn:SetSize(125, 22)
    openWoWBindingsBtn:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -18, 12)
    openWoWBindingsBtn:SetText("WoW Keybindings")
    openWoWBindingsBtn:SetScript("OnClick", function()
        FH:OpenKeybindingsMenu()
    end)
    openWoWBindingsBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
        GameTooltip:SetText("Open WoW Keybindings")
        GameTooltip:AddLine("Open the standard WoW Keybindings menu.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    openWoWBindingsBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Grid of configuration slots
    -- Slots: Pole(16), Hat(1), Gloves(10), Boots(8), [Food(Forever)], Lure(custom db key)
    local spacing = 52
    local slotCount = isForever and 6 or 5
    local totalSlotsWidth = (slotCount - 1) * spacing + 37
    local startX = math.floor((frameWidth - totalSlotsWidth) / 2)
    local startY = -152

    self.slotPole = CreateItemSlot(self.frame, "FHSlotPole", 37, "Pole", nil, 16)
    self.slotPole:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX, startY)

    self.slotHat = CreateItemSlot(self.frame, "FHSlotHat", 37, "Hat", nil, 1)
    self.slotHat:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + spacing, startY)

    self.slotGloves = CreateItemSlot(self.frame, "FHSlotGloves", 37, "Gloves", nil, 10)
    self.slotGloves:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + spacing * 2, startY)

    self.slotBoots = CreateItemSlot(self.frame, "FHSlotBoots", 37, "Boots", nil, 8)
    self.slotBoots:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + spacing * 3, startY)

    if isForever then
        self.slotFood = CreateItemSlot(self.frame, "FHSlotFood", 37, "Food", "foodID", nil)
        self.slotFood:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + spacing * 4, startY)

        self.slotFood.count = self.slotFood:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        self.slotFood.count:SetPoint("BOTTOMRIGHT", self.slotFood, "BOTTOMRIGHT", -2, 2)

        self.slotLure = CreateItemSlot(self.frame, "FHSlotLure", 37, "Lure", "lureID", nil)
        self.slotLure:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + spacing * 5, startY)
    else
        self.slotLure = CreateItemSlot(self.frame, "FHSlotLure", 37, "Lure", "lureID", nil)
        self.slotLure:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + spacing * 4, startY)
    end

    -- Lure count text overlay
    self.slotLure.count = self.slotLure:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    self.slotLure.count:SetPoint("BOTTOMRIGHT", self.slotLure, "BOTTOMRIGHT", -2, 2)

    -- Equip Fishing Pole Checkbox
    local equipPoleCheck = CreateFrame("CheckButton", "FishingHelperEquipPoleCheck", self.frame, "UICheckButtonTemplate")
    equipPoleCheck:SetSize(24, 24)
    equipPoleCheck:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 18, -198)
    equipPoleCheck:SetChecked(FH.db and FH.db.equipFishingPole ~= false)

    local equipPoleLabel = equipPoleCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    equipPoleLabel:SetPoint("LEFT", equipPoleCheck, "RIGHT", 4, 0)
    equipPoleLabel:SetText("Equip Fishing Pole")
    equipPoleCheck.label = equipPoleLabel

    equipPoleCheck:SetScript("OnClick", function(cb)
        if FH.db then
            FH.db.equipFishingPole = cb:GetChecked() and true or false
        end
        if FH.TrackNormalGear then FH:TrackNormalGear() end
        if FH.UpdateMacro then FH:UpdateMacro() end
        if FH.UpdateStopMacro then FH:UpdateStopMacro() end
        if FH.UI and FH.UI.UpdateSkillDisplay then FH.UI:UpdateSkillDisplay() end
    end)
    equipPoleCheck:SetScript("OnEnter", function(cb)
        GameTooltip:SetOwner(cb, "ANCHOR_RIGHT")
        GameTooltip:SetText("Equip Fishing Pole")
        GameTooltip:AddLine("When checked, automatically equips the configured Fishing Pole. Uncheck to prevent accidental pole swaps while still applying lures to any currently equipped fishing pole.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    equipPoleCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.frame.equipPoleCheck = equipPoleCheck

    -- Map Fishing Bar Checkbox
    local mapBarCheck = CreateFrame("CheckButton", "FishingHelperMapBarCheck", self.frame, "UICheckButtonTemplate")
    mapBarCheck:SetSize(24, 24)
    mapBarCheck:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 185, -198)
    mapBarCheck:SetChecked(FH.db and FH.db.showMapIndicator ~= false)

    local mapBarLabel = mapBarCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    mapBarLabel:SetPoint("LEFT", mapBarCheck, "RIGHT", 4, 0)
    mapBarLabel:SetText("Map Fishing Bar")
    mapBarCheck.label = mapBarLabel

    mapBarCheck:SetScript("OnClick", function(cb)
        if FH.db then
            FH.db.showMapIndicator = cb:GetChecked() and true or false
        end
        if FH.UI and FH.UI.UpdateMapFishingSkill then
            FH.UI.UpdateMapFishingSkill()
        end
    end)
    mapBarCheck:SetScript("OnEnter", function(cb)
        GameTooltip:SetOwner(cb, "ANCHOR_RIGHT")
        GameTooltip:SetText("Map Fishing Bar")
        GameTooltip:AddLine("Show the zone fishing skill bar on the World Map. Uncheck to hide it if you prefer a different map setup.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    mapBarCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.frame.mapBarCheck = mapBarCheck

    -- Lure Replacement Time Input Box (seconds)
    local lureSecLabel = self.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lureSecLabel:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 18, -232)
    lureSecLabel:SetText("Reapply Lure Under:")

    local lureSecondsBox = CreateFrame("EditBox", "FishingHelperLureSecondsBox", self.frame, "InputBoxTemplate")
    lureSecondsBox:SetSize(50, 20)
    lureSecondsBox:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -44, -228)
    lureSecondsBox:SetNumeric(true)
    lureSecondsBox:SetMaxLetters(4)
    lureSecondsBox:SetAutoFocus(false)
    lureSecondsBox:SetJustifyH("CENTER")

    local lureSecSuffix = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lureSecSuffix:SetPoint("LEFT", lureSecondsBox, "RIGHT", 6, 0)
    lureSecSuffix:SetText("sec")

    local function GetCurrentLureSeconds()
        local val = FH.db and tonumber(FH.db.lureReplaceSeconds)
        if val == nil then val = 20 end
        return math.max(0, math.min(3600, math.floor(val)))
    end

    lureSecondsBox:SetText(tostring(GetCurrentLureSeconds()))

    local function CommitLureSeconds(box)
        local val = tonumber(box:GetText())
        if val == nil then val = 0 end
        val = math.max(0, math.min(3600, math.floor(val)))
        if FH.db then
            FH.db.lureReplaceSeconds = val
        end
        box:SetText(tostring(val))
        if FH.UpdateMacro then FH:UpdateMacro() end
    end

    lureSecondsBox:SetScript("OnEnterPressed", function(box)
        CommitLureSeconds(box)
        box:ClearFocus()
    end)
    lureSecondsBox:SetScript("OnEscapePressed", function(box)
        box:SetText(tostring(GetCurrentLureSeconds()))
        box:ClearFocus()
    end)
    lureSecondsBox:SetScript("OnEditFocusLost", function(box)
        CommitLureSeconds(box)
    end)
    lureSecondsBox:SetScript("OnEnter", function(box)
        GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
        GameTooltip:SetText("Reapply Lure Under (Seconds)")
        GameTooltip:AddLine("Reapply your configured lure when its remaining time is at or below this many seconds. Set to 0 to only reapply after it expires.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    lureSecondsBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.frame.lureSecondsBox = lureSecondsBox

    -- Clicking outside the panel cancels key capture.
    local blocker = CreateFrame("Button", "FishingHelperSettingsBlocker", UIParent)
    blocker:SetAllPoints(UIParent)
    blocker:SetFrameStrata("HIGH")
    blocker:SetFrameLevel(5)
    blocker:Hide()

    local bindingButtons = {}
    local activeBindingButton

    local function UpdateBindingButtons()
        for _, button in ipairs(bindingButtons) do
            if button ~= activeBindingButton then
                local key = select(button.slot, GetBindingKey(button.command))
                button:SetText(key or "|cff888888Not Bound|r")
            end
        end
    end

    local function StopBinding()
        if not activeBindingButton then return end
        activeBindingButton:EnableKeyboard(false)
        if not InCombatLockdown() then
            activeBindingButton:SetPropagateKeyboardInput(true)
        end
        activeBindingButton = nil
        blocker:Hide()
        UpdateBindingButtons()
    end

    blocker:SetScript("OnClick", StopBinding)

    local function FinishBinding(button, key)
        if InCombatLockdown() then
            StopBinding()
            return
        end

        local command = button.command
        local oldKey = select(button.slot, GetBindingKey(command))
        -- A key already assigned to this action counts as a single binding.
        if key and GetBindingAction(key) == command then
            StopBinding()
            return
        end

        -- Keep the old binding if the game rejects the new one.
        if not key or SetBinding(key, command) then
            if oldKey then SetBinding(oldKey) end
            local set = GetCurrentBindingSet and GetCurrentBindingSet() or 1
            if set ~= 1 and set ~= 2 then set = 1 end
            if SaveBindings then SaveBindings(set) end
        end

        StopBinding()
    end

    local function ModifiedKey(key)
        local modifier = ""
        if IsShiftKeyDown() then modifier = modifier .. "SHIFT-" end
        if IsControlKeyDown() then modifier = modifier .. "CTRL-" end
        if IsAltKeyDown() then modifier = modifier .. "ALT-" end
        return modifier .. key
    end

    local mouseKeys = { RightButton = "BUTTON2", MiddleButton = "BUTTON3" }
    local modifierKeys = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }

    local function CreateKeybindRow(parent, labelText, command, yOffset)
        local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, yOffset - 4)
        label:SetText(labelText)

        for slot = 1, 2 do
            local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
            button:SetSize(100, 22)
            button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18 - (2 - slot) * 106, yOffset)
            button:RegisterForClicks("AnyUp")
            button:EnableMouseWheel(true)
            button:EnableKeyboard(false)
            button:SetPropagateKeyboardInput(true)
            button.slot = slot
            button.command = command
            bindingButtons[#bindingButtons + 1] = button

            button:SetScript("OnClick", function(btn, mouseButton)
                if btn == activeBindingButton then
                    if mouseButton == "LeftButton" then
                        StopBinding()
                    else
                        FinishBinding(btn, ModifiedKey(mouseKeys[mouseButton] or mouseButton:upper()))
                    end
                elseif not InCombatLockdown() then
                    StopBinding()
                    activeBindingButton = btn
                    btn:SetText("|cFF00FF00Press Key...|r")
                    btn:EnableKeyboard(true)
                    btn:SetPropagateKeyboardInput(false)
                    blocker:Show()
                end
            end)

            button:SetScript("OnKeyDown", function(btn, key)
                if btn ~= activeBindingButton or modifierKeys[key] then return end
                if key == "ESCAPE" then
                    FinishBinding(btn)
                else
                    FinishBinding(btn, ModifiedKey(key))
                end
            end)

            button:SetScript("OnMouseWheel", function(btn, delta)
                if btn == activeBindingButton then
                    FinishBinding(btn, ModifiedKey(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"))
                end
            end)
        end
    end

    CreateKeybindRow(self.frame, "Cast Fishing Key:", FH.castFishingBinding, -260)

    local castAndReelCheck = CreateFrame("CheckButton", nil, self.frame, "UICheckButtonTemplate")
    castAndReelCheck:SetSize(24, 24)
    castAndReelCheck:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 18, -286)
    castAndReelCheck:SetChecked(FH.db.castAndReel)

    local castAndReelLabel = castAndReelCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    castAndReelLabel:SetPoint("LEFT", castAndReelCheck, "RIGHT", 4, 0)
    castAndReelLabel:SetText("Cast and Reel with One Key")

    castAndReelCheck:SetScript("OnClick", function(cb)
        FH.db.castAndReel = cb:GetChecked() and true or false
        FH:UpdateReelBindings()
    end)
    castAndReelCheck:SetScript("OnEnter", function(cb)
        GameTooltip:SetOwner(cb, "ANCHOR_RIGHT")
        GameTooltip:SetText("Cast and Reel with One Key")
        GameTooltip:AddLine("Turn on Enable Interact Key in WoW's Controls settings. Press your Cast Fishing key to cast, then press it again when the bobber splashes.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    castAndReelCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)

    CreateKeybindRow(self.frame, "Stop Fishing Key:", "CLICK FishingHelperStopButton:LeftButton", -314)

    local note = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note:SetPoint("TOP", self.frame, "TOP", 0, -342)
    note:SetText("Select a slot, then press Esc to clear it.")

    self.frame:HookScript("OnShow", function(f)
        if f.Raise then f:Raise() end
        UpdateBindingButtons()
        if f.equipPoleCheck then
            f.equipPoleCheck:SetChecked(FH.db and FH.db.equipFishingPole ~= false)
        end
        if f.mapBarCheck then
            f.mapBarCheck:SetChecked(FH.db and FH.db.showMapIndicator ~= false)
        end
        if f.lureSecondsBox and not f.lureSecondsBox:HasFocus() then
            local val = FH.db and tonumber(FH.db.lureReplaceSeconds)
            if val == nil then val = 20 end
            f.lureSecondsBox:SetText(tostring(math.max(0, math.min(3600, math.floor(val)))))
        end
        self:UpdateAllIcons()
        self:UpdateSkillDisplay()
    end)

    self.frame:HookScript("OnHide", StopBinding)
    self.frame:RegisterEvent("UPDATE_BINDINGS")
    self.frame:SetScript("OnEvent", UpdateBindingButtons)
    UpdateBindingButtons()

    -- Minimap Button
    if self.CreateMinimapButton then
        self:CreateMinimapButton()
    end

    -- Hide by default
    self.frame:Hide()

    -- Initialize icons
    self:UpdateAllIcons()
    self:UpdateSkillDisplay()
end

function FH.UI:UpdateAllIcons()
    if self.slotPole then self.slotPole:UpdateIcon() end
    if self.slotHat then self.slotHat:UpdateIcon() end
    if self.slotGloves then self.slotGloves:UpdateIcon() end
    if self.slotBoots then self.slotBoots:UpdateIcon() end
    if self.slotFood then self.slotFood:UpdateIcon() end
    if self.slotLure then self.slotLure:UpdateIcon() end
    self:UpdateLureCount()
    self:UpdateFoodCount()
end

function FH.UI:UpdateFoodCount()
    if not self.frame or not self.frame:IsShown() then return end
    if not self.slotFood or not self.slotFood.count then return end
    local countStr = ""
    local foodID = FH.db and FH.db.foodID
    if foodID then
        local count = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(foodID)) or (GetItemCount and GetItemCount(foodID)) or 0
        if count > 0 then
            countStr = tostring(count)
        else
            countStr = "|cFFFF00000|r"
        end
    end
    self.slotFood.count:SetText(countStr)
end

function FH.UI:UpdateLureCount()
    if not self.frame or not self.frame:IsShown() then return end
    if not self.slotLure then return end
    local countStr = ""
    local lureID = FH.db.lureID
    if lureID then
        local count = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(lureID)) or (GetItemCount and GetItemCount(lureID)) or 0
        if count > 0 then
            countStr = tostring(count)
        else
            countStr = "|cFFFF00000|r"
        end
    end
    self.slotLure.count:SetText(countStr)
end

local function HasAnyConfiguredBonus()
    if not FH.db then return false end
    if FH.db.lureID or FH.db.foodID then return true end
    if FH.db.outfit then
        local equipPole = (FH.db.equipFishingPole ~= false)
        for slot, itemID in pairs(FH.db.outfit) do
            local slotNum = tonumber(slot)
            if itemID and (slotNum ~= 16 or equipPole) then
                return true
            end
        end
    end
    return false
end

local function FormatSkillMod(val, isPotential, currVal)
    if val > 0 then
        local color = (isPotential and currVal and val > currVal) and "|cFF00FF00" or "|cFFFFFFFF"
        return string.format("%s+%d|r", color, val)
    elseif val < 0 then
        return string.format("|cFFFF3333%d|r", val)
    end
    return "|cFF888888+0|r"
end

function FH.UI:ShowSkillTooltip(box)
    if not box or not FH.GetPotentialFishingSkill then return end
    local info = FH:GetPotentialFishingSkill()

    GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("Fishing Skill", 1, 0.82, 0)

    local baseStr = info.maxRank > 0
        and string.format("%d / %d", info.base, info.maxRank)
        or tostring(info.base)
    GameTooltip:AddDoubleLine("Base Skill:", baseStr, 1, 1, 1, 1, 1, 1)

    local function AddCategoryTooltipLine(label, curr, pot)
        local valStr
        if pot > curr then
            valStr = string.format("|cFFFFFFFF+%d|r -> |cFF00FF00+%d|r", curr, pot)
        elseif curr > 0 then
            valStr = string.format("|cFFFFFFFF+%d|r", curr)
        else
            valStr = "|cFF888888+0|r"
        end
        GameTooltip:AddDoubleLine(label, valStr, 1, 1, 1, 1, 1, 1)
    end

    AddCategoryTooltipLine("Gear:", info.currentGearMod, info.potentialGearMod)
    if info.showFood then
        AddCategoryTooltipLine("Food:", info.currentFoodMod, info.potentialFoodMod)
    end
    AddCategoryTooltipLine("Lure:", info.currentLureMod, info.potentialLureMod)
    if info.otherMod and info.otherMod > 0 then
        AddCategoryTooltipLine("Other:", info.otherMod, info.otherMod)
    end

    GameTooltip:AddDoubleLine("Current Total:", tostring(info.currentTotal), 1, 1, 1, 1, 0.82, 0)
    if info.potentialTotal > info.currentTotal then
        GameTooltip:AddDoubleLine("Potential Total:", tostring(info.potentialTotal), 1, 1, 1, 0, 1, 0)
    end

    if info.missingItems and #info.missingItems > 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Not Yet Applied:", 1, 0.82, 0)
        for _, item in ipairs(info.missingItems) do
            GameTooltip:AddDoubleLine(
                string.format("  %s (%s)", item.category, item.name),
                string.format("+%d", item.bonus),
                0.9, 0.9, 0.9,
                0, 1, 0
            )
        end
    elseif HasAnyConfiguredBonus() then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("All configured bonuses active.", 0, 1, 0)
    elseif info.maxRank == 0 and info.base == 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fishing skill not learned.", 0.6, 0.6, 0.6)
    end

    GameTooltip:Show()
end

function FH.UI:UpdateSkillDisplay()
    if not self.frame or not self.frame:IsShown() then return end
    if not self.skillBox or not FH.GetPotentialFishingSkill then return end
    local info = FH:GetPotentialFishingSkill()
    local box = self.skillBox

    local function PositionRow(row, y, show)
        if show then
            row.label:ClearAllPoints()
            row.label:SetPoint("TOPLEFT", box, "TOPLEFT", 6, y)
            row.curr:ClearAllPoints()
            row.curr:SetPoint("TOPRIGHT", box, "TOPRIGHT", -50, y)
            row.pot:ClearAllPoints()
            row.pot:SetPoint("TOPRIGHT", box, "TOPRIGHT", -6, y)
            row.label:Show()
            row.curr:Show()
            row.pot:Show()
        else
            row.label:Hide()
            row.curr:Hide()
            row.pot:Hide()
        end
    end

    local y = -4
    PositionRow(box.headerRow, y, true)
    y = y - 14

    box.baseRow.curr:SetText(tostring(info.base))
    box.baseRow.pot:SetText(tostring(info.base))
    PositionRow(box.baseRow, y, true)
    y = y - 13

    box.gearRow.curr:SetText(FormatSkillMod(info.currentGearMod))
    box.gearRow.pot:SetText(FormatSkillMod(info.potentialGearMod, true, info.currentGearMod))
    PositionRow(box.gearRow, y, true)
    y = y - 13

    if info.showFood then
        box.foodRow.curr:SetText(FormatSkillMod(info.currentFoodMod))
        box.foodRow.pot:SetText(FormatSkillMod(info.potentialFoodMod, true, info.currentFoodMod))
        PositionRow(box.foodRow, y, true)
        y = y - 13
    else
        PositionRow(box.foodRow, y, false)
    end

    box.lureRow.curr:SetText(FormatSkillMod(info.currentLureMod))
    box.lureRow.pot:SetText(FormatSkillMod(info.potentialLureMod, true, info.currentLureMod))
    PositionRow(box.lureRow, y, true)
    y = y - 13

    if info.otherMod and info.otherMod > 0 then
        box.otherRow.curr:SetText(FormatSkillMod(info.otherMod))
        box.otherRow.pot:SetText(FormatSkillMod(info.otherMod))
        PositionRow(box.otherRow, y, true)
        y = y - 13
    else
        PositionRow(box.otherRow, y, false)
    end

    y = y - 1
    box.divider:ClearAllPoints()
    box.divider:SetPoint("TOPLEFT", box, "TOPLEFT", 6, y)
    box.divider:SetPoint("TOPRIGHT", box, "TOPRIGHT", -6, y)
    y = y - 4

    box.totalRow.curr:SetText(string.format("|cFFFFD100%d|r", info.currentTotal))
    if info.potentialTotal > info.currentTotal then
        box.totalRow.pot:SetText(string.format("|cFF00FF00%d|r", info.potentialTotal))
    else
        box.totalRow.pot:SetText(string.format("|cFFFFD100%d|r", info.potentialTotal))
    end
    PositionRow(box.totalRow, y, true)

    box:SetHeight(math.abs(y) + 16)

    if GameTooltip and GameTooltip:IsOwned(box) then
        self:ShowSkillTooltip(box)
    end
end
