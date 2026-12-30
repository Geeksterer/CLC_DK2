local addonName, ns = ...
if not ns.isDK then return end

-- ============================================================================
-- ModeDetect.lua - Reusable CLC PvE / PvP / Tank Mode State Machine (3.3.5a)
--
-- Portable Blueprint Contract:
--   * Purely class-agnostic: no class spells or talents hardcoded here.
--   * Tank-capable classes define ns.supportsTankRole = true and ns:IsTankRole().
--   * Pure DPS classes omit ns.IsTankRole; TANK mode hides automatically.
--
-- Auto-Mode Resolution Hierarchy:
--   1. Arena or Battleground instance      -> PVP
--   2. Resilience rating >= threshold      -> PVP
--   3. Open-world hostile player target    -> PVP (with combat grace)
--   4. ns:IsTankRole() returns true        -> TANK (only if 1-3 did not match)
--   5. Fallback                            -> PVE
-- ============================================================================

local ModeDetect = {}
ns.ModeDetect = ModeDetect

local GetTime = GetTime
local IsInInstance = IsInInstance
local GetCombatRating = GetCombatRating
local UnitExists = UnitExists
local UnitIsPlayer = UnitIsPlayer
local UnitCanAttack = UnitCanAttack
local UnitIsDead = UnitIsDead
local InCombatLockdown = InCombatLockdown
local strupper = string.upper
local format = string.format

local CR_RESILIENCE = CR_CRIT_TAKEN_MELEE or 15
local WORLD_PVP_GRACE_SEC = 10.0

ModeDetect.worldPvPGraceUntil = 0
ModeDetect.lastResilience = 0

function ModeDetect:GetResilience()
    if not GetCombatRating then return 0 end
    local res = GetCombatRating(CR_RESILIENCE) or 0
    self.lastResilience = res
    return res
end

function ModeDetect:IsPvP()
    return (ns.mode == "PVP")
end

function ModeDetect:IsTank()
    return (ns.mode == "TANK")
end

function ModeDetect:IsPvE()
    return (ns.mode == "PVE")
end

-- Resolve active mode without mutating SavedVariables
function ModeDetect:ResolveMode()
    local db = ns.db or {}
    local override = strupper(db.modeOverride or "AUTO")
    local canTank = (ns.supportsTankRole == true)

    -- Respect manual override first
    if override == "PVE" or override == "PVP" then
        return override, "MANUAL", true
    elseif override == "TANK" then
        if canTank then
            return "TANK", "MANUAL", true
        end
        return "PVE", "MANUAL", true
    end

    -- 1. Arena or Battleground instance always forces PvP
    local _, instanceType = IsInInstance()
    if instanceType == "arena" or instanceType == "pvp" then
        return "PVP", "INSTANCE_" .. strupper(instanceType), false
    end

    -- 2. Resilience gear threshold (ignores minor PvE tank shoulder enchants)
    local resThresh = db.pvpResilienceThreshold or 250
    local res = self:GetResilience()
    if resThresh > 0 and res >= resThresh then
        return "PVP", "RESILIENCE", false
    end

    -- 3. Open-world hostile player target (never fires inside PvE raids/dungeons)
    local now = GetTime()
    if db.pvpDetectOpenWorldTarget ~= false and (instanceType == "none" or not instanceType) then
        if UnitExists("target") and UnitIsPlayer("target") and UnitCanAttack("player", "target") and not UnitIsDead("target") then
            self.worldPvPGraceUntil = now + WORLD_PVP_GRACE_SEC
            return "PVP", "WORLD_PVP", false
        elseif self.worldPvPGraceUntil > now and InCombatLockdown() then
            return "PVP", "WORLD_PVP_GRACE", false
        end
    end

    -- 4. Tank role callback (only checked when NOT in PvP, so Frost Presence in PvP stays PvP)
    if canTank and ns.IsTankRole and ns:IsTankRole() then
        return "TANK", "TANK_ROLE", false
    end

    -- 5. Standard PvE DPS fallback
    return "PVE", "DEFAULT_PVE", false
end

-- Evaluate mode, update ns.mode, and trigger UI / Tracker / Rotation refreshes on transition
function ModeDetect:Evaluate(silent)
    local newMode, newReason, isManual = self:ResolveMode()
    local changed = (ns.mode ~= newMode) or (ns.isManualMode ~= isManual)

    ns.mode = newMode
    ns.modeReason = newReason
    ns.isManualMode = isManual

    if changed then
        if not silent then
            local suffix = isManual and " (Manual)" or (" (" .. newReason .. ")")
            ns:Print("Mode switched to: |cffffffff" .. newMode .. "|r" .. suffix)
        end
        if ns.UI then
            if ns.UI.OnModeChanged then ns.UI:OnModeChanged(newMode, isManual) end
            if ns.UI.UpdateModePill then ns.UI:UpdateModePill() end
            if ns.UI.UpdateRPTick then ns.UI:UpdateRPTick() end
            if ns.UI.UpdateStatusBadge then ns.UI:UpdateStatusBadge() end
            if ns.UI.UpdateAlerts then ns.UI:UpdateAlerts() end
        end
        if not ns.testMode then
            if ns.Trackers and ns.Trackers.Update then ns.Trackers:Update() end
            if ns.Rotation and ns.Rotation.Update then ns.Rotation:Update() end
        end
        if ns.Options and ns.Options.RefreshActiveTab then
            ns.Options:RefreshActiveTab()
        end
    end

    return newMode, newReason
end

-- Explicit override setter (used by /clcdk2 mode and Options GUI)
function ModeDetect:SetOverride(modeKey, silent)
    if not ns.db then return end
    local m = strupper(modeKey or "AUTO")
    if m == "TANK" and not ns.supportsTankRole then
        m = "PVE"
    end
    if m ~= "AUTO" and m ~= "PVE" and m ~= "PVP" and m ~= "TANK" then
        m = "AUTO"
    end

    ns.db.modeOverride = m
    self:Evaluate(true)

    if not silent then
        if m == "AUTO" then
            ns:Print(format("Mode set to |cffffffffAUTO|r (active: |cffffffff%s|r via %s).",
                tostring(ns.mode), tostring(ns.modeReason)))
        else
            ns:Print("Mode locked to |cffffffff" .. m .. "|r (Manual Override).")
        end
    end
end

-- Left-click HUD Mode Pill cycle: AUTO -> PVP -> PVE -> TANK (if supported) -> AUTO
function ModeDetect:CycleOverride()
    if not ns.db then return end
    local cur = strupper(ns.db.modeOverride or "AUTO")
    local nextMode
    if cur == "AUTO" then
        nextMode = "PVP"
    elseif cur == "PVP" then
        nextMode = "PVE"
    elseif cur == "PVE" then
        nextMode = ns.supportsTankRole and "TANK" or "AUTO"
    else
        nextMode = "AUTO"
    end
    self:SetOverride(nextMode, false)
end

-- Right-click HUD Mode Pill: snap immediately back to AUTO
function ModeDetect:ResetToAuto()
    self:SetOverride("AUTO", false)
end

-- Event listener for zone swaps, gear/resilience swaps, and combat end
local mFrame = CreateFrame("Frame", "CLC_DK2_ModeDetectFrame")
mFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
mFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
mFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
mFrame:RegisterEvent("COMBAT_RATING_UPDATE")
mFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

mFrame:SetScript("OnEvent", function(_, event)
    if not ns.db then return end
    if event == "PLAYER_REGEN_ENABLED" then
        ModeDetect.worldPvPGraceUntil = 0
        ModeDetect:Evaluate(true)
    elseif event == "PLAYER_ENTERING_WORLD" then
        ModeDetect:Evaluate(true)
    else
        ModeDetect:Evaluate(false)
    end
end)
