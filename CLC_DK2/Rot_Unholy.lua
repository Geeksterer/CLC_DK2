local addonName, ns = ...
if not ns.isDK then return end

local Rot = ns.Rotation
local RS = Rot.Spells

local Unholy = {}
Rot.engines.PVE.UNHOLY = Unholy

function Unholy:PickNext(sim)
    local tal = Rot.talents
    local db = ns.db or {}

    -- === AOE MODE (CLEU >=3 targets or /clcdk2 aoe) ===
    if sim.aoeMode then
        -- 1. Ensure diseases on primary target before spreading
        local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim)
        if disSpell then
            return disSpell, disFlash, "aoe_" .. disReason
        end

        -- 2. Spread diseases with Pestilence
        if sim.ffRem > 0.1 and sim.bpRem > 0.1 and not sim.pestSpreadDone and Rot:CanPayRunes(sim, 1, 0, 0) then
            return RS.PESTILENCE, "READY", "aoe_pest_spread"
        end

        -- 3. Death and Decay on cooldown
        if sim.dndCD <= 0.1 and Rot:CanPayRunes(sim, 1, 1, 1) then
            return RS.DEATH_AND_DECAY, "READY", "aoe_dnd"
        end

        -- 4. Blood Boil on Blood/Death runes
        if Rot:CanPayRunes(sim, 1, 0, 0) then
            return RS.BLOOD_BOIL, "READY", "aoe_bb"
        end

        -- 5. Anti-cap / dump Death Coil (respecting AMS RP reserve)
        if Rot:CanSpendRP(sim, 40) and Rot:IsNearRPCap(sim, 20) then
            return RS.DEATH_COIL, "READY", "aoe_dc_cap"
        end

        -- 6. Scourge Strike (or Death Strike fallback) on spare F+U runes
        if Rot:CanPayRunes(sim, 0, 1, 1) then
            if tal.hasScourgeStrike then
                return RS.SCOURGE_STRIKE, nil, "aoe_ss"
            end
            return RS.DEATH_STRIKE, nil, "aoe_ds"
        end

        -- 7. Death Coil dump (respecting AMS RP reserve)
        if Rot:CanSpendRP(sim, 40) then
            return RS.DEATH_COIL, nil, "aoe_dc"
        end

        -- 8. Horn of Winter filler
        if sim.howCD <= 0.1 then
            return RS.HORN_OF_WINTER, nil, "aoe_how"
        end

        return nil
    end

    -- === SINGLE-TARGET UNHOLY PVE DPS ===

    -- 1. Diseases (Glyph of Disease Pestilence refresh, or Icy Touch + Plague Strike)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim)
    if disSpell then
        return disSpell, disFlash, disReason
    end

    -- 2. Bone Shield maintenance (if talented, off CD, missing, and 1U ready)
    if tal.hasBoneShield and sim.boneShieldRem <= 0.1 and sim.boneShieldCD <= 0.1 and Rot:CanPayRunes(sim, 0, 0, 1) then
        return RS.BONE_SHIELD, "READY", "bone_shield"
    end

    -- 3. Ghoul Frenzy maintenance (if enabled, talented, living pet, and 1U ready)
    if db.unholyTrackGhoulFrenzy ~= false and tal.hasGhoulFrenzy and sim.hasLivingPet
        and sim.ghoulFrenzyRem <= 2.5 and sim.ghoulFrenzyCD <= 0.1 and Rot:CanPayRunes(sim, 0, 0, 1) then
        return RS.GHOUL_FRENZY, "READY", "ghoul_frenzy"
    end

    -- 4. Anti-cap Death Coil (fire before rune spenders waste RP; respects AMS RP reserve)
    if Rot:CanSpendRP(sim, 40) and Rot:IsNearRPCap(sim, 15) then
        return RS.DEATH_COIL, "READY", "dc_anticap"
    end

    -- 5. Optional Single-Target Death and Decay weaving (Morbidity builds)
    if db.unholyWeaveDnD and sim.dndCD <= 0.1 and Rot:CanPayRunes(sim, 1, 1, 1) then
        local dndTTDOk = (sim.targetTTD == nil) or ((sim.targetTTD - sim.time) >= 8)
        if dndTTDOk then
            return RS.DEATH_AND_DECAY, "READY", "st_dnd_weave"
        end
    end

    -- 6. Scourge Strike (spends F+U or Reaping Death runes; fallback to Death Strike if untalented)
    if Rot:CanPayRunes(sim, 0, 1, 1) then
        if tal.hasScourgeStrike then
            return RS.SCOURGE_STRIKE, "READY", "scourge_strike"
        end
        return RS.DEATH_STRIKE, "READY", "death_strike"
    end

    -- 7. Blood Strike on NATIVE Blood runes (maintains Desolation & triggers Reaping Death Runes)
    -- Never consumes Death runes (save Death runes for Scourge Strike) and respects Pestilence hold
    local holdPest = Rot:ShouldHoldBloodForPest(sim)
    if not holdPest and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
        local flash = (tal.hasDesolation and sim.desolationRem <= 3.0) and "READY" or nil
        return RS.BLOOD_STRIKE, flash, "blood_strike"
    end

    -- 8. Death Coil RP dump (respects Blood-Queen / soak AMS RP reserve)
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "death_coil"
    end

    -- 9. Horn of Winter (missing buff or dead-GCD RP generator)
    if sim.howCD <= 0.1 then
        local flash = (sim.howRem <= 10.0) and "READY" or nil
        return RS.HORN_OF_WINTER, flash, "horn_of_winter"
    end

    return nil
end
