local addonName, ns = ...
if not ns.isDK then return end

local UI = {}
ns.UI = UI

local floor = math.floor
local sin = math.sin
local format = string.format
local GetTime = GetTime
local UnitExists = UnitExists
local UnitIsDead = UnitIsDead
local UnitCanAttack = UnitCanAttack
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitPower = UnitPower
local UnitPowerMax = UnitPowerMax
local UnitCastingInfo = UnitCastingInfo
local UnitChannelInfo = UnitChannelInfo
local UnitName = UnitName
local UnitClass = UnitClass
local UnitIsPlayer = UnitIsPlayer
local UnitIsUnit = UnitIsUnit
local UnitGUID = UnitGUID
local GetRuneType = GetRuneType
local GetRuneCooldown = GetRuneCooldown
local UnitAttackSpeed = UnitAttackSpeed
local InCombatLockdown = InCombatLockdown

-- Frame geometry (v1.0.2 widened 442px HUD with 4x2 tracker grids + optional Swing Timer)
-- Left Grid (4x2 = 148x72) | Center Priority (72 + 4 + 34 = 110x72) | Right Grid (4x2 = 148x72)
-- Total Width: 8 + 148 + 10 + 110 + 10 + 148 + 8 = 442px (Usable Inner Width: 426px)
local FRAME_WIDTH = 442
local PAD = 8
local ZONE_GAP = 10
local ICON_GAP = 4
local TRACKER_SIZE = 34
local TRACKER_COLS = 4
local NUM_SLOTS = ns.NUM_TRACKER_SLOTS or 16
local PRIMARY_SIZE = 72
local SECONDARY_SIZE = 34
local RUNE_BAR_HEIGHT = 14
local RUNE_SEG_WIDTH = 66 -- 6*66 + 5*6 = 426px exact
local RUNE_SEG_GAP = 6
local SWING_BAR_HEIGHT = 10
local BAR_HEIGHT = 18
local RP_BAR_WIDTH = 250
local STATUS_WIDTH = 110
local MODE_PILL_WIDTH = 58 -- 250 + 4 + 110 + 4 + 58 = 426px exact
local CASTBAR_HEIGHT = 20
local CASTBAR_WIDTH = 300
local CASTTARGET_WIDTH = FRAME_WIDTH - CASTBAR_WIDTH - 4 -- 138px exact

-- 3.3.5a API Rune Slot Order: 1-2 Blood, 3-4 Unholy, 5-6 Frost.
-- Visual display order matches standard Blizzard DK bar: Blood, Blood, Frost, Frost, Unholy, Unholy.
local VISUAL_TO_RUNE_SLOT = { 1, 2, 5, 6, 3, 4 }

local RUNE_COLORS = {
    [1] = { r = 0.92, g = 0.16, b = 0.20, tag = "B" }, -- Blood
    [2] = { r = 0.22, g = 0.84, b = 0.26, tag = "U" }, -- Unholy
    [3] = { r = 0.18, g = 0.76, b = 1.00, tag = "F" }, -- Frost
    [4] = { r = 0.78, g = 0.30, b = 0.98, tag = "D" }, -- Death
}

-- Flash presets: color (r,g,b) and pulse speed
local FLASH_STYLES = {
    READY   = { r = 1.00, g = 0.88, b = 0.25, speed = 7.5 },  -- Queue / refresh gold pulse
    URGENT  = { r = 1.00, g = 0.18, b = 0.15, speed = 13.0 }, -- Urgent crimson pulse (Missing Ghoul / Interrupt / Defile on YOU)
    PROC    = { r = 1.00, g = 0.55, b = 0.10, speed = 10.0 }, -- Proc / snapshot orange pulse (KM / Rime / Gargoyle / Lichborne)
    DEFENSE = { r = 0.15, g = 0.95, b = 0.45, speed = 9.0 },  -- Anti-Magic green pulse (AMS / defensive cue)
}

UI.priorityButtons = {}
UI.trackerButtons = {}
UI.runeBars = {}
UI.runeCache = {}
UI.flashTime = 0
UI.targetCast = {
    active = false,
    isChannel = false,
    startTime = 0,
    endTime = 0,
    notInterruptible = false,
    lastTargetGUID = nil,
}
UI.swing = {
    active = false,
    startTime = 0,
    duration = 3.0,
    lastSpeed = 3.0,
}

-- Format remaining timer cleanly for 34x34 icons
local function FormatTime(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 60 then
        return format("%dm", floor(sec / 60 + 0.5))
    elseif sec >= 10 then
        return format("%d", floor(sec + 0.5))
    else
        return format("%.1f", sec)
    end
end

-- Format Time-To-Die cleanly (m:ss or Xs)
local function FormatTTD(sec)
    if not sec or sec < 0 then return "" end
    local s = floor(sec + 0.5)
    if s >= 60 then
        return format("%d:%02d", floor(s / 60), s % 60)
    end
    return format("%ds", s)
end

-- Create a crisp 2.5px 4-edge glowing border + subtle inner highlight for 3.3.5a
local function CreateGlowOverlay(parent)
    local glow = CreateFrame("Frame", nil, parent)
    glow:SetPoint("TOPLEFT", parent, "TOPLEFT", -2, 2)
    glow:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 2, -2)
    glow:SetFrameLevel(parent:GetFrameLevel() + 4)

    local thickness = 2.5
    local top = glow:CreateTexture(nil, "OVERLAY")
    top:SetTexture(1, 1, 1, 1)
    top:SetBlendMode("ADD")
    top:SetPoint("TOPLEFT", glow, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", glow, "TOPRIGHT", 0, 0)
    top:SetHeight(thickness)

    local bottom = glow:CreateTexture(nil, "OVERLAY")
    bottom:SetTexture(1, 1, 1, 1)
    bottom:SetBlendMode("ADD")
    bottom:SetPoint("BOTTOMLEFT", glow, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", glow, "BOTTOMRIGHT", 0, 0)
    bottom:SetHeight(thickness)

    local left = glow:CreateTexture(nil, "OVERLAY")
    left:SetTexture(1, 1, 1, 1)
    left:SetBlendMode("ADD")
    left:SetPoint("TOPLEFT", glow, "TOPLEFT", 0, -thickness)
    left:SetPoint("BOTTOMLEFT", glow, "BOTTOMLEFT", 0, thickness)
    left:SetWidth(thickness)

    local right = glow:CreateTexture(nil, "OVERLAY")
    right:SetTexture(1, 1, 1, 1)
    right:SetBlendMode("ADD")
    right:SetPoint("TOPRIGHT", glow, "TOPRIGHT", 0, -thickness)
    right:SetPoint("BOTTOMRIGHT", glow, "BOTTOMRIGHT", 0, thickness)
    right:SetWidth(thickness)

    local wash = glow:CreateTexture(nil, "OVERLAY")
    wash:SetTexture(1, 1, 1, 1)
    wash:SetBlendMode("ADD")
    wash:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -1)
    wash:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -1, 1)

    glow.edges = { top, bottom, left, right }
    glow.wash = wash
    glow:Hide()

    function glow:SetGlowColor(r, g, b, alpha)
        for i = 1, 4 do
            self.edges[i]:SetVertexColor(r, g, b, alpha)
        end
        self.wash:SetVertexColor(r, g, b, alpha * 0.22)
    end

    return glow
end

-- Create a crisp 2px solid red border used when a queued ability is out of range
local function CreateRangeBorder(parent)
    local border = CreateFrame("Frame", nil, parent)
    border:SetPoint("TOPLEFT", parent, "TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 1, -1)
    border:SetFrameLevel(parent:GetFrameLevel() + 3)

    local t = 2
    local top = border:CreateTexture(nil, "OVERLAY")
    top:SetTexture(0.95, 0.14, 0.14, 0.95)
    top:SetPoint("TOPLEFT", border, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", border, "TOPRIGHT", 0, 0)
    top:SetHeight(t)

    local bottom = border:CreateTexture(nil, "OVERLAY")
    bottom:SetTexture(0.95, 0.14, 0.14, 0.95)
    bottom:SetPoint("BOTTOMLEFT", border, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", 0, 0)
    bottom:SetHeight(t)

    local left = border:CreateTexture(nil, "OVERLAY")
    left:SetTexture(0.95, 0.14, 0.14, 0.95)
    left:SetPoint("TOPLEFT", border, "TOPLEFT", 0, -t)
    left:SetPoint("BOTTOMLEFT", border, "BOTTOMLEFT", 0, t)
    left:SetWidth(t)

    local right = border:CreateTexture(nil, "OVERLAY")
    right:SetTexture(0.95, 0.14, 0.14, 0.95)
    right:SetPoint("TOPRIGHT", border, "TOPRIGHT", 0, -t)
    right:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", 0, t)
    right:SetWidth(t)

    border:Hide()
    return border
end

-- Create an individual icon slot (used for both priority buttons and tracker buttons)
local function CreateIconButton(parent, name, size, isPrimary)
    local btn = CreateFrame("Frame", name, parent)
    btn:SetWidth(size)
    btn:SetHeight(size)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(0, 0, 0, 0.85)
    bg:SetAllPoints(btn)
    btn.bg = bg

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    btn.icon = icon

    local cd = CreateFrame("Cooldown", name .. "_Cooldown", btn, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
    cd:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
    btn.cooldown = cd

    local textLayer = CreateFrame("Frame", nil, btn)
    textLayer:SetAllPoints(btn)
    textLayer:SetFrameLevel(cd:GetFrameLevel() + 2)

    local timerText = textLayer:CreateFontString(nil, "OVERLAY")
    timerText:SetFont("Fonts\\FRIZQT__.TTF", isPrimary and 20 or 12, "OUTLINE")
    timerText:SetPoint("CENTER", textLayer, "CENTER", 0, 0)
    timerText:SetTextColor(1, 1, 1, 1)
    btn.timerText = timerText

    local stackText = textLayer:CreateFontString(nil, "OVERLAY")
    stackText:SetFont("Fonts\\FRIZQT__.TTF", isPrimary and 14 or 11, "OUTLINE")
    stackText:SetPoint("BOTTOMRIGHT", textLayer, "BOTTOMRIGHT", -2, 2)
    stackText:SetTextColor(1, 0.9, 0.2, 1)
    btn.stackText = stackText

    local tagText = textLayer:CreateFontString(nil, "OVERLAY")
    tagText:SetFont("Fonts\\FRIZQT__.TTF", isPrimary and 10 or 9, "OUTLINE")
    tagText:SetPoint("TOPLEFT", textLayer, "TOPLEFT", 2, -2)
    tagText:SetTextColor(0.85, 0.85, 0.95, 0.9)
    btn.tagText = tagText

    btn.rangeBorder = CreateRangeBorder(btn)
    btn.glow = CreateGlowOverlay(btn)
    btn.flashMode = nil

    return btn
end

function UI:Initialize()
    local f = CreateFrame("Frame", "CLC_DK2_MainFrame", UIParent)
    f:SetWidth(FRAME_WIDTH)
    f:SetHeight(140)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.06, 0.05, 0.07, 0.90)
    f:SetBackdropBorderColor(0.58, 0.16, 0.22, 0.92)

    f:SetScript("OnDragStart", function(self)
        if not ns.db.locked then
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        ns.db.position = {
            point = point,
            relPoint = relPoint,
            x = floor(x + 0.5),
            y = floor(y + 0.5),
        }
    end)

    self.frame = f

    -- TOP ROW (Auto-hiding): Target Cast Bar (Left 300px) + Cast Target Pill (Right 138px)
    local castRow = CreateFrame("Frame", "CLC_DK2_TargetCastRow", f)
    castRow:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 2)
    castRow:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 2)
    castRow:SetHeight(CASTBAR_HEIGHT)
    castRow:Hide()
    self.castRow = castRow

    local castBarBg = CreateFrame("Frame", nil, castRow)
    castBarBg:SetPoint("TOPLEFT", castRow, "TOPLEFT", 0, 0)
    castBarBg:SetWidth(CASTBAR_WIDTH)
    castBarBg:SetHeight(CASTBAR_HEIGHT)
    castBarBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    castBarBg:SetBackdropColor(0.05, 0.04, 0.07, 0.95)
    castBarBg:SetBackdropBorderColor(0.65, 0.22, 0.28, 0.95)
    self.castBarBg = castBarBg

    local castIcon = castBarBg:CreateTexture(nil, "ARTWORK")
    castIcon:SetPoint("TOPLEFT", castBarBg, "TOPLEFT", 2, -2)
    castIcon:SetWidth(CASTBAR_HEIGHT - 4)
    castIcon:SetHeight(CASTBAR_HEIGHT - 4)
    castIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    castIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    self.castIcon = castIcon

    local castBar = CreateFrame("StatusBar", "CLC_DK2_TargetCastBar", castBarBg)
    castBar:SetPoint("TOPLEFT", castIcon, "TOPRIGHT", 2, 0)
    castBar:SetPoint("BOTTOMRIGHT", castBarBg, "BOTTOMRIGHT", -2, 2)
    castBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    castBar:SetStatusBarColor(0.95, 0.70, 0.12, 1)
    castBar:SetMinMaxValues(0, 1)
    castBar:SetValue(0)
    self.castBar = castBar

    local castTimeText = castBar:CreateFontString(nil, "OVERLAY")
    castTimeText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    castTimeText:SetPoint("RIGHT", castBar, "RIGHT", -4, 0)
    castTimeText:SetTextColor(1, 1, 1, 1)
    castTimeText:SetText("")
    self.castTimeText = castTimeText

    local castSpellText = castBar:CreateFontString(nil, "OVERLAY")
    castSpellText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    castSpellText:SetPoint("LEFT", castBar, "LEFT", 4, 0)
    castSpellText:SetPoint("RIGHT", castTimeText, "LEFT", -4, 0)
    castSpellText:SetJustifyH("LEFT")
    castSpellText:SetTextColor(1, 1, 1, 1)
    castSpellText:SetText("")
    self.castSpellText = castSpellText

    -- Target-of-Target Pill (sits flush to the right of the cast bar)
    local castTargetBox = CreateFrame("Frame", "CLC_DK2_TargetCastTarget", castRow)
    castTargetBox:SetPoint("TOPRIGHT", castRow, "TOPRIGHT", 0, 0)
    castTargetBox:SetWidth(CASTTARGET_WIDTH)
    castTargetBox:SetHeight(CASTBAR_HEIGHT)
    castTargetBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    castTargetBox:SetBackdropColor(0.06, 0.05, 0.08, 0.95)
    castTargetBox:SetBackdropBorderColor(0.58, 0.16, 0.22, 0.9)

    local castTargetText = castTargetBox:CreateFontString(nil, "OVERLAY")
    castTargetText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    castTargetText:SetPoint("LEFT", castTargetBox, "LEFT", 4, 0)
    castTargetText:SetPoint("RIGHT", castTargetBox, "RIGHT", -4, 0)
    castTargetText:SetJustifyH("CENTER")
    castTargetText:SetText("")
    castTargetBox.text = castTargetText
    castTargetBox.glow = CreateGlowOverlay(castTargetBox)
    castTargetBox.flashMode = nil
    self.castTargetBox = castTargetBox

    -- Drag banner (only visible while unlocked; shifts above castRow when active)
    local dragBar = CreateFrame("Frame", nil, f)
    dragBar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 2, -1)
    dragBar:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -2, -1)
    dragBar:SetHeight(16)
    dragBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    dragBar:SetBackdropColor(0.24, 0.06, 0.09, 0.94)
    dragBar:SetBackdropBorderColor(0.78, 0.20, 0.28, 0.95)
    local dragText = dragBar:CreateFontString(nil, "OVERLAY")
    dragText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    dragText:SetPoint("CENTER", dragBar, "CENTER", 0, 0)
    dragText:SetText("|cffea546bCLC DK2|r - Drag to move (/clcdk2 lock)")
    self.dragBar = dragBar

    -- Subtle vertical dividers separating Left Grid (4x2) | Priority Queue | Right Grid (4x2)
    local sideGridWidth = (TRACKER_SIZE * TRACKER_COLS) + (ICON_GAP * (TRACKER_COLS - 1)) -- 148px
    local leftDividerX = PAD + sideGridWidth + (ZONE_GAP / 2)
    local centerStartX = PAD + sideGridWidth + ZONE_GAP
    local rightDividerX = centerStartX + (PRIMARY_SIZE + ICON_GAP + SECONDARY_SIZE) + (ZONE_GAP / 2)
    local rightStartX = centerStartX + (PRIMARY_SIZE + ICON_GAP + SECONDARY_SIZE) + ZONE_GAP

    local divL = f:CreateTexture(nil, "ARTWORK")
    divL:SetTexture(0.72, 0.22, 0.28, 0.38)
    divL:SetWidth(1)
    divL:SetHeight(PRIMARY_SIZE)
    divL:SetPoint("TOPLEFT", f, "TOPLEFT", leftDividerX, -PAD)

    local divR = f:CreateTexture(nil, "ARTWORK")
    divR:SetTexture(0.72, 0.22, 0.28, 0.38)
    divR:SetWidth(1)
    divR:SetHeight(PRIMARY_SIZE)
    divR:SetPoint("TOPLEFT", f, "TOPLEFT", rightDividerX, -PAD)

    -- 1. LEFT TRACKER GRID (Slots 1-8: 4x2 Diseases, Procs, Interrupts, Utility)
    for i = 1, 8 do
        local col = (i - 1) % TRACKER_COLS
        local row = floor((i - 1) / TRACKER_COLS)
        local x = PAD + col * (TRACKER_SIZE + ICON_GAP)
        local y = -(PAD + row * (TRACKER_SIZE + ICON_GAP))

        local btn = CreateIconButton(f, "CLC_DK2_Tracker" .. i, TRACKER_SIZE, false)
        btn:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
        self.trackerButtons[i] = btn
    end

    -- 2. CENTER PRIORITY QUEUE (Slot 1 = Primary 72x72, Slot 2 = Next 34x34, Slot 3 = Preview 34x34)
    local p1 = CreateIconButton(f, "CLC_DK2_Priority1", PRIMARY_SIZE, true)
    p1:SetPoint("TOPLEFT", f, "TOPLEFT", centerStartX, -PAD)
    p1.tagText:SetText("NOW")
    self.priorityButtons[1] = p1

    local p2 = CreateIconButton(f, "CLC_DK2_Priority2", SECONDARY_SIZE, false)
    p2:SetPoint("TOPLEFT", p1, "TOPRIGHT", ICON_GAP, 0)
    p2.tagText:SetText("2")
    self.priorityButtons[2] = p2

    local p3 = CreateIconButton(f, "CLC_DK2_Priority3", SECONDARY_SIZE, false)
    p3:SetPoint("TOPLEFT", p2, "BOTTOMLEFT", 0, -ICON_GAP)
    p3.tagText:SetText("3")
    self.priorityButtons[3] = p3

    -- 3. RIGHT TRACKER GRID (Slots 9-16: 4x2 Cooldowns, Defensives, Buffs, Gloves, Potion)
    for i = 9, 16 do
        local idx = i - 8
        local col = (idx - 1) % TRACKER_COLS
        local row = floor((idx - 1) / TRACKER_COLS)
        local x = rightStartX + col * (TRACKER_SIZE + ICON_GAP)
        local y = -(PAD + row * (TRACKER_SIZE + ICON_GAP))

        local btn = CreateIconButton(f, "CLC_DK2_Tracker" .. i, TRACKER_SIZE, false)
        btn:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
        self.trackerButtons[i] = btn
    end

    -- 4. DOCKED 6-RUNE STRIP (Visual order: Blood1, Blood2, Frost1, Frost2, Unholy1, Unholy2)
    local runeStrip = CreateFrame("Frame", "CLC_DK2_RuneStrip", f)
    runeStrip:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(PAD + PRIMARY_SIZE + 5))
    runeStrip:SetWidth(FRAME_WIDTH - (PAD * 2))
    runeStrip:SetHeight(RUNE_BAR_HEIGHT)
    self.runeStrip = runeStrip

    for visIdx = 1, 6 do
        local slotID = VISUAL_TO_RUNE_SLOT[visIdx]
        local x = (visIdx - 1) * (RUNE_SEG_WIDTH + RUNE_SEG_GAP)

        local segBg = CreateFrame("Frame", "CLC_DK2_RuneBg" .. visIdx, runeStrip)
        segBg:SetPoint("TOPLEFT", runeStrip, "TOPLEFT", x, 0)
        segBg:SetWidth(RUNE_SEG_WIDTH)
        segBg:SetHeight(RUNE_BAR_HEIGHT)
        segBg:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 6,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        segBg:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
        segBg:SetBackdropBorderColor(0.35, 0.35, 0.42, 0.9)

        local bar = CreateFrame("StatusBar", "CLC_DK2_RuneBar" .. visIdx, segBg)
        bar:SetPoint("TOPLEFT", segBg, "TOPLEFT", 1, -1)
        bar:SetPoint("BOTTOMRIGHT", segBg, "BOTTOMRIGHT", -1, 1)
        bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(1)

        local txt = bar:CreateFontString(nil, "OVERLAY")
        txt:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
        txt:SetPoint("CENTER", bar, "CENTER", 0, 0)
        txt:SetTextColor(1, 1, 1, 1)
        txt:SetText("")

        segBg.bar = bar
        segBg.text = txt
        segBg.slotID = slotID
        self.runeBars[visIdx] = segBg
        self.runeCache[visIdx] = { start = 0, duration = 10, ready = true, rType = 1 }
    end

    -- 4B. DOCKED MELEE SWING TIMER BAR (Full inner width 426px, 10px tall, toggleable)
    local swingBg = CreateFrame("Frame", "CLC_DK2_SwingBg", f)
    swingBg:SetWidth(FRAME_WIDTH - (PAD * 2))
    swingBg:SetHeight(SWING_BAR_HEIGHT)
    swingBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 6,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    swingBg:SetBackdropColor(0.05, 0.04, 0.06, 0.95)
    swingBg:SetBackdropBorderColor(0.45, 0.36, 0.24, 0.85)
    self.swingBg = swingBg

    local swingBar = CreateFrame("StatusBar", "CLC_DK2_SwingBar", swingBg)
    swingBar:SetPoint("TOPLEFT", swingBg, "TOPLEFT", 1, -1)
    swingBar:SetPoint("BOTTOMRIGHT", swingBg, "BOTTOMRIGHT", -1, 1)
    swingBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    swingBar:SetStatusBarColor(0.95, 0.82, 0.48, 0.95)
    swingBar:SetMinMaxValues(0, 1)
    swingBar:SetValue(0)
    self.swingBar = swingBar

    local swingLabel = swingBar:CreateFontString(nil, "OVERLAY")
    swingLabel:SetFont("Fonts\\FRIZQT__.TTF", 8, "OUTLINE")
    swingLabel:SetPoint("LEFT", swingBar, "LEFT", 4, 0)
    swingLabel:SetTextColor(0.92, 0.90, 0.84, 0.90)
    swingLabel:SetText("SWING")
    self.swingLabel = swingLabel

    local swingTimeText = swingBar:CreateFontString(nil, "OVERLAY")
    swingTimeText:SetFont("Fonts\\FRIZQT__.TTF", 8, "OUTLINE")
    swingTimeText:SetPoint("RIGHT", swingBar, "RIGHT", -4, 0)
    swingTimeText:SetTextColor(1, 1, 1, 0.95)
    swingTimeText:SetText("")
    self.swingTimeText = swingTimeText

    -- 5. BOTTOM ROW: RUNIC POWER BAR (250px) + STATUS/SPEC BADGE (110px) + CLICKABLE MODE PILL (58px)
    local rpBg = CreateFrame("Frame", "CLC_DK2_RPBg", f)
    rpBg:SetWidth(RP_BAR_WIDTH)
    rpBg:SetHeight(BAR_HEIGHT)
    rpBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    rpBg:SetBackdropColor(0.03, 0.06, 0.10, 0.95)
    rpBg:SetBackdropBorderColor(0.22, 0.52, 0.72, 0.90)
    self.rpBg = rpBg

    local rpBar = CreateFrame("StatusBar", "CLC_DK2_RunicPowerBar", rpBg)
    rpBar:SetPoint("TOPLEFT", rpBg, "TOPLEFT", 2, -2)
    rpBar:SetPoint("BOTTOMRIGHT", rpBg, "BOTTOMRIGHT", -2, 2)
    rpBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    rpBar:SetStatusBarColor(0.08, 0.62, 0.92, 1)
    rpBar:SetMinMaxValues(0, 100)
    rpBar:SetValue(0)
    self.rpBar = rpBar

    -- Translucent shaded reserve buffer (left edge to reserve tick)
    local rpReserveShade = rpBar:CreateTexture(nil, "OVERLAY")
    rpReserveShade:SetTexture(0.15, 0.95, 0.45, 0.18)
    rpReserveShade:SetPoint("TOPLEFT", rpBar, "TOPLEFT", 0, 0)
    rpReserveShade:SetPoint("BOTTOMLEFT", rpBar, "BOTTOMLEFT", 0, 0)
    rpReserveShade:SetWidth(1)
    rpReserveShade:Hide()
    self.rpReserveShade = rpReserveShade

    -- AMS / Tank / PvP Runic Power Reserve vertical tick mark
    local rpTick = rpBar:CreateTexture(nil, "OVERLAY")
    rpTick:SetTexture(0.15, 0.95, 0.45, 0.95)
    rpTick:SetWidth(2)
    rpTick:SetHeight(BAR_HEIGHT - 4)
    rpTick:Hide()
    self.rpTick = rpTick

    local rpText = rpBar:CreateFontString(nil, "OVERLAY")
    rpText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    rpText:SetPoint("CENTER", rpBar, "CENTER", 0, 0)
    rpText:SetTextColor(1, 1, 1, 1)
    rpText:SetText("0 / 100")
    self.rpText = rpText

    -- Status / Spec / Target HP% Badge
    local statusBox = CreateFrame("Frame", "CLC_DK2_StatusBox", f)
    statusBox:SetPoint("LEFT", rpBg, "RIGHT", ICON_GAP, 0)
    statusBox:SetWidth(STATUS_WIDTH)
    statusBox:SetHeight(BAR_HEIGHT)
    statusBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    statusBox:SetBackdropColor(0.10, 0.08, 0.10, 0.95)
    statusBox:SetBackdropBorderColor(0.55, 0.20, 0.26, 0.90)

    local statusText = statusBox:CreateFontString(nil, "OVERLAY")
    statusText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    statusText:SetPoint("CENTER", statusBox, "CENTER", 0, 0)
    statusText:SetText("UNHOLY")
    statusBox.text = statusText
    statusBox.glow = CreateGlowOverlay(statusBox)
    statusBox.flashMode = nil
    self.statusBox = statusBox

    -- Clickable Mode Pill (PVE / PVP / TANK - always clickable even when HUD is locked!)
    local modePill = CreateFrame("Button", "CLC_DK2_ModePill", f)
    modePill:SetPoint("LEFT", statusBox, "RIGHT", ICON_GAP, 0)
    modePill:SetWidth(MODE_PILL_WIDTH)
    modePill:SetHeight(BAR_HEIGHT)
    modePill:EnableMouse(true)
    modePill:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    modePill:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    modePill:SetBackdropColor(0.12, 0.10, 0.14, 0.95)
    modePill:SetBackdropBorderColor(0.55, 0.20, 0.26, 0.95)

    local modeText = modePill:CreateFontString(nil, "OVERLAY")
    modeText:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    modeText:SetPoint("CENTER", modePill, "CENTER", 0, 0)
    modeText:SetText("PVE")
    modePill.text = modeText

    local modeHighlight = modePill:CreateTexture(nil, "HIGHLIGHT")
    modeHighlight:SetTexture(1, 1, 1, 0.15)
    modeHighlight:SetPoint("TOPLEFT", modePill, "TOPLEFT", 2, -2)
    modeHighlight:SetPoint("BOTTOMRIGHT", modePill, "BOTTOMRIGHT", -2, 2)

    modePill:SetScript("OnClick", function(_, button)
        if not ns.ModeDetect then return end
        if button == "RightButton" then
            ns.ModeDetect:ResetToAuto()
        else
            ns.ModeDetect:CycleOverride()
        end
    end)

    modePill:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cffc41f3bCLC DK2 Mode Toggle|r")
        local overrideStr = (ns.db and ns.db.modeOverride) or "AUTO"
        local res = (ns.ModeDetect and ns.ModeDetect:GetResilience()) or 0
        GameTooltip:AddLine(format("Active: |cffffffff%s|r  (Setting: |cffffff00%s|r)", tostring(ns.mode), tostring(overrideStr)), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(format("Source: |cffaaaaaa%s|r  |  Resilience: |cffffffff%d|r", tostring(ns.modeReason), res), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cffffff00Left-Click:|r Cycle AUTO -> PVP -> PVE -> TANK", 1, 1, 1)
        GameTooltip:AddLine("|cffffff00Right-Click:|r Snap back to AUTO", 1, 1, 1)
        GameTooltip:Show()
    end)

    modePill:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.modePill = modePill

    -- 6. SUB-ROW DOCKED BADGES (Auto-hiding below the main frame)
    -- Bottom-Right: Time-To-Die (TTD) Badge docked under Status/Mode (hidden in PvP or when uncertain)
    local ttdBox = CreateFrame("Frame", "CLC_DK2_TTDBox", f)
    ttdBox:SetPoint("TOPRIGHT", modePill, "BOTTOMRIGHT", 0, -5)
    ttdBox:SetWidth(116)
    ttdBox:SetHeight(BAR_HEIGHT)
    ttdBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    ttdBox:SetBackdropColor(0.06, 0.08, 0.10, 0.95)
    ttdBox:SetBackdropBorderColor(0.35, 0.65, 0.45, 0.9)
    local ttdText = ttdBox:CreateFontString(nil, "OVERLAY")
    ttdText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    ttdText:SetPoint("CENTER", ttdBox, "CENTER", 0, 0)
    ttdText:SetText("")
    ttdBox.text = ttdText
    ttdBox:Hide()
    self.ttdBox = ttdBox

    -- Bottom-Left: Multi-Purpose Alert Banner (Missing Ghoul / Ghoul CD / Wrong Presence / Missing HoW)
    local alertBanner = CreateFrame("Frame", "CLC_DK2_AlertBanner", f)
    alertBanner:SetPoint("TOPLEFT", rpBg, "BOTTOMLEFT", 0, -5)
    alertBanner:SetWidth(RP_BAR_WIDTH)
    alertBanner:SetHeight(BAR_HEIGHT)
    alertBanner:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    alertBanner:SetBackdropColor(0.38, 0.04, 0.04, 0.95)
    alertBanner:SetBackdropBorderColor(1.0, 0.22, 0.18, 1.0)
    local alertText = alertBanner:CreateFontString(nil, "OVERLAY")
    alertText:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    alertText:SetPoint("CENTER", alertBanner, "CENTER", 0, 0)
    alertText:SetText("")
    alertBanner.text = alertText
    alertBanner.glow = CreateGlowOverlay(alertBanner)
    alertBanner.flashMode = nil
    alertBanner:Hide()
    self.alertBanner = alertBanner

    -- Apply saved layout & initial clean state
    self:ApplyRuneBarLayout()
    self:ApplyScale()
    self:ResetPosition(true)
    self:SetLocked(ns.db.locked)
    self:ClearAllSlots()
    self:UpdateRunes()
    self:UpdateSwingTimer()
    self:UpdateRunicPower()
    self:UpdateRPTick()
    self:UpdateModePill()
    self:UpdateStatusBadge()
    self:UpdateTTD()
    self:UpdateAlerts()
    self:UpdateTargetCastBar()
    self:UpdateVisibility()
end

-- Toggle docked 6-Rune strip and Swing Timer cleanly and adjust frame height + anchors
function UI:ApplyRuneBarLayout()
    if not self.frame or not self.rpBg or not self.runeStrip then return end
    local showRunes = (ns.db.showRuneBar ~= false)
    local showSwing = (ns.db.showSwingTimer ~= false)

    local yCursor = PAD + PRIMARY_SIZE

    if showRunes then
        yCursor = yCursor + 5
        self.runeStrip:ClearAllPoints()
        self.runeStrip:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -yCursor)
        self.runeStrip:Show()
        yCursor = yCursor + RUNE_BAR_HEIGHT
    else
        self.runeStrip:Hide()
    end

    if self.swingBg then
        if showSwing then
            yCursor = yCursor + (showRunes and 4 or 5)
            self.swingBg:ClearAllPoints()
            self.swingBg:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -yCursor)
            self.swingBg:Show()
            yCursor = yCursor + SWING_BAR_HEIGHT
        else
            self.swingBg:Hide()
        end
    end

    yCursor = yCursor + ((showRunes or showSwing) and 4 or 6)
    self.rpBg:ClearAllPoints()
    self.rpBg:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -yCursor)

    local totalHeight = yCursor + BAR_HEIGHT + PAD
    self.frame:SetHeight(totalHeight)
end

function UI:UpdateDragBarAnchor()
    if not self.dragBar or not self.frame then return end
    self.dragBar:ClearAllPoints()
    if self.castRow and self.castRow:IsShown() then
        self.dragBar:SetPoint("BOTTOMLEFT", self.castRow, "TOPLEFT", 2, 2)
        self.dragBar:SetPoint("BOTTOMRIGHT", self.castRow, "TOPRIGHT", -2, 2)
    else
        self.dragBar:SetPoint("BOTTOMLEFT", self.frame, "TOPLEFT", 2, -1)
        self.dragBar:SetPoint("BOTTOMRIGHT", self.frame, "TOPRIGHT", -2, -1)
    end
end

function UI:ApplyScale()
    if self.frame then
        self.frame:SetScale(ns.db.scale or 1.0)
    end
end

function UI:ResetPosition(useSaved)
    if not self.frame then return end
    local pos = useSaved and ns.db.position or { point = "CENTER", relPoint = "CENTER", x = 0, y = -160 }
    self.frame:ClearAllPoints()
    self.frame:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or "CENTER", pos.x or 0, pos.y or -160)
end

function UI:SetLocked(locked)
    if not self.frame then return end
    self.frame:EnableMouse(not locked)
    -- Mode pill stays clickable even when HUD is locked
    if self.modePill then
        self.modePill:EnableMouse(true)
    end
    if locked then
        self.dragBar:Hide()
    else
        self:UpdateDragBarAnchor()
        self.dragBar:Show()
    end
end

-- === 6-RUNE STRIP DRIVER ===

function UI:UpdateRunes()
    if not self.runeBars or ns.testMode then return end
    if ns.db and ns.db.showRuneBar == false then return end

    local now = GetTime()
    for visIdx = 1, 6 do
        local seg = self.runeBars[visIdx]
        local slotID = seg.slotID
        local rType = (GetRuneType and GetRuneType(slotID)) or 1
        local start, duration, ready = 0, 10, true
        if GetRuneCooldown then
            start, duration, ready = GetRuneCooldown(slotID)
        end

        local cache = self.runeCache[visIdx]
        cache.start = start or 0
        cache.duration = (duration and duration > 0) and duration or 10
        cache.ready = ready and true or false
        cache.rType = rType

        local col = RUNE_COLORS[rType] or RUNE_COLORS[1]
        if cache.ready or cache.start == 0 then
            seg.bar:SetValue(1)
            seg.bar:SetStatusBarColor(col.r, col.g, col.b, 1.0)
            seg:SetBackdropBorderColor(col.r, col.g, col.b, 0.95)
            seg.text:SetText(col.tag)
            seg.text:SetTextColor(1, 1, 1, 0.92)
        else
            local elapsed = now - cache.start
            local rem = cache.duration - elapsed
            if rem <= 0 then
                cache.ready = true
                seg.bar:SetValue(1)
                seg.bar:SetStatusBarColor(col.r, col.g, col.b, 1.0)
                seg:SetBackdropBorderColor(col.r, col.g, col.b, 0.95)
                seg.text:SetText(col.tag)
                seg.text:SetTextColor(1, 1, 1, 0.92)
            else
                local frac = elapsed / cache.duration
                if frac < 0 then frac = 0 end
                if frac > 1 then frac = 1 end
                seg.bar:SetValue(frac)
                seg.bar:SetStatusBarColor(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.95)
                seg:SetBackdropBorderColor(0.28, 0.28, 0.34, 0.85)
                seg.text:SetText(format("%.1f", rem))
                seg.text:SetTextColor(0.85, 0.85, 0.90, 1)
            end
        end
    end
end

-- Per-frame smooth recharge fill for recharging runes (zero API spam while recharging)
function UI:TickRunes(elapsed)
    if ns.testMode or not self.runeBars or (ns.db and ns.db.showRuneBar == false) then
        return
    end

    local now = GetTime()
    for visIdx = 1, 6 do
        local cache = self.runeCache[visIdx]
        if cache and not cache.ready and cache.start > 0 and cache.duration > 0 then
            local seg = self.runeBars[visIdx]
            local col = RUNE_COLORS[cache.rType] or RUNE_COLORS[1]
            local dt = now - cache.start
            local rem = cache.duration - dt
            if rem <= 0 then
                cache.ready = true
                seg.bar:SetValue(1)
                seg.bar:SetStatusBarColor(col.r, col.g, col.b, 1.0)
                seg:SetBackdropBorderColor(col.r, col.g, col.b, 0.95)
                seg.text:SetText(col.tag)
                seg.text:SetTextColor(1, 1, 1, 0.92)
            else
                local frac = dt / cache.duration
                if frac < 0 then frac = 0 end
                if frac > 1 then frac = 1 end
                seg.bar:SetValue(frac)
                seg.text:SetText(format("%.1f", rem))
            end
        end
    end
end

-- === MELEE SWING TIMER DRIVER (3.3.5a Main-Hand + Rune Strike) ===

function UI:StartSwing(now)
    now = now or GetTime()
    local mhSpeed = (UnitAttackSpeed and UnitAttackSpeed("player")) or 3.0
    if not mhSpeed or mhSpeed <= 0.1 then mhSpeed = 3.0 end
    self.swing.active = true
    self.swing.startTime = now
    self.swing.duration = mhSpeed
    self.swing.lastSpeed = mhSpeed
end

function UI:RescaleSwingSpeed()
    local mhSpeed = (UnitAttackSpeed and UnitAttackSpeed("player")) or 3.0
    if not mhSpeed or mhSpeed <= 0.1 then mhSpeed = 3.0 end
    local oldSpeed = self.swing.lastSpeed or mhSpeed
    self.swing.lastSpeed = mhSpeed

    if not self.swing.active or oldSpeed <= 0.1 or oldSpeed == mhSpeed then
        return
    end

    local now = GetTime()
    local elapsed = now - self.swing.startTime
    local frac = elapsed / oldSpeed
    if frac < 0 then frac = 0 end
    if frac > 1 then frac = 1 end

    self.swing.duration = mhSpeed
    self.swing.startTime = now - (frac * mhSpeed)
end

function UI:UpdateSwingTimer()
    if not self.swingBar or ns.testMode then return end
    if ns.db and ns.db.showSwingTimer == false then return end

    if not InCombatLockdown() then
        self.swing.active = false
        self.swingBar:SetValue(0)
        local mhSpeed = (UnitAttackSpeed and UnitAttackSpeed("player")) or 0
        self.swingLabel:SetText("SWING")
        if mhSpeed and mhSpeed > 0 then
            self.swingTimeText:SetText(format("%.2fs", mhSpeed))
        else
            self.swingTimeText:SetText("")
        end
        self.swingBar:SetStatusBarColor(0.55, 0.50, 0.38, 0.65)
        self.swingBg:SetBackdropBorderColor(0.35, 0.30, 0.22, 0.80)
        return
    end

    self:TickSwingTimer(0)
end

function UI:TickSwingTimer(elapsed)
    if ns.testMode or not self.swingBar or (ns.db and ns.db.showSwingTimer == false) then
        return
    end

    local sw = self.swing
    local rsQueued = ns.state and ns.state.runeStrikeQueued

    if rsQueued then
        self.swingLabel:SetText("|cff66eeffSWING [RS]|r")
    else
        self.swingLabel:SetText("SWING")
    end

    if not sw.active then
        self.swingBar:SetValue(0)
        if not InCombatLockdown() then
            local mhSpeed = (UnitAttackSpeed and UnitAttackSpeed("player")) or 0
            self.swingTimeText:SetText((mhSpeed and mhSpeed > 0) and format("%.2fs", mhSpeed) or "")
        else
            self.swingTimeText:SetText("READY")
        end
        if rsQueued then
            self.swingBar:SetStatusBarColor(0.22, 0.82, 1.00, 0.90)
            self.swingBg:SetBackdropBorderColor(0.28, 0.80, 1.00, 0.95)
        else
            self.swingBar:SetStatusBarColor(0.55, 0.50, 0.38, 0.65)
            self.swingBg:SetBackdropBorderColor(0.35, 0.30, 0.22, 0.80)
        end
        return
    end

    local now = GetTime()
    local dur = sw.duration or 3.0
    if dur <= 0.1 then dur = 3.0 end
    local dt = now - sw.startTime
    local rem = dur - dt

    if rem <= 0 then
        sw.active = false
        self.swingBar:SetValue(1)
        self.swingTimeText:SetText("READY")
        if rsQueued then
            self.swingBar:SetStatusBarColor(0.22, 0.82, 1.00, 0.95)
            self.swingBg:SetBackdropBorderColor(0.28, 0.80, 1.00, 0.95)
        else
            self.swingBar:SetStatusBarColor(0.85, 0.78, 0.52, 0.85)
            self.swingBg:SetBackdropBorderColor(0.55, 0.46, 0.28, 0.90)
        end
        return
    end

    local frac = dt / dur
    if frac < 0 then frac = 0 end
    if frac > 1 then frac = 1 end
    self.swingBar:SetValue(frac)
    self.swingTimeText:SetText(format("%.1fs", rem))

    if rsQueued then
        self.swingBar:SetStatusBarColor(0.22, 0.82, 1.00, 0.95)
        self.swingBg:SetBackdropBorderColor(0.28, 0.80, 1.00, 0.95)
    else
        self.swingBar:SetStatusBarColor(0.95, 0.82, 0.48, 0.95)
        self.swingBg:SetBackdropBorderColor(0.55, 0.45, 0.26, 0.90)
    end
end

-- === RUNIC POWER BAR & AMS/PVP RESERVE TICK ===

function UI:GetActiveReserveRP()
    if ns.state and ns.state.activeRPReserve ~= nil then
        return ns.state.activeRPReserve
    end
    if ns.mode == "PVP" then
        return (ns.db and ns.db.pvpRPReserve) or 20
    elseif ns.mode == "TANK" then
        return (ns.db and ns.db.tankReserveRP) or 20
    elseif ns.BossDetect and ns.BossDetect:NeedsAMSReserve("target") then
        return (ns.db and ns.db.amsReserveRP) or 20
    end
    return 0
end

function UI:UpdateRPTick()
    if not self.rpBar or not self.rpTick or ns.testMode then return end

    local rpMax = UnitPowerMax("player", 6) or 100
    if rpMax <= 0 then rpMax = 100 end
    local reserve = self:GetActiveReserveRP()

    if not reserve or reserve <= 0 then
        self.rpTick:Hide()
        if self.rpReserveShade then self.rpReserveShade:Hide() end
        return
    end

    local innerWidth = RP_BAR_WIDTH - 4 -- 246px
    local ratio = reserve / rpMax
    if ratio > 1 then ratio = 1 end
    local xPos = innerWidth * ratio

    local r, g, b = 0.15, 0.95, 0.45
    if ns.mode == "PVP" then
        r, g, b = 1.00, 0.30, 0.45
    elseif ns.mode == "TANK" then
        r, g, b = 1.00, 0.82, 0.25
    end

    self.rpTick:SetTexture(r, g, b, 0.95)
    self.rpTick:ClearAllPoints()
    self.rpTick:SetPoint("CENTER", self.rpBar, "LEFT", xPos, 0)
    self.rpTick:Show()

    if self.rpReserveShade then
        self.rpReserveShade:SetTexture(r, g, b, 0.16)
        self.rpReserveShade:SetWidth(xPos > 1 and xPos or 1)
        self.rpReserveShade:Show()
    end
end

function UI:UpdateRunicPower()
    if not self.rpBar or ns.testMode then return end
    local curr = UnitPower("player", 6) or 0
    local maxRP = UnitPowerMax("player", 6) or 100
    if maxRP <= 0 then maxRP = 100 end

    self.rpBar:SetMinMaxValues(0, maxRP)
    self.rpBar:SetValue(curr)

    local reserve = self:GetActiveReserveRP()
    if reserve > 0 then
        self.rpText:SetText(format("%d / %d  (|cff66ff88R:%d|r)", curr, maxRP, reserve))
    else
        self.rpText:SetText(format("%d / %d", curr, maxRP))
    end

    if curr >= (maxRP - 15) then
        self.rpBar:SetStatusBarColor(0.22, 0.86, 1.00, 1)
    elseif reserve > 0 and curr <= reserve then
        self.rpBar:SetStatusBarColor(0.10, 0.46, 0.56, 1)
    else
        self.rpBar:SetStatusBarColor(0.08, 0.62, 0.92, 1)
    end

    self:UpdateRPTick()
end

-- === CLICKABLE MODE PILL & STATUS BADGE ===

function UI:UpdateModePill()
    if not self.modePill then return end

    local mode = ns.mode or "PVE"
    local prefix = ns.isManualMode and "*" or ""

    if mode == "PVP" then
        self.modePill.text:SetText("|cffff4466" .. prefix .. "PVP|r")
        self.modePill:SetBackdropColor(0.28, 0.05, 0.10, 0.95)
        if ns.isManualMode then
            self.modePill:SetBackdropBorderColor(1.00, 0.82, 0.20, 1.0)
        else
            self.modePill:SetBackdropBorderColor(0.95, 0.24, 0.36, 0.95)
        end
    elseif mode == "TANK" then
        self.modePill.text:SetText("|cff55ccff" .. prefix .. "TANK|r")
        self.modePill:SetBackdropColor(0.05, 0.14, 0.24, 0.95)
        if ns.isManualMode then
            self.modePill:SetBackdropBorderColor(1.00, 0.82, 0.20, 1.0)
        else
            self.modePill:SetBackdropBorderColor(0.25, 0.72, 1.00, 0.95)
        end
    else -- PVE
        self.modePill.text:SetText("|cffe8e8f0" .. prefix .. "PVE|r")
        self.modePill:SetBackdropColor(0.12, 0.10, 0.14, 0.95)
        if ns.isManualMode then
            self.modePill:SetBackdropBorderColor(1.00, 0.82, 0.20, 1.0)
        else
            self.modePill:SetBackdropBorderColor(0.58, 0.16, 0.22, 0.95)
        end
    end
end

function UI:UpdateStatusBadge()
    if not self.statusBox or ns.testMode then return end

    local spec = ns.spec or "UNHOLY"
    local mode = ns.mode or "PVE"
    local pres = ns.presence or "NONE"
    local shortSpec = (spec == "UNHOLY" and "UH") or (spec == "FROST" and "FRST") or "BLD"
    local presTag = (pres == "FROST" and "FP") or (pres == "UNHOLY" and "UP") or (pres == "BLOOD" and "BP") or "--"

    local hasHostile = UnitExists("target") and not UnitIsDead("target") and UnitCanAttack("player", "target")
    local pct = 100
    if hasHostile then
        local hp = UnitHealth("target") or 0
        local hpMax = UnitHealthMax("target") or 1
        if hpMax <= 0 then hpMax = 1 end
        pct = (hp / hpMax) * 100
    end

    local aoeActive = ns.aoeManual or (ns.state and ns.state.aoeMode)
    if aoeActive and mode ~= "PVP" then
        if hasHostile then
            self.statusBox.text:SetText(format("|cff33e6ffAOE %d%%|r", floor(pct)))
        else
            self.statusBox.text:SetText("|cff33e6ffAOE ON|r")
        end
        self.statusBox:SetBackdropColor(0.04, 0.20, 0.26, 0.95)
        self.statusBox:SetBackdropBorderColor(0.20, 0.85, 1.00, 1.0)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()
        return
    end

    if mode == "PVP" then
        if pres == "FROST" then
            self.statusBox.text:SetText(format("|cff66ddff%s [FP]|r", shortSpec))
            self.statusBox:SetBackdropColor(0.05, 0.16, 0.26, 0.95)
            self.statusBox:SetBackdropBorderColor(0.30, 0.78, 1.00, 1.0)
        else
            local hpStr = hasHostile and format(" %d%%", floor(pct)) or (" [" .. presTag .. "]")
            self.statusBox.text:SetText("|cffff6680" .. shortSpec .. hpStr .. "|r")
            self.statusBox:SetBackdropColor(0.22, 0.05, 0.10, 0.95)
            self.statusBox:SetBackdropBorderColor(0.85, 0.22, 0.34, 0.95)
        end
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()
        return
    end

    if mode == "TANK" then
        local styleTag = (ns.db and ns.db.tankStyle == "SNAP") and "SNAP" or shortSpec
        if hasHostile then
            self.statusBox.text:SetText(format("|cff66ccff%s %d%%|r", styleTag, floor(pct)))
        else
            self.statusBox.text:SetText("|cff66ccff" .. styleTag .. " TANK|r")
        end
        self.statusBox:SetBackdropColor(0.06, 0.14, 0.22, 0.95)
        self.statusBox:SetBackdropBorderColor(0.28, 0.68, 0.95, 0.95)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()
        return
    end

    -- PVE DPS mode
    if not hasHostile then
        self.statusBox.text:SetText("|cffea546b" .. shortSpec .. " [" .. presTag .. "]|r")
        self.statusBox:SetBackdropColor(0.10, 0.08, 0.10, 0.95)
        self.statusBox:SetBackdropBorderColor(0.55, 0.20, 0.26, 0.85)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()
        return
    end

    if pct <= 35 then
        self.statusBox.text:SetText(format("|cffffb326%s %d%%|r", shortSpec, floor(pct)))
        self.statusBox:SetBackdropColor(0.28, 0.14, 0.04, 0.95)
        self.statusBox:SetBackdropBorderColor(1.00, 0.65, 0.15, 1.0)
        self.statusBox.flashMode = (spec == "FROST") and "PROC" or nil
        if not self.statusBox.flashMode then self.statusBox.glow:Hide() end
    else
        self.statusBox.text:SetText(format("|cffcccccc%s %d%%|r", shortSpec, floor(pct)))
        self.statusBox:SetBackdropColor(0.10, 0.08, 0.10, 0.95)
        self.statusBox:SetBackdropBorderColor(0.55, 0.20, 0.26, 0.85)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()
    end
end

-- === DOCKED TTD BADGE & MULTI-PURPOSE ALERT BANNER ===

function UI:UpdateTTD()
    if not self.ttdBox or ns.testMode then return end

    local st = ns.state
    if ns.mode == "PVP" or ns.db.showTTD == false or not st or not st.hasHostileTarget or st.targetTTD == nil then
        self.ttdBox:Hide()
        return
    end

    local ttd = st.targetTTD
    local minDiseaseTTD = (ns.db and ns.db.diseaseMinTTD) or 9
    local label = FormatTTD(ttd)

    if ttd >= 25 then
        self.ttdBox.text:SetText("|cff66ff88TTD " .. label .. "|r")
        self.ttdBox:SetBackdropColor(0.05, 0.14, 0.08, 0.95)
        self.ttdBox:SetBackdropBorderColor(0.30, 0.78, 0.45, 0.95)
    elseif ttd >= minDiseaseTTD then
        self.ttdBox.text:SetText("|cffffb833TTD " .. label .. "|r")
        self.ttdBox:SetBackdropColor(0.22, 0.14, 0.04, 0.95)
        self.ttdBox:SetBackdropBorderColor(0.95, 0.68, 0.18, 0.95)
    else
        self.ttdBox.text:SetText("|cffff4444TTD " .. label .. "|r")
        self.ttdBox:SetBackdropColor(0.28, 0.05, 0.05, 0.95)
        self.ttdBox:SetBackdropBorderColor(1.00, 0.25, 0.20, 0.95)
    end

    self.ttdBox:Show()
end

function UI:UpdateAlerts()
    if not self.alertBanner or ns.testMode then return end

    local st = ns.state
    local mode = ns.mode or "PVE"
    local pres = ns.presence or "NONE"

    -- 1. Missing Ghoul (Master of Ghouls)
    if st and st.needsPet then
        local cd = st.raiseDeadCD or 0
        if cd > 0.5 then
            self.alertBanner.text:SetText(format("|cffffcc66GHOUL DEAD - RAISE IN %ds|r", floor(cd + 0.5)))
            self.alertBanner:SetBackdropColor(0.24, 0.12, 0.04, 0.95)
            self.alertBanner:SetBackdropBorderColor(0.95, 0.58, 0.18, 0.95)
            self.alertBanner.flashMode = nil
            self.alertBanner.glow:Hide()
        else
            self.alertBanner.text:SetText("|cffffffffNO GHOUL - RAISE DEAD|r")
            self.alertBanner:SetBackdropColor(0.38, 0.04, 0.04, 0.95)
            self.alertBanner:SetBackdropBorderColor(1.0, 0.22, 0.18, 1.0)
            self.alertBanner.flashMode = "URGENT"
        end
        self.alertBanner:Show()
        return
    end

    -- 2. Missing or Wrong Presence (never warns about Frost Presence in PvP or Tank mode)
    if pres == "NONE" then
        self.alertBanner.text:SetText("|cffffffffNO PRESENCE ACTIVE|r")
        self.alertBanner:SetBackdropColor(0.38, 0.04, 0.04, 0.95)
        self.alertBanner:SetBackdropBorderColor(1.0, 0.22, 0.18, 1.0)
        self.alertBanner.flashMode = "URGENT"
        self.alertBanner:Show()
        return
    elseif mode == "PVE" and pres == "FROST" then
        self.alertBanner.text:SetText("|cffffffffFROST PRESENCE IN DPS MODE|r")
        self.alertBanner:SetBackdropColor(0.34, 0.08, 0.08, 0.95)
        self.alertBanner:SetBackdropBorderColor(1.0, 0.30, 0.25, 1.0)
        self.alertBanner.flashMode = "URGENT"
        self.alertBanner:Show()
        return
    end

    -- 3. Missing Horn of Winter (respects Shaman Strength of Earth Totem)
    if st and st.needsHornOfWinter then
        self.alertBanner.text:SetText("|cffffe066MISSING HORN OF WINTER|r")
        self.alertBanner:SetBackdropColor(0.22, 0.16, 0.04, 0.95)
        self.alertBanner:SetBackdropBorderColor(0.95, 0.78, 0.22, 0.95)
        self.alertBanner.flashMode = "READY"
        self.alertBanner:Show()
        return
    end

    self.alertBanner.flashMode = nil
    self.alertBanner.glow:Hide()
    self.alertBanner:Hide()
end

-- === TOP TARGET CAST BAR & TARGET-OF-TARGET PILL ===

function UI:UpdateTargetCastTarget(force)
    if not self.castTargetBox or ns.testMode then return end
    if not self.castRow or not self.castRow:IsShown() then return end

    local ttGUID = UnitExists("targettarget") and UnitGUID("targettarget") or nil
    if not force and ttGUID == self.targetCast.lastTargetGUID then
        return
    end
    self.targetCast.lastTargetGUID = ttGUID

    if not ttGUID then
        self.castTargetBox.text:SetText("|cff777777-|r")
        self.castTargetBox:SetBackdropColor(0.06, 0.05, 0.08, 0.95)
        self.castTargetBox:SetBackdropBorderColor(0.58, 0.16, 0.22, 0.9)
        self.castTargetBox.flashMode = nil
        self.castTargetBox.glow:Hide()
        return
    end

    if UnitIsUnit("targettarget", "player") then
        self.castTargetBox.text:SetText("|cffffffff>> YOU <<|r")
        self.castTargetBox:SetBackdropColor(0.62, 0.05, 0.05, 0.98)
        self.castTargetBox:SetBackdropBorderColor(1.0, 0.22, 0.18, 1.0)
        self.castTargetBox.flashMode = "URGENT"
        return
    end

    local name = UnitName("targettarget") or ""
    local hex = "ffffff"
    if UnitIsPlayer("targettarget") then
        local _, cls = UnitClass("targettarget")
        local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
        if c then
            hex = format("%02x%02x%02x", floor(c.r * 255), floor(c.g * 255), floor(c.b * 255))
        end
    else
        hex = "ffd27d"
    end

    self.castTargetBox.text:SetText("|cff" .. hex .. name .. "|r")
    self.castTargetBox:SetBackdropColor(0.06, 0.05, 0.08, 0.95)
    self.castTargetBox:SetBackdropBorderColor(0.58, 0.16, 0.22, 0.9)
    self.castTargetBox.flashMode = nil
    self.castTargetBox.glow:Hide()
end

function UI:HideTargetCastBar()
    self.targetCast.active = false
    self.targetCast.lastTargetGUID = nil
    if self.castTargetBox then
        self.castTargetBox.flashMode = nil
        if self.castTargetBox.glow then
            self.castTargetBox.glow:Hide()
        end
    end
    if self.castRow then
        self.castRow:Hide()
    end
    self:UpdateDragBarAnchor()
end

function UI:UpdateTargetCastBar()
    if not self.castRow or ns.testMode then return end

    if ns.db.showTargetCastBar == false or not UnitExists("target") then
        self:HideTargetCastBar()
        return
    end

    local name, _, text, texture, startMS, endMS, _, _, notInterruptible = UnitCastingInfo("target")
    local isChannel = false

    if not name then
        name, _, text, texture, startMS, endMS, _, notInterruptible = UnitChannelInfo("target")
        isChannel = (name ~= nil)
    end

    if not name or not startMS or not endMS or endMS <= startMS then
        self:HideTargetCastBar()
        return
    end

    local startSec = startMS / 1000
    local endSec = endMS / 1000
    local now = GetTime()
    local rem = endSec - now
    if rem <= 0 then
        self:HideTargetCastBar()
        return
    end

    self.targetCast.active = true
    self.targetCast.isChannel = isChannel
    self.targetCast.startTime = startSec
    self.targetCast.endTime = endSec
    self.targetCast.notInterruptible = notInterruptible and true or false

    self.castIcon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    self.castSpellText:SetText((text and text ~= "") and text or name)
    self.castTimeText:SetText(format("%.1fs", rem))

    if notInterruptible then
        self.castBar:SetStatusBarColor(0.75, 0.22, 0.25, 1)
        self.castBarBg:SetBackdropBorderColor(0.65, 0.65, 0.72, 0.95)
    elseif isChannel then
        self.castBar:SetStatusBarColor(0.18, 0.74, 0.90, 1)
        self.castBarBg:SetBackdropBorderColor(0.35, 0.80, 0.95, 0.95)
    else
        self.castBar:SetStatusBarColor(0.95, 0.70, 0.12, 1)
        self.castBarBg:SetBackdropBorderColor(1.00, 0.80, 0.25, 0.95)
    end

    local dur = endSec - startSec
    local progress = isChannel and (rem / dur) or ((now - startSec) / dur)
    if progress < 0 then progress = 0 end
    if progress > 1 then progress = 1 end
    self.castBar:SetValue(progress)

    self.castRow:Show()
    self:UpdateTargetCastTarget(true)
    self:UpdateDragBarAnchor()
end

function UI:TickTargetCastBar(elapsed)
    if ns.testMode or not self.targetCast.active or not self.castRow then
        return
    end

    if not UnitExists("target") then
        self:UpdateTargetCastBar()
        return
    end

    local now = GetTime()
    local tc = self.targetCast
    local rem = tc.endTime - now
    if rem <= 0 then
        self:UpdateTargetCastBar()
        return
    end

    local dur = tc.endTime - tc.startTime
    if dur > 0 then
        local progress = tc.isChannel and (rem / dur) or ((now - tc.startTime) / dur)
        if progress < 0 then progress = 0 end
        if progress > 1 then progress = 1 end
        self.castBar:SetValue(progress)
    end
    self.castTimeText:SetText(format("%.1fs", rem))

    self:UpdateTargetCastTarget(false)
end

-- === VISIBILITY & SLOT RENDERING API ===

function UI:UpdateVisibility()
    if not self.frame then return end
    if ns.testMode or not ns.db.locked then
        self.frame:Show()
        return
    end

    local vis = ns.db.visibility or "ALWAYS"
    if vis == "ALWAYS" then
        self.frame:Show()
    elseif vis == "COMBAT" then
        if ns.inCombat then self.frame:Show() else self.frame:Hide() end
    elseif vis == "TARGET" then
        if ns.inCombat or (UnitExists("target") and UnitCanAttack("player", "target")) then
            self.frame:Show()
        else
            self.frame:Hide()
        end
    end
end

function UI:SetPrioritySlot(slotIdx, iconTexture, flashMode, cdStart, cdDur, subTag, outOfRange, readyIn)
    local btn = self.priorityButtons[slotIdx]
    if not btn then return end

    -- Priority slots never show the dark cooldown clock sweep (clean visibility + numeric countdown instead)
    CooldownFrame_SetTimer(btn.cooldown, 0, 0, 0)

    if not iconTexture then
        btn.icon:SetTexture(0.08, 0.07, 0.09, 0.7)
        btn.icon:SetDesaturated(false)
        btn.icon:SetVertexColor(1, 1, 1)
        btn.icon:SetAlpha(1)
        btn.timerText:SetText("")
        btn.stackText:SetText("")
        btn.flashMode = nil
        btn.glow:Hide()
        if btn.rangeBorder then btn.rangeBorder:Hide() end
        return
    end

    btn.icon:SetTexture(iconTexture)
    btn.stackText:SetText(subTag or "")

    -- Out-of-range feedback: gentle desaturation/tint + crisp 2px red border across Slots 1-3
    if outOfRange then
        btn.icon:SetDesaturated(true)
        btn.icon:SetVertexColor(0.76, 0.70, 0.70)
        btn.icon:SetAlpha(0.92)
        if btn.rangeBorder then btn.rangeBorder:Show() end
        btn.flashMode = nil
        btn.glow:Hide()
    else
        btn.icon:SetDesaturated(false)
        btn.icon:SetVertexColor(1, 1, 1)
        btn.icon:SetAlpha(1)
        if btn.rangeBorder then btn.rangeBorder:Hide() end
        btn.flashMode = flashMode
        if not flashMode then
            btn.glow:Hide()
        end
    end

    -- Top priority slot displays seconds countdown whenever the ability is not yet ready (waiting on runes/GCD/CD)
    if slotIdx == 1 and readyIn and readyIn > 0.15 then
        btn.timerText:SetText(format("%.1f", readyIn))
        if readyIn <= 1.0 then
            btn.timerText:SetTextColor(1.0, 0.92, 0.35, 1)
        else
            btn.timerText:SetTextColor(1.0, 1.0, 1.0, 1)
        end
    else
        btn.timerText:SetText("")
    end
end

function UI:SetTrackerSlot(slotIdx, iconTexture, remaining, stacks, isActive, flashMode, cdStart, cdDur)
    local btn = self.trackerButtons[slotIdx]
    if not btn then return end

    if not iconTexture then
        btn.icon:SetTexture(0.08, 0.07, 0.09, 0.5)
        btn.icon:SetDesaturated(false)
        btn.icon:SetAlpha(0.45)
        btn.timerText:SetText("")
        btn.stackText:SetText("")
        btn.flashMode = nil
        btn.glow:Hide()
        CooldownFrame_SetTimer(btn.cooldown, 0, 0, 0)
        return
    end

    btn.icon:SetTexture(iconTexture)
    btn.icon:SetDesaturated(not isActive)
    btn.icon:SetAlpha(isActive and 1.0 or 0.45)

    local tStr = FormatTime(remaining)
    btn.timerText:SetText(tStr)
    if remaining and remaining > 0 and remaining <= 4 then
        btn.timerText:SetTextColor(1, 0.3, 0.25, 1)
    else
        btn.timerText:SetTextColor(1, 1, 1, 1)
    end

    btn.stackText:SetText((stacks and stacks > 0) and tostring(stacks) or "")
    btn.flashMode = flashMode
    if not flashMode then
        btn.glow:Hide()
    end

    if cdStart and cdDur and cdDur > 0 then
        CooldownFrame_SetTimer(btn.cooldown, cdStart, cdDur, 1)
    else
        CooldownFrame_SetTimer(btn.cooldown, 0, 0, 0)
    end
end

function UI:ClearAllSlots()
    for i = 1, 3 do
        self:SetPrioritySlot(i, nil)
    end
    for i = 1, NUM_SLOTS do
        self:SetTrackerSlot(i, nil)
    end
end

-- Smooth pulse driver for all flashing buttons + Status badge + Alert banner + Cast target pill
function UI:TickFlash(elapsed)
    self.flashTime = self.flashTime + elapsed

    local function updateGlow(frameObj)
        if not frameObj or not frameObj.glow then return end
        local mode = frameObj.flashMode
        if mode and FLASH_STYLES[mode] then
            local style = FLASH_STYLES[mode]
            local alpha = 0.45 + 0.55 * (0.5 + 0.5 * sin(self.flashTime * style.speed))
            frameObj.glow:SetGlowColor(style.r, style.g, style.b, alpha)
            frameObj.glow:Show()
        elseif frameObj.glow:IsShown() then
            frameObj.glow:Hide()
        end
    end

    for i = 1, 3 do
        updateGlow(self.priorityButtons[i])
    end
    for i = 1, NUM_SLOTS do
        updateGlow(self.trackerButtons[i])
    end
    updateGlow(self.statusBox)
    updateGlow(self.alertBanner)
    updateGlow(self.castTargetBox)
end

function UI:OnSpecChanged()
    if ns.testMode then
        self:SetTestMode(true)
    else
        self:UpdateStatusBadge()
        self:UpdateAlerts()
    end
end

function UI:OnModeChanged()
    if ns.testMode then
        self:SetTestMode(true)
    else
        self:UpdateModePill()
        self:UpdateStatusBadge()
        self:UpdateRPTick()
        self:UpdateTTD()
        self:UpdateAlerts()
    end
end

-- === TEST PREVIEW MODE (/clcdk2 test) ===

local function PreviewRuneStrip(self)
    local sample = {
        { rType = 4, ready = true,  frac = 1.0,  text = "D" },   -- Death Rune ready
        { rType = 1, ready = false, frac = 0.62, text = "3.8" }, -- Blood recharging
        { rType = 3, ready = true,  frac = 1.0,  text = "F" },   -- Frost ready
        { rType = 3, ready = false, frac = 0.35, text = "6.5" }, -- Frost recharging
        { rType = 2, ready = true,  frac = 1.0,  text = "U" },   -- Unholy ready
        { rType = 2, ready = false, frac = 0.80, text = "2.0" }, -- Unholy nearly ready
    }
    for i = 1, 6 do
        local seg = self.runeBars[i]
        local s = sample[i]
        local col = RUNE_COLORS[s.rType]
        seg.bar:SetValue(s.frac)
        if s.ready then
            seg.bar:SetStatusBarColor(col.r, col.g, col.b, 1.0)
            seg:SetBackdropBorderColor(col.r, col.g, col.b, 0.95)
            seg.text:SetTextColor(1, 1, 1, 0.95)
        else
            seg.bar:SetStatusBarColor(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.95)
            seg:SetBackdropBorderColor(0.28, 0.28, 0.34, 0.85)
            seg.text:SetTextColor(0.85, 0.85, 0.90, 1)
        end
        seg.text:SetText(s.text)
    end
end

function UI:SetTestMode(enabled)
    if not enabled then
        self:ClearAllSlots()
        self:HideTargetCastBar()
        self:UpdateRunes()
        self:UpdateSwingTimer()
        self:UpdateRunicPower()
        self:UpdateRPTick()
        self:UpdateModePill()
        self:UpdateStatusBadge()
        self:UpdateTTD()
        self:UpdateAlerts()
        self:UpdateTargetCastBar()
        self:UpdateVisibility()
        return
    end

    self.frame:Show()
    local mode = ns.mode or "PVE"
    local spec = ns.spec or "UNHOLY"

    self:UpdateModePill()
    PreviewRuneStrip(self)

    -- Preview Melee Swing Timer bar
    if self.swingBar and ns.db.showSwingTimer ~= false then
        self.swingBar:SetValue(0.64)
        self.swingBar:SetStatusBarColor(0.95, 0.82, 0.48, 0.95)
        self.swingBg:SetBackdropBorderColor(0.55, 0.45, 0.26, 0.90)
        self.swingLabel:SetText("SWING")
        self.swingTimeText:SetText("1.2s")
    end

    -- Preview Runic Power bar with active reserve tick
    self.rpBar:SetMinMaxValues(0, 100)
    self.rpBar:SetValue(68)
    self.rpBar:SetStatusBarColor(0.08, 0.62, 0.92, 1)
    self.rpText:SetText("68 / 100  (|cff66ff88R:20|r)")

    local innerW = RP_BAR_WIDTH - 4
    local tickX = innerW * 0.20
    local tr, tg, tb = 0.15, 0.95, 0.45
    if mode == "PVP" then tr, tg, tb = 1.00, 0.30, 0.45
    elseif mode == "TANK" then tr, tg, tb = 1.00, 0.82, 0.25 end
    self.rpTick:SetTexture(tr, tg, tb, 0.95)
    self.rpTick:ClearAllPoints()
    self.rpTick:SetPoint("CENTER", self.rpBar, "LEFT", tickX, 0)
    self.rpTick:Show()
    self.rpReserveShade:SetTexture(tr, tg, tb, 0.16)
    self.rpReserveShade:SetWidth(tickX)
    self.rpReserveShade:Show()

    if mode == "PVP" then
        self:SetPrioritySlot(1, ns:GetSpellIcon(45524), "READY", 0, 0, "COI")
        self:SetPrioritySlot(2, ns:GetSpellIcon(55090), nil, 0, 0, "SS")
        self:SetPrioritySlot(3, ns:GetSpellIcon(47541), "PROC", 0, 0, "DC")

        -- Left 4x2 (Slots 1-8)
        self:SetTrackerSlot(1, ns:GetSpellIcon(55095), 11.2, 0, true, nil)       -- Frost Fever
        self:SetTrackerSlot(2, ns:GetSpellIcon(55078), 11.2, 0, true, nil)       -- Blood Plague
        self:SetTrackerSlot(3, ns:GetSpellIcon(47528), 0, 0, true, "URGENT")     -- Mind Freeze
        self:SetTrackerSlot(4, ns:GetSpellIcon(47476), 18.0, 0, false, nil)      -- Strangulate
        self:SetTrackerSlot(5, ns:GetSpellIcon(49576), 0, 0, true, nil)          -- Death Grip
        self:SetTrackerSlot(6, ns:GetSpellIcon(47481), 0, 0, true, nil)          -- Gnaw
        self:SetTrackerSlot(7, ns:GetSpellIcon(45524), 6.2, 0, true, nil)        -- Chains of Ice
        self:SetTrackerSlot(8, ns:GetSpellIcon(49158), 0, 0, true, nil)          -- Corpse Explosion

        -- Right 4x2 (Slots 9-16)
        self:SetTrackerSlot(9,  ns:GetSpellIcon(49222), 210, 3, true, nil)       -- Bone Shield
        self:SetTrackerSlot(10, ns:GetSpellIcon(48707), 0, 0, true, "DEFENSE")   -- AMS
        self:SetTrackerSlot(11, ns:GetSpellIcon(48792), 42.0, 0, false, nil)     -- IBF
        self:SetTrackerSlot(12, ns:GetSpellIcon(49039), 0, 0, true, nil)         -- Lichborne
        self:SetTrackerSlot(13, ns:GetSpellIcon(49206), 0, 0, true, "PROC")      -- Gargoyle
        self:SetTrackerSlot(14, ns:GetSpellIcon(42292), 0, 0, true, nil)         -- PvP Trinket
        self:SetTrackerSlot(15, ns:GetSpellIcon(48743), 0, 0, true, nil)         -- Death Pact
        self:SetTrackerSlot(16, ns:GetSpellIcon(47568), 110, 0, false, nil)      -- ERW

        self.statusBox.text:SetText("|cff66ddffUH [FP]|r")
        self.statusBox:SetBackdropColor(0.05, 0.16, 0.26, 0.95)
        self.statusBox:SetBackdropBorderColor(0.30, 0.78, 1.00, 1.0)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()

        self.ttdBox:Hide()
        self.alertBanner.text:SetText("|cffffcc66GHOUL DEAD - RAISE IN 14s|r")
        self.alertBanner:SetBackdropColor(0.24, 0.12, 0.04, 0.95)
        self.alertBanner:SetBackdropBorderColor(0.95, 0.58, 0.18, 0.95)
        self.alertBanner.flashMode = nil
        self.alertBanner.glow:Hide()
        self.alertBanner:Show()

    elseif mode == "TANK" then
        self:SetPrioritySlot(1, ns:GetSpellIcon(56815), "PROC", 0, 0, "RS")
        self:SetPrioritySlot(2, ns:GetSpellIcon(49998), "READY", 0, 0, "DS")
        self:SetPrioritySlot(3, ns:GetSpellIcon(55050), nil, 0, 0, "HS")

        -- Left 4x2 (Slots 1-8)
        self:SetTrackerSlot(1, ns:GetSpellIcon(55095), 14.2, 0, true, nil)       -- Frost Fever
        self:SetTrackerSlot(2, ns:GetSpellIcon(55078), 14.2, 0, true, nil)       -- Blood Plague
        self:SetTrackerSlot(3, ns:GetSpellIcon(64859), 6.4, 0, true, nil)        -- Blade Barrier
        self:SetTrackerSlot(4, ns:GetSpellIcon(56815), 0, 0, true, "PROC")       -- Rune Strike
        self:SetTrackerSlot(5, ns:GetSpellIcon(56222), 0, 0, true, nil)          -- Dark Command
        self:SetTrackerSlot(6, ns:GetSpellIcon(47528), 0, 0, true, nil)          -- Mind Freeze
        self:SetTrackerSlot(7, ns:GetSpellIcon(43265), 7.5, 0, false, nil)       -- Death and Decay
        self:SetTrackerSlot(8, ns:GetSpellIcon(49576), 0, 0, true, nil)          -- Death Grip

        -- Right 4x2 (Slots 9-16)
        self:SetTrackerSlot(9,  ns:GetSpellIcon(55233), 0, 0, true, nil)         -- Vampiric Blood
        self:SetTrackerSlot(10, ns:GetSpellIcon(48982), 0, 0, true, nil)         -- Rune Tap
        self:SetTrackerSlot(11, ns:GetSpellIcon(48792), 34.0, 0, false, nil)     -- IBF
        self:SetTrackerSlot(12, ns:GetSpellIcon(48707), 0, 0, true, "DEFENSE")   -- AMS
        self:SetTrackerSlot(13, ns:GetSpellIcon(48743), 0, 0, true, nil)         -- Death Pact
        self:SetTrackerSlot(14, ns:GetSpellIcon(42650), 0, 0, true, nil)         -- Army of the Dead
        self:SetTrackerSlot(15, ns:GetSpellIcon(47568), 0, 0, true, nil)         -- Trinket/ERW
        self:SetTrackerSlot(16, ns:GetSpellIcon(53762), 0, 3, true, nil)         -- Indestructible

        self.statusBox.text:SetText("|cff66ccffBLD 64%|r")
        self.statusBox:SetBackdropColor(0.06, 0.14, 0.22, 0.95)
        self.statusBox:SetBackdropBorderColor(0.28, 0.68, 0.95, 0.95)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()

        self.alertBanner:Hide()

    elseif spec == "FROST" then
        self:SetPrioritySlot(1, ns:GetSpellIcon(49143), "PROC", 0, 0, "FS")
        self:SetPrioritySlot(2, ns:GetSpellIcon(49020), "READY", 0, 0, "OB")
        self:SetPrioritySlot(3, ns:GetSpellIcon(49184), "PROC", 0, 0, "HB")

        -- Left 4x2 (Slots 1-8)
        self:SetTrackerSlot(1, ns:GetSpellIcon(55095), 9.4, 0, true, nil)        -- Frost Fever
        self:SetTrackerSlot(2, ns:GetSpellIcon(55078), 9.4, 0, true, nil)        -- Blood Plague
        self:SetTrackerSlot(3, ns:GetSpellIcon(51124), 12.0, 0, true, "PROC")    -- Killing Machine
        self:SetTrackerSlot(4, ns:GetSpellIcon(59052), 8.2, 0, true, "PROC")     -- Rime
        self:SetTrackerSlot(5, ns:GetSpellIcon(49184), 0, 0, true, nil)          -- Howling Blast
        self:SetTrackerSlot(6, ns:GetSpellIcon(47528), 0, 0, true, nil)          -- Mind Freeze
        self:SetTrackerSlot(7, nil)
        self:SetTrackerSlot(8, nil)

        -- Right 4x2 (Slots 9-16)
        self:SetTrackerSlot(9,  ns:GetSpellIcon(51271), 0, 0, true, "READY")     -- Unbreakable Armor
        self:SetTrackerSlot(10, ns:GetSpellIcon(45529), 0, 0, true, nil)         -- Blood Tap
        self:SetTrackerSlot(11, ns:GetSpellIcon(48707), 0, 0, true, "DEFENSE")   -- AMS
        self:SetTrackerSlot(12, ns:GetSpellIcon(57330), 84.0, 0, true, nil)      -- Horn of Winter
        self:SetTrackerSlot(13, ns:GetSpellIcon(42650), 0, 0, true, nil)         -- Army of the Dead
        self:SetTrackerSlot(14, ns:GetSpellIcon(47568), 0, 0, true, nil)         -- ERW
        self:SetTrackerSlot(15, ns:GetSpellIcon(54758), 14.0, 0, false, nil)     -- Eng Gloves
        self:SetTrackerSlot(16, ns:GetSpellIcon(53908), 0, 4, true, nil)         -- Potion of Speed

        self.statusBox.text:SetText("|cffffb326FRST 31%|r")
        self.statusBox:SetBackdropColor(0.28, 0.14, 0.04, 0.95)
        self.statusBox:SetBackdropBorderColor(1.00, 0.65, 0.15, 1.0)
        self.statusBox.flashMode = "PROC"

        self.alertBanner.text:SetText("|cffffe066MISSING HORN OF WINTER|r")
        self.alertBanner:SetBackdropColor(0.22, 0.16, 0.04, 0.95)
        self.alertBanner:SetBackdropBorderColor(0.95, 0.78, 0.22, 0.95)
        self.alertBanner.flashMode = "READY"
        self.alertBanner:Show()

    elseif spec == "BLOOD" then
        self:SetPrioritySlot(1, ns:GetSpellIcon(55050), "READY", 0, 0, "HS")
        self:SetPrioritySlot(2, ns:GetSpellIcon(49998), nil, 0, 0, "DS")
        self:SetPrioritySlot(3, ns:GetSpellIcon(47541), nil, 0, 0, "DC")

        -- Left 4x2 (Slots 1-8)
        self:SetTrackerSlot(1, ns:GetSpellIcon(55095), 11.0, 0, true, nil)       -- Frost Fever
        self:SetTrackerSlot(2, ns:GetSpellIcon(55078), 11.0, 0, true, nil)       -- Blood Plague
        self:SetTrackerSlot(3, ns:GetSpellIcon(49016), 0, 0, true, "READY")      -- Hysteria
        self:SetTrackerSlot(4, ns:GetSpellIcon(49028), 32.0, 0, false, nil)      -- DRW
        self:SetTrackerSlot(5, ns:GetSpellIcon(43265), 0, 0, true, nil)          -- Death and Decay
        self:SetTrackerSlot(6, ns:GetSpellIcon(47528), 0, 0, true, nil)          -- Mind Freeze
        self:SetTrackerSlot(7, nil)
        self:SetTrackerSlot(8, nil)

        -- Right 4x2 (Slots 9-16)
        self:SetTrackerSlot(9,  ns:GetSpellIcon(53365), 10.5, 0, true, "PROC")   -- Unholy Strength
        self:SetTrackerSlot(10, ns:GetSpellIcon(47568), 0, 0, true, nil)         -- ERW
        self:SetTrackerSlot(11, ns:GetSpellIcon(48707), 0, 0, true, "DEFENSE")   -- AMS
        self:SetTrackerSlot(12, ns:GetSpellIcon(57330), 95.0, 0, true, nil)      -- HoW
        self:SetTrackerSlot(13, ns:GetSpellIcon(42650), 0, 0, true, nil)         -- Army of the Dead
        self:SetTrackerSlot(14, ns:GetSpellIcon(53365), 0, 0, true, nil)         -- Trinket 1
        self:SetTrackerSlot(15, ns:GetSpellIcon(54758), 0, 0, true, nil)         -- Eng Gloves
        self:SetTrackerSlot(16, ns:GetSpellIcon(53908), 0, 5, true, nil)         -- Potion of Speed

        self.statusBox.text:SetText("|cffccccccBLD 58%|r")
        self.statusBox:SetBackdropColor(0.10, 0.08, 0.10, 0.95)
        self.statusBox:SetBackdropBorderColor(0.55, 0.20, 0.26, 0.85)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()

        self.alertBanner:Hide()

    else -- UNHOLY PvE
        self:SetPrioritySlot(1, ns:GetSpellIcon(55090), "READY", 0, 0, "SS", false, 0.8)
        self:SetPrioritySlot(2, ns:GetSpellIcon(50842), "URGENT", 0, 0, "PST")
        self:SetPrioritySlot(3, ns:GetSpellIcon(45902), nil, 0, 0, "BS", true, 0)

        -- Left 4x2 (Slots 1-8)
        self:SetTrackerSlot(1, ns:GetSpellIcon(55095), 3.1, 0, true, "URGENT")   -- Frost Fever
        self:SetTrackerSlot(2, ns:GetSpellIcon(55078), 3.1, 0, true, "URGENT")   -- Blood Plague
        self:SetTrackerSlot(3, ns:GetSpellIcon(66803), 14.5, 0, true, nil)       -- Desolation
        self:SetTrackerSlot(4, ns:GetSpellIcon(49222), 180, 3, true, nil)        -- Bone Shield
        self:SetTrackerSlot(5, ns:GetSpellIcon(43265), 6.2, 0, false, nil)       -- Death and Decay
        self:SetTrackerSlot(6, ns:GetSpellIcon(47528), 0, 0, true, nil)          -- Mind Freeze
        self:SetTrackerSlot(7, nil)
        self:SetTrackerSlot(8, nil)

        -- Right 4x2 (Slots 9-16)
        self:SetTrackerSlot(9,  ns:GetSpellIcon(49206), 0, 0, true, "PROC")      -- Gargoyle (Snapshot!)
        self:SetTrackerSlot(10, ns:GetSpellIcon(53365), 11.4, 0, true, "PROC")   -- Unholy Strength
        self:SetTrackerSlot(11, ns:GetSpellIcon(48707), 0, 0, true, "DEFENSE")   -- AMS
        self:SetTrackerSlot(12, ns:GetSpellIcon(57330), 72.0, 0, true, nil)      -- HoW
        self:SetTrackerSlot(13, ns:GetSpellIcon(42650), 0, 0, true, nil)         -- Army of the Dead
        self:SetTrackerSlot(14, ns:GetSpellIcon(47568), 0, 0, true, nil)         -- ERW
        self:SetTrackerSlot(15, ns:GetSpellIcon(54758), 0, 0, true, "READY")     -- Eng Gloves
        self:SetTrackerSlot(16, ns:GetSpellIcon(53908), 0, 4, true, nil)         -- Potion of Speed

        self.statusBox.text:SetText("|cffccccccUH 62%|r")
        self.statusBox:SetBackdropColor(0.10, 0.08, 0.10, 0.95)
        self.statusBox:SetBackdropBorderColor(0.55, 0.20, 0.26, 0.85)
        self.statusBox.flashMode = nil
        self.statusBox.glow:Hide()

        self.alertBanner.text:SetText("|cffffffffNO GHOUL - RAISE DEAD|r")
        self.alertBanner:SetBackdropColor(0.38, 0.04, 0.04, 0.95)
        self.alertBanner:SetBackdropBorderColor(1.0, 0.22, 0.18, 1.0)
        self.alertBanner.flashMode = "URGENT"
        self.alertBanner:Show()
    end

    -- Preview TTD badge (PvE / Tank only)
    if mode ~= "PVP" and ns.db.showTTD ~= false then
        self.ttdBox.text:SetText("|cff66ff88TTD 2:14|r")
        self.ttdBox:SetBackdropColor(0.05, 0.14, 0.08, 0.95)
        self.ttdBox:SetBackdropBorderColor(0.30, 0.78, 0.45, 0.95)
        self.ttdBox:Show()
    else
        self.ttdBox:Hide()
    end

    -- Preview Top Target Cast Bar + Target-of-Target alert
    if ns.db.showTargetCastBar ~= false then
        if mode == "PVP" then
            self.castIcon:SetTexture(ns:GetSpellIcon(118)) -- Polymorph
            self.castSpellText:SetText("Polymorph")
            self.castTimeText:SetText("0.9s")
            self.castBar:SetStatusBarColor(0.95, 0.70, 0.12, 1)
            self.castBarBg:SetBackdropBorderColor(1.00, 0.80, 0.25, 0.95)
            self.castBar:SetValue(0.45)
        else
            self.castIcon:SetTexture(ns:GetSpellIcon(72762)) -- Defile
            self.castSpellText:SetText("Defile")
            self.castTimeText:SetText("1.4s")
            self.castBar:SetStatusBarColor(0.75, 0.22, 0.25, 1)
            self.castBarBg:SetBackdropBorderColor(0.65, 0.65, 0.72, 0.95)
            self.castBar:SetValue(0.32)
        end
        self.castTargetBox.text:SetText("|cffffffff>> YOU <<|r")
        self.castTargetBox:SetBackdropColor(0.62, 0.05, 0.05, 0.98)
        self.castTargetBox:SetBackdropBorderColor(1.0, 0.22, 0.18, 1.0)
        self.castTargetBox.flashMode = "URGENT"
        self.castRow:Show()
        self:UpdateDragBarAnchor()
    else
        self:HideTargetCastBar()
    end
end

-- Lightweight Melee Swing Timer listener (3.3.5a MH melee + Rune Strike replacement)
local RUNE_STRIKE_NAME = GetSpellInfo(56815) or "Rune Strike"
local swingFrame = CreateFrame("Frame", "CLC_DK2_SwingFrame")
swingFrame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
swingFrame:RegisterEvent("UNIT_ATTACK_SPEED")
swingFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

swingFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_REGEN_ENABLED" then
        UI.swing.active = false
        UI:UpdateSwingTimer()
        return
    elseif event == "UNIT_ATTACK_SPEED" then
        local unit = ...
        if unit == "player" then
            UI:RescaleSwingSpeed()
        end
        return
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if ns.db and ns.db.showSwingTimer == false then return end
        local _, subEvent, srcGUID, _, _, _, _, _, spellId, spellName = ...
        if srcGUID ~= UnitGUID("player") then return end

        local isMHSwing = false
        if subEvent == "SWING_DAMAGE" or subEvent == "SWING_MISSED" then
            -- Dual-wield heuristic: if an off-hand is equipped, ignore rapid secondary hits inside 45% of MH swing
            local mhSpeed, ohSpeed = UnitAttackSpeed("player")
            local now = GetTime()
            if ohSpeed and UI.swing.active and (now - UI.swing.startTime) < ((mhSpeed or 2.6) * 0.45) then
                return
            end
            isMHSwing = true
        elseif (subEvent == "SPELL_DAMAGE" or subEvent == "SPELL_MISSED")
            and (spellId == 56815 or spellName == RUNE_STRIKE_NAME) then
            -- Rune Strike replaces the main-hand melee swing in 3.3.5a
            isMHSwing = true
        end

        if isMHSwing then
            UI:StartSwing(GetTime())
        end
    end
end)
