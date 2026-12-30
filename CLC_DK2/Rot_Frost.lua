local addonName, ns = ...
if not ns.isDK then return end

local Rot = ns.Rotation
local RS = Rot.Spells

local Frost = {}
Rot.engines.PVE.FROST = Frost

function Frost:PickNext(sim)
    local tal = Rot.talents
    local db = ns.db or {}
    local fsCost = tal.frostStrikeCost or 40
    local dumpSpell = tal.hasFrostStrike and RS.FROST_STRIKE or RS.DEATH_COIL
    local dumpCost = tal.hasFrostStrike and fsCost or 40

    -- === AOE MODE (CLEU >=3 targets or /clcdk2 aoe) ===
    if sim.aoeMode then
        -- 1. Free Rime Howling Blast (huge AoE burst + applies Frost Fever if glyphed)
        if tal.hasHowlingBlast and sim.rimeRem > 0.1 and sim.hbCD <= 0.1 then
            return RS.HOWLING_BLAST, "PROC", "aoe_rime_hb"
        end

        -- 2. Hard-cast Howling Blast off cooldown
        if tal.hasHowlingBlast and sim.hbCD <= 0.1 and Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.HOWLING_BLAST, "READY", "aoe_hb"
        end

        -- 3. Diseases on primary target + Pestilence spread
        local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, { allowHowlingBlastFF = true })
        if disSpell then
            return disSpell, disFlash, "aoe_" .. disReason
        end
        if sim.ffRem > 0.1 and sim.bpRem > 0.1 and not sim.pestSpreadDone and Rot:CanPayRunes(sim, 1, 0, 0) then
            return RS.PESTILENCE, "READY", "aoe_pest_spread"
        end

        -- 4. Death and Decay when off CD and all 3 rune types ready
        if sim.dndCD <= 0.1 and Rot:CanPayRunes(sim, 1, 1, 1) then
            return RS.DEATH_AND_DECAY, "READY", "aoe_dnd"
        end

        -- 5. Blood Boil on Blood runes
        if Rot:CanPayRunes(sim, 1, 0, 0) then
            return RS.BLOOD_BOIL, "READY", "aoe_bb"
        end

        -- 6. Frost Strike dump (KM proc or RP dump, respecting AMS RP reserve)
        if Rot:CanSpendRP(sim, dumpCost) then
            local flash = (sim.kmRem > 0.1 and dumpSpell == RS.FROST_STRIKE) and "PROC" or nil
            return dumpSpell, flash, "aoe_rp_dump"
        end

        -- 7. Obliterate if HB is on CD and F+U are sitting idle
        if Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.OBLITERATE, nil, "aoe_oblit"
        end

        -- 8. Horn of Winter filler
        if sim.howCD <= 0.1 then
            return RS.HORN_OF_WINTER, nil, "aoe_how"
        end

        return nil
    end

    -- === SINGLE-TARGET FROST PVE DPS ===

    -- 1. Diseases (Glyph of Disease Pestilence refresh, Rime-HB if glyphed, or IT + PS)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, { allowHowlingBlastFF = true })
    if disSpell then
        return disSpell, disFlash, disReason
    end

    -- 2. Anti-cap Frost Strike (respects AMS RP reserve)
    if Rot:CanSpendRP(sim, dumpCost) and Rot:IsNearRPCap(sim, 15) then
        local flash = (sim.kmRem > 0.1 and dumpSpell == RS.FROST_STRIKE) and "PROC" or "READY"
        return dumpSpell, flash, "fs_anticap"
    end

    -- 3. Killing Machine -> Frost Strike (Obliterate does not consume KM, but Rime HB does!)
    if db.frostKMOnFS ~= false and tal.hasFrostStrike and sim.kmRem > 0.1 and Rot:CanSpendRP(sim, fsCost) then
        return RS.FROST_STRIKE, "PROC", "km_frost_strike"
    end

    -- 4. Obliterate (F+U or BotN Death Runes)
    local canOblit = Rot:CanPayRunes(sim, 0, 1, 1)
    if canOblit and (tal.annihilationMax or (sim.ffRem > 0.1 and sim.bpRem > 0.1) or not Rot:ShouldApplyDiseases(sim)) then
        return RS.OBLITERATE, "READY", "obliterate"
    end

    -- 5. Blood Strike on NATIVE Blood runes (converts Blood -> Death via Blood of the North)
    -- Never consumes Death runes and respects imminent Glyph of Disease Pestilence hold
    local holdPest = Rot:ShouldHoldBloodForPest(sim)
    if not holdPest and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
        local bCount = Rot:CountNativeRunes(sim)
        -- If syncing Blood runes is enabled, fire when both are ready or one is already recharging to keep pairs aligned
        if db.frostSyncBloodRunes == false or bCount >= 1 then
            return RS.BLOOD_STRIKE, nil, "blood_strike"
        end
    end

    -- 6. Free Rime (Freezing Fog) Howling Blast (0 runes)
    if tal.hasHowlingBlast and sim.rimeRem > 0.1 and sim.hbCD <= 0.1 then
        return RS.HOWLING_BLAST, "PROC", "rime_hb"
    end

    -- 7. Frost Strike RP dump (respects Blood-Queen / soak AMS RP reserve)
    if Rot:CanSpendRP(sim, dumpCost) then
        local flash = (sim.kmRem > 0.1 and dumpSpell == RS.FROST_STRIKE) and "PROC" or nil
        return dumpSpell, flash, "frost_strike"
    end

    -- 8. Horn of Winter filler (missing buff or dead-GCD RP generator)
    if sim.howCD <= 0.1 then
        local flash = (sim.howRem <= 10.0) and "READY" or nil
        return RS.HORN_OF_WINTER, flash, "horn_of_winter"
    end

    return nil
end
