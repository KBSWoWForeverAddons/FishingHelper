local addonName, addonTable = ...
local FH = addonTable[1]
FH.UI = FH.UI or {}

local function ShowTooltip(owner, title, description)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(description, 1, 1, 1, true)
    GameTooltip:Show()
end

local function SetControlTooltip(control, title, description)
    control:HookScript("OnEnter", function(owner)
        ShowTooltip(owner, title, description)
    end)
    control:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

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
    btn:SetHitRectInsets(0, 0, -14, 0)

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
        local currentID = slotID and FH.db.outfit[slotID] or (dbKey and FH.db[dbKey])
        if currentID then
            GameTooltip:SetItemByID(currentID)
        else
            GameTooltip:SetText(labelText)
        end
        local purpose = "Equips this item when you use Cast Fishing."
        if slotID == 16 then
            purpose = "Equips this pole when you use Cast Fishing and Equip Fishing Pole is enabled."
        elseif dbKey == "foodID" then
            purpose = "Eats this food before casting when Well Fed is missing. The number shows how many are in your bags."
        elseif dbKey == "lureID" then
            purpose = "Applies this lure to your equipped fishing pole when it needs refreshing. The number shows how many are in your bags."
        end
        GameTooltip:AddLine(purpose, 1, 1, 1, true)
        GameTooltip:AddLine("Click to pick an item, drag one here to assign it, or right-click to clear.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
    end)

    return btn
end

function FH.UI:RegisterSettingsCategory()
    local panel = CreateFrame("Frame")
    panel.name = "Fishing Helper"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(panel.name)

    local openButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    openButton:SetSize(186, 26)
    openButton:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
    openButton:SetText("Open Fishing Helper")
    SetControlTooltip(openButton, "Open Fishing Helper", "Open the fishing window. Use Advanced for keybindings and addon options.")
    openButton:SetScript("OnClick", function()
        if InCombatLockdown() then
            print("|cFFFF0000Fishing Helper:|r Open Fishing Helper after combat.")
            return
        end
        local optionsFrame = (SettingsPanel and SettingsPanel:IsShown() and SettingsPanel) or InterfaceOptionsFrame
        if optionsFrame and optionsFrame:IsShown() then
            HideUIPanel(optionsFrame)
        end
        self.frame:Show()
        self.frame:Raise()
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function FH.UI:Initialize()
    local isForever = FH.IsForever and FH:IsForever()
    local compactWidth, compactHeight = 370, 238
    self.frame = CreateFrame("Frame", "FishingHelperFrame", UIParent, "BasicFrameTemplateWithInset")
    self.frame:SetSize(compactWidth, compactHeight)
    self.frame:SetFrameStrata("HIGH")
    self.frame:SetFrameLevel(10)
    self.frame:SetToplevel(true)
    self.frame:SetClampedToScreen(true)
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
    if self.frame.CloseButton then
        SetControlTooltip(self.frame.CloseButton, "Close Fishing Helper", "Hide this window. Open it again with /fh or the minimap button.")
    end

    self.frame:SetMovable(true)
    self.frame:EnableMouse(true)
    self.frame:RegisterForDrag("LeftButton")
    self.frame:SetScript("OnDragStart", self.frame.StartMoving)
    self.frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, relativeTo, relativePoint, xOfs, yOfs = self:GetPoint()
        FH.db.framePosition = { point = point, relativePoint = relativePoint, xOfs = xOfs, yOfs = yOfs }
    end)

    local overview = CreateFrame("Frame", nil, self.frame)
    overview:SetAllPoints()
    local bindingPage = CreateFrame("Frame", nil, self.frame)
    bindingPage:SetAllPoints()
    bindingPage:Hide()
    local optionsPage = CreateFrame("Frame", nil, self.frame)
    optionsPage:SetAllPoints()
    optionsPage:Hide()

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
    SetControlTooltip(self.mainButton, "Cast Fishing",
        "Click to equip configured gear, prepare a lure or food, or cast Fishing. Each press performs the next action. Drag to your action bar to create the FishHelper macro, or set a shortcut in Advanced > Keybindings.")

    -- Main Button Label
    local mbLabel = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mbLabel:SetPoint("LEFT", self.mainButton, "RIGHT", 10, 0)
    mbLabel:SetText("Cast Fishing\nDrag to action bar")
    self.mainButton:SetHitRectInsets(0, -mbLabel:GetStringWidth() - 10, 0, 0)

    -- Open UI Macro Button (Draggable)
    self.openMacroButton = CreateFrame("Button", "FishingHelperOpenMacroButton", optionsPage)
    self.openMacroButton:SetSize(32, 32)
    self.openMacroButton:SetPoint("TOPLEFT", 18, -183)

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
    SetControlTooltip(self.openMacroButton, "Open Fishing Helper Macro",
        "Click or drag to pick up a /fh macro. Drop it on your action bar to open or close Fishing Helper from there.")
    local openMacroLabel = optionsPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    openMacroLabel:SetPoint("LEFT", self.openMacroButton, "RIGHT", 10, 0)
    openMacroLabel:SetText("Drag to add a window shortcut")
    self.openMacroButton:SetHitRectInsets(0, -openMacroLabel:GetStringWidth() - 10, 0, 0)

    -- Fishing Skill Readout (Top Right)
    local skillBox = CreateFrame("Frame", "FishingHelperSkillBox", overview)
    skillBox:SetSize(154, 96)
    skillBox:SetPoint("TOPRIGHT", overview, "TOPRIGHT", -18, -28)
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
    SetControlTooltip(self.stopButton, "Stop Fishing",
        "Stop your fishing session, restore the gear you wore before fishing, and restore your previous Auto Loot setting.")

    -- WoW Keybindings Button
    local openWoWBindingsBtn = CreateFrame("Button", "FishingHelperOpenWoWBindingsButton", bindingPage, "UIPanelButtonTemplate")
    openWoWBindingsBtn:SetSize(152, 24)
    openWoWBindingsBtn:SetPoint("TOPRIGHT", bindingPage, "TOPRIGHT", -18, -199)
    openWoWBindingsBtn:SetText("WoW Keybindings")
    openWoWBindingsBtn:SetScript("OnClick", function()
        if not InCombatLockdown() then self.frame:Hide() end
        FH:OpenKeybindingsMenu()
    end)
    SetControlTooltip(openWoWBindingsBtn, "WoW Keybindings",
        "Open the game's full Keybindings menu to view or change bindings for WoW and your addons.")

    -- Grid of configuration slots
    -- Slots: Pole(16), Hat(1), Gloves(10), Boots(8), [Food(Forever)], Lure(custom db key)
    local spacing = 52
    local slotCount = isForever and 6 or 5
    local totalSlotsWidth = (slotCount - 1) * spacing + 37
    local startX = -math.floor(totalSlotsWidth / 2)
    local startY = -158

    self.slotPole = CreateItemSlot(overview, "FHSlotPole", 37, "Pole", nil, 16)
    self.slotPole:SetPoint("TOPLEFT", overview, "TOP", startX, startY)

    self.slotHat = CreateItemSlot(overview, "FHSlotHat", 37, "Hat", nil, 1)
    self.slotHat:SetPoint("TOPLEFT", overview, "TOP", startX + spacing, startY)

    self.slotGloves = CreateItemSlot(overview, "FHSlotGloves", 37, "Gloves", nil, 10)
    self.slotGloves:SetPoint("TOPLEFT", overview, "TOP", startX + spacing * 2, startY)

    self.slotBoots = CreateItemSlot(overview, "FHSlotBoots", 37, "Boots", nil, 8)
    self.slotBoots:SetPoint("TOPLEFT", overview, "TOP", startX + spacing * 3, startY)

    if isForever then
        self.slotFood = CreateItemSlot(overview, "FHSlotFood", 37, "Food", "foodID", nil)
        self.slotFood:SetPoint("TOPLEFT", overview, "TOP", startX + spacing * 4, startY)

        self.slotFood.count = self.slotFood:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        self.slotFood.count:SetPoint("BOTTOMRIGHT", self.slotFood, "BOTTOMRIGHT", -2, 2)

    end

    self.slotLure = CreateItemSlot(overview, "FHSlotLure", 37, "Lure", "lureID", nil)
    self.slotLure:SetPoint("TOPLEFT", overview, "TOP", startX + spacing * (slotCount - 1), startY)
    self.slotLure.count = self.slotLure:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    self.slotLure.count:SetPoint("BOTTOMRIGHT", self.slotLure, "BOTTOMRIGHT", -2, 2)

    -- Equip Fishing Pole Checkbox
    local equipPoleCheck = CreateFrame("CheckButton", "FishingHelperEquipPoleCheck", optionsPage, "UICheckButtonTemplate")
    equipPoleCheck:SetSize(24, 24)
    equipPoleCheck:SetPoint("TOPLEFT", optionsPage, "TOPLEFT", 18, -83)
    equipPoleCheck:SetChecked(FH.db and FH.db.equipFishingPole ~= false)

    local equipPoleLabel = equipPoleCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    equipPoleLabel:SetPoint("LEFT", equipPoleCheck, "RIGHT", 4, 0)
    equipPoleLabel:SetText("Equip Fishing Pole")
    equipPoleCheck:SetHitRectInsets(0, -equipPoleLabel:GetStringWidth() - 4, 0, 0)

    equipPoleCheck:SetScript("OnClick", function(cb)
        if FH.db then
            FH.db.equipFishingPole = cb:GetChecked() and true or false
        end
        if FH.TrackNormalGear then FH:TrackNormalGear() end
        if FH.UpdateMacro then FH:UpdateMacro() end
        if FH.UpdateStopMacro then FH:UpdateStopMacro() end
        if FH.UI and FH.UI.UpdateSkillDisplay then FH.UI:UpdateSkillDisplay() end
    end)
    SetControlTooltip(equipPoleCheck, "Equip Fishing Pole",
        "Equip the pole in your fishing outfit when you use Cast Fishing. With this off, Fishing Helper can still apply lures to the pole you have equipped.")
    self.frame.equipPoleCheck = equipPoleCheck

    -- Map Fishing Bar Checkbox
    local mapBarCheck = CreateFrame("CheckButton", "FishingHelperMapBarCheck", optionsPage, "UICheckButtonTemplate")
    mapBarCheck:SetSize(24, 24)
    mapBarCheck:SetPoint("TOPLEFT", optionsPage, "TOPLEFT", 18, -115)
    mapBarCheck:SetChecked(FH.db and FH.db.showMapIndicator ~= false)

    local mapBarLabel = mapBarCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    mapBarLabel:SetPoint("LEFT", mapBarCheck, "RIGHT", 4, 0)
    mapBarLabel:SetText("Map Fishing Bar")
    mapBarCheck:SetHitRectInsets(0, -mapBarLabel:GetStringWidth() - 4, 0, 0)

    mapBarCheck:SetScript("OnClick", function(cb)
        if FH.db then
            FH.db.showMapIndicator = cb:GetChecked() and true or false
        end
        if FH.UI and FH.UI.UpdateMapFishingSkill then
            FH.UI.UpdateMapFishingSkill()
        end
    end)
    SetControlTooltip(mapBarCheck, "Map Fishing Bar",
        "Show the zone's minimum fishing skill and the skill needed to keep fish from getting away on the World Map.")
    self.frame.mapBarCheck = mapBarCheck

    -- Lure Replacement Time Input Box (seconds)
    local lureRow = CreateFrame("Frame", nil, optionsPage)
    lureRow:SetSize(262, 24)
    lureRow:SetPoint("TOPLEFT", 18, -147)
    lureRow:EnableMouse(true)
    local lureSecLabel = lureRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lureSecLabel:SetPoint("LEFT", 0, 0)
    lureSecLabel:SetText("Reapply Lure Under")

    local lureSecondsBox = CreateFrame("EditBox", "FishingHelperLureSecondsBox", lureRow, "InputBoxTemplate")
    lureSecondsBox:SetSize(50, 20)
    lureSecondsBox:SetPoint("LEFT", lureSecLabel, "RIGHT", 18, 0)
    lureSecondsBox:SetNumeric(true)
    lureSecondsBox:SetMaxLetters(4)
    lureSecondsBox:SetAutoFocus(false)
    lureSecondsBox:SetJustifyH("CENTER")

    local lureSecSuffix = lureRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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
    local lureHelp = "When you use Cast Fishing, reapply your lure if it has this many seconds or less remaining. Enter 0 to wait until it expires. Press Enter to save or Esc to discard your edit."
    SetControlTooltip(lureRow, "Reapply Lure Under", lureHelp)
    SetControlTooltip(lureSecondsBox, "Reapply Lure Under", lureHelp)
    self.frame.lureSecondsBox = lureSecondsBox

    -- Clicking outside the panel cancels key capture.
    local blocker = CreateFrame("Button", "FishingHelperSettingsBlocker", UIParent)
    blocker:SetAllPoints(UIParent)
    blocker:SetFrameStrata("HIGH")
    blocker:SetFrameLevel(5)
    blocker:Hide()

    local bindingButtons = {}
    local activeBindingButton

    local function GetSlotBindingText(button)
        local key = select(button.slot, GetBindingKey(button.command))
        if key then
            return (GetBindingText and GetBindingText(key, "KEY_")) or key
        end
    end

    local function ShowBindingTooltip(button)
        local title = button.action .. " · Key " .. button.slot
        if button == activeBindingButton then
            ShowTooltip(button, title, "Press a key to assign it, or use a mouse button or the wheel over this slot. Esc clears this slot. Left-click again or click outside the window to cancel.")
        else
            local current = GetSlotBindingText(button) or "Not bound"
            ShowTooltip(button, title, current .. "\n\nClick to change this shortcut. You can use Shift, Ctrl, or Alt with a key, mouse button, or the wheel. Assigning a key already in use moves it from its previous action.")
        end
    end

    local function UpdateBindingButtons()
        for _, button in ipairs(bindingButtons) do
            if button ~= activeBindingButton then
                button:SetText(GetSlotBindingText(button) or "|cff888888Not Bound|r")
                if button:IsVisible() and GameTooltip:IsOwned(button) then ShowBindingTooltip(button) end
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
    local bindingWidth = 200
    local bindingGap = 8

    local function BindingRightOffset(slot)
        return -18 - (2 - slot) * (bindingWidth + bindingGap)
    end

    for slot = 1, 2 do
        local heading = bindingPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        heading:SetPoint("TOPRIGHT", bindingPage, "TOPRIGHT", BindingRightOffset(slot), -86)
        heading:SetWidth(bindingWidth)
        heading:SetText("Key " .. slot)
    end

    local function CreateKeybindRow(parent, labelText, command, yOffset, description)
        local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        local labelHover = CreateFrame("Frame", nil, parent)
        labelHover:SetSize(128, 30)
        labelHover:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, yOffset)
        labelHover:EnableMouse(true)
        label:SetPoint("LEFT", labelHover, "LEFT")
        label:SetText(labelText)
        SetControlTooltip(labelHover, labelText, description)

        for slot = 1, 2 do
            local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
            button:SetSize(bindingWidth, 30)
            button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", BindingRightOffset(slot), yOffset)
            local text = button:GetFontString()
            text:SetWidth(bindingWidth - 18)
            text:SetWordWrap(false)
            text:SetMaxLines(1)
            button:RegisterForClicks("AnyUp")
            button:EnableMouseWheel(true)
            button:EnableKeyboard(false)
            button:SetPropagateKeyboardInput(true)
            button.slot = slot
            button.command = command
            button.action = labelText
            bindingButtons[#bindingButtons + 1] = button

            button:HookScript("OnEnter", ShowBindingTooltip)
            button:HookScript("OnLeave", function() GameTooltip:Hide() end)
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
                    ShowBindingTooltip(btn)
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

    CreateKeybindRow(bindingPage, "Cast Fishing", FH.castFishingBinding, -105,
        "Use either shortcut to run the Cast Fishing action. With Cast and Reel enabled, the same key can interact with the bobber while you are fishing.")
    CreateKeybindRow(bindingPage, "Stop Fishing", "CLICK FishingHelperStopButton:LeftButton", -141,
        "Use either shortcut to restore your previous gear and Auto Loot setting when you finish fishing.")

    local castAndReelCheck = CreateFrame("CheckButton", nil, bindingPage, "UICheckButtonTemplate")
    castAndReelCheck:SetSize(24, 24)
    castAndReelCheck:SetPoint("TOPLEFT", bindingPage, "TOPLEFT", 18, -199)
    castAndReelCheck:SetChecked(FH.db.castAndReel)

    local castAndReelLabel = castAndReelCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    castAndReelLabel:SetPoint("LEFT", castAndReelCheck, "RIGHT", 4, 0)
    castAndReelLabel:SetText("Cast and Reel with One Key")
    castAndReelCheck:SetHitRectInsets(0, -castAndReelLabel:GetStringWidth() - 4, 0, 0)

    castAndReelCheck:SetScript("OnClick", function(cb)
        FH.db.castAndReel = cb:GetChecked() and true or false
        FH:UpdateReelBindings()
    end)
    SetControlTooltip(castAndReelCheck, "Cast and Reel with One Key",
        "Turn on Enable Interact Key in WoW's Controls settings. Use your Cast Fishing key to cast, then press it again when the bobber splashes. Keep the bobber in view and within interaction range.")

    local note = bindingPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", 18, -177)
    note:SetText("Click a slot, then press a key to assign it or Esc to clear it.")

    local tabs = CreateFrame("Frame", nil, self.frame)
    tabs:SetPoint("BOTTOMLEFT", 14, 44)
    tabs:SetSize(562, 30)
    tabs:Hide()

    local divider = tabs:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT")
    divider:SetPoint("TOPRIGHT")
    divider:SetColorTexture(0.55, 0.48, 0.33, 0.45)

    local pages = {
        { frame = overview, name = "Overview", help = "See your fishing outfit, food or lure, and current and potential fishing skill." },
        { frame = bindingPage, name = "Keybindings", help = "Assign up to two shortcuts each for Cast Fishing and Stop Fishing, or set up casting and reeling with one key." },
        { frame = optionsPage, name = "Options", help = "Choose how to equip your pole, when to refresh your lure, and whether to show the World Map fishing bar. You can also create a window shortcut." },
    }

    local function SelectPage(selected)
        StopBinding()
        if self.popup then self.popup:Hide() end
        if lureSecondsBox:HasFocus() then lureSecondsBox:ClearFocus() end
        for _, page in ipairs(pages) do
            if page == selected then
                page.frame:Show()
                page.tab:LockHighlight()
            else
                page.frame:Hide()
                page.tab:UnlockHighlight()
            end
        end
    end

    local lastAdvancedPage = pages[1]
    for index, page in ipairs(pages) do
        local tab = CreateFrame("Button", nil, tabs, "UIPanelButtonTemplate")
        tab:SetSize(108, 24)
        tab:SetPoint("BOTTOMLEFT", 4 + (index - 1) * 112, 0)
        tab:SetText(page.name)
        SetControlTooltip(tab, page.name, page.help)
        tab:SetScript("OnClick", function()
            lastAdvancedPage = page
            SelectPage(page)
        end)
        page.tab = tab
    end

    local modeButton = CreateFrame("Button", nil, self.frame, "UIPanelButtonTemplate")
    modeButton:SetSize(125, 22)
    modeButton:SetPoint("BOTTOMRIGHT", -18, 12)
    modeButton:SetText("Advanced")
    local function ShowModeTooltip(button)
        if tabs:IsShown() then
            ShowTooltip(button, "Compact", "Return to the smaller window with your fishing actions, outfit, and skill.")
        else
            ShowTooltip(button, "Advanced", "Expand the window to access the Overview, Keybindings, and Options tabs.")
        end
    end
    modeButton:HookScript("OnEnter", ShowModeTooltip)
    modeButton:HookScript("OnLeave", function() GameTooltip:Hide() end)
    modeButton:SetScript("OnClick", function(button)
        if InCombatLockdown() then
            print("|cFFFF0000Fishing Helper:|r Change window modes after combat.")
            return
        end
        if tabs:IsShown() then
            SelectPage(pages[1])
            tabs:Hide()
            self.frame:SetSize(compactWidth, compactHeight)
            button:SetText("Advanced")
        else
            self.frame:SetSize(590, 318)
            tabs:Show()
            SelectPage(lastAdvancedPage)
            button:SetText("Compact")
        end
        ShowModeTooltip(button)
    end)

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

    self.frame:HookScript("OnHide", function()
        StopBinding()
        if self.popup then self.popup:Hide() end
    end)
    self.frame:RegisterEvent("UPDATE_BINDINGS")
    self.frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    self.frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            StopBinding()
        else
            UpdateBindingButtons()
        end
    end)
    UpdateBindingButtons()
    self:RegisterSettingsCategory()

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
    GameTooltip:AddLine("Current shows your active skill. Potential includes bonuses from your configured gear, food, and lure.", 1, 1, 1, true)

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
