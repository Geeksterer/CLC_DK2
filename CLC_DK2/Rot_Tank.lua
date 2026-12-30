local addonName, ns = ...
if not ns.isDK then return end

local Rot = ns.Rotation
local RS = Rot.Spells

local TankBlood  = {}
local TankFrost  = {}
local TankUnholy = {}

Rot.engines.TANK.BLOOD   = TankBlood
Rot.engines.TANK.FROST   = TankFrost
Rot.engines.TANK.UNHOLY  = TankUnholy
Rot.engines.TANK.DEFAULT = TankBlood

-- Shared helper: check whether Blade Barrier (5% DR) needs a native Blood rune dump
local function NeedsBladeBarrier(sim)
    local tal = Rot.talents
    if not tal.hasBladeBarrier then return false end
    if sim.bladeBarrierRem > 2.5 then return false end
    if Rot:ShouldHoldBloodForPest(sim) then return false end
    return Rot:CanPayNativeRunes(sim, 1, 0, 0)
end

-- Shared off-GCD Rune Strike check (queued on next melee swing without consuming a GCD)
local function PickRuneStrike(sim)
    local db = ns.db or {}
    if db.tankTrackRuneStrike ~= false and sim.runeStrikeUsable and not sim.runeStrikeQueued and sim.rp >= 20 then
        return RS.RUNE_STRIKE, "PROC", "tank_rune_strike"
    end
    return nil
end

-- Shared AoE Tanking Rotation (all 3 tank specs: Blood, Frost, Unholy)
local function PickTankAoE(sim, spec)
    local tal = Rot.talents
    local db = ns.db or {}
    local dsHP = db.tankDeathStrikeHP or 80

    -- 1. Off-GCD Rune Strike for snap threat
    local rsSpell, rsFlash, rsReason = PickRuneStrike(sim)
    if rsSpell then return rsSpell, rsFlash, rsReason end

    -- 2. Unholy Tank Bone Shield upkeep
    if tal.hasBoneShield and sim.boneShieldRem <= 0.1 and sim.boneShieldCD <= 0.1 and Rot:CanPayRunes(sim, 0, 0, 1) then
        return RS.BONE_SHIELD, "DEFENSE", "tank_aoe_bone_shield"
    end

    -- 3. Death and Decay on cooldown (premier AoE threat anchor)
    if sim.dndCD <= 0.1 and Rot:CanPayRunes(sim, 1, 1, 1) then
        return RS.DEATH_AND_DECAY, "URGENT", "tank_aoe_dnd"
    end

    -- 4. Frost Tank Howling Blast (Rime proc or off CD)
    if spec == "FROST" and tal.hasHowlingBlast and sim.hbCD <= 0.1 then
        if sim.rimeRem > 0.1 then
            return RS.HOWLING_BLAST, "PROC", "tank_aoe_rime_hb"
        elseif Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.HOWLING_BLAST, "READY", "tank_aoe_hb"
        end
    end

    -- 5. Diseases on primary target + Pestilence spread (-20% attack speed across the whole pack)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, {
        forceFF = true,
        allowHowlingBlastFF = (spec == "FROST"),
    })
    if disSpell then
        return disSpell, disFlash, "tank_aoe_" .. disReason
    end
    if sim.ffRem > 0.1 and sim.bpRem > 0.1 and not sim.pestSpreadDone and Rot:CanPayRunes(sim, 1, 0, 0) then
        return RS.PESTILENCE, "URGENT", "tank_aoe_pest_spread"
    end

    -- 6. Blood Boil (or Heart Strike on small 2-3 mob pulls for Blood) - also rolls Blade Barrier
    if Rot:CanPayRunes(sim, 1, 0, 0) then
        if spec == "BLOOD" and tal.hasHeartStrike and (sim.aoeTargetCount or 0) <= 3 and not NeedsBladeBarrier(sim) then
            return RS.HEART_STRIKE, "READY", "tank_aoe_hs"
        end
        return RS.BLOOD_BOIL, "READY", "tank_aoe_bb"
    end

    -- 7. F+U Spender (Death Strike for sustain/DRM, or Scourge Strike / Obliterate if healthy)
    if Rot:CanPayRunes(sim, 0, 1, 1) then
        if spec == "BLOOD" or sim.playerHPPct <= dsHP then
            return RS.DEATH_STRIKE, (sim.playerHPPct <= dsHP) and "DEFENSE" or nil, "tank_aoe_ds"
        elseif spec == "UNHOLY" and tal.hasScourgeStrike then
            return RS.SCOURGE_STRIKE, nil, "tank_aoe_ss"
        elseif spec == "FROST" and tal.annihilationMax then
            return RS.OBLITERATE, nil, "tank_aoe_oblit"
        end
        return RS.DEATH_STRIKE, nil, "tank_aoe_ds"
    end

    -- 8. RP Dump (respecting tankReserveRP for AMS / IBF / Rune Strike)
    local dumpSpell = (spec == "FROST" and tal.hasFrostStrike) and RS.FROST_STRIKE or RS.DEATH_COIL
    local dumpCost = (dumpSpell == RS.FROST_STRIKE) and (tal.frostStrikeCost or 40) or 40
    if Rot:CanSpendRP(sim, dumpCost) and Rot:IsNearRPCap(sim, 20) then
        return dumpSpell, nil, "tank_aoe_rp_cap"
    end

    -- 9. Horn of Winter filler
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "tank_aoe_how"
    end

    return nil
end

-- === BLOOD TANK ===

function TankBlood:PickNext(sim)
    if sim.aoeMode then
        return PickTankAoE(sim, "BLOOD")
    end

    local tal = Rot.talents
    local db = ns.db or {}
    local isSnap = (db.tankStyle == "SNAP")
    local dsHP = db.tankDeathStrikeHP or 80
    local useHS = tal.hasHeartStrike and (db.bloodUseHeartStrike ~= false)
    local bloodSpender = useHS and RS.HEART_STRIKE or RS.BLOOD_STRIKE

    -- 1. Off-GCD Rune Strike
    local rsSpell, rsFlash, rsReason = PickRuneStrike(sim)
    if rsSpell then return rsSpell, rsFlash, rsReason end

    -- 2. Mandatory Frost Fever (-20% boss attack speed) & Blood Plague
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, { forceFF = true })
    if disSpell then
        return disSpell, disFlash, "tank_" .. disReason
    end

    -- 3. Blade Barrier priority (keep 5% DR rolling via native Blood runes)
    if NeedsBladeBarrier(sim) then
        return bloodSpender, "DEFENSE", "tank_blade_barrier"
    end

    -- 4. Snap-Threat Style: Icy Touch spam on Frost & Death runes (massive Frost Presence threat)
    if isSnap then
        if sim.playerHPPct <= (dsHP - 20) and Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.DEATH_STRIKE, "DEFENSE", "tank_snap_ds_heal"
        end
        if Rot:CanPayRunes(sim, 0, 1, 0) then
            return RS.ICY_TOUCH, "READY", "tank_snap_it"
        end
        -- Spend idle native Blood runes to maintain Blade Barrier
        if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
            return bloodSpender, nil, "tank_snap_blood"
        end
        -- Spend idle Unholy runes on Plague Strike so runes never cap
        if Rot:CanPayNativeRunes(sim, 0, 0, 1) then
            return RS.PLAGUE_STRIKE, nil, "tank_snap_ps"
        end
    else
        -- Balanced Style: Death Strike for self-heal + Death Rune Mastery, Heart/Blood Strike for Blade Barrier
        if sim.playerHPPct <= dsHP and Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.DEATH_STRIKE, "DEFENSE", "tank_ds_heal"
        end

        if Rot:CanPayNativeRunes(sim, 0, 1, 1) then
            return RS.DEATH_STRIKE, "READY", "tank_ds_drm"
        end

        local holdPest = Rot:ShouldHoldBloodForPest(sim)
        if not holdPest and Rot:CanPayRunes(sim, 1, 0, 0) then
            return bloodSpender, nil, useHS and "tank_hs" or "tank_bs"
        end
    end

    -- 5. Anti-cap Death Coil (respects tankReserveRP so AMS / IBF / Rune Strike are never starved)
    if Rot:CanSpendRP(sim, 40) and Rot:IsNearRPCap(sim, 20) then
        return RS.DEATH_COIL, nil, "tank_dc_cap"
    end

    -- 6. Horn of Winter filler (buff upkeep or dead-GCD RP)
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "tank_how"
    end

    -- 7. Safe Death Coil dump if runes are recharging and RP is comfortably above reserve
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "tank_dc"
    end

    return nil
end

-- === FROST TANK ===

function TankFrost:PickNext(sim)
    if sim.aoeMode then
        return PickTankAoE(sim, "FROST")
    end

    local tal = Rot.talents
    local db = ns.db or {}
    local isSnap = (db.tankStyle == "SNAP")
    local dsHP = db.tankDeathStrikeHP or 80
    local fsCost = tal.frostStrikeCost or 40
    local dumpSpell = tal.hasFrostStrike and RS.FROST_STRIKE or RS.DEATH_COIL
    local dumpCost = tal.hasFrostStrike and fsCost or 40

    -- 1. Off-GCD Rune Strike
    local rsSpell, rsFlash, rsReason = PickRuneStrike(sim)
    if rsSpell then return rsSpell, rsFlash, rsReason end

    -- 2. Mandatory Frost Fever & Blood Plague (allows free Rime HB if glyphed)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, {
        forceFF = true,
        allowHowlingBlastFF = true,
    })
    if disSpell then
        return disSpell, disFlash, "tank_" .. disReason
    end

    -- 3. Blade Barrier priority (keep 5% DR rolling via native Blood runes)
    if NeedsBladeBarrier(sim) then
        return RS.BLOOD_STRIKE, "DEFENSE", "tank_frost_bb"
    end

    -- 4. Free Rime Howling Blast (zero runes, great threat)
    if tal.hasHowlingBlast and sim.rimeRem > 0.1 and sim.hbCD <= 0.1 then
        return RS.HOWLING_BLAST, "PROC", "tank_frost_rime_hb"
    end

    -- 5. Killing Machine -> Frost Strike (respects tankReserveRP) or Icy Touch in Snap mode
    if sim.kmRem > 0.1 then
        if isSnap and Rot:CanPayRunes(sim, 0, 1, 0) then
            return RS.ICY_TOUCH, "PROC", "tank_frost_km_it"
        elseif tal.hasFrostStrike and Rot:CanSpendRP(sim, fsCost) then
            return RS.FROST_STRIKE, "PROC", "tank_frost_km_fs"
        end
    end

    -- 6. Snap-Threat Style vs Balanced Frost Tank F+U spending
    if isSnap then
        if sim.playerHPPct <= (dsHP - 20) and Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.DEATH_STRIKE, "DEFENSE", "tank_frost_snap_ds"
        end
        if Rot:CanPayRunes(sim, 0, 1, 0) then
            return RS.ICY_TOUCH, "READY", "tank_frost_snap_it"
        end
        if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
            return RS.BLOOD_STRIKE, nil, "tank_frost_snap_bs"
        end
        if Rot:CanPayNativeRunes(sim, 0, 0, 1) then
            return RS.PLAGUE_STRIKE, nil, "tank_frost_snap_ps"
        end
    else
        -- Pivot into Death Strike below HP% threshold or if Annihilation is not maxed
        if Rot:CanPayRunes(sim, 0, 1, 1) then
            if sim.playerHPPct <= dsHP or not tal.annihilationMax then
                return RS.DEATH_STRIKE, (sim.playerHPPct <= dsHP) and "DEFENSE" or "READY", "tank_frost_ds"
            end
            return RS.OBLITERATE, "READY", "tank_frost_oblit"
        end

        -- Native Blood Strike for Blood of the North Death Runes + Blade Barrier
        if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
            return RS.BLOOD_STRIKE, nil, "tank_frost_bs"
        end
    end

    -- 7. Frost Strike / Death Coil RP dump (respects tankReserveRP)
    if Rot:CanSpendRP(sim, dumpCost) then
        local flash = (sim.kmRem > 0.1 and dumpSpell == RS.FROST_STRIKE) and "PROC" or nil
        return dumpSpell, flash, "tank_frost_rp"
    end

    -- 8. Horn of Winter filler
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "tank_frost_how"
    end

    return nil
end

-- === UNHOLY TANK ===

function TankUnholy:PickNext(sim)
    if sim.aoeMode then
        return PickTankAoE(sim, "UNHOLY")
    end

    local tal = Rot.talents
    local db = ns.db or {}
    local isSnap = (db.tankStyle == "SNAP")
    local dsHP = db.tankDeathStrikeHP or 80

    -- 1. Off-GCD Rune Strike
    local rsSpell, rsFlash, rsReason = PickRuneStrike(sim)
    if rsSpell then return rsSpell, rsFlash, rsReason end

    -- 2. Bone Shield top defensive priority (20% DR when talented & off CD)
    if tal.hasBoneShield and sim.boneShieldRem <= 0.1 and sim.boneShieldCD <= 0.1 and Rot:CanPayRunes(sim, 0, 0, 1) then
        return RS.BONE_SHIELD, "DEFENSE", "tank_uh_bone_shield"
    end

    -- 3. Mandatory Frost Fever (-20% boss attack speed) & Blood Plague
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, { forceFF = true })
    if disSpell then
        return disSpell, disFlash, "tank_" .. disReason
    end

    -- 4. Blade Barrier priority (if talented)
    if NeedsBladeBarrier(sim) then
        return RS.BLOOD_STRIKE, "DEFENSE", "tank_uh_blade_barrier"
    end

    -- 5. Snap-Threat Style vs Balanced Unholy Tanking
    if isSnap then
        if sim.playerHPPct <= (dsHP - 20) and Rot:CanPayRunes(sim, 0, 1, 1) then
            return RS.DEATH_STRIKE, "DEFENSE", "tank_uh_snap_ds"
        end
        if Rot:CanPayRunes(sim, 0, 1, 0) then
            return RS.ICY_TOUCH, "READY", "tank_uh_snap_it"
        end
        if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
            return RS.BLOOD_STRIKE, nil, "tank_uh_snap_bs"
        end
        if Rot:CanPayNativeRunes(sim, 0, 0, 1) then
            return RS.PLAGUE_STRIKE, nil, "tank_uh_snap_ps"
        end
    else
        -- Pivot F+U runes into Death Strike when taking damage, or Scourge Strike when healthy
        if Rot:CanPayRunes(sim, 0, 1, 1) then
            if sim.playerHPPct <= dsHP or not tal.hasScourgeStrike then
                return RS.DEATH_STRIKE, (sim.playerHPPct <= dsHP) and "DEFENSE" or "READY", "tank_uh_ds"
            end
            return RS.SCOURGE_STRIKE, "READY", "tank_uh_ss"
        end

        -- Optional Morbidity Death and Decay threat weave
        if db.unholyWeaveDnD and sim.dndCD <= 0.1 and Rot:CanPayRunes(sim, 1, 1, 1) then
            return RS.DEATH_AND_DECAY, "READY", "tank_uh_dnd"
        end

        -- Native Blood Strike for Desolation + Blade Barrier + Reaping Death Runes
        if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
            local flash = (tal.hasDesolation and sim.desolationRem <= 3.0) and "READY" or nil
            return RS.BLOOD_STRIKE, flash, "tank_uh_bs"
        end
    end

    -- 6. Death Coil RP dump (respects tankReserveRP for AMS / IBF / Rune Strike)
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "tank_uh_dc"
    end

    -- 7. Horn of Winter filler
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "tank_uh_how"
    end

    return nil
end
