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
local tonumber = tonumber
local tostring = tostring
local tinsert = table.insert
local tsort = table.sort
local strlower = string.lower
local strmatch = string.match
local strfind = string.find
local gmatch = string.gmatch
local strtrim = strtrim
local type = type
local GetSpellInfo = GetSpellInfo
local GetInventoryItemTexture = GetInventoryItemTexture

local NUM_SLOTS = ns.NUM_TRACKER_SLOTS or 16
local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Complete 3.3.5a Death Knight built-in tracker catalog (all categories & items sorted alphabetically)
local TRACKER_CATEGORIES = {
    {
        id = "DEFENSIVES",
        label = "Defensives & Survival",
        allowCustom = true,
        items = {
            { key = "AMS",            label = "Anti-Magic Shell (AMS)" },
            { key = "AMZ",            label = "Anti-Magic Zone (AMZ)" },
            { key = "BLADE_BARRIER",  label = "Blade Barrier (5% DR)" },
            { key = "BONE_SHIELD",    label = "Bone Shield (Charges / CD)" },
            { key = "DEATH_PACT",     label = "Death Pact" },
            { key = "IBF",            label = "Icebound Fortitude (IBF)" },
            { key = "LICHBORNE",      label = "Lichborne" },
            { key = "RUNE_TAP",       label = "Rune Tap" },
            { key = "VAMPIRIC_BLOOD", label = "Vampiric Blood" },
        },
    },
    {
        id = "DEBUFFS",
        label = "Diseases & Debuffs",
        allowCustom = true,
        items = {
            { key = "BLOOD_PLAGUE",  label = "Blood Plague" },
            { key = "CHAINS_OF_ICE", label = "Chains of Ice (Snare)" },
            { key = "DESECRATION",   label = "Desecration" },
            { key = "EBON_PLAGUE",   label = "Ebon Plague / Crypt Fever" },
            { key = "FROST_FEVER",   label = "Frost Fever" },
            { key = "MARK_OF_BLOOD", label = "Mark of Blood" },
            { key = "RAZORICE",      label = "Razorice (Frost Vulnerability)" },
            { key = "UNHOLY_BLIGHT", label = "Unholy Blight" },
        },
    },
    {
        id = "GHOUL",
        label = "Ghoul & Pet",
        allowCustom = true,
        items = {
            { key = "GHOUL_FRENZY", label = "Ghoul Frenzy (Pet Buff)" },
            { key = "GHOUL_HUDDLE", label = "Ghoul Huddle (Pet CD)" },
            { key = "GHOUL_LEAP",   label = "Ghoul Leap (Pet CD)" },
            { key = "GNAW",         label = "Gnaw (Pet Stun)" },
            { key = "PET",          label = "Living Ghoul Status" },
        },
    },
    {
        id = "CONTROL",
        label = "Interrupts & Utility",
        allowCustom = true,
        items = {
            { key = "DARK_COMMAND",   label = "Dark Command (Taunt)" },
            { key = "DEATH_GATE",     label = "Death Gate" },
            { key = "DEATH_GRIP",     label = "Death Grip" },
            { key = "HUNGERING_COLD", label = "Hungering Cold" },
            { key = "MIND_FREEZE",    label = "Mind Freeze (Interrupt Glow)" },
            { key = "PATH_OF_FROST",  label = "Path of Frost" },
            { key = "RAISE_ALLY",     label = "Raise Ally" },
            { key = "STRANGULATE",    label = "Strangulate" },
        },
    },
    {
        id = "ITEMS",
        label = "Items, Potions & Racials",
        allowCustom = true,
        items = {
            { key = "POTION",      label = "Combat Potion (DPS/Tank Auto)" },
            { key = "ENG_GLOVES",  label = "Engineering Gloves (Slot 10)" },
            { key = "PVP_TRINKET", label = "PvP Trinket / Every Man" },
            { key = "RACIAL",      label = "Racial Cooldown" },
            { key = "TRINKET_1",   label = "Trinket 1 (Top)" },
            { key = "TRINKET_2",   label = "Trinket 2 (Bottom)" },
        },
    },
    {
        id = "COOLDOWNS",
        label = "Major Cooldowns",
        allowCustom = true,
        items = {
            { key = "ARMY_OF_THE_DEAD",    label = "Army of the Dead" },
            { key = "BLOOD_TAP",           label = "Blood Tap" },
            { key = "DANCING_RUNE_WEAPON", label = "Dancing Rune Weapon" },
            { key = "ERW",                 label = "Empower Rune Weapon" },
            { key = "HYSTERIA",            label = "Hysteria" },
            { key = "RAISE_DEAD_CD",       label = "Raise Dead (CD)" },
            { key = "GARGOYLE",            label = "Summon Gargoyle (Snapshot Glow)" },
            { key = "UNBREAKABLE_ARMOR",   label = "Unbreakable Armor" },
        },
    },
    {
        id = "PRESENCES",
        label = "Presences",
        allowCustom = true,
        items = {
            { key = "ACTIVE_PRESENCE", label = "Active Presence (Auto)" },
            { key = "BLOOD_PRESENCE",  label = "Blood Presence" },
            { key = "FROST_PRESENCE",  label = "Frost Presence" },
            { key = "UNHOLY_PRESENCE", label = "Unholy Presence" },
        },
    },
    {
        id = "ROTATION",
        label = "Rotational & Rune Abilities",
        allowCustom = true,
        items = {
            { key = "BLOOD_BOIL",       label = "Blood Boil" },
            { key = "BLOOD_STRIKE",     label = "Blood Strike" },
            { key = "CORPSE_EXPLOSION", label = "Corpse Explosion" },
            { key = "DEATH_AND_DECAY",  label = "Death and Decay" },
            { key = "DEATH_COIL",       label = "Death Coil" },
            { key = "DEATH_STRIKE",     label = "Death Strike" },
            { key = "FROST_STRIKE",     label = "Frost Strike" },
            { key = "HEART_STRIKE",     label = "Heart Strike" },
            { key = "HOWLING_BLAST",    label = "Howling Blast" },
            { key = "ICY_TOUCH",        label = "Icy Touch" },
            { key = "OBLITERATE",       label = "Obliterate" },
            { key = "PESTILENCE",       label = "Pestilence" },
            { key = "PLAGUE_STRIKE",    label = "Plague Strike" },
            { key = "RUNE_STRIKE",      label = "Rune Strike (Usable / Queued)" },
            { key = "SCOURGE_STRIKE",   label = "Scourge Strike" },
        },
    },
    {
        id = "BUFFS",
        label = "Self Buffs & Procs",
        allowCustom = true,
        items = {
            { key = "ABOMINATIONS_MIGHT",  label = "Abomination's Might" },
            { key = "CINDERGLACIER",       label = "Cinderglacier" },
            { key = "DESOLATION",          label = "Desolation" },
            { key = "HORN_OF_WINTER",      label = "Horn of Winter / Strength of Earth" },
            { key = "ICY_TALONS",          label = "Icy Talons" },
            { key = "IMPROVED_ICY_TALONS", label = "Improved Icy Talons" },
            { key = "KILLING_MACHINE",     label = "Killing Machine Proc" },
            { key = "RIME",                label = "Rime (Freezing Fog)" },
            { key = "SCENT_OF_BLOOD",      label = "Scent of Blood" },
            { key = "T10_BLOOD_ARMOR",     label = "T10 Blood Armor (4pc Tank)" },
            { key = "T10_ADVANTAGE",       label = "T10 DPS Advantage (4pc)" },
            { key = "UNHOLY_STRENGTH",     label = "Unholy Strength (Fallen Crusader)" },
        },
    },
    {
        id = "ADAPTIVE",
        label = "Smart Adaptive Slots",
        allowCustom = false,
        items = {
            { key = "PVP_BURST",         label = "Auto PvP Burst (Garg/UA/Hyst)" },
            { key = "PVP_CC",            label = "Auto PvP CC (Gnaw/HC/Chains)" },
            { key = "PVP_SURVIVAL",      label = "Auto PvP Survival (LB/AMZ/VB)" },
            { key = "SPEC_TANK_CD",      label = "Auto Spec Tank CD (VB/UA/Bone)" },
            { key = "SPEC_TANK_UTILITY", label = "Auto Spec Tank Tool (RT/LB/AMZ)" },
        },
    },
}

-- Guarantee strict alphabetical order for categories and built-in items at load time
tsort(TRACKER_CATEGORIES, function(a, b)
    return strlower(a.label) < strlower(b.label)
end)

local TRACKER_LABELS = { NONE = "(Empty / Hidden)" }
local CATEGORY_LABELS = {}
local CUSTOM_CATEGORY_OPTIONS = {}

for _, cat in ipairs(TRACKER_CATEGORIES) do
    tsort(cat.items, function(a, b)
        return strlower(a.label) < strlower(b.label)
    end)
    CATEGORY_LABELS[cat.id] = cat.label
    if cat.allowCustom then
        tinsert(CUSTOM_CATEGORY_OPTIONS, { key = cat.id, label = cat.label })
    end
    for _, item in ipairs(cat.items) do
        TRACKER_LABELS[item.key] = item.label
    end
end

local CUSTOM_MODE_OPTIONS = {
    { key = "AUTO",        label = "Auto (Buff / Debuff / CD)" },
    { key = "BUFF",        label = "Player Buff (Proc / Trinket / Sigil)" },
    { key = "DEBUFF_MINE", label = "Target Debuff (Cast by You)" },
    { key = "DEBUFF_ANY",  label = "Target Debuff (Any Caster)" },
    { key = "CD",          label = "Spell Cooldown Only" },
}

local CUSTOM_MODE_SHORT = {
    AUTO        = "Auto",
    BUFF        = "Buff",
    DEBUFF_MINE = "My Debuff",
    DEBUFF_ANY  = "Any Debuff",
    CD          = "Cooldown",
}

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
    { id = "CUSTOM",  label = "Custom" },
}

local function GetOptionLabel(list, key)
    for _, opt in ipairs(list) do
        if opt.key == key then
            return opt.label
        end
    end
    return tostring(key or "")
end

-- Category filter list for the Searchable Tracker Picker (All Categories + sorted categories)
local PICKER_CATEGORY_OPTIONS = {
    { key = "ALL", label = "All Categories" },
}
for _, cat in ipairs(TRACKER_CATEGORIES) do
    tinsert(PICKER_CATEGORY_OPTIONS, { key = cat.id, label = cat.label })
end

-- Fallback spell IDs for tracker keys whose key name differs from ns.Spells
local TRACKER_ICON_SPELL_IDS = {
    RIME              = 59052,
    PET               = 46584,
    RAISE_DEAD_CD     = 46584,
    ACTIVE_PRESENCE   = 48266,
    ENG_GLOVES        = 54758,
    POTION            = 53908,
    PVP_TRINKET       = 42292,
    RACIAL            = 20572,
    SPEC_TANK_CD      = 55233,
    SPEC_TANK_UTILITY = 48982,
    PVP_CC            = 47481,
    PVP_SURVIVAL      = 49039,
    PVP_BURST         = 49206,
}

-- Resolve display label for any tracker key (including dynamic CUSTOM_<spellID>)
local function GetTrackerDisplayLabel(key)
    if not key or key == "NONE" then
        return TRACKER_LABELS.NONE
    end
    if TRACKER_LABELS[key] then
        return TRACKER_LABELS[key]
    end
    local customID = strmatch(key, "^CUSTOM_(%d+)$")
    if customID then
        local idNum = tonumber(customID)
        local cfg = ns.db and ns.db.customTrackers and ns.db.customTrackers[idNum]
        local liveName = GetSpellInfo(idNum)
        local dispName = (liveName and liveName ~= "") and liveName or (cfg and cfg.name) or ("Spell " .. customID)
        return dispName .. " [" .. customID .. "]"
    end
    return tostring(key)
end

-- Resolve crisp preview icon for any tracker key (built-in, dynamic slot, or CUSTOM_<spellID>)
local function GetTrackerDisplayIcon(key)
    if not key or key == "NONE" then
        return nil
    end

    local customID = strmatch(key, "^CUSTOM_(%d+)$")
    if customID then
        local _, _, icon = GetSpellInfo(tonumber(customID))
        return icon or QUESTION_ICON
    end

    if key == "TRINKET_1" then
        return (GetInventoryItemTexture and GetInventoryItemTexture("player", 13)) or QUESTION_ICON
    elseif key == "TRINKET_2" then
        return (GetInventoryItemTexture and GetInventoryItemTexture("player", 14)) or QUESTION_ICON
    end

    if ns.Spells and ns.Spells[key] and ns.Spells[key].icon then
        return ns.Spells[key].icon
    end

    local fallbackID = TRACKER_ICON_SPELL_IDS[key]
    if fallbackID then
        local _, _, icon = GetSpellInfo(fallbackID)
        return icon or QUESTION_ICON
    end

    return QUESTION_ICON
end

-- Build filtered, strictly A-Z sorted list of built-in + custom trackers for the Searchable Picker
local function BuildFilteredPickerItems(queryText, categoryFilter)
    local results = {}
    local tokens = {}
    local q = strlower(strtrim(queryText or ""))
    if q ~= "" then
        for tok in gmatch(q, "%S+") do
            tinsert(tokens, tok)
        end
    end

    local function MatchesTokens(haystack)
        if #tokens == 0 then return true end
        for i = 1, #tokens do
            if not strfind(haystack, tokens[i], 1, true) then
                return false
            end
        end
        return true
    end

    for _, cat in ipairs(TRACKER_CATEGORIES) do
        if not categoryFilter or categoryFilter == "ALL" or categoryFilter == cat.id then
            local catLow = strlower(cat.label)
            for _, item in ipairs(cat.items) do
                local hay = strlower(item.label) .. " " .. catLow .. " " .. strlower(item.key)
                if MatchesTokens(hay) then
                    tinsert(results, {
                        key = item.key,
                        label = item.label,
                        catLabel = cat.label,
                        sortKey = strlower(item.label),
                        isCustom = false,
                    })
                end
            end
        end
    end

    local customMap = ns.db and ns.db.customTrackers
    if customMap then
        for idKey, cfg in pairs(customMap) do
            if type(cfg) == "table" then
                local catId = cfg.category or "BUFFS"
                if not categoryFilter or categoryFilter == "ALL" or categoryFilter == catId then
                    local idNum = tonumber(cfg.id or idKey)
                    if idNum then
                        local liveName = GetSpellInfo(idNum)
                        local dispName = (liveName and liveName ~= "") and liveName or (cfg.name or ("Spell " .. idNum))
                        local fullLabel = dispName .. " [" .. idNum .. "]"
                        local catLabel = CATEGORY_LABELS[catId] or catId
                        local hay = strlower(fullLabel) .. " " .. strlower(catLabel) .. " custom " .. tostring(idNum)
                        if MatchesTokens(hay) then
                            tinsert(results, {
                                key = "CUSTOM_" .. idNum,
                                label = fullLabel,
                                catLabel = catLabel,
                                sortKey = strlower(dispName),
                                isCustom = true,
                            })
                        end
                    end
                end
            end
        end
    end

    tsort(results, function(a, b)
        if a.sortKey == b.sortKey then
            return strlower(a.label) < strlower(b.label)
        end
        return a.sortKey < b.sortKey
    end)

    return results
end

local function ApplyLiveRefresh()
    if ns.ModeDetect and ns.ModeDetect.Evaluate then
        ns.ModeDetect:Evaluate(true)
    end
    if ns.UI then
        if ns.UI.ApplyRuneBarLayout then ns.UI:ApplyRuneBarLayout() end
        if ns.UI.UpdateModePill then ns.UI:UpdateModePill() end
        if ns.UI.UpdateRunes then ns.UI:UpdateRunes() end
        if ns.UI.UpdateSwingTimer then ns.UI:UpdateSwingTimer() end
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

local function CreateSimpleDropdown(parent, name, labelText, optionList, width, x, y, getter, setter, liveRefresh)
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
                if liveRefresh ~= false then
                    ApplyLiveRefresh()
                end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    dd.Refresh = function(self)
        UIDropDownMenu_SetText(self, GetOptionLabel(optionList, getter()))
    end

    return dd
end

-- === REUSABLE SEARCHABLE TRACKER PICKER POPUP ===

local PICKER_VISIBLE_ROWS = 11
local PICKER_ROW_HEIGHT = 24

function Options:HideTrackerPicker()
    if self.pickerFrame and self.pickerFrame:IsShown() then
        self.pickerFrame:Hide()
    end
end

function Options:BuildTrackerPicker()
    if self.pickerFrame then return end

    local pf = CreateFrame("Frame", "CLC_DK2_TrackerPickerFrame", UIParent)
    pf:SetWidth(468)
    pf:SetHeight(404)
    pf:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    pf:SetFrameStrata("FULLSCREEN_DIALOG")
    pf:SetMovable(true)
    pf:EnableMouse(true)
    pf:SetClampedToScreen(true)
    pf:RegisterForDrag("LeftButton")
    pf:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 16, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    pf:SetBackdropColor(0.06, 0.04, 0.06, 0.98)
    pf:SetScript("OnDragStart", pf.StartMoving)
    pf:SetScript("OnDragStop", pf.StopMovingOrSizing)
    pf:SetScript("OnHide", function()
        CloseDropDownMenus()
        if Options.pickerSearchBox then
            Options.pickerSearchBox:ClearFocus()
        end
    end)
    pf:Hide()

    tinsert(UISpecialFrames, "CLC_DK2_TrackerPickerFrame")
    self.pickerFrame = pf
    self.pickerTarget = { profileKey = "UNHOLY", profileTitle = "Unholy PvE", slotIndex = 1 }
    self.pickerCategory = "ALL"
    self.pickerResults = {}

    local title = pf:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", pf, "TOPLEFT", 16, -15)
    title:SetText("|cffea546bSelect Tracker|r")
    self.pickerTitle = title

    local closeX = CreateFrame("Button", nil, pf, "UIPanelCloseButton")
    closeX:SetPoint("TOPRIGHT", pf, "TOPRIGHT", -6, -6)

    -- Search Input Row
    local searchLbl = pf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    searchLbl:SetPoint("TOPLEFT", pf, "TOPLEFT", 16, -42)
    searchLbl:SetText("Search:")

    local searchBox = CreateFrame("EditBox", "CLC_DK2_PickerSearchBox", pf, "InputBoxTemplate")
    searchBox:SetPoint("TOPLEFT", pf, "TOPLEFT", 68, -38)
    searchBox:SetWidth(274)
    searchBox:SetHeight(22)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(48)
    self.pickerSearchBox = searchBox

    local placeholder = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    placeholder:SetPoint("LEFT", searchBox, "LEFT", 6, 0)
    placeholder:SetText("Type ability, category, or Spell ID...")
    self.pickerPlaceholder = placeholder

    local clearBtn = CreateFrame("Button", "CLC_DK2_PickerClearBtn", pf, "UIPanelButtonTemplate")
    clearBtn:SetPoint("LEFT", searchBox, "RIGHT", 10, 0)
    clearBtn:SetWidth(98)
    clearBtn:SetHeight(22)
    clearBtn:SetText("Clear Slot")
    clearBtn:SetScript("OnClick", function()
        local tgt = Options.pickerTarget
        if tgt and ns.db and ns.db.trackers and ns.db.trackers[tgt.profileKey] then
            ns.db.trackers[tgt.profileKey][tgt.slotIndex] = "NONE"
            Options:HideTrackerPicker()
            Options:RefreshActiveTab()
            ApplyLiveRefresh()
        end
    end)

    searchBox:SetScript("OnTextChanged", function(selfBox)
        local txt = selfBox:GetText() or ""
        if txt == "" then
            placeholder:Show()
        else
            placeholder:Hide()
        end
        Options:RefreshPickerList()
    end)

    searchBox:SetScript("OnEscapePressed", function()
        Options:HideTrackerPicker()
    end)

    searchBox:SetScript("OnEnterPressed", function()
        local res = Options.pickerResults
        if res and #res >= 1 then
            local pick = res[1]
            local tgt = Options.pickerTarget
            if tgt and ns.db and ns.db.trackers and ns.db.trackers[tgt.profileKey] then
                ns.db.trackers[tgt.profileKey][tgt.slotIndex] = pick.key
                Options:HideTrackerPicker()
                Options:RefreshActiveTab()
                ApplyLiveRefresh()
            end
        end
    end)

    -- Category Filter Row
    local catLbl = pf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    catLbl:SetPoint("TOPLEFT", pf, "TOPLEFT", 16, -72)
    catLbl:SetText("Filter:")

    local catDD = CreateFrame("Frame", "CLC_DK2_PickerCatDD", pf, "UIDropDownMenuTemplate")
    catDD:SetPoint("TOPLEFT", pf, "TOPLEFT", 50, -64)
    UIDropDownMenu_SetWidth(catDD, 210)
    UIDropDownMenu_JustifyText(catDD, "LEFT")
    UIDropDownMenu_Initialize(catDD, function(selfDD, level)
        for _, opt in ipairs(PICKER_CATEGORY_OPTIONS) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = opt.label
            info.value = opt.key
            info.checked = (opt.key == Options.pickerCategory)
            info.func = function()
                Options.pickerCategory = opt.key
                UIDropDownMenu_SetText(catDD, opt.label)
                Options:RefreshPickerList()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    UIDropDownMenu_SetText(catDD, "All Categories")
    self.pickerCatDD = catDD

    local countText = pf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    countText:SetPoint("TOPRIGHT", pf, "TOPRIGHT", -18, -72)
    countText:SetJustifyH("RIGHT")
    countText:SetTextColor(0.70, 0.70, 0.75, 1)
    countText:SetText("")
    self.pickerCountText = countText

    -- Scrollable Match List
    local listBg = CreateFrame("Frame", "CLC_DK2_PickerListBg", pf)
    listBg:SetPoint("TOPLEFT", pf, "TOPLEFT", 14, -96)
    listBg:SetPoint("BOTTOMRIGHT", pf, "BOTTOMRIGHT", -14, 16)
    listBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    listBg:SetBackdropColor(0.03, 0.02, 0.04, 0.94)
    listBg:SetBackdropBorderColor(0.48, 0.16, 0.22, 0.90)

    local noMatch = listBg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    noMatch:SetPoint("CENTER", listBg, "CENTER", 0, 0)
    noMatch:SetText("|cff888888No matching abilities found.|r")
    noMatch:Hide()
    self.pickerNoMatch = noMatch

    local scrollFrame = CreateFrame("ScrollFrame", "CLC_DK2_PickerScrollFrame", listBg, "FauxScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", listBg, "TOPLEFT", 4, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", listBg, "BOTTOMRIGHT", -26, 6)
    scrollFrame:SetScript("OnVerticalScroll", function(selfScroll, offset)
        FauxScrollFrame_OnVerticalScroll(selfScroll, offset, PICKER_ROW_HEIGHT, function()
            Options:UpdatePickerScrollRows()
        end)
    end)
    self.pickerScrollFrame = scrollFrame

    self.pickerRows = {}
    for i = 1, PICKER_VISIBLE_ROWS do
        local row = CreateFrame("Button", "CLC_DK2_PickerRow" .. i, listBg)
        row:SetPoint("TOPLEFT", listBg, "TOPLEFT", 6, -6 - ((i - 1) * PICKER_ROW_HEIGHT))
        row:SetWidth(404)
        row:SetHeight(PICKER_ROW_HEIGHT - 1)

        local rBg = row:CreateTexture(nil, "BACKGROUND")
        rBg:SetAllPoints(row)
        row.bg = rBg

        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture(0.85, 0.24, 0.34, 0.28)
        hl:SetAllPoints(row)

        local rIcon = row:CreateTexture(nil, "ARTWORK")
        rIcon:SetPoint("LEFT", row, "LEFT", 4, 0)
        rIcon:SetWidth(18)
        rIcon:SetHeight(18)
        rIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.icon = rIcon

        local rName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rName:SetPoint("LEFT", rIcon, "RIGHT", 6, 0)
        rName:SetWidth(226)
        rName:SetJustifyH("LEFT")
        row.nameText = rName

        local rCat = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        rCat:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        rCat:SetWidth(142)
        rCat:SetJustifyH("RIGHT")
        row.catText = rCat

        row:SetScript("OnClick", function(selfRow)
            if not selfRow.itemKey then return end
            local tgt = Options.pickerTarget
            if tgt and ns.db and ns.db.trackers and ns.db.trackers[tgt.profileKey] then
                ns.db.trackers[tgt.profileKey][tgt.slotIndex] = selfRow.itemKey
                Options:HideTrackerPicker()
                Options:RefreshActiveTab()
                ApplyLiveRefresh()
            end
        end)

        row:Hide()
        self.pickerRows[i] = row
    end
end

function Options:OpenTrackerPicker(profileKey, profileTitle, slotIndex)
    self:BuildTrackerPicker()

    self.pickerTarget.profileKey = profileKey
    self.pickerTarget.profileTitle = profileTitle or profileKey
    self.pickerTarget.slotIndex = slotIndex
    self.pickerCategory = "ALL"

    if self.pickerTitle then
        self.pickerTitle:SetText(format("|cffea546bSelect Tracker|r - |cffffffff%s|r (Slot %d)",
            tostring(profileTitle or profileKey), slotIndex))
    end
    if self.pickerCatDD then
        UIDropDownMenu_SetText(self.pickerCatDD, "All Categories")
    end
    if self.pickerSearchBox then
        self.pickerSearchBox:SetText("")
    end
    if self.pickerPlaceholder then
        self.pickerPlaceholder:Show()
    end

    self.pickerFrame:ClearAllPoints()
    if self.frame and self.frame:IsShown() then
        self.pickerFrame:SetPoint("CENTER", self.frame, "CENTER", 0, 10)
    else
        self.pickerFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end

    self:RefreshPickerList()
    self.pickerFrame:Show()
    if self.pickerSearchBox then
        self.pickerSearchBox:SetFocus()
    end
end

function Options:RefreshPickerList()
    if not self.pickerFrame then return end
    local query = (self.pickerSearchBox and self.pickerSearchBox:GetText()) or ""
    self.pickerResults = BuildFilteredPickerItems(query, self.pickerCategory)

    if self.pickerScrollFrame then
        FauxScrollFrame_SetOffset(self.pickerScrollFrame, 0)
        local sb = _G["CLC_DK2_PickerScrollFrameScrollBar"]
        if sb then sb:SetValue(0) end
    end

    if self.pickerCountText then
        self.pickerCountText:SetText(format("%d matches", #self.pickerResults))
    end
    if self.pickerNoMatch then
        if #self.pickerResults == 0 then
            self.pickerNoMatch:Show()
        else
            self.pickerNoMatch:Hide()
        end
    end

    self:UpdatePickerScrollRows()
end

function Options:UpdatePickerScrollRows()
    if not self.pickerScrollFrame or not self.pickerRows then return end
    local list = self.pickerResults or {}
    local total = #list

    local tgt = self.pickerTarget
    local currentKey = (tgt and ns.db and ns.db.trackers and ns.db.trackers[tgt.profileKey]
        and ns.db.trackers[tgt.profileKey][tgt.slotIndex]) or "NONE"

    FauxScrollFrame_Update(self.pickerScrollFrame, total, PICKER_VISIBLE_ROWS, PICKER_ROW_HEIGHT)
    local offset = FauxScrollFrame_GetOffset(self.pickerScrollFrame) or 0

    for i = 1, PICKER_VISIBLE_ROWS do
        local row = self.pickerRows[i]
        local item = list[i + offset]
        if item then
            local isSelected = (item.key == currentKey)
            row.itemKey = item.key
            row.icon:SetTexture(GetTrackerDisplayIcon(item.key) or QUESTION_ICON)

            if isSelected then
                row.bg:SetTexture(0.38, 0.12, 0.18, 0.78)
                row.nameText:SetText("|cffffe266" .. item.label .. "|r")
            else
                if ((i + offset) % 2) == 0 then
                    row.bg:SetTexture(0.11, 0.06, 0.08, 0.42)
                else
                    row.bg:SetTexture(0.07, 0.04, 0.05, 0.30)
                end
                if item.isCustom then
                    row.nameText:SetText("|cff66ffcc" .. item.label .. "|r")
                else
                    row.nameText:SetText("|cffffffff" .. item.label .. "|r")
                end
            end
            row.catText:SetText(item.catLabel or "")
            row:Show()
        else
            row.itemKey = nil
            row:Hide()
        end
    end
end

-- Compact clickable [Icon] Ability Name slot button (opens Searchable Picker on Left-Click, clears on Right-Click)
local function CreateTrackerSlotButton(parent, name, slotIndex, profileKey, profileTitle, x, y)
    local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 5)
    lbl:SetWidth(44)
    lbl:SetJustifyH("LEFT")
    lbl:SetText(format("Slot %d:", slotIndex))

    local btn = CreateFrame("Button", name, parent)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 46, y)
    btn:SetWidth(232)
    btn:SetHeight(24)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    btn:SetBackdropColor(0.08, 0.05, 0.07, 0.94)
    btn:SetBackdropBorderColor(0.46, 0.18, 0.24, 0.88)

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(0.90, 0.28, 0.38, 0.20)
    hl:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    hl:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("LEFT", btn, "LEFT", 4, 0)
    icon:SetWidth(16)
    icon:SetHeight(16)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    btn.icon = icon

    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    text:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    text:SetJustifyH("LEFT")
    btn.text = text

    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            ns.db.trackers[profileKey][slotIndex] = "NONE"
            btn:Refresh()
            ApplyLiveRefresh()
        else
            Options:OpenTrackerPicker(profileKey, profileTitle, slotIndex)
        end
    end)

    btn:SetScript("OnEnter", function(selfBtn)
        GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
        local key = ns.db.trackers[profileKey][slotIndex] or "NONE"
        GameTooltip:AddLine(format("|cffea546bSlot %d:|r |cffffffff%s|r", slotIndex, GetTrackerDisplayLabel(key)))
        GameTooltip:AddLine("|cffffff00Left-Click:|r Search & select tracker", 0.9, 0.9, 0.9)
        GameTooltip:AddLine("|cffffff00Right-Click:|r Clear slot (Empty)", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    btn.Refresh = function(selfBtn)
        local key = ns.db.trackers[profileKey][slotIndex] or "NONE"
        local ico = GetTrackerDisplayIcon(key)
        if ico then
            selfBtn.icon:SetTexture(ico)
            selfBtn.icon:SetAlpha(1)
        else
            selfBtn.icon:SetTexture(0.05, 0.04, 0.06, 0.85)
            selfBtn.icon:SetAlpha(0.6)
        end

        local disp = GetTrackerDisplayLabel(key)
        if key == "NONE" then
            selfBtn.text:SetText("|cff777777" .. disp .. "|r")
            selfBtn:SetBackdropBorderColor(0.32, 0.16, 0.20, 0.72)
        elseif strmatch(key, "^CUSTOM_") then
            selfBtn.text:SetText("|cff66ffcc" .. disp .. "|r")
            selfBtn:SetBackdropBorderColor(0.28, 0.65, 0.55, 0.90)
        else
            selfBtn.text:SetText("|cffffffff" .. disp .. "|r")
            selfBtn:SetBackdropBorderColor(0.52, 0.20, 0.26, 0.90)
        end
    end

    return btn
end

-- === TAB BUILDERS ===

function Options:BuildGeneralTab(pane)
    local controls = {}

    -- LEFT COLUMN: Frame & Display
    CreateSectionHeader(pane, "Frame & Display", 14, -10)

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_Lock", "Lock Frame (Click-Through)",
        "Prevent dragging and make the HUD click-through. The PVE/PVP/TANK Mode pill stays clickable.",
        12, -28,
        function() return ns.db.locked end,
        function(v)
            ns.db.locked = v
            if ns.UI then ns.UI:SetLocked(v) end
        end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_Minimap", "Show Minimap Button",
        "Display the Death Coil minimap button (Left-click for Config, Right-click to Lock/Unlock, Drag to move).",
        12, -50,
        function() return not (ns.db.minimap and ns.db.minimap.hide) end,
        function(v)
            ns.db.minimap.hide = not v
            Options:UpdateMinimapVisibility()
        end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_RuneBar", "Show Docked 6-Rune Strip",
        "Display the 6 color-coded Blood/Frost/Unholy/Death rune bars directly above the Runic Power bar.",
        12, -72,
        function() return ns.db.showRuneBar ~= false end,
        function(v) ns.db.showRuneBar = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_SwingTimer", "Show Melee Swing Timer Bar",
        "Display a slim Main-Hand swing timer bar (tracks haste changes & highlights cyan when Rune Strike is queued).",
        12, -94,
        function() return ns.db.showSwingTimer ~= false end,
        function(v) ns.db.showSwingTimer = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_CastBar", "Show Target Cast Bar & Target Pill",
        "Auto-hiding cast bar above the HUD with a Target-of-Target pill (flashes red on Defile/Polymorph targeting you).",
        12, -116,
        function() return ns.db.showTargetCastBar ~= false end,
        function(v) ns.db.showTargetCastBar = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_ShowTTD", "Show Time-To-Die (TTD) Badge",
        "Show a Heroism/Bloodlust-adjusted TTD readout in PvE and Tank modes once the estimate is certain.",
        12, -138,
        function() return ns.db.showTTD ~= false end,
        function(v) ns.db.showTTD = v end
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_Visibility", "Visibility Rule:",
        VISIBILITY_OPTIONS, 225, 14, -168,
        function() return ns.db.visibility or "ALWAYS" end,
        function(v) ns.db.visibility = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_Scale", "Frame Scale",
        0.5, 2.0, 0.05, 245, 16, -228, "x",
        function() return ns.db.scale or 1.0 end,
        function(v)
            ns.db.scale = v
            if ns.UI then ns.UI:ApplyScale() end
        end
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_Potion", "Tracked DPS Potion:",
        POTION_OPTIONS, 225, 14, -270,
        function() return ns.db.potionChoice or "SPEED" end,
        function(v) ns.db.potionChoice = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_SoE", "Respect Shaman Strength of Earth",
        "Suppress the Missing Horn of Winter alert when a Shaman's Strength of Earth Totem is active (HoW still fills dead GCDs).",
        12, -324,
        function() return ns.db.respectStrengthOfEarth ~= false end,
        function(v) ns.db.respectStrengthOfEarth = v end
    )

    -- Left Info Card
    local leftNote = CreateFrame("Frame", nil, pane)
    leftNote:SetPoint("TOPLEFT", pane, "TOPLEFT", 14, -360)
    leftNote:SetWidth(272)
    leftNote:SetHeight(112)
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
        "Cleave/Pestilence hitting 3+ targets enters AoE Mode (or /clcdk2 aoe). Left-click the HUD Mode pill to override; Right-click for AUTO.\n\n" ..
        "|cffea546b16 Tracker Slots & Custom IDs:|r\n" ..
        "Use the Custom tab to add any 3.3.5a Spell ID (trinket procs, sigils, buffs) to any tracker dropdown."
    )

    -- RIGHT COLUMN: Mode Auto-Detection & Core PvE Rules
    CreateSectionHeader(pane, "Mode Detection & PvE Rules", 306, -10)

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_ModeOverride", "Active Mode Override:",
        MODE_OVERRIDE_OPTIONS, 248, 306, -30,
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
        0, 1200, 25, 265, 308, -94, "",
        function() return ns.db.pvpResilienceThreshold or 250 end,
        function(v) ns.db.pvpResilienceThreshold = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_WorldPvP", "Detect Open-World Hostile Players",
        "Auto-switch to PvP Mode when targeting a hostile player outside raids and dungeons.",
        304, -132,
        function() return ns.db.pvpDetectOpenWorldTarget ~= false end,
        function(v) ns.db.pvpDetectOpenWorldTarget = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        pane, "CLC_DK2_Opt_FrostTank", "Frost Presence Auto-Triggers Tank Mode",
        "Switch to Tank Mode when entering Frost Presence in PvE (never overrides Arena, BG, or PvP Resilience Mode).",
        304, -156,
        function() return ns.db.modeAutoTankFrostPresence ~= false end,
        function(v) ns.db.modeAutoTankFrostPresence = v end
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_AMSMode", "PvE AMS Runic Power Reserve:",
        AMS_MODE_OPTIONS, 248, 306, -188,
        function() return ns.db.amsReserveMode or "SMART" end,
        function(v) ns.db.amsReserveMode = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_AMSRP", "AMS Reserved RP (When Off CD)",
        0, 60, 5, 265, 308, -252, " RP",
        function() return ns.db.amsReserveRP or 20 end,
        function(v) ns.db.amsReserveRP = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_DisRef", "Disease Refresh",
        1.5, 8.0, 0.5, 122, 308, -308, "s",
        function() return ns.db.diseaseRefresh or 5.0 end,
        function(v) ns.db.diseaseRefresh = v end
    )

    controls[#controls + 1] = CreateSlider(
        pane, "CLC_DK2_Opt_DisTTD", "Min TTD (Dis.)",
        0, 20, 1, 122, 450, -308, "s",
        function() return ns.db.diseaseMinTTD or 9 end,
        function(v) ns.db.diseaseMinTTD = v end
    )

    -- Live Diagnostics Card
    local diagBox = CreateFrame("Frame", nil, pane)
    diagBox:SetPoint("TOPLEFT", pane, "TOPLEFT", 306, -360)
    diagBox:SetWidth(278)
    diagBox:SetHeight(112)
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
        local customCnt = 0
        if ns.db and ns.db.customTrackers then
            for _ in pairs(ns.db.customTrackers) do customCnt = customCnt + 1 end
        end
        diagText:SetText(format(
            "|cffea546bLive Auto-Detection:|r\n" ..
            "Mode: |cffffffff%s|r (%s)\n" ..
            "Resilience: |cffffffff%d|r  |  Presence: |cffffffff%s|r\n" ..
            "Glyphs: Disease=%s  FS=%s  HB=%s\n" ..
            "Custom Spell IDs Saved: |cffffffff%d|r",
            tostring(ns.mode or "PVE"), tostring(ns.modeReason or "?"),
            res, tostring(ns.presence or "NONE"),
            g.disease and "|cff66ff88Yes|r" or "|cff888888No|r",
            g.frostStrike and "|cff66ff88Yes|r" or "|cff888888No|r",
            g.howlingBlast and "|cff66ff88Yes|r" or "|cff888888No|r",
            customCnt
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
        info:SetPoint("TOPLEFT", pane, "TOPLEFT", 316, -34)
        info:SetWidth(266)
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
        info:SetWidth(560)
        info:SetJustifyH("LEFT")
        info:SetText("|cffaaaaaaModels Death Rune Mastery: Death Strike consumes native F+U runes only, preserving all Death Runes for your 4x Heart Strike cycle.|r")

    elseif profileKey == "TANK" then
        controls[#controls + 1] = CreateSimpleDropdown(
            pane, "CLC_DK2_Opt_TankStyle", "Tanking Style (Blood / Frost / Unholy):",
            TANK_STYLE_OPTIONS, 232, 14, -28,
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
            POTION_OPTIONS, 232, 306, -28,
            function() return ns.db.tankPotionChoice or "INDESTRUCTIBLE" end,
            function(v) ns.db.tankPotionChoice = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_TankDSHP", "DS Heal HP%",
            40, 100, 5, 122, 308, -86, "%",
            function() return ns.db.tankDeathStrikeHP or 80 end,
            function(v) ns.db.tankDeathStrikeHP = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_TankRP", "Tank RP Bank",
            0, 60, 5, 122, 448, -86, "",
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
            0, 60, 5, 248, 16, -92, " RP",
            function() return ns.db.pvpRPReserve or 20 end,
            function(v) ns.db.pvpRPReserve = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_PvP_DSHP", "Defensive Death Strike HP%",
            35, 95, 5, 255, 308, -44, "%",
            function() return ns.db.pvpDeathStrikeHP or 70 end,
            function(v) ns.db.pvpDeathStrikeHP = v end
        )
        controls[#controls + 1] = CreateSlider(
            pane, "CLC_DK2_Opt_PvP_LichHP", "Lichborne Self-Heal DC HP%",
            50, 100, 5, 255, 308, -92, "%",
            function() return ns.db.pvpLichborneHealHP or 85 end,
            function(v) ns.db.pvpLichborneHealHP = v end
        )
    end

    -- Subtle divider between Settings and 16-Slot Tracker Grid
    local sep = pane:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(0.72, 0.22, 0.28, 0.42)
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", pane, "TOPLEFT", 12, -118)
    sep:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -12, -118)

    -- 16 Configurable Tracker Slots (Left 4x2: Slots 1-8 | Right 4x2: Slots 9-16)
    CreateSectionHeader(pane, "Left Grid 4x2 - Slots 1-8 (Click to Search)", 14, -126)
    CreateSectionHeader(pane, "Right Grid 4x2 - Slots 9-16 (Right-Click: Clear)", 306, -126)

    for i = 1, 8 do
        local rowY = -146 - ((i - 1) * 32)
        controls[#controls + 1] = CreateTrackerSlotButton(
            pane, "CLC_DK2_Opt_" .. profileKey .. "_Slot" .. i, i, profileKey, titleText, 14, rowY
        )
    end

    for i = 9, 16 do
        local rowY = -146 - ((i - 9) * 32)
        controls[#controls + 1] = CreateTrackerSlotButton(
            pane, "CLC_DK2_Opt_" .. profileKey .. "_Slot" .. i, i, profileKey, titleText, 306, rowY
        )
    end

    -- Per-Profile Reset Button
    local resetBtn = CreateFrame("Button", nil, pane, "UIPanelButtonTemplate")
    resetBtn:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -12, 10)
    resetBtn:SetWidth(230)
    resetBtn:SetHeight(22)
    resetBtn:SetText("Reset " .. titleText .. " Slots to Default")
    resetBtn:SetScript("OnClick", function()
        local def = ns.defaults.trackers[profileKey]
        if def then
            for i = 1, NUM_SLOTS do
                ns.db.trackers[profileKey][i] = def[i] or "NONE"
            end
        end
        Options:RefreshActiveTab()
        ApplyLiveRefresh()
        ns:Print(titleText .. " tracker slots reset to default.")
    end)

    pane.controls = controls
end

-- === CUSTOM SPELL IDs TAB ===

local CUSTOM_LIST_VISIBLE_ROWS = 8
local CUSTOM_LIST_ROW_HEIGHT = 28

function Options:BuildCustomTab(pane)
    local controls = {}

    self.customDraft = {
        category = "BUFFS",
        mode = "AUTO",
    }
    self.customSortedList = {}

    CreateSectionHeader(pane, "Add Custom Spell ID Tracker", 14, -10)

    local desc = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", pane, "TOPLEFT", 14, -28)
    desc:SetWidth(568)
    desc:SetJustifyH("LEFT")
    desc:SetText("|cffaaaaaaAdd any 3.3.5a Spell ID (trinket procs, sigils, raid buffs, or abilities) and choose which tracker dropdown category it appears in. All custom spells sort alphabetically inside their category.|r")

    -- Spell ID EditBox + Live Preview
    local idLabel = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    idLabel:SetPoint("TOPLEFT", pane, "TOPLEFT", 14, -64)
    idLabel:SetText("Spell ID:")

    local idBox = CreateFrame("EditBox", "CLC_DK2_Opt_CustomIDBox", pane, "InputBoxTemplate")
    idBox:SetPoint("TOPLEFT", pane, "TOPLEFT", 72, -60)
    idBox:SetWidth(92)
    idBox:SetHeight(22)
    idBox:SetAutoFocus(false)
    idBox:SetNumeric(true)
    idBox:SetMaxLetters(7)
    self.customIDBox = idBox

    local previewBg = CreateFrame("Frame", nil, pane)
    previewBg:SetPoint("LEFT", idBox, "RIGHT", 12, 0)
    previewBg:SetWidth(308)
    previewBg:SetHeight(26)
    previewBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    previewBg:SetBackdropColor(0.08, 0.05, 0.07, 0.90)
    previewBg:SetBackdropBorderColor(0.45, 0.18, 0.24, 0.85)

    local previewIcon = previewBg:CreateTexture(nil, "ARTWORK")
    previewIcon:SetPoint("LEFT", previewBg, "LEFT", 4, 0)
    previewIcon:SetWidth(18)
    previewIcon:SetHeight(18)
    previewIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    previewIcon:SetTexture(QUESTION_ICON)

    local previewText = previewBg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    previewText:SetPoint("LEFT", previewIcon, "RIGHT", 6, 0)
    previewText:SetPoint("RIGHT", previewBg, "RIGHT", -6, 0)
    previewText:SetJustifyH("LEFT")
    previewText:SetText("|cff888888Enter a Spell ID to preview...|r")

    local addBtn = CreateFrame("Button", "CLC_DK2_Opt_CustomAddBtn", pane, "UIPanelButtonTemplate")
    addBtn:SetPoint("LEFT", previewBg, "RIGHT", 8, 0)
    addBtn:SetWidth(90)
    addBtn:SetHeight(24)
    addBtn:SetText("Add Spell")

    local statusLine = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusLine:SetPoint("TOPLEFT", pane, "TOPLEFT", 14, -148)
    statusLine:SetWidth(568)
    statusLine:SetJustifyH("LEFT")
    statusLine:SetText("")

    local function UpdatePreview()
        local raw = idBox:GetText()
        local idNum = tonumber(raw)
        if not idNum or idNum <= 0 then
            previewIcon:SetTexture(QUESTION_ICON)
            previewText:SetText("|cff888888Enter a Spell ID to preview...|r")
            return
        end
        local sName, _, sIcon = GetSpellInfo(idNum)
        if sName and sName ~= "" then
            previewIcon:SetTexture(sIcon or QUESTION_ICON)
            previewText:SetText(format("|cff66ff88%s|r  |cffaaaaaa(%d)|r", sName, idNum))
        else
            previewIcon:SetTexture(QUESTION_ICON)
            previewText:SetText(format("|cffff5555Spell ID %d not found in 3.3.5a|r", idNum))
        end
    end

    local function DoAddSpell()
        local idNum = tonumber(idBox:GetText())
        if not idNum or idNum <= 0 then
            statusLine:SetText("|cffff5555Please enter a numeric Spell ID first.|r")
            return
        end
        local ok, result = ns:AddCustomTracker(idNum, self.customDraft.category, self.customDraft.mode)
        if ok then
            local catLbl = CATEGORY_LABELS[self.customDraft.category] or self.customDraft.category
            statusLine:SetText(format("|cff66ff88Added %s [%d] to %s (%s).|r",
                result, idNum, catLbl, CUSTOM_MODE_SHORT[self.customDraft.mode] or self.customDraft.mode))
            idBox:SetText("")
            idBox:ClearFocus()
            UpdatePreview()
            self:RefreshCustomList()
            ApplyLiveRefresh()
        else
            statusLine:SetText("|cffff5555" .. tostring(result) .. "|r")
        end
    end

    idBox:SetScript("OnTextChanged", UpdatePreview)
    idBox:SetScript("OnEnterPressed", DoAddSpell)
    idBox:SetScript("OnEscapePressed", function(selfBox) selfBox:ClearFocus() end)
    addBtn:SetScript("OnClick", DoAddSpell)

    -- Dropdowns: Target Category & Tracking Mode
    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_CustomCat", "Appears In Category Dropdown (Sorted A-Z):",
        CUSTOM_CATEGORY_OPTIONS, 250, 14, -96,
        function() return self.customDraft.category end,
        function(v) self.customDraft.category = v end,
        false
    )

    controls[#controls + 1] = CreateSimpleDropdown(
        pane, "CLC_DK2_Opt_CustomMode", "Tracking Mode:",
        CUSTOM_MODE_OPTIONS, 250, 306, -96,
        function() return self.customDraft.mode end,
        function(v) self.customDraft.mode = v end,
        false
    )

    -- Divider
    local sep = pane:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(0.72, 0.22, 0.28, 0.42)
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", pane, "TOPLEFT", 12, -168)
    sep:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -12, -168)

    local listHeader = CreateSectionHeader(pane, "Saved Custom Spell IDs (0)", 14, -176)
    self.customListHeader = listHeader

    -- Scrollable List Container
    local listBox = CreateFrame("Frame", "CLC_DK2_Opt_CustomListBox", pane)
    listBox:SetPoint("TOPLEFT", pane, "TOPLEFT", 14, -198)
    listBox:SetWidth(572)
    listBox:SetHeight((CUSTOM_LIST_VISIBLE_ROWS * CUSTOM_LIST_ROW_HEIGHT) + 12)
    listBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    listBox:SetBackdropColor(0.03, 0.02, 0.04, 0.92)
    listBox:SetBackdropBorderColor(0.45, 0.16, 0.22, 0.85)

    local emptyHint = listBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    emptyHint:SetPoint("CENTER", listBox, "CENTER", 0, 0)
    emptyHint:SetWidth(520)
    emptyHint:SetJustifyH("CENTER")
    emptyHint:SetText(
        "|cff888888No custom Spell IDs added yet.|r\n\n" ..
        "|cffaaaaaaExamples for 3.3.5a Death Knights:|r\n" ..
        "Sigil of Virulence: |cffffffff67383|r   |   Death's Verdict (H): |cffffffff67773|r   |   Sharpened Twilight Scale (H): |cffffffff75456|r\n" ..
        "DBW Strength (H): |cffffffff71561|r   |   DBW Haste (H): |cffffffff71559|r   |   DBW Crit (H): |cffffffff71556|r"
    )
    self.customEmptyHint = emptyHint

    local scrollFrame = CreateFrame("ScrollFrame", "CLC_DK2_Opt_CustomScrollFrame", listBox, "FauxScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", listBox, "TOPLEFT", 4, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", listBox, "BOTTOMRIGHT", -26, 6)
    scrollFrame:SetScript("OnVerticalScroll", function(selfScroll, offset)
        FauxScrollFrame_OnVerticalScroll(selfScroll, offset, CUSTOM_LIST_ROW_HEIGHT, function()
            Options:UpdateCustomScrollRows()
        end)
    end)
    self.customScrollFrame = scrollFrame

    self.customRows = {}
    for i = 1, CUSTOM_LIST_VISIBLE_ROWS do
        local row = CreateFrame("Frame", "CLC_DK2_Opt_CustomRow" .. i, listBox)
        row:SetPoint("TOPLEFT", listBox, "TOPLEFT", 6, -6 - ((i - 1) * CUSTOM_LIST_ROW_HEIGHT))
        row:SetWidth(536)
        row:SetHeight(CUSTOM_LIST_ROW_HEIGHT - 2)

        local rBg = row:CreateTexture(nil, "BACKGROUND")
        rBg:SetAllPoints(row)
        if (i % 2) == 0 then
            rBg:SetTexture(0.12, 0.06, 0.08, 0.45)
        else
            rBg:SetTexture(0.08, 0.04, 0.06, 0.35)
        end

        local rIcon = row:CreateTexture(nil, "ARTWORK")
        rIcon:SetPoint("LEFT", row, "LEFT", 4, 0)
        rIcon:SetWidth(20)
        rIcon:SetHeight(20)
        rIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.icon = rIcon

        local rName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rName:SetPoint("LEFT", rIcon, "RIGHT", 6, 0)
        rName:SetWidth(218)
        rName:SetJustifyH("LEFT")
        row.nameText = rName

        local rMeta = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rMeta:SetPoint("LEFT", rName, "RIGHT", 6, 0)
        rMeta:SetWidth(208)
        rMeta:SetJustifyH("LEFT")
        row.metaText = rMeta

        local rDel = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        rDel:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        rDel:SetWidth(64)
        rDel:SetHeight(20)
        rDel:SetText("Remove")
        rDel:SetScript("OnClick", function()
            if row.spellID then
                local removedName = row.spellName or tostring(row.spellID)
                ns:RemoveCustomTracker(row.spellID)
                statusLine:SetText(format("|cffffcc66Removed %s [%d] (any slots using it were cleared).|r", removedName, row.spellID))
                Options:RefreshCustomList()
                ApplyLiveRefresh()
            end
        end)
        row.delBtn = rDel

        row:Hide()
        self.customRows[i] = row
    end

    -- Refresh hook so switching to the Custom tab always updates the list
    local listRefresher = {
        Refresh = function()
            UpdatePreview()
            Options:RefreshCustomList()
        end,
    }
    controls[#controls + 1] = listRefresher

    pane.controls = controls
end

function Options:RefreshCustomList()
    local list = {}
    local customMap = ns.db and ns.db.customTrackers
    if customMap then
        for idKey, cfg in pairs(customMap) do
            if type(cfg) == "table" then
                local idNum = tonumber(cfg.id or idKey)
                if idNum then
                    local liveName, _, liveIcon = GetSpellInfo(idNum)
                    local dispName = (liveName and liveName ~= "") and liveName or (cfg.name or ("Spell " .. idNum))
                    tinsert(list, {
                        id = idNum,
                        name = dispName,
                        icon = liveIcon or QUESTION_ICON,
                        category = cfg.category or "BUFFS",
                        mode = cfg.mode or "AUTO",
                        sortKey = strlower(dispName),
                    })
                end
            end
        end
    end

    tsort(list, function(a, b)
        if a.sortKey == b.sortKey then
            return a.id < b.id
        end
        return a.sortKey < b.sortKey
    end)

    self.customSortedList = list

    if self.customListHeader then
        self.customListHeader:SetText(format("|cffea546bSaved Custom Spell IDs (%d)|r", #list))
    end
    if self.customEmptyHint then
        if #list == 0 then
            self.customEmptyHint:Show()
        else
            self.customEmptyHint:Hide()
        end
    end

    self:UpdateCustomScrollRows()
end

function Options:UpdateCustomScrollRows()
    if not self.customScrollFrame or not self.customRows then return end
    local list = self.customSortedList or {}
    local total = #list

    FauxScrollFrame_Update(self.customScrollFrame, total, CUSTOM_LIST_VISIBLE_ROWS, CUSTOM_LIST_ROW_HEIGHT)
    local offset = FauxScrollFrame_GetOffset(self.customScrollFrame) or 0

    for i = 1, CUSTOM_LIST_VISIBLE_ROWS do
        local row = self.customRows[i]
        local item = list[i + offset]
        if item then
            row.spellID = item.id
            row.spellName = item.name
            row.icon:SetTexture(item.icon)
            row.nameText:SetText(format("|cffffffff%s|r |cff888888[%d]|r", item.name, item.id))
            local catLbl = CATEGORY_LABELS[item.category] or item.category
            local modeLbl = CUSTOM_MODE_SHORT[item.mode] or item.mode
            row.metaText:SetText(format("|cff66ffcc%s|r |cff888888(%s)|r", catLbl, modeLbl))
            row:Show()
        else
            row.spellID = nil
            row.spellName = nil
            row:Hide()
        end
    end
end

-- === MAIN CONFIG FRAME ===

function Options:SelectTab(tabId)
    self.activeTab = tabId
    CloseDropDownMenus()
    self:HideTrackerPicker()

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
    f:SetWidth(636)
    f:SetHeight(610)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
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
        Options:HideTrackerPicker()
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

    -- 7 Navigation Tabs (7 * 82 + 6 * 4 = 598px inside 600px usable width)
    self.tabButtons = {}
    self.panes = {}

    local tabWidth = 82
    local tabGap = 4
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
    self:BuildCustomTab(self.panes.CUSTOM)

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
    sub:SetText("Predictive 6-rune priority queue, 16-slot per-profile tracker with custom Spell IDs, and automatic PvE / Tanking / PvP mode switching for Unholy, Frost, and Blood Death Knights.\n\nUse the button below, click the Death Coil minimap button, or type /clcdk2 config to open the movable configuration window.")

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
