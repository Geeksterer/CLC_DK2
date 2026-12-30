local addonName, ns = ...
if not ns.isDK then return end

local Rot = ns.Rotation
local RS = Rot.Spells

local Blood = {}
Rot.engines.PVE.BLOOD = Blood

function Blood:PickNext(sim)
    local tal = Rot.talents
    local db = ns.db or {}
    local useHS = tal.hasHeartStrike and (db.bloodUseHeartStrike ~= false)
    local bloodSpender = useHS and RS.HEART_STRIKE or RS.BLOOD_STRIKE

    -- === AOE MODE (CLEU >=3 targets or /clcdk2 aoe) ===
    if sim.aoeMode then
        -- 1. Diseases on primary target + Pestilence spread
        local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim)
        if disSpell then
            return disSpell, disFlash, "aoe_" .. disReason
        end
        if sim.ffRem > 0.1 and sim.bpRem > 0.1 and not sim.pestSpreadDone and Rot:CanPayRunes(sim, 1, 0, 0) then
            return RS.PESTILENCE, "READY", "aoe_pest_spread"
        end

        -- 2. Death and Decay on cooldown
        if sim.dndCD <= 0.1 and Rot:CanPayRunes(sim, 1, 1, 1) then
            return RS.DEATH_AND_DECAY, "READY", "aoe_dnd"
        end

        -- 3. Blood Boil on large packs (>=4 targets) or Heart Strike cleave (2-3 targets)
        if Rot:CanPayRunes(sim, 1, 0, 0) then
            if (sim.aoeTargetCount or 0) >= 4 or not useHS then
                return RS.BLOOD_BOIL, "READY", "aoe_bb"
            end
            return RS.HEART_STRIKE, "READY", "aoe_hs"
        end

        -- 4. Death Strike on native F+U to convert into Death runes for more HS/BB
        if Rot:CanPayNativeRunes(sim, 0, 1, 1) then
            return RS.DEATH_STRIKE, nil, "aoe_ds"
        end

        -- 5. Death Coil RP dump (respects AMS RP reserve)
        if Rot:CanSpendRP(sim, 40) then
            return RS.DEATH_COIL, nil, "aoe_dc"
        end

        -- 6. Horn of Winter filler
        if sim.howCD <= 0.1 then
            return RS.HORN_OF_WINTER, nil, "aoe_how"
        end

        return nil
    end

    -- === SINGLE-TARGET BLOOD PVE DPS ===

    -- 1. Diseases (Glyph of Disease Pestilence refresh, or Icy Touch + Plague Strike)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim)
    if disSpell then
        return disSpell, disFlash, disReason
    end

    -- 2. Anti-cap Death Coil (respects AMS RP reserve)
    if Rot:CanSpendRP(sim, 40) and Rot:IsNearRPCap(sim, 15) then
        return RS.DEATH_COIL, "READY", "dc_anticap"
    end

    -- 3. Heart Strike (spends both Blood AND Death Runes from Death Rune Mastery for the 4x HS cycle!)
    -- Holds 1 rune only if Glyph of Disease Pestilence is about to be needed
    local holdPest = Rot:ShouldHoldBloodForPest(sim)
    if not holdPest and Rot:CanPayRunes(sim, 1, 0, 0) then
        return bloodSpender, "READY", useHS and "heart_strike" or "blood_strike"
    end

    -- 4. Death Strike on NATIVE Frost + Unholy runes (converts F+U -> Death Runes via Death Rune Mastery)
    -- Never eats Death Runes that belong to Heart Strike
    if Rot:CanPayNativeRunes(sim, 0, 1, 1) then
        return RS.DEATH_STRIKE, "READY", "death_strike_drm"
    end

    -- 5. Death Coil RP dump (respects Blood-Queen / soak AMS RP reserve)
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "death_coil"
    end

    -- 6. Horn of Winter filler (missing buff or dead-GCD RP generator)
    if sim.howCD <= 0.1 then
        local flash = (sim.howRem <= 10.0) and "READY" or nil
        return RS.HORN_OF_WINTER, flash, "horn_of_winter"
    end

    return nil
end
