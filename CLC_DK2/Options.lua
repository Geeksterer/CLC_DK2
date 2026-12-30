local addonName, ns = ...
if not ns.isDK then return end

local Options = {}
ns.Options = Options

local floor = math.floor
local format = string.format
local cos = math.cos
local sin = math.sin
local rad = math.rad
local deg = math.deg
local atan2 = math.atan2
local ipairs = ipairs
local pairs = pairs
local tostring = tostring

-- Ordered tracker catalog organized by category for clean 2-level 3.3.5a dropdowns
local TRACKER_CATEGORIES = {
    {
        id = "DEBUFFS",
        label = "Diseases & Debuffs",
        items = {
            { key = "FROST_FEVER",   label = "Frost Fever" },
            { key = "BLOOD_PLAGUE",  label = "Blood Plague" },
            { key = "EBON_PLAGUE",   label = "Ebon Plague / Crypt Fever" },
            { key = "CHAINS_OF_ICE", label = "Chains of Ice (Snare)" },
        },
    },
    {
        id = "BUFFS",
        label = "Self Buffs & Procs",
        items = {
            { key = "DESOLATION",      label = "Desolation" },
            { key = "KILLING_MACHINE", label = "Killing Machine Proc" },
            { key = "RIME",            label = "Rime (Freezing Fog)" },
            { key = "UNHOLY_STRENGTH", label = "Unholy Strength (Fallen Crusader)" },
            { key = "BLADE_BARRIER",   label = "Blade Barrier (5% DR)" },
            { key = "BONE_SHIELD",     label = "Bone Shield (Charges / CD)" },
            { key = "HORN_OF_WINTER",  label = "Horn of Winter / Strength of Earth" },
            { key = "GHOUL_FRENZY",    label = "Ghoul Frenzy (Pet Buff)" },
            { key = "PET",             label = "Living Ghoul Status" },
        },
    },
    {
        id = "CONTROL",
        label = "Interrupts & Utility",
        items = {
            { key = "MIND_FREEZE",    label = "Mind Freeze (Interrupt Glow)" },
            { key = "STRANGULATE",    label = "Strangulate" },
            { key = "DEATH_GRIP",     label = "Death Grip" },
            { key = "DARK_COMMAND",   label = "Dark Command (Taunt)" },
            { key = "RUNE_STRIKE",    label = "Rune Strike (Usable / Queued)" },
            { key = "GNAW",           label = "Ghoul Gnaw (Pet Stun)" },
            { key = "HUNGERING_COLD", label = "Hungering Cold" },
        },
    },
    {
        id = "COOLDOWNS",
        label = "Major Cooldowns",
        items = {
            { key = "GARGOYLE",            label = "Summon Gargoyle (Snapshot Glow)" },
            { key = "UNBREAKABLE_ARMOR",   label = "Unbreakable Armor" },
            { key = "BLOOD_TAP",           label = "Blood Tap" },
            { key = "HYSTERIA",            label = "Hysteria" },
            { key = "DANCING_RUNE_WEAPON", label = "Dancing Rune Weapon" },
            { key = "ERW",                 label = "Empower Rune Weapon" },
            { key = "ARMY_OF_THE_DEAD",    label = "Army of the Dead" },
        },
    },
    {
        id = "DEFENSIVES",
        label = "Defensives & Survival",
        items = {
            { key = "AMS",            label = "Anti-Magic Shell (AMS)" },
            { key = "IBF",            label = "Icebound Fortitude (IBF)" },
            { key = "VAMPIRIC_BLOOD", label = "Vampiric Blood" },
            { key = "RUNE_TAP",       label = "Rune Tap" },
            { key = "DEATH_PACT",     label = "Death Pact" },
            { key = "LICHBORNE",      label = "Lichborne" },
            { key = "AMZ",            label = "Anti-Magic Zone (AMZ)" },
        },
    },
    {
        id = "ADAPTIVE",
        label = "Smart Adaptive Slots",
        items = {
            { key = "SPEC_TANK_CD",      label = "Auto Spec Tank CD (VB/UA/Bone)" },
            { key = "SPEC_TANK_UTILITY", label = "Auto Spec Tank Tool (RT/LB/AMZ)" },
            { key = "PVP_CC",            label = "Auto PvP CC (Gnaw/HC/Chains)" },
            { key = "PVP_SURVIVAL",      label = "Auto PvP Survival (LB/AMZ/VB)" },
            { key = "PVP_BURST",         label = "Auto PvP Burst (Garg/UA/Hyst)" },
        },
    },
    {
        id = "ITEMS",
        label = "Items, Potions & Racials",
        items = {
            { key = "ENG_GLOVES",  label = "Engineering Gloves (Slot 10)" },
            { key = "POTION",      label = "Combat Potion (DPS/Tank Auto)" },
            { key = "PVP_TRINKET", label = "PvP Trinket / Every Man" },
            { key = "TRINKET_1",   label = "Trinket 1 (Top)" },
            { key = "TRINKET_2",   label = "Trinket 2 (Bottom)" },
            { key = "RACIAL",      label = "Racial Cooldown" },
        },
    },
}

local TRACKER_LABELS = { NONE = "(Empty / Hidden)" }
for _, cat in ipairs(TRACKER_CATEGORIES) do
    for _, item in ipairs(cat.items) do
        TRACKER_LABELS[item.key] = item.label
    end
end

local VISIBILITY_OPTIONS = {
    { key = "ALWAYS", label = "Always Show" },
    { key = "COMBAT", label = "In Combat Only" },
    { key = "TARGET", label = "Combat or Hostile Target" },
}

local MODE_OVERRIDE_OPTIONS = {
    { key = "AUTO", label = "Auto (Arena/Resil -> Tank -> PvE)" },
    { key = "PVE",  label = "Force PvE DPS" },
    { key = "PVP",  label = "Force PvP Mode" },
    { key = "TANK", label = "Force Tank Mode" },
}

local AMS_MODE_OPTIONS = {
    { key = "SMART",  label = "Smart Raid Soaks (BQL/Sindy/LK)" },
    { key = "BOSS",   label = "All Raid Bosses" },
    { key = "ALWAYS", label = "Always (All Combat)" },
    { key = "OFF",    label = "Off (Never Reserve)" },
}

local POTION_OPTIONS = {
    { key = "SPEED",          label = "Potion of Speed" },
    { key = "INDESTRUCTIBLE", label = "Indestructible Potion" },
}

local TANK_STYLE_OPTIONS = {
    { key = "BALANCED", label = "Balanced (Death Strike / DRM)" },
    { key = "SNAP",     label = "Snap Threat (Icy Touch Spam)" },
}

local SPEC_TABS = {
    { id = "GENERAL", label = "General" },
    { id = "UNHOLY",  label = "Unholy" },
    { id = "FROST",   label = "Frost" },
    { id = "BLOOD",   label = "Blood" },
    { id = "TANK",    label = "Tanking" },
    { id = "PVP",     label = "PvP" },
}

local function GetOptionLabel(list, key)
    for _, opt in ipairs(list) do
        if opt.key == key then
            return opt.label
        end
    end
    return tostring(key or "")
end

local function ApplyLiveRefresh()
    if ns.ModeDetect and ns.ModeDetect.Evaluate then
        ns.ModeDetect:Evaluate(true)
    end
    if ns.UI then
        if ns.UI.ApplyRuneBarLayout then ns.UI:ApplyRuneBarLayout() end
        if ns.UI.UpdateModePill then ns.UI:UpdateModePill() end
        if ns.UI.UpdateRunes then ns.UI:UpdateRunes() end
        if ns.UI.UpdateRunicPower then ns.UI:UpdateRunicPower() end
        if ns.UI.UpdateRPTick then ns.UI:UpdateRPTick() end
        if ns.testMode then
            ns.UI:SetTestMode(true)
        else
            if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
            if ns.UI.UpdateTTD then ns.UI:UpdateTTD() end
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
            if ns.UI.UpdateTargetCastBar then ns.UI:UpdateTargetCastBar() end
            if ns.UI.UpdateVisibility then ns.UI:UpdateVisibility() end
        end
    end
    if not ns.testMode then
        if ns.Trackers and ns.Trackers.Update then
            ns.Trackers:Update()
        end
        if ns.Rotation and ns.Rotation.Update then
            ns.Rotation:Update()
        end
    end
end

-- === MINIMAP BUTTON (Death Coil Icon, Saved Position) ===

local MINIMAP_RADIUS = 80

function Options:UpdateMinimapPosition()
    if not self.minimapBtn then return end
    local angle = (ns.db and ns.db.minimap and ns.db.minimap.angle) or 225
    local a = rad(angle)
    local x = cos(a) * MINIMAP_RADIUS
    local y = sin(a) * MINIMAP_RADIUS
    self.minimapBtn:ClearAllPoints()
    self.minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function Options:UpdateMinimapVisibility()
    if not self.minimapBtn then return end
    if ns.db and ns.db.minimap and ns.db.minimap.hide then
        self.minimapBtn:Hide()
    else
        self.minimapBtn:Show()
    end
end

function Options:CreateMinimapButton()
    if self.minimapBtn then return end

    local btn = CreateFrame("Button", "CLC_DK2_MinimapButton", Minimap)
    btn:SetWidth(31)
    btn:SetHeight(31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetWidth(20)
    bg:SetHeight(20)
    bg:SetPoint("CENTER", btn, "CENTER", 0, 0)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    local dcIcon = (ns.GetSpellIcon and ns:GetSpellIcon(47541)) or "Interface\\Icons\\Spell_Shadow_DeathCoil"
    icon:SetTexture(dcIcon)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetWidth(18)
    icon:SetHeight(18)
    icon:SetPoint("CENTER", btn, "CENTER", 0, 1)
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetWidth(53)
    border:SetHeight(53)
    border:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)

    btn:SetScript("OnMouseDown", function(self)
        self.icon:SetPoint("CENTER", self, "CENTER", 1, 0)
    end)

    btn:SetScript("OnMouseUp", function(self)
        self.icon:SetPoint("CENTER", self, "CENTER", 0, 1)
    end)

    btn:SetScript("OnDragStart", function(self)
        self.isDragging = true
        self:LockHighlight()
        self:SetScript("OnUpdate", function()
            local mx, my = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            mx = mx / scale
            my = my / scale
            local cx, cy = Minimap:GetCenter()
            local angle = deg(atan2(my - cy, mx - cx))
            if angle < 0 then angle = angle + 360 end
            ns.db.minimap.angle = floor(angle + 0.5)
            Options:UpdateMinimapPosition()
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
        self.isDragging = false
        self.icon:SetPoint("CENTER", self, "CENTER", 0, 1)
    end)

    btn:SetScript("OnClick", function(self, button)
        if self.isDragging then return end
        if button == "LeftButton" then
            Options:Toggle()
        elseif button == "RightButton" then
            ns.db.locked = not ns.db.locked
            if ns.UI then ns.UI:SetLocked(ns.db.locked) end
            Options:RefreshActiveTab()
            ns:Print(ns.db.locked and "Frame locked (click-through enabled; Mode pill remains clickable)." or "Frame unlocked. Drag anywhere on the bar to move it.")
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cffc41f3bCLC DK2|r |cff888888v" .. (ns.version or "") .. "|r")
        GameTooltip:AddLine(format("Spec: |cffffffff%s|r  |  Mode: |cffffffff%s|r", tostring(ns.spec or "UNHOLY"), tostring(ns.mode or "PVE")), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cffffff00Left-Click:|r Open / close configuration", 1, 1, 1)
        GameTooltip:AddLine("|cffffff00Right-Click:|r Lock / unlock HUD frame", 1, 1, 1)
        GameTooltip:AddLine("|cffffff00Drag:|r Move minimap button", 1, 1, 1)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.minimapBtn = btn
    self:UpdateMinimapPosition()
    self:UpdateMinimapVisibility()
end

-- === WIDGET HELPERS (3.3.5a Native) ===

local function CreateSectionHeader(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText("|cffea546b" .. text .. "|r")
    return fs
end

local function CreateCheckbox(parent, name, label, tooltip, x, y, getter, setter)
    local cb = CreateFrame("CheckButton", name, parent, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local textObj = _G[name .. "Text"]
    if textObj then
        textObj:SetText(label)
        textObj:SetFontObject("GameFontHighlightSmall")
    end
    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        setter(checked)
        ApplyLiveRefresh()
    end)
    if tooltip then
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, 1, 1, 1)
            GameTooltip:AddLine(tooltip, nil, nil, nil, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    cb.Refresh = function(self)
        self:SetChecked(getter() and true or false)
    end
    return cb
end

local function CreateSlider(parent, name, label, minVal, maxVal, step, width, x, y, suffix, getter, setter)
    local slider = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    slider:SetWidth(width)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)

    local textObj = _G[name .. "Text"]
    local lowObj  = _G[name .. "Low"]
    local highObj = _G[name .. "High"]

    if lowObj then lowObj:SetText(tostring(minVal) .. (suffix or "")) end
    if highObj then highObj:SetText(tostring(maxVal) .. (suffix or "")) end

    local function UpdateTitle(val)
        if not textObj then return end
        if step < 1 then
            if step == 0.5 then
                textObj:SetText(format("%s: |cffffffff%.1f%s|r", label, val, suffix or ""))
            else
                textObj:SetText(format("%s: |cffffffff%.2f%s|r", label, val, suffix or ""))
            end
        else
            textObj:SetText(format("%s: |cffffffff%d%s|r", label, floor(val + 0.5), suffix or ""))
        end
    end

    slider:SetScript("OnValueChanged", function(self, value)
        if self.isRefreshing then return end
        local rounded
        if step < 1 then
            rounded = floor((value / step) + 0.5) * step
            rounded = floor(rounded * 100 + 0.5) / 100
        else
            rounded = floor((value / step) + 0.5) * step
        end
        UpdateTitle(rounded)
        setter(rounded)
        ApplyLiveRefresh()
    end)

    slider.Refresh = function(self)
        self.isRefreshing = true
        local v = getter()
        if v < minVal then v = minVal end
        if v > maxVal then v = maxVal end
        self:SetValue(v)
        UpdateTitle(v)
        self.isRefreshing = false
    end

    return slider
end

local function CreateSimpleDropdown(parent, name, labelText, optionList, width, x, y, getter, setter)
    local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    lbl:SetText(labelText)

    local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", parent, "TOPLEFT", x - 16, y - 14)
    UIDropDownMenu_SetWidth(dd, width)
    UIDropDownMenu_JustifyText(dd, "LEFT")

    UIDropDownMenu_Initialize(dd, function(self, level)
        local current = getter()
        for _, opt in ipairs(optionList) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = opt.label
            info.value = opt.key
            info.checked = (opt.key == current)
            info.func = function()
                setter(opt.key)
                UIDropDownMenu_SetText(dd, opt.label)
                ApplyLiveRefresh()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    dd.Refresh = function(self)
        UIDropDownMenu_SetText(self, GetOptionLabel(optionList, getter()))
    end

    return dd
end

local function CreateTrackerDropdown(parent, name, slotIndex, profileKey, x, y)
    local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 6)
    lbl:SetWidth(44)
    lbl:SetJustifyH("LEFT")
    lbl:SetText(format("Slot %d:", slotIndex))

    local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 34, y)
    UIDropDownMenu_SetWidth(dd, 186)
    UIDropDownMenu_JustifyText(dd, "LEFT")

    UIDropDownMenu_Initialize(dd, function(self, level)
        local current = ns.db.trackers[profileKey][slotIndex] or "NONE"

        if level == 1 then
            local noneInfo = UIDropDownMenu_CreateInfo()
            noneInfo.text = TRACKER_LABELS.NONE
            noneInfo.value = "NONE"
            noneInfo.checked = (current == "NONE")
            noneInfo.func = function()
                ns.db.trackers[profileKey][slotIndex] = "NONE"
                UIDropDownMenu_SetText(dd, TRACKER_LABELS.NONE)
                CloseDropDownMenus()
                ApplyLiveRefresh()
            end
            UIDropDownMenu_AddButton(noneInfo, 1)

            for _, cat in ipairs(TRACKER_CATEGORIES) do
                local catInfo = UIDropDownMenu_CreateInfo()
                catInfo.text = cat.label
                catInfo.value = cat.id
                catInfo.hasArrow = true
                catInfo.notCheckable = true
                UIDropDownMenu_AddButton(catInfo, 1)
            end

        elseif level == 2 then
            local catId = UIDROPDOWNMENU_MENU_VALUE
            for _, cat in ipairs(TRACKER_CATEGORIES) do
                if cat.id == catId then
                    for _, item in ipairs(cat.items) do
                        local itemInfo = UIDropDownMenu_CreateInfo()
                        itemInfo.text = item.label
                        itemInfo.value = item.key
                        itemInfo.checked = (current == item.key)
                        itemInfo.func = function()
                            ns.db.trackers[profileKey][slotIndex] = item.key
                            UIDropDownMenu_SetText(dd, item.label)
                            CloseDropDownMenus()
                            ApplyLiveRefresh()
                        end
                        UIDropDownMenu_AddButton(itemInfo, 2)
                    end
                    break
                end
            end
        end
    end)

    dd.Refresh = function(self)
        local key = ns.db.trackers[profileKey][slotIndex] or "NONE"
        UIDropDownMenu_SetText(self, TRACKER_LABELS[key] or key)
    end

    return dd
end

-- === TAB BUILDERS ===

function Options:BuildGeneralTab(pane)
    local controls = {}

    -- LEFT COLUMN: Frame & Display
    CreateSectionHeader(pane, "Frame & Display", 14, -10)

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_Lock", "Lock Frame (Click-Through)",
        "Prevent dragging and make the HUD click-through. The PVE/PVP/TANK Mode pill stays clickable.",
        12, -30,
        function() return ns.db.locked end,
        function(v)
            ns.db.locked = v
            if ns.UI then ns.UI:SetLocked(v) end
        end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_Minimap", "Show Minimap Button",
        "Display the Death Coil minimap button (Left-click for Config, Right-click to Lock/Unlock, Drag to move).",
        12, -54,
        function() return not (ns.db.minimap and ns.db.minimap.hide) end,
        function(v)
            ns.db.minimap.hide = not v
            Options:UpdateMinimapVisibility()
        end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_RuneBar", "Show Docked 6-Rune Strip",
        "Display the 6 color-coded Blood/Frost/Unholy/Death rune bars directly above the Runic Power bar.",
        12, -78,
        function() return ns.db.showRuneBar ~= false end,
        function(v) ns.db.showRuneBar = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_CastBar", "Show Target Cast Bar & Target Pill",
        "Auto-hiding cast bar above the HUD with a Target-of-Target pill (flashes red on Defile/Polymorph targeting you).",
        12, -102,
        function() return ns.db.showTargetCastBar ~= false end,
        function(v) ns.db.showTargetCastBar = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_ShowTTD", "Show Time-To-Die (TTD) Badge",
        "Show a Heroism/Bloodlust-adjusted TTD readout in PvE and Tank modes once the estimate is certain.",
        12, -126,
        function() return ns.db.showTTD ~= false end,
        function(v) ns.db.showTTD = v end
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_Visibility", "Visibility Rule:",
        VISIBILITY_OPTIONS, 215, 14, -156,
        function() return ns.db.visibility or "ALWAYS" end,
        function(v) ns.db.visibility = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_Scale", "Frame Scale",
        0.5, 2.0, 0.05, 235, 16, -216, "x",
        function() return ns.db.scale or 1.0 end,
        function(v)
            ns.db.scale = v
            if ns.UI then ns.UI:ApplyScale() end
        end
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_Potion", "Tracked DPS Potion:",
        POTION_OPTIONS, 215, 14, -258,
        function() return ns.db.potionChoice or "SPEED" end,
        function(v) ns.db.potionChoice = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_SoE", "Respect Shaman Strength of Earth",
        "Suppress the Missing Horn of Winter alert when a Shaman's Strength of Earth Totem is active (HoW still fills dead GCDs).",
        12, -312,
        function() return ns.db.respectStrengthOfEarth ~= false end,
        function(v) ns.db.respectStrengthOfEarth = v end
    )

    -- Left Info Card
    local leftNote = CreateFrame("Frame", nil, pane)
    leftNote:SetPoint("TOPLEFT", pane, "TOPLEFT", 14, -346)
    leftNote:SetWidth(262)
    leftNote:SetHeight(80)
    leftNote:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    leftNote:SetBackdropColor(0.10, 0.05, 0.06, 0.85)
    leftNote:SetBackdropBorderColor(0.55, 0.18, 0.24, 0.80)
    local leftNoteText = leftNote:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    leftNoteText:SetPoint("TOPLEFT", leftNote, "TOPLEFT", 8, -8)
    leftNoteText:SetPoint("BOTTOMRIGHT", leftNote, "BOTTOMRIGHT", -8, 8)
    leftNoteText:SetJustifyH("LEFT")
    leftNoteText:SetJustifyV("TOP")
    leftNoteText:SetText(
        "|cffea546bAuto AoE & Mode Pill:|r\n" ..
        "Cleave/Pestilence hitting 3+ targets switches to AoE Mode (or /clcdk2 aoe). Left-click the HUD Mode pill to override; Right-click for AUTO."
    )

    -- RIGHT COLUMN: Mode Auto-Detection & Core PvE Rules
    CreateSectionHeader(pane, "Mode Detection & PvE Rules", 298, -10)

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_ModeOverride", "Active Mode Override:",
        MODE_OVERRIDE_OPTIONS, 240, 298, -30,
        function() return ns.db.modeOverride or "AUTO" end,
        function(v)
            if ns.ModeDetect and ns.ModeDetect.SetOverride then
                ns.ModeDetect:SetOverride(v, true)
            else
                ns.db.modeOverride = v
            end
        end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_Resil", "PvP Resilience Threshold",
        0, 1200, 25, 255, 300, -92, "",
        function() return ns.db.pvpResilienceThreshold or 250 end,
        function(v) ns.db.pvpResilienceThreshold = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_WorldPvP", "Detect Open-World Hostile Players",
        "Auto-switch to PvP Mode when targeting a hostile player outside raids and dungeons.",
        296, -130,
        function() return ns.db.pvpDetectOpenWorldTarget ~= false end,
        function(v) ns.db.pvpDetectOpenWorldTarget = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_FrostTank", "Frost Presence Auto-Triggers Tank Mode",
        "Switch to Tank Mode when entering Frost Presence in PvE (never overrides Arena, BG, or PvP Resilience Mode).",
        296, -154,
        function() return ns.db.modeAutoTankFrostPresence ~= false end,
        function(v) ns.db.modeAutoTankFrostPresence = v end
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_AMSMode", "PvE AMS Runic Power Reserve:",
        AMS_MODE_OPTIONS, 240, 298, -186,
        function() return ns.db.amsReserveMode or "SMART" end,
        function(v) ns.db.amsReserveMode = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_AMSRP", "AMS Reserved RP (When Off CD)",
        0, 60, 5, 255, 300, -250, " RP",
        function() return ns.db.amsReserveRP or 20 end,
        function(v) ns.db.amsReserveRP = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_DisRef", "Disease Refresh",
        1.0, 6.0, 0.5, 118, 300, -304, "s",
        function() return ns.db.diseaseRefresh or 2.5 end,
        function(v) ns.db.diseaseRefresh = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_DisTTD", "Min TTD (Dis.)",
        0, 20, 1, 118, 437, -304, "s",
        function() return ns.db.diseaseMinTTD or 9 end,
        function(v) ns.db.diseaseMinTTD = v end
    )

    -- Live Diagnostics Card (Glyphs & Resilience)
    local diagBox = CreateFrame("Frame", nil, pane)
    diagBox:SetPoint("TOPLEFT", pane, "TOPLEFT", 298, -346)
    diagBox:SetWidth(270)
    diagBox:SetHeight(80)
    diagBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    diagBox:SetBackdropColor(0.08, 0.05, 0.06, 0.85)
    diagBox:SetBackdropBorderColor(0.55, 0.18, 0.24, 0.80)
    local diagText = diagBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    diagText:SetPoint("TOPLEFT", diagBox, "TOPLEFT", 8, -8)
    diagText:SetPoint("BOTTOMRIGHT", diagBox, "BOTTOMRIGHT", -8, 8)
    diagText:SetJustifyH("LEFT")
    diagText:SetJustifyV("TOP")
    diagBox.Refresh = function()
        local res = (ns.ModeDetect and ns.ModeDetect:GetResilience()) or 0
        local g = ns.glyphs or {}
        diagText:SetText(format(
            "|cffea546bLive Auto-Detection:|r\n" ..
            "Mode: |cffffffff%s|r (%s) | Resil: |cffffffff%d|r\n" ..
            "Presence: |cffffffff%s|r\n" ..
            "Glyphs: Disease=%s  FS=%s  HB=%s",
            tostring(ns.mode or "PVE"), tostring(ns.modeReason or "?"), res,
            tostring(ns.presence or "NONE"),
            g.disease and "|cff66ff88Yes|r" or "|cff888888No|r",
            g.frostStrike and "|cff66ff88Yes|r" or "|cff888888No|r",
            g.howlingBlast and "|cff66ff88Yes|r" or "|cff888888No|r"
        ))
    end
    controls[#controls + 1] = diagBox

    pane.controls = controls
end

function Options:BuildProfileTab(pane, profileKey, titleText)
    local controls = {}

    CreateSectionHeader(pane, titleText .. " Settings", 14, -10)

    if profileKey == "UNHOLY" then
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_UH_DnD", "Weave Death and Decay in Single-Target",
            "Include Death and Decay in single-target Unholy PvE priority (recommended for Morbidity / DnD-weaving specs).",
            12, -30,
            function() return ns.db.unholyWeaveDnD == true end,
            function(v) ns.db.unholyWeaveDnD = v end
        )
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_UH_GF", "Maintain Ghoul Frenzy (If Talented)",
            "Suggest Ghoul Frenzy on Unholy runes whenever talented with a living pet and buff <= 2.5s.",
            12, -56,
            function() return ns.db.unholyTrackGhoulFrenzy ~= false end,
            function(v) ns.db.unholyTrackGhoulFrenzy = v end
        )
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_UH_Garg", "Gargoyle Snapshot Glow (Fallen Crusader + Haste)",
            "Pulse the Summon Gargoyle tracker orange when off CD (>=60 RP) with Unholy Strength and a Haste buff active.",
            12, -82,
            function() return ns.db.unholyGargoyleSnapshotGlow ~= false end,
            function(v) ns.db.unholyGargoyleSnapshotGlow = v end
        )

    elseif profileKey == "FROST" then
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_FR_KM", "Prioritize Frost Strike on Killing Machine",
            "Elevate Frost Strike above Obliterate and Rime Howling Blast when Killing Machine procs (respects AMS RP reserve).",
            12, -32,
            function() return ns.db.frostKMOnFS ~= false end,
            function(v) ns.db.frostKMOnFS = v end
        )
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_FR_Sync", "Keep Blood Runes Paired (Blood of the North)",
            "Spend native Blood runes cleanly for Death Rune conversions while holding 1 rune for Glyph of Disease Pestilence.",
            12, -62,
            function() return ns.db.frostSyncBloodRunes ~= false end,
            function(v) ns.db.frostSyncBloodRunes = v end
        )
        local info = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        info:SetPoint("TOPLEFT", pane, "TOPLEFT", 312, -34)
        info:SetWidth(256)
        info:SetJustifyH("LEFT")
        info:SetText("|cffaaaaaaAuto-detects Glyph of Disease, Glyph of Frost Strike (32 RP), Glyph of Howling Blast, and Annihilation.|r")

    elseif profileKey == "BLOOD" then
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_BL_HS", "Use Heart Strike (Auto-Fallback to Blood Strike)",
            "Spend Blood and Death Rune Mastery runes on Heart Strike when talented; automatically falls back to Blood Strike if untalented.",
            12, -36,
            function() return ns.db.bloodUseHeartStrike ~= false end,
            function(v) ns.db.bloodUseHeartStrike = v end
        )
        local info = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        info:SetPoint("TOPLEFT", pane, "TOPLEFT", 16, -68)
        info:SetWidth(548)
        info:SetJustifyH("LEFT")
        info:SetText("|cffaaaaaaModels Death Rune Mastery: Death Strike consumes native F+U runes only, preserving all Death Runes for your 4x Heart Strike cycle.|r")

    elseif profileKey == "TANK" then
        controls[#controls + 1] = CreateSimpleDropdown(
            pane, "CLC_DK2_Opt_TankStyle", "Tanking Style (Blood / Frost / Unholy):",
            TANK_STYLE_OPTIONS, 225, 14, -28,
            function() return ns.db.tankStyle or "BALANCED" end,
            function(v) ns.db.tankStyle = v end
        )
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_TankRS", "Highlight Off-GCD Rune Strike",
            "Surface Rune Strike in Priority Slot 1 whenever usable (>=20 RP) and not yet queued.",
            12, -80,
            function() return ns.db.tankTrackRuneStrike ~= false end,
            function(v) ns.db.tankTrackRuneStrike = v end
        )
        controls[#controls + 1] = CreateSimpleDropdown(
            pane, "CLC_DK2_Opt_TankPot", "Tracked Tank Potion:",
            POTION_OPTIONS, 225, 298, -28,
            function() return ns.db.tankPotionChoice or "INDESTRUCTIBLE" end,
            function(v) ns.db.tankPotionChoice = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_TankDSHP", "DS Heal HP%",
            40, 100, 5, 118, 300, -86, "%",
            function() return ns.db.tankDeathStrikeHP or 80 end,
            function(v) ns.db.tankDeathStrikeHP = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_TankRP", "Tank RP Bank",
            0, 60, 5, 118, 438, -86, "",
            function() return ns.db.tankReserveRP or 20 end,
            function(v) ns.db.tankReserveRP = v end
        )

    elseif profileKey == "PVP" then
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_PvP_Chains", "Use Chains of Ice for Frost Fever",
            "Suggest Chains of Ice instead of Icy Touch in PvP Mode to apply Frost Fever and snare simultaneously.",
            12, -30,
            function() return ns.db.pvpUseChainsOfIce ~= false end,
            function(v) ns.db.pvpUseChainsOfIce = v end
        )
        controls[#controls + 1] = CreateCheckbox(
            pane, "CLC_DK2_Opt_PvP_Bone", "Prioritize Bone Shield Maintenance",
            "Keep Bone Shield high priority whenever talented, missing, and off cooldown in PvP.",
            12, -56,
            function() return ns.db.pvpBoneShieldPriority ~= false end,
            function(v) ns.db.pvpBoneShieldPriority = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_PvP_RP", "PvP RP Reserve (AMS/IBF/Pact)",
            0, 60, 5, 240, 16, -92, " RP",
            function() return ns.db.pvpRPReserve or 20 end,
            function(v) ns.db.pvpRPReserve = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_PvP_DSHP", "Defensive Death Strike HP%",
            35, 95, 5, 245, 300, -44, "%",
            function() return ns.db.pvpDeathStrikeHP or 70 end,
            function(v) ns.db.pvpDeathStrikeHP = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_PvP_LichHP", "Lichborne Self-Heal DC HP%",
            50, 100, 5, 245, 300, -92, "%",
            function() return ns.db.pvpLichborneHealHP or 85 end,
            function(v) ns.db.pvpLichborneHealHP = v end
        )
    end

    -- Subtle divider between Settings and 12-Slot Tracker Grid
    local sep = pane:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(0.72, 0.22, 0.28, 0.42)
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", pane, "TOPLEFT", 12, -118)
    sep:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -12, -118)

    -- 12 Configurable Tracker Slots (Left 1-6 | Right 7-12)
    CreateSectionHeader(pane, "Left Grid - Slots 1-6 (Diseases & Control)", 14, -126)
    CreateSectionHeader(pane, "Right Grid - Slots 7-12 (CDs & Survival)", 298, -126)

    for i = 1, 6 do
        local rowY = -146 - ((i - 1) * 34)
        controls[#controls + 1] = CreateTrackerDropdown(
            pane, "CLC_DK2_Opt_" .. profileKey .. "_Slot" .. i, i, profileKey, 14, rowY
        )
    end

    for i = 7, 12 do
        local rowY = -146 - ((i - 7) * 34)
        controls[#controls + 1] = CreateTrackerDropdown(
            pane, "CLC_DK2_Opt_" .. profileKey .. "_Slot" .. i, i, profileKey, 298, rowY
        )
    end

    -- Per-Profile Reset Button
    local resetBtn = CreateFrame("Button", nil, pane, "UIPanelButtonTemplate")
    resetBtn:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -12, 10)
    resetBtn:SetWidth(220)
    resetBtn:SetHeight(22)
    resetBtn:SetText("Reset " .. titleText .. " Slots to Default")
    resetBtn:SetScript("OnClick", function()
        local def = ns.defaults.trackers[profileKey]
        if def then
            for i = 1, 12 do
                ns.db.trackers[profileKey][i] = def[i]
            end
        end
        Options:RefreshActiveTab()
        ApplyLiveRefresh()
        ns:Print(titleText .. " tracker slots reset to default.")
    end)

    pane.controls = controls
end

-- === MAIN CONFIG FRAME ===

function Options:SelectTab(tabId)
    self.activeTab = tabId
    CloseDropDownMenus()

    for id, pane in pairs(self.panes) do
        if id == tabId then
            pane:Show()
        else
            pane:Hide()
        end
    end

    for id, btn in pairs(self.tabButtons) do
        if id == tabId then
            btn:SetBackdropColor(0.36, 0.09, 0.14, 1.0)
            btn:SetBackdropBorderColor(0.95, 0.28, 0.38, 1.0)
            btn.label:SetTextColor(1, 0.92, 0.45, 1)
        else
            btn:SetBackdropColor(0.11, 0.07, 0.09, 0.92)
            btn:SetBackdropBorderColor(0.45, 0.16, 0.22, 0.85)
            btn.label:SetTextColor(0.85, 0.85, 0.90, 1)
        end
    end

    self:RefreshActiveTab()
end

function Options:RefreshActiveTab()
    if not self.frame then return end

    if self.specBadge then
        local pts = ns.talentPoints or { 0, 0, 0 }
        self.specBadge:SetText(format("Spec: |cffea546b%s|r (%d/%d/%d)  |  Mode: |cffffffff%s|r",
            tostring(ns.spec or "UNHOLY"), pts[1] or 0, pts[2] or 0, pts[3] or 0, tostring(ns.mode or "PVE")))
    end

    if self.testBtn then
        self.testBtn:SetText(ns.testMode and "Test Mode: ON" or "Test Mode: OFF")
    end

    local pane = self.panes[self.activeTab]
    if pane and pane.controls then
        for _, ctrl in ipairs(pane.controls) do
            if ctrl.Refresh then
                ctrl:Refresh()
            end
        end
    end
end

function Options:BuildWindow()
    if self.frame then return end

    local f = CreateFrame("Frame", "CLC_DK2_OptionsFrame", UIParent)
    f:SetWidth(620)
    f:SetHeight(555)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 16, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.06, 0.04, 0.06, 0.96)
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetScript("OnShow", function()
        Options:RefreshActiveTab()
    end)
    f:SetScript("OnHide", function()
        CloseDropDownMenus()
    end)
    f:Hide()

    tinsert(UISpecialFrames, "CLC_DK2_OptionsFrame")
    self.frame = f

    -- Title & Version (from .toc)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -16)
    title:SetText("|cffc41f3bCLC DK2|r |cff888888v" .. (ns.version or "") .. "|r")

    local specBadge = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    specBadge:SetPoint("TOPRIGHT", f, "TOPRIGHT", -42, -20)
    self.specBadge = specBadge

    local closeX = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeX:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)

    -- 6 Navigation Tabs (6 * 92 + 5 * 6 = 582px inside 584px usable width)
    self.tabButtons = {}
    self.panes = {}

    local tabWidth = 92
    local tabGap = 6
    local tabStartX = 18

    for idx, tab in ipairs(SPEC_TABS) do
        local btn = CreateFrame("Button", "CLC_DK2_OptTab_" .. tab.id, f)
        btn:SetWidth(tabWidth)
        btn:SetHeight(24)
        btn:SetPoint("TOPLEFT", f, "TOPLEFT", tabStartX + (idx - 1) * (tabWidth + tabGap), -44)
        btn:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("CENTER", btn, "CENTER", 0, 0)
        lbl:SetText(tab.label)
        btn.label = lbl
        btn:SetScript("OnClick", function()
            Options:SelectTab(tab.id)
        end)
        self.tabButtons[tab.id] = btn

        local pane = CreateFrame("Frame", "CLC_DK2_OptPane_" .. tab.id, f)
        pane:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -72)
        pane:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 44)
        pane:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        pane:SetBackdropColor(0.04, 0.03, 0.04, 0.92)
        pane:SetBackdropBorderColor(0.55, 0.18, 0.24, 0.90)
        pane:Hide()
        self.panes[tab.id] = pane
    end

    self:BuildGeneralTab(self.panes.GENERAL)
    self:BuildProfileTab(self.panes.UNHOLY, "UNHOLY", "Unholy PvE")
    self:BuildProfileTab(self.panes.FROST,  "FROST",  "Frost PvE")
    self:BuildProfileTab(self.panes.BLOOD,  "BLOOD",  "Blood PvE")
    self:BuildProfileTab(self.panes.TANK,   "TANK",   "Tanking")
    self:BuildProfileTab(self.panes.PVP,    "PVP",    "PvP")

    -- Footer Controls
    local testBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    testBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 14)
    testBtn:SetWidth(128)
    testBtn:SetHeight(22)
    testBtn:SetText("Test Mode: OFF")
    testBtn:SetScript("OnClick", function()
        ns.testMode = not ns.testMode
        if ns.UI then ns.UI:SetTestMode(ns.testMode) end
        Options:RefreshActiveTab()
    end)
    self.testBtn = testBtn

    local resetPosBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetPosBtn:SetPoint("LEFT", testBtn, "RIGHT", 8, 0)
    resetPosBtn:SetWidth(156)
    resetPosBtn:SetHeight(22)
    resetPosBtn:SetText("Reset Position & Scale")
    resetPosBtn:SetScript("OnClick", function()
        ns.db.scale = 1.0
        ns.db.position = { point = "CENTER", relPoint = "CENTER", x = 0, y = -160 }
        if ns.UI then
            ns.UI:ApplyScale()
            ns.UI:ResetPosition()
        end
        Options:RefreshActiveTab()
        ns:Print("Position and scale reset to default.")
    end)

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    closeBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 14)
    closeBtn:SetWidth(90)
    closeBtn:SetHeight(22)
    closeBtn:SetText("Close")
    closeBtn:SetScript("OnClick", function()
        f:Hide()
    end)

    self:SelectTab("GENERAL")
end

-- Lightweight Blizzard Interface Options launcher (Esc -> Interface -> AddOns -> CLC DK2)
function Options:RegisterBlizzardPanel()
    if self.blizzPanel then return end

    local panel = CreateFrame("Frame", "CLC_DK2_BlizzOptionsPanel", UIParent)
    panel.name = "CLC DK2"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffc41f3bCLC DK2|r  |cff888888v" .. (ns.version or "") .. "|r")

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    sub:SetWidth(540)
    sub:SetJustifyH("LEFT")
    sub:SetText("Predictive 6-rune priority queue, 12-slot per-profile tracker, and automatic PvE / Tanking / PvP mode switching for Unholy, Frost, and Blood Death Knights.\n\nUse the button below, click the Death Coil minimap button, or type /clcdk2 config to open the movable configuration window.")

    local openBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    openBtn:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -18)
    openBtn:SetWidth(210)
    openBtn:SetHeight(26)
    openBtn:SetText("Open CLC DK2 Config")
    openBtn:SetScript("OnClick", function()
        HideUIPanel(InterfaceOptionsFrame)
        Options:Show()
    end)

    local testBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    testBtn:SetPoint("LEFT", openBtn, "RIGHT", 12, 0)
    testBtn:SetWidth(150)
    testBtn:SetHeight(26)
    testBtn:SetText("Toggle Test Mode")
    testBtn:SetScript("OnClick", function()
        ns.testMode = not ns.testMode
        if ns.UI then ns.UI:SetTestMode(ns.testMode) end
        Options:RefreshActiveTab()
    end)

    InterfaceOptions_AddCategory(panel)
    self.blizzPanel = panel
end

function Options:Show(tabId)
    if not self.frame then
        self:BuildWindow()
    end
    if tabId and self.panes[tabId] then
        self:SelectTab(tabId)
    else
        self:RefreshActiveTab()
    end
    self.frame:Show()
end

function Options:Toggle()
    if not self.frame then
        self:BuildWindow()
    end
    if self.frame:IsShown() then
        self.frame:Hide()
    else
        self:Show()
    end
end

-- Initialize Blizzard Interface Options entry & Minimap button once SavedVariables are ready
local initFrame = CreateFrame("Frame", "CLC_DK2_OptionsInit")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    Options:RegisterBlizzardPanel()
    Options:CreateMinimapButton()
end)
