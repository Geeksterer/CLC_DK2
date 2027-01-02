local addonName, ns = ...
CLC_DK2 = ns

local _, playerClass = UnitClass("player")
ns.isDK = (playerClass == "DEATHKNIGHT")
ns.addonName = addonName
ns.longName = "CLC DK2"
ns.version = GetAddOnMetadata(addonName, "Version") or "1.0.2"
ns.supportsTankRole = true
ns.NUM_TRACKER_SLOTS = 16 -- 8 Left (Slots 1-8) | 8 Right (Slots 9-16)
ns.DB_VERSION = 3

ns.spec = "UNHOLY"
ns.specSource = "INIT"
ns.mode = "PVE"
ns.modeReason = "DEFAULT_PVE"
ns.isManualMode = false
ns.presence = "NONE"
ns.inCombat = false
ns.testMode = false
ns.aoeManual = false
ns.glyphs = {}

local tonumber = tonumber
local tostring = tostring
local pairs = pairs
local ipairs = ipairs
local type = type
local strsplit = strsplit
local strtrim = strtrim
local strlower = string.lower
local strupper = string.upper
local format = string.format
local GetSpellInfo = GetSpellInfo
local UnitBuff = UnitBuff
local GetShapeshiftForm = GetShapeshiftForm
local GetNumGlyphSockets = GetNumGlyphSockets
local GetGlyphSocketInfo = GetGlyphSocketInfo
local InCombatLockdown = InCombatLockdown

-- Localized Presence spell names (3.3.5a)
local BLOOD_PRESENCE_NAME  = GetSpellInfo(48266) or "Blood Presence"
local FROST_PRESENCE_NAME  = GetSpellInfo(48263) or "Frost Presence"
local UNHOLY_PRESENCE_NAME = GetSpellInfo(48265) or "Unholy Presence"

-- Key 3.3.5a Death Knight Glyph Spell IDs
local GLYPH_IDS = {
    [63334] = "disease",          -- Glyph of Disease
    [58647] = "frostStrike",      -- Glyph of Frost Strike (-8 RP cost)
    [63335] = "howlingBlast",     -- Glyph of Howling Blast (applies Frost Fever)
    [63333] = "darkDeath",        -- Glyph of Dark Death
    [59336] = "deathStrike",      -- Glyph of Death Strike
    [58642] = "scourgeStrike",    -- Glyph of Scourge Strike
    [58631] = "icyTouch",         -- Glyph of Icy Touch
    [58673] = "boneShield",       -- Glyph of Bone Shield
    [58623] = "ams",              -- Glyph of Anti-Magic Shell
    [58676] = "vampiricBlood",    -- Glyph of Vampiric Blood
    [58635] = "unbreakableArmor", -- Glyph of Unbreakable Armor
    [58613] = "darkCommand",      -- Glyph of Dark Command
    [58686] = "ghoul",            -- Glyph of the Ghoul
}

local TRACKER_PROFILES = { "UNHOLY", "FROST", "BLOOD", "TANK", "PVP" }

-- 3.3.5a safe icon helper using GetSpellInfo
function ns:GetSpellIcon(spellID)
    if not spellID then
        return "Interface\\Icons\\INV_Misc_QuestionMark"
    end
    local _, _, icon = GetSpellInfo(spellID)
    return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- In 3.3.5a, GetSpellInfo(spellName) returns non-nil only if the spell is in the player's spellbook
function ns:PlayerKnowsSpell(spellID)
    if not spellID then return false end
    local name = GetSpellInfo(spellID)
    if not name or name == "" then
        return false
    end
    return (GetSpellInfo(name) ~= nil)
end

-- Detect currently active Death Knight Presence
function ns:GetActivePresence()
    if UnitBuff("player", FROST_PRESENCE_NAME) then
        return "FROST"
    elseif UnitBuff("player", UNHOLY_PRESENCE_NAME) then
        return "UNHOLY"
    elseif UnitBuff("player", BLOOD_PRESENCE_NAME) then
        return "BLOOD"
    end

    -- Fallback to shapeshift form index (1=Blood, 2=Frost, 3=Unholy)
    if GetShapeshiftForm then
        local form = GetShapeshiftForm()
        if form == 1 then
            return "BLOOD"
        elseif form == 2 then
            return "FROST"
        elseif form == 3 then
            return "UNHOLY"
        end
    end

    return "NONE"
end

-- Class callback consumed by class-agnostic ModeDetect.lua
function ns:IsTankRole()
    if ns.db and ns.db.modeAutoTankFrostPresence == false then
        return false
    end
    return (self:GetActivePresence() == "FROST")
end

-- Resolve active 16-slot tracker profile key based on Mode + Spec
function ns:GetActiveTrackerProfile()
    if ns.mode == "PVP" then
        return "PVP"
    elseif ns.mode == "TANK" then
        return "TANK"
    end
    return ns.spec or "UNHOLY"
end

-- Default SavedVariables schema (v1.0.2: 16 tracker slots + customTrackers + swing timer)
ns.defaults = {
    dbVersion = 3,
    locked = false,
    scale = 1.0,
    visibility = "ALWAYS", -- "ALWAYS", "COMBAT", "TARGET"
    showTargetCastBar = true,
    showTTD = true,
    showRuneBar = true,
    showSwingTimer = true,
    position = {
        point = "CENTER",
        relPoint = "CENTER",
        x = 0,
        y = -160,
    },
    minimap = {
        hide = false,
        angle = 225,
    },

    -- Mode Auto-Detection (consumed by ModeDetect.lua)
    modeOverride = "AUTO", -- "AUTO", "PVE", "PVP", "TANK"
    pvpResilienceThreshold = 250,
    pvpDetectOpenWorldTarget = true,
    modeAutoTankFrostPresence = true,

    -- Core PvE & Runic Power Settings
    diseaseRefresh = 5.0,       -- Seconds remaining to refresh diseases (Pestilence or IT+PS)
    diseaseMinTTD = 9,          -- Skip disease refreshes if target TTD is known to be < X sec
    amsReserveMode = "SMART",   -- "SMART", "BOSS", "ALWAYS", "OFF"
    amsReserveRP = 20,          -- RP reserved when AMS is ready / <= 3s CD
    respectStrengthOfEarth = true, -- Skip missing HoW alert if Shaman Strength of Earth is up
    potionChoice = "SPEED",     -- "SPEED" or "INDESTRUCTIBLE"
    tankPotionChoice = "INDESTRUCTIBLE",

    -- Unholy PvE Settings
    unholyWeaveDnD = false,          -- Weave Death and Decay into single-target (Morbidity builds)
    unholyTrackGhoulFrenzy = true,   -- Maintain Ghoul Frenzy if talented
    unholyGargoyleSnapshotGlow = true, -- Highlight Gargoyle when Fallen Crusader + Haste active

    -- Frost PvE Settings
    frostSyncBloodRunes = true,      -- Keep Blood runes paired for Blood of the North Death Runes
    frostKMOnFS = true,              -- Prioritize Frost Strike on Killing Machine procs

    -- Blood PvE Settings
    bloodUseHeartStrike = true,      -- Use Heart Strike (falls back to Blood Strike if untalented)

    -- Tanking Settings (Blood, Frost, and Unholy Tanking)
    tankStyle = "BALANCED",          -- "BALANCED" (Death Strike sustain/DRM) or "SNAP" (Icy Touch threat)
    tankDeathStrikeHP = 80,          -- Unholy/Frost tank HP% threshold to pivot F+U into Death Strike
    tankReserveRP = 20,              -- RP reserve for AMS / IBF / Rune Strike
    tankTrackRuneStrike = true,      -- Highlight off-GCD Rune Strike when usable

    -- PvP Settings (Unholy primary + Frost/Blood support)
    pvpUseChainsOfIce = true,        -- Use Chains of Ice instead of Icy Touch for Frost Fever
    pvpDeathStrikeHP = 70,           -- Pivot F+U runes into Death Strike below this HP%
    pvpRPReserve = 20,               -- RP reserve when AMS / IBF / Death Pact / Mind Freeze ready
    pvpBoneShieldPriority = true,    -- Prioritize Bone Shield uptime when off CD
    pvpLichborneHealHP = 85,         -- Highlight self-heal Death Coil while Lichborne is active

    -- User-added custom Spell ID trackers:
    -- [spellID] = { id = spellID, category = "BUFFS", mode = "AUTO", name = "Spell Name" }
    customTrackers = {},

    -- 16 configurable tracker slots per profile (Slots 1-8 Left 4x2 / Slots 9-16 Right 4x2)
    trackers = {
        UNHOLY = {
            "FROST_FEVER", "BLOOD_PLAGUE", "DESOLATION", "BONE_SHIELD", "DEATH_AND_DECAY", "MIND_FREEZE", "NONE", "NONE",
            "GARGOYLE", "UNHOLY_STRENGTH", "AMS", "HORN_OF_WINTER", "ARMY_OF_THE_DEAD", "ERW", "ENG_GLOVES", "POTION",
        },
        FROST = {
            "FROST_FEVER", "BLOOD_PLAGUE", "KILLING_MACHINE", "RIME", "HOWLING_BLAST", "MIND_FREEZE", "NONE", "NONE",
            "UNBREAKABLE_ARMOR", "BLOOD_TAP", "AMS", "HORN_OF_WINTER", "ARMY_OF_THE_DEAD", "ERW", "ENG_GLOVES", "POTION",
        },
        BLOOD = {
            "FROST_FEVER", "BLOOD_PLAGUE", "HYSTERIA", "DANCING_RUNE_WEAPON", "DEATH_AND_DECAY", "MIND_FREEZE", "NONE", "NONE",
            "UNHOLY_STRENGTH", "ERW", "AMS", "HORN_OF_WINTER", "ARMY_OF_THE_DEAD", "TRINKET_1", "ENG_GLOVES", "POTION",
        },
        TANK = {
            "FROST_FEVER", "BLOOD_PLAGUE", "BLADE_BARRIER", "RUNE_STRIKE", "DARK_COMMAND", "MIND_FREEZE", "DEATH_AND_DECAY", "DEATH_GRIP",
            "SPEC_TANK_CD", "SPEC_TANK_UTILITY", "IBF", "AMS", "DEATH_PACT", "ARMY_OF_THE_DEAD", "TRINKET_1", "POTION",
        },
        PVP = {
            "FROST_FEVER", "BLOOD_PLAGUE", "MIND_FREEZE", "STRANGULATE", "DEATH_GRIP", "PVP_CC", "CHAINS_OF_ICE", "CORPSE_EXPLOSION",
            "BONE_SHIELD", "AMS", "IBF", "PVP_SURVIVAL", "PVP_BURST", "PVP_TRINKET", "DEATH_PACT", "ERW",
        },
    },
}

local function MergeDefaults(target, defaults)
    if type(target) ~= "table" then
        target = {}
    end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            target[k] = MergeDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

-- Migrate v1.0.0 12-slot tracker profiles cleanly to v1.0.1 16-slot layout:
-- Preserves old Left Grid (1-6 -> 1-6) and old Right Grid (7-12 -> 9-14), leaving 7,8,15,16 as NONE
local function MigrateSavedVariables(db)
    if type(db) ~= "table" then return end
    local ver = tonumber(db.dbVersion) or 1
    if ver < 2 then
        if type(db.trackers) == "table" then
            for _, profKey in ipairs(TRACKER_PROFILES) do
                local old = db.trackers[profKey]
                if type(old) == "table" and old[13] == nil and old[14] == nil and old[15] == nil and old[16] == nil then
                    local migrated = {
                        old[1] or "NONE", old[2] or "NONE", old[3] or "NONE", old[4] or "NONE",
                        old[5] or "NONE", old[6] or "NONE", "NONE", "NONE",
                        old[7] or "NONE", old[8] or "NONE", old[9] or "NONE", old[10] or "NONE",
                        old[11] or "NONE", old[12] or "NONE", "NONE", "NONE",
                    }
                    db.trackers[profKey] = migrated
                end
            end
        end
        db.dbVersion = 2
    end
    if ver < 3 then
        if db.diseaseRefresh == nil or db.diseaseRefresh == 2.5 then
            db.diseaseRefresh = 5.0
        end
        if db.showSwingTimer == nil then
            db.showSwingTimer = true
        end
        db.dbVersion = 3
    end
end

-- Custom Spell ID Tracker Management Helpers (used by Options.lua & Trackers.lua)
function ns:AddCustomTracker(spellID, category, trackMode)
    spellID = tonumber(spellID)
    if not spellID or spellID <= 0 then
        return false, "Invalid Spell ID."
    end
    local spellName = GetSpellInfo(spellID)
    if not spellName or spellName == "" then
        return false, "Spell ID " .. spellID .. " was not found in the 3.3.5a client."
    end

    if not ns.db.customTrackers then
        ns.db.customTrackers = {}
    end

    local cat = category or "BUFFS"
    local mode = trackMode or "AUTO"
    ns.db.customTrackers[spellID] = {
        id = spellID,
        name = spellName,
        category = cat,
        mode = mode,
    }
    return true, spellName
end

function ns:RemoveCustomTracker(spellID)
    spellID = tonumber(spellID)
    if not spellID or not ns.db or not ns.db.customTrackers then
        return false
    end
    if not ns.db.customTrackers[spellID] then
        return false
    end

    ns.db.customTrackers[spellID] = nil

    -- Cleanly clear any profile slots currently referencing this custom spell ID
    local customKey = "CUSTOM_" .. spellID
    if type(ns.db.trackers) == "table" then
        for _, profKey in ipairs(TRACKER_PROFILES) do
            local slots = ns.db.trackers[profKey]
            if type(slots) == "table" then
                for i = 1, ns.NUM_TRACKER_SLOTS do
                    if slots[i] == customKey then
                        slots[i] = "NONE"
                    end
                end
            end
        end
    end
    return true
end

-- Always output to General chat tab (ChatFrame1) with fallback to DEFAULT_CHAT_FRAME
function ns:Print(msg)
    local chat = ChatFrame1 or DEFAULT_CHAT_FRAME
    if chat and chat.AddMessage then
        chat:AddMessage("|cffc41f3b[CLC DK2]|r " .. tostring(msg))
    end
end

function ns:AnnounceLoaded()
    local specName = ns.spec or "DEATHKNIGHT"
    local modeName = ns.mode or "PVE"
    ns:Print("v" .. ns.version .. " loaded (Spec: |cffffffff" .. specName .. "|r | Mode: |cffffffff" .. modeName .. "|r).")
    ns:Print("  |cffffff00Minimap Button:|r Left-click opens Config | Right-click locks/unlocks HUD | Drag to move.")
    ns:Print("  |cffffff00Commands (/clcdk2 or /clcd2):|r |cffffffffconfig|r, |cffffffffmode|r <auto|pve|pvp|tank>, |cffffffffams|r <smart|boss|always|off>, |cffffffffaoe|r, |cfffffffftest|r, |cfffffffflock|r/|cffffffffunlock|r, |cffffffffscale|r, |cffffffffvis|r, |cffffffffspec|r, |cffffffffdebug|r.")
end

function ns:InitDB()
    if type(CLC_DK2DB) == "table" then
        MigrateSavedVariables(CLC_DK2DB)
    end
    CLC_DK2DB = MergeDefaults(CLC_DK2DB, ns.defaults)
    CLC_DK2DB.dbVersion = ns.DB_VERSION
    ns.db = CLC_DK2DB
end

-- Scan active Major/Minor Glyphs for rotation automation (Glyph of Disease, Frost Strike, Howling Blast, etc.)
function ns:ScanGlyphs()
    for k in pairs(ns.glyphs) do
        ns.glyphs[k] = nil
    end

    if not GetNumGlyphSockets or not GetGlyphSocketInfo then
        return ns.glyphs
    end

    local activeGroup = (GetActiveTalentGroup and GetActiveTalentGroup(false, false)) or 1
    local numSockets = GetNumGlyphSockets() or 6
    for i = 1, numSockets do
        local enabled, _, glyphSpellID = GetGlyphSocketInfo(i, activeGroup)
        if enabled and glyphSpellID then
            local key = GLYPH_IDS[glyphSpellID]
            if key then
                ns.glyphs[key] = true
            end
            ns.glyphs[glyphSpellID] = true
        end
    end

    return ns.glyphs
end

-- Auto-detect active Death Knight spec via active Dual Spec talent group + spellbook failsafe
-- 3.3.5a Talent Tabs: 1 = Blood, 2 = Frost, 3 = Unholy
function ns:DetectSpec(silent)
    local activeGroup = (GetActiveTalentGroup and GetActiveTalentGroup(false, false)) or 1
    local _, _, bloodPts  = GetTalentTabInfo(1, false, false, activeGroup)
    local _, _, frostPts  = GetTalentTabInfo(2, false, false, activeGroup)
    local _, _, unholyPts = GetTalentTabInfo(3, false, false, activeGroup)

    bloodPts  = tonumber(bloodPts) or 0
    frostPts  = tonumber(frostPts) or 0
    unholyPts = tonumber(unholyPts) or 0

    local totalPts = bloodPts + frostPts + unholyPts
    local detected = ns.spec or "UNHOLY"
    local source = "TALENTS"

    if totalPts > 0 then
        if unholyPts >= frostPts and unholyPts >= bloodPts then
            detected = "UNHOLY"
        elseif frostPts >= unholyPts and frostPts >= bloodPts then
            detected = "FROST"
        else
            detected = "BLOOD"
        end
    else
        -- Talent cache not populated yet: fall back to mutually exclusive spec spells
        source = "SPELLBOOK"
        if self:PlayerKnowsSpell(49206) or self:PlayerKnowsSpell(55090) or self:PlayerKnowsSpell(49222) then
            -- Summon Gargoyle / Scourge Strike / Bone Shield
            detected = "UNHOLY"
        elseif self:PlayerKnowsSpell(49184) or self:PlayerKnowsSpell(49143) or self:PlayerKnowsSpell(51271) then
            -- Howling Blast / Frost Strike / Unbreakable Armor
            detected = "FROST"
        elseif self:PlayerKnowsSpell(49028) or self:PlayerKnowsSpell(55050) or self:PlayerKnowsSpell(55233) then
            -- Dancing Rune Weapon / Heart Strike / Vampiric Blood
            detected = "BLOOD"
        else
            source = "FALLBACK"
        end
    end

    local changed = (ns.spec ~= detected)
    ns.spec = detected
    ns.specSource = source
    ns.activeTalentGroup = activeGroup
    ns.talentPoints = { bloodPts, frostPts, unholyPts }
    ns.presence = self:GetActivePresence()
    self:ScanGlyphs()

    if changed and not silent then
        ns:Print("Active spec detected: |cffffffff" .. detected .. "|r (Group " .. activeGroup .. ": " .. bloodPts .. "/" .. frostPts .. "/" .. unholyPts .. ")")
    end

    if ns.ModeDetect and ns.ModeDetect.Evaluate then
        ns.ModeDetect:Evaluate(true)
    end
    if ns.Rotation and ns.Rotation.CheckTalents then
        ns.Rotation:CheckTalents()
    end
    if ns.UI and ns.UI.OnSpecChanged then
        ns.UI:OnSpecChanged(detected)
    end
    if not ns.testMode then
        if ns.Trackers and ns.Trackers.Update then
            ns.Trackers:Update()
        end
        if ns.Rotation and ns.Rotation.Update then
            ns.Rotation:Update()
        end
        if ns.UI then
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
            if ns.UI.UpdateTTD then ns.UI:UpdateTTD() end
        end
    end

    return detected
end

-- Slash Commands (/clcdk2 and /clcd2)
SLASH_CLCDK21 = "/clcdk2"
SLASH_CLCDK22 = "/clcd2"
SlashCmdList["CLCDK2"] = function(input)
    if not ns.isDK then
        ns:Print("This addon only activates on Death Knight characters.")
        return
    end

    local cmd, arg = strsplit(" ", strtrim(input or ""), 2)
    cmd = strlower(cmd or "")
    arg = arg and strtrim(arg) or nil

    if cmd == "config" or cmd == "options" or cmd == "opt" or cmd == "gui" or cmd == "menu" then
        if ns.Options and ns.Options.Show then
            local tabMap = {
                general = "GENERAL",
                unholy = "UNHOLY",
                uh = "UNHOLY",
                frost = "FROST",
                fr = "FROST",
                blood = "BLOOD",
                bl = "BLOOD",
                tank = "TANK",
                tanking = "TANK",
                pvp = "PVP",
                custom = "CUSTOM",
                spells = "CUSTOM",
                ids = "CUSTOM",
            }
            local targetTab = arg and tabMap[strlower(arg)] or nil
            ns.Options:Show(targetTab)
        end

    elseif cmd == "mode" then
        local m = arg and strupper(arg) or ""
        if m == "AUTO" or m == "PVE" or m == "PVP" or m == "TANK" then
            if ns.ModeDetect and ns.ModeDetect.SetOverride then
                ns.ModeDetect:SetOverride(m, false)
            end
        else
            ns:Print(format("Current Mode: |cffffffff%s|r (Override: %s | Reason: %s | Resilience: %d)",
                tostring(ns.mode), tostring(ns.db.modeOverride), tostring(ns.modeReason),
                (ns.ModeDetect and ns.ModeDetect:GetResilience()) or 0))
            ns:Print("Usage: /clcdk2 mode <auto|pve|pvp|tank>")
        end

    elseif cmd == "ams" then
        local m = arg and strupper(arg) or ""
        if m == "SMART" or m == "BOSS" or m == "ALWAYS" or m == "OFF" then
            ns.db.amsReserveMode = m
            if ns.UI and ns.UI.UpdateRPTick then ns.UI:UpdateRPTick() end
            if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
            ns:Print("PvE AMS Runic Power reserve mode set to: |cffffffff" .. m .. "|r (" .. (ns.db.amsReserveRP or 20) .. " RP).")
        elseif m == "" then
            ns.db.amsReserveMode = (ns.db.amsReserveMode == "OFF") and "SMART" or "OFF"
            if ns.UI and ns.UI.UpdateRPTick then ns.UI:UpdateRPTick() end
            if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
            ns:Print("PvE AMS Runic Power reserve toggled to: |cffffffff" .. ns.db.amsReserveMode .. "|r.")
        else
            ns:Print("Usage: /clcdk2 ams <smart|boss|always|off> (current: " .. tostring(ns.db.amsReserveMode) .. ")")
        end

    elseif cmd == "aoe" then
        ns.aoeManual = not ns.aoeManual
        if ns.UI and ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
        if ns.Rotation and ns.Rotation.Update then ns.Rotation:Update() end
        ns:Print("Manual AoE Mode " .. (ns.aoeManual and "|cff00ff00ENABLED|r" or "|cffff5555DISABLED|r") .. ".")

    elseif cmd == "minimap" or cmd == "mm" then
        ns.db.minimap.hide = not ns.db.minimap.hide
        if ns.Options and ns.Options.UpdateMinimapVisibility then
            ns.Options:UpdateMinimapVisibility()
        end
        if ns.Options and ns.Options.RefreshActiveTab then
            ns.Options:RefreshActiveTab()
        end
        ns:Print("Minimap button " .. (ns.db.minimap.hide and "|cffff5555HIDDEN|r" or "|cff00ff00SHOWN|r") .. ".")

    elseif cmd == "lock" then
        ns.db.locked = true
        if ns.UI and ns.UI.SetLocked then ns.UI:SetLocked(true) end
        if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
        ns:Print("Frame locked (click-through enabled; Mode pill remains clickable).")

    elseif cmd == "unlock" then
        ns.db.locked = false
        if ns.UI and ns.UI.SetLocked then ns.UI:SetLocked(false) end
        if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
        ns:Print("Frame unlocked. Drag anywhere on the bar to move it.")

    elseif cmd == "test" then
        ns.testMode = not ns.testMode
        if ns.UI and ns.UI.SetTestMode then ns.UI:SetTestMode(ns.testMode) end
        if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
        ns:Print("Test mode " .. (ns.testMode and "|cff00ff00ENABLED|r" or "|cffff5555DISABLED|r") .. ".")

    elseif cmd == "scale" then
        local num = tonumber(arg)
        if num and num >= 0.5 and num <= 2.0 then
            ns.db.scale = num
            if ns.UI and ns.UI.ApplyScale then ns.UI:ApplyScale() end
            if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
            ns:Print("Scale set to " .. num .. ".")
        else
            ns:Print("Usage: /clcdk2 scale <0.5 - 2.0> (current: " .. tostring(ns.db.scale) .. ")")
        end

    elseif cmd == "vis" or cmd == "visibility" then
        local mode = arg and strupper(arg) or ""
        if mode == "ALWAYS" or mode == "COMBAT" or mode == "TARGET" then
            ns.db.visibility = mode
            if ns.UI and ns.UI.UpdateVisibility then ns.UI:UpdateVisibility() end
            if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
            ns:Print("Visibility set to: " .. mode)
        else
            ns:Print("Usage: /clcdk2 vis <always|combat|target> (current: " .. tostring(ns.db.visibility) .. ")")
        end

    elseif cmd == "reset" then
        ns.db.scale = 1.0
        ns.db.position = { point = "CENTER", relPoint = "CENTER", x = 0, y = -160 }
        if ns.UI then
            if ns.UI.ApplyScale then ns.UI:ApplyScale() end
            if ns.UI.ResetPosition then ns.UI:ResetPosition() end
        end
        if ns.Options and ns.Options.RefreshActiveTab then ns.Options:RefreshActiveTab() end
        ns:Print("Position and scale reset to default.")

    elseif cmd == "spec" then
        local s = ns:DetectSpec(true)
        local pts = ns.talentPoints or { 0, 0, 0 }
        local grp = ns.activeTalentGroup or 1
        ns:Print(format("Spec: |cffffffff%s|r (Group %d: %d/%d/%d via %s) | Presence: |cffffffff%s|r | Mode: |cffffffff%s|r (%s)",
            s, grp, pts[1] or 0, pts[2] or 0, pts[3] or 0, tostring(ns.specSource),
            tostring(ns.presence), tostring(ns.mode), tostring(ns.modeReason)))
        ns:Print(format("Glyphs: Disease=%s | FrostStrike=%s | HowlingBlast=%s",
            tostring(ns.glyphs.disease == true), tostring(ns.glyphs.frostStrike == true), tostring(ns.glyphs.howlingBlast == true)))

    elseif cmd == "debug" then
        if ns.ModeDetect and ns.ModeDetect.Evaluate then ns.ModeDetect:Evaluate(true) end
        if ns.Trackers and ns.Trackers.RefreshState then ns.Trackers:RefreshState() end
        local st = ns.state or {}
        local ttdStr = st.targetTTD and format("%.1fs", st.targetTTD) or "uncertain"
        local res = (ns.ModeDetect and ns.ModeDetect:GetResilience()) or 0
        local amsNeed = (ns.BossDetect and ns.BossDetect:NeedsAMSReserve("target")) and true or false
        local pts = ns.talentPoints or { 0, 0, 0 }
        local customCount = 0
        if ns.db and ns.db.customTrackers then
            for _ in pairs(ns.db.customTrackers) do customCount = customCount + 1 end
        end
        ns:Print("--- CLC DK2 Debug Snapshot ---")
        ns:Print(format("Spec: %s (%d/%d/%d) | Presence: %s | Mode: %s (override=%s, reason=%s, res=%d)",
            tostring(ns.spec), pts[1] or 0, pts[2] or 0, pts[3] or 0,
            tostring(ns.presence), tostring(ns.mode), tostring(ns.db.modeOverride), tostring(ns.modeReason), res))
        ns:Print(format("Glyphs: Disease=%s | FrostStrike=%s | HowlingBlast=%s | AoE=%s (manual=%s) | CustomIDs=%d",
            tostring(ns.glyphs.disease == true), tostring(ns.glyphs.frostStrike == true),
            tostring(ns.glyphs.howlingBlast == true), tostring(st.aoeMode == true), tostring(ns.aoeManual), customCount))
        ns:Print(format("Target: HP=%.1f%% | Boss=%s | AMSFight=%s (mode=%s) | TTD=%s | Lust=%.1fs",
            st.targetHP or 0, tostring(st.isBoss == true), tostring(amsNeed), tostring(ns.db.amsReserveMode),
            ttdStr, st.lustRemaining or 0))
        ns:Print(format("RP: %d/%d | ActiveReserve: %d | Pet: %s (needs=%s) | EngGloves: %s",
            st.rp or 0, st.rpMax or 100, st.activeRPReserve or 0,
            tostring(st.hasLivingPet == true), tostring(st.needsPet == true),
            tostring(ns.Trackers and ns.Trackers.hasEngGloves == true)))
        if ns.Rotation and ns.Rotation.lastQueue then
            for i = 1, 3 do
                local q = ns.Rotation.lastQueue[i]
                if q then
                    ns:Print(format("Queue[%d]: %s (%s) -> reason: %s", i, q.name, q.tag, q.reason))
                end
            end
        end

    else
        ns:Print("Commands (v" .. ns.version .. "):")
        ns:Print("  |cffffff00/clcdk2 config [tab]|r - Open configuration window (general/unholy/frost/blood/tank/pvp/custom)")
        ns:Print("  |cffffff00/clcdk2 mode <auto|pve|pvp|tank>|r - Set or inspect active mode")
        ns:Print("  |cffffff00/clcdk2 ams <smart|boss|always|off>|r - Configure PvE AMS RP reserve")
        ns:Print("  |cffffff00/clcdk2 aoe|r - Toggle manual AoE mode")
        ns:Print("  |cffffff00/clcdk2 test|r - Toggle HUD test preview")
        ns:Print("  |cffffff00/clcdk2 lock|r / |cffffff00unlock|r - Lock or unlock HUD dragging")
        ns:Print("  |cffffff00/clcdk2 scale <0.5-2.0>|r / |cffffff00vis <always|combat|target>|r")
        ns:Print("  |cffffff00/clcdk2 minimap|r / |cffffff00spec|r / |cffffff00debug|r / |cffffff00reset|r")
    end
end

-- Event & Update Driver
local driver = CreateFrame("Frame", "CLC_DK2_Driver")
driver:RegisterEvent("ADDON_LOADED")

local logicElapsed = 0
local LOGIC_INTERVAL = 0.08 -- ~12.5 Hz updates for trackers & rotation
local pendingSpecCheck = nil
local pendingAnnounce = nil
local hasAnnounced = false

driver:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= addonName then return end
        self:UnregisterEvent("ADDON_LOADED")

        -- Hard Death Knight-only guard: stay completely dormant on all other classes
        if not ns.isDK then
            return
        end

        ns:InitDB()
        if ns.UI and ns.UI.Initialize then
            ns.UI:Initialize()
        end

        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_TALENT_UPDATE")
        self:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
        self:RegisterEvent("CHARACTER_POINTS_CHANGED")
        self:RegisterEvent("SPELLS_CHANGED")
        self:RegisterEvent("GLYPH_ADDED")
        self:RegisterEvent("GLYPH_REMOVED")
        self:RegisterEvent("GLYPH_UPDATED")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        self:RegisterEvent("UNIT_RUNIC_POWER")
        self:RegisterEvent("UNIT_MAXRUNIC_POWER")
        self:RegisterEvent("UNIT_DISPLAYPOWER")
        self:RegisterEvent("RUNE_POWER_UPDATE")
        self:RegisterEvent("RUNE_TYPE_UPDATE")
        self:RegisterEvent("UNIT_HEALTH")
        self:RegisterEvent("UNIT_MAXHEALTH")
        self:RegisterEvent("UNIT_PET")
        self:RegisterEvent("UNIT_TARGET")
        self:RegisterEvent("UNIT_AURA")
        self:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        self:RegisterEvent("UNIT_SPELLCAST_START")
        self:RegisterEvent("UNIT_SPELLCAST_STOP")
        self:RegisterEvent("UNIT_SPELLCAST_FAILED")
        self:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
        self:RegisterEvent("UNIT_SPELLCAST_DELAYED")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
        self:RegisterEvent("UNIT_SPELLCAST_INTERRUPTIBLE")
        self:RegisterEvent("UNIT_SPELLCAST_NOT_INTERRUPTIBLE")

        self:SetScript("OnUpdate", function(_, elapsed)
            -- Delayed post-login spec & glyph sync once server finishes sending talent/glyph data
            if pendingSpecCheck then
                pendingSpecCheck = pendingSpecCheck - elapsed
                if pendingSpecCheck <= 0 then
                    pendingSpecCheck = nil
                    ns:DetectSpec(true)
                end
            end

            -- Delayed General-tab load announcement
            if pendingAnnounce then
                pendingAnnounce = pendingAnnounce - elapsed
                if pendingAnnounce <= 0 then
                    pendingAnnounce = nil
                    hasAnnounced = true
                    ns:DetectSpec(true)
                    ns:AnnounceLoaded()
                end
            end

            -- Smooth per-frame visuals: Flash glows, Target Cast Bar, and 6-Rune fill animations
            if ns.UI and ns.UI.frame and ns.UI.frame:IsShown() then
                if ns.UI.TickFlash then ns.UI:TickFlash(elapsed) end
                if ns.UI.TickTargetCastBar then ns.UI:TickTargetCastBar(elapsed) end
                if ns.UI.TickRunes then ns.UI:TickRunes(elapsed) end
                if ns.UI.TickSwingTimer then ns.UI:TickSwingTimer(elapsed) end
            end

            logicElapsed = logicElapsed + elapsed
            if logicElapsed < LOGIC_INTERVAL then return end
            logicElapsed = 0

            if ns.testMode then return end

            if ns.Trackers and ns.Trackers.Update then
                ns.Trackers:Update()
            end
            if ns.Rotation and ns.Rotation.Update then
                ns.Rotation:Update()
            end
            if ns.UI then
                if ns.UI.UpdateRunicPower then ns.UI:UpdateRunicPower() end
                if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
                if ns.UI.UpdateTTD then ns.UI:UpdateTTD() end
                if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
            end
        end)

    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.inCombat = InCombatLockdown() and true or false
        ns:DetectSpec(true)
        pendingSpecCheck = 1.5
        if not hasAnnounced then
            pendingAnnounce = 3.0
        end
        if ns.UI then
            if ns.UI.UpdateRunicPower then ns.UI:UpdateRunicPower() end
            if ns.UI.UpdateRunes then ns.UI:UpdateRunes() end
            if ns.UI.UpdateSwingTimer then ns.UI:UpdateSwingTimer() end
            if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
            if ns.UI.UpdateModePill then ns.UI:UpdateModePill() end
            if ns.UI.UpdateTTD then ns.UI:UpdateTTD() end
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
            if ns.UI.UpdateTargetCastBar then ns.UI:UpdateTargetCastBar() end
            if ns.UI.UpdateVisibility then ns.UI:UpdateVisibility() end
        end

    elseif event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "CHARACTER_POINTS_CHANGED"
        or event == "SPELLS_CHANGED" then
        ns:DetectSpec(event == "SPELLS_CHANGED")

    elseif event == "GLYPH_ADDED" or event == "GLYPH_REMOVED" or event == "GLYPH_UPDATED" then
        ns:ScanGlyphs()
        if ns.Rotation and ns.Rotation.CheckTalents then
            ns.Rotation:CheckTalents()
        end

    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        ns.presence = ns:GetActivePresence()
        if ns.ModeDetect and ns.ModeDetect.Evaluate then
            ns.ModeDetect:Evaluate(false)
        end
        if ns.UI then
            if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
        end

    elseif event == "UNIT_AURA" then
        if arg1 == "player" then
            local p = ns:GetActivePresence()
            if p ~= ns.presence then
                ns.presence = p
                if ns.ModeDetect and ns.ModeDetect.Evaluate then
                    ns.ModeDetect:Evaluate(false)
                end
            end
        end

    elseif event == "PLAYER_REGEN_DISABLED" then
        ns.inCombat = true
        if ns.UI then
            if ns.UI.UpdateVisibility then ns.UI:UpdateVisibility() end
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
        end

    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.inCombat = false
        ns.aoeManual = false
        if ns.ModeDetect and ns.ModeDetect.Evaluate then
            ns.ModeDetect:Evaluate(true)
        end
        if ns.UI then
            if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
            if ns.UI.UpdateTTD then ns.UI:UpdateTTD() end
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
            if ns.UI.UpdateSwingTimer then ns.UI:UpdateSwingTimer() end
            if ns.UI.UpdateVisibility then ns.UI:UpdateVisibility() end
        end

    elseif event == "PLAYER_TARGET_CHANGED" then
        if ns.ModeDetect and ns.ModeDetect.Evaluate then
            ns.ModeDetect:Evaluate(true)
        end
        if ns.UI then
            if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
            if ns.UI.UpdateTTD then ns.UI:UpdateTTD() end
            if ns.UI.UpdateTargetCastBar then ns.UI:UpdateTargetCastBar() end
            if ns.UI.UpdateVisibility then ns.UI:UpdateVisibility() end
        end

    elseif event == "UNIT_RUNIC_POWER" or event == "UNIT_MAXRUNIC_POWER" or event == "UNIT_DISPLAYPOWER" then
        if arg1 == "player" and ns.UI and ns.UI.UpdateRunicPower then
            ns.UI:UpdateRunicPower()
        end

    elseif event == "RUNE_POWER_UPDATE" or event == "RUNE_TYPE_UPDATE" then
        if ns.UI and ns.UI.UpdateRunes then
            ns.UI:UpdateRunes()
        end

    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if arg1 == "target" and ns.UI and ns.UI.UpdateStatusBadge then
            ns.UI:UpdateStatusBadge()
        elseif arg1 == "pet" and ns.UI and ns.UI.UpdateAlerts then
            ns.UI:UpdateAlerts()
        end

    elseif event == "UNIT_PET" then
        if arg1 == "player" and ns.UI and ns.UI.UpdateAlerts then
            ns.UI:UpdateAlerts()
        end

    elseif event == "UNIT_TARGET" then
        if arg1 == "target" and ns.UI and ns.UI.UpdateTargetCastTarget then
            ns.UI:UpdateTargetCastTarget()
        end

    elseif event == "UNIT_SPELLCAST_START"
        or event == "UNIT_SPELLCAST_STOP"
        or event == "UNIT_SPELLCAST_FAILED"
        or event == "UNIT_SPELLCAST_INTERRUPTED"
        or event == "UNIT_SPELLCAST_DELAYED"
        or event == "UNIT_SPELLCAST_CHANNEL_START"
        or event == "UNIT_SPELLCAST_CHANNEL_STOP"
        or event == "UNIT_SPELLCAST_CHANNEL_UPDATE"
        or event == "UNIT_SPELLCAST_INTERRUPTIBLE"
        or event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        if arg1 == "target" and ns.UI and ns.UI.UpdateTargetCastBar then
            ns.UI:UpdateTargetCastBar()
        end
    end
end)
