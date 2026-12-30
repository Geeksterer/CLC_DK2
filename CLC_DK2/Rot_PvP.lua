local addonName, ns = ...
if not ns.isDK then return end

local Rot = ns.Rotation
local RS = Rot.Spells

local PvPUnholy = {}
local PvPFrost  = {}
local PvPBlood  = {}

Rot.engines.PVP.UNHOLY  = PvPUnholy
Rot.engines.PVP.FROST   = PvPFrost
Rot.engines.PVP.BLOOD   = PvPBlood
Rot.engines.PVP.DEFAULT = PvPUnholy

-- Compute effective PvP Death Strike HP% cutoff (slightly more defensive while in Frost Presence)
local function GetEffectiveDsHP(sim)
    local db = ns.db or {}
    local baseHP = db.pvpDeathStrikeHP or 70
    if sim.presence == "FROST" and baseHP < 75 then
        return 75
    end
    return baseHP
end

-- Shared PvP Top Overrides: Lichborne self-heal & Bone Shield
local function PickPvPOverrides(sim)
    local tal = Rot.talents
    local db = ns.db or {}

    -- 1. Lichborne Self-Heal Override (ignores RP reserve because Lichborne was popped to heal!)
    local lbHP = db.pvpLichborneHealHP or 85
    if sim.lichborneRem > 0.1 and sim.playerHPPct <= lbHP and sim.rp >= 40 then
        return RS.DEATH_COIL_SELF, "PROC", "pvp_lichborne_self"
    end

    -- 2. Bone Shield maintenance (20% DR + 2% dmg; huge PvP value when off CD)
    if db.pvpBoneShieldPriority ~= false and tal.hasBoneShield
        and sim.boneShieldRem <= 0.1 and sim.boneShieldCD <= 0.1
        and Rot:CanPayRunes(sim, 0, 0, 1) then
        return RS.BONE_SHIELD, "DEFENSE", "pvp_bone_shield"
    end

    return nil
end

-- Shared Kited / Out-of-Melee Fallback (when target is out of melee range in Arena/BGs)
local function PickPvPRangedOption(sim, spec)
    if sim.inMeleeRange then
        return nil
    end

    local tal = Rot.talents
    local db = ns.db or {}
    local useChains = (db.pvpUseChainsOfIce ~= false)

    -- 1. Snare + Frost Fever via Chains of Ice (or Icy Touch if Chains disabled)
    if sim.ffRem <= 2.5 and Rot:CanPayRunes(sim, 0, 1, 0) then
        return useChains and RS.CHAINS_OF_ICE or RS.ICY_TOUCH, "READY", "pvp_ranged_ff"
    end

    -- 2. Frost PvP: Free Rime Howling Blast at range
    if spec == "FROST" and tal.hasHowlingBlast and sim.rimeRem > 0.1 and sim.hbCD <= 0.1 then
        return RS.HOWLING_BLAST, "PROC", "pvp_ranged_rime_hb"
    end

    -- 3. Ranged Death Coil poke (respects PvP RP Reserve so AMS / IBF / Death Pact stay ready)
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "pvp_ranged_dc"
    end

    -- 4. Re-snare with spare native Frost rune if kited
    if useChains and Rot:CanPayNativeRunes(sim, 0, 1, 0) then
        return RS.CHAINS_OF_ICE, nil, "pvp_ranged_snare"
    end

    -- 5. Horn of Winter while closing gap to generate RP
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, nil, "pvp_ranged_how"
    end

    return nil
end

-- === UNHOLY PVP (Primary PvP Engine) ===

function PvPUnholy:PickNext(sim)
    local tal = Rot.talents
    local db = ns.db or {}
    local useChains = (db.pvpUseChainsOfIce ~= false)
    local dsHP = GetEffectiveDsHP(sim)

    -- 1. Lichborne self-heal & Bone Shield
    local ovSpell, ovFlash, ovReason = PickPvPOverrides(sim)
    if ovSpell then return ovSpell, ovFlash, ovReason end

    -- 2. Kited / Ranged check (snare, Death Coil poke, HoW while closing gap)
    local rngSpell, rngFlash, rngReason = PickPvPRangedOption(sim, "UNHOLY")
    if rngSpell then return rngSpell, rngFlash, rngReason end

    -- 3. Diseases: Chains of Ice (Frost Fever + Snare) & Plague Strike (Blood Plague + Desecration)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, {
        useChains = useChains,
        forceFF = true,
    })
    if disSpell then
        return disSpell, disFlash, "pvp_" .. disReason
    end

    -- 4. Ghoul Frenzy (if talented, enabled, living pet, and 1U ready)
    if db.unholyTrackGhoulFrenzy ~= false and tal.hasGhoulFrenzy and sim.hasLivingPet
        and sim.ghoulFrenzyRem <= 2.5 and sim.ghoulFrenzyCD <= 0.1 and Rot:CanPayRunes(sim, 0, 0, 1) then
        return RS.GHOUL_FRENZY, "READY", "pvp_ghoul_frenzy"
    end

    -- 5. Anti-cap Death Coil (respects PvP RP Reserve)
    if Rot:CanSpendRP(sim, 40) and Rot:IsNearRPCap(sim, 15) then
        return RS.DEATH_COIL, "READY", "pvp_dc_anticap"
    end

    -- 6. Defensive Sustain Pivot (Frost Presence / Low HP -> Death Strike over Scourge Strike)
    if sim.playerHPPct <= dsHP and Rot:CanPayRunes(sim, 0, 1, 1) then
        return RS.DEATH_STRIKE, "DEFENSE", "pvp_ds_heal"
    end

    -- 7. Offensive Pressure: Scourge Strike (F+U or Reaping Death Runes)
    if Rot:CanPayRunes(sim, 0, 1, 1) then
        if tal.hasScourgeStrike then
            return RS.SCOURGE_STRIKE, "READY", "pvp_scourge_strike"
        end
        return RS.DEATH_STRIKE, "READY", "pvp_death_strike"
    end

    -- 8. Blood Strike on NATIVE Blood runes (Desolation + Reaping Death Runes; never eats Death runes)
    if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
        local flash = (tal.hasDesolation and sim.desolationRem <= 3.0) and "READY" or nil
        return RS.BLOOD_STRIKE, flash, "pvp_blood_strike"
    end

    -- 9. Death Coil dump (strictly respects PvP RP Reserve for AMS / IBF / Death Pact / Mind Freeze)
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "pvp_death_coil"
    end

    -- 10. Horn of Winter filler (Str/Agi upkeep & free RP)
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "pvp_how"
    end

    return nil
end

-- === FROST PVP ===

function PvPFrost:PickNext(sim)
    local tal = Rot.talents
    local db = ns.db or {}
    local useChains = (db.pvpUseChainsOfIce ~= false)
    local dsHP = GetEffectiveDsHP(sim)
    local fsCost = tal.frostStrikeCost or 40
    local dumpSpell = tal.hasFrostStrike and RS.FROST_STRIKE or RS.DEATH_COIL
    local dumpCost = tal.hasFrostStrike and fsCost or 40

    -- 1. Lichborne self-heal & Bone Shield (if hybrid)
    local ovSpell, ovFlash, ovReason = PickPvPOverrides(sim)
    if ovSpell then return ovSpell, ovFlash, ovReason end

    -- 2. Kited / Ranged check (Chains, Rime HB, Death Coil, HoW)
    local rngSpell, rngFlash, rngReason = PickPvPRangedOption(sim, "FROST")
    if rngSpell then return rngSpell, rngFlash, rngReason end

    -- 3. Diseases (Chains of Ice / Rime HB if glyphed + Plague Strike)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, {
        useChains = useChains,
        allowHowlingBlastFF = true,
        forceFF = true,
    })
    if disSpell then
        return disSpell, disFlash, "pvp_frost_" .. disReason
    end

    -- 4. Killing Machine -> Frost Strike burst (respects PvP RP Reserve)
    if db.frostKMOnFS ~= false and tal.hasFrostStrike and sim.kmRem > 0.1 and Rot:CanSpendRP(sim, fsCost) then
        return RS.FROST_STRIKE, "PROC", "pvp_frost_km_fs"
    end

    -- 5. Anti-cap Frost Strike
    if Rot:CanSpendRP(sim, dumpCost) and Rot:IsNearRPCap(sim, 15) then
        return dumpSpell, "READY", "pvp_frost_rp_cap"
    end

    -- 6. Defensive Death Strike below HP% threshold (or Frost Presence sustain)
    if sim.playerHPPct <= dsHP and Rot:CanPayRunes(sim, 0, 1, 1) then
        return RS.DEATH_STRIKE, "DEFENSE", "pvp_frost_ds_heal"
    end

    -- 7. Free Rime Howling Blast
    if tal.hasHowlingBlast and sim.rimeRem > 0.1 and sim.hbCD <= 0.1 then
        return RS.HOWLING_BLAST, "PROC", "pvp_frost_rime_hb"
    end

    -- 8. Obliterate pressure (F+U or BotN Death Runes)
    if Rot:CanPayRunes(sim, 0, 1, 1) then
        if tal.annihilationMax or (sim.ffRem > 0.1 and sim.bpRem > 0.1) then
            return RS.OBLITERATE, "READY", "pvp_frost_oblit"
        end
        return RS.DEATH_STRIKE, nil, "pvp_frost_ds"
    end

    -- 9. Native Blood Strike for BotN Death Runes
    if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayNativeRunes(sim, 1, 0, 0) then
        return RS.BLOOD_STRIKE, nil, "pvp_frost_bs"
    end

    -- 10. Frost Strike dump (respects PvP RP Reserve)
    if Rot:CanSpendRP(sim, dumpCost) then
        return dumpSpell, nil, "pvp_frost_fs"
    end

    -- 11. Horn of Winter filler
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "pvp_frost_how"
    end

    return nil
end

-- === BLOOD PVP ===

function PvPBlood:PickNext(sim)
    local tal = Rot.talents
    local db = ns.db or {}
    local useChains = (db.pvpUseChainsOfIce ~= false)
    local dsHP = GetEffectiveDsHP(sim)
    local useHS = tal.hasHeartStrike and (db.bloodUseHeartStrike ~= false)
    local bloodSpender = useHS and RS.HEART_STRIKE or RS.BLOOD_STRIKE

    -- 1. Lichborne self-heal (if hybrid)
    local ovSpell, ovFlash, ovReason = PickPvPOverrides(sim)
    if ovSpell then return ovSpell, ovFlash, ovReason end

    -- 2. Kited / Ranged check
    local rngSpell, rngFlash, rngReason = PickPvPRangedOption(sim, "BLOOD")
    if rngSpell then return rngSpell, rngFlash, rngReason end

    -- 3. Diseases (Chains of Ice + Plague Strike)
    local disSpell, disFlash, disReason = Rot:PickDiseaseAction(sim, {
        useChains = useChains,
        forceFF = true,
    })
    if disSpell then
        return disSpell, disFlash, "pvp_blood_" .. disReason
    end

    -- 4. Anti-cap Death Coil (respects PvP RP Reserve)
    if Rot:CanSpendRP(sim, 40) and Rot:IsNearRPCap(sim, 15) then
        return RS.DEATH_COIL, "READY", "pvp_blood_dc_cap"
    end

    -- 5. Urgent Death Strike heal when low HP (allows Death runes in emergencies)
    if sim.playerHPPct <= dsHP and Rot:CanPayRunes(sim, 0, 1, 1) then
        return RS.DEATH_STRIKE, "DEFENSE", "pvp_blood_ds_heal"
    end

    -- 6. Heart Strike pressure (Blood & DRM Death runes)
    if not Rot:ShouldHoldBloodForPest(sim) and Rot:CanPayRunes(sim, 1, 0, 0) then
        return bloodSpender, "READY", useHS and "pvp_blood_hs" or "pvp_blood_bs"
    end

    -- 7. Native F+U Death Strike (sustain + Death Rune Mastery conversion)
    if Rot:CanPayNativeRunes(sim, 0, 1, 1) then
        return RS.DEATH_STRIKE, "READY", "pvp_blood_ds_drm"
    end

    -- 8. Death Coil dump (respects PvP RP Reserve)
    if Rot:CanSpendRP(sim, 40) then
        return RS.DEATH_COIL, nil, "pvp_blood_dc"
    end

    -- 9. Horn of Winter filler
    if sim.howCD <= 0.1 then
        return RS.HORN_OF_WINTER, (sim.howRem <= 10.0) and "READY" or nil, "pvp_blood_how"
    end

    return nil
end
