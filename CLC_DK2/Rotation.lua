local addonName, ns = ...
if not ns.isDK then return end

local Rotation = {}
ns.Rotation = Rotation
Rotation.engines = {
    PVE  = {},
    TANK = {},
    PVP  = {},
}
Rotation.lastQueue = {}

local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local GetNumTalents = GetNumTalents
local GetTalentInfo = GetTalentInfo
local UnitGUID = UnitGUID
local InCombatLockdown = InCombatLockdown
local IsSpellInRange = IsSpellInRange
local pairs = pairs
local max = math.max
local min = math.min

local AOE_WINDOW_SEC = 4.5
local AOE_HOLD_SEC   = 5.0
local RUNE_BASE_CD   = 10.0
local RUNE_GRACE_MAX = 2.5

local function SpellMeta(spellID, tag, opts)
    local name, _, icon = GetSpellInfo(spellID)
    opts = opts or {}
    return {
        id = spellID,
        name = (name and name ~= "") and name or (opts.fallback or ""),
        icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark",
        tag = tag or "",
        reqB = opts.b or 0,
        reqF = opts.f or 0,
        reqU = opts.u or 0,
        rpCost = opts.rpCost or 0,
        rpGain = opts.rpGain or 0,
        offGCD = opts.offGCD and true or false,
    }
end

-- Core rotational spell catalog (localized names + icons via GetSpellInfo)
local RS = {
    ICY_TOUCH       = SpellMeta(45477, "IT",   { f = 1, rpGain = 10, fallback = "Icy Touch" }),
    PLAGUE_STRIKE   = SpellMeta(45462, "PS",   { u = 1, rpGain = 10, fallback = "Plague Strike" }),
    CHAINS_OF_ICE   = SpellMeta(45524, "COI",  { f = 1, rpGain = 10, fallback = "Chains of Ice" }),
    PESTILENCE      = SpellMeta(50842, "PST",  { b = 1, rpGain = 10, fallback = "Pestilence" }),
    BLOOD_STRIKE    = SpellMeta(45902, "BS",   { b = 1, rpGain = 10, fallback = "Blood Strike" }),
    HEART_STRIKE    = SpellMeta(55050, "HS",   { b = 1, rpGain = 10, fallback = "Heart Strike" }),
    BLOOD_BOIL      = SpellMeta(48721, "BB",   { b = 1, rpGain = 10, fallback = "Blood Boil" }),
    SCOURGE_STRIKE  = SpellMeta(55090, "SS",   { f = 1, u = 1, rpGain = 15, fallback = "Scourge Strike" }),
    OBLITERATE      = SpellMeta(49020, "OB",   { f = 1, u = 1, rpGain = 15, fallback = "Obliterate" }),
    DEATH_STRIKE    = SpellMeta(49998, "DS",   { f = 1, u = 1, rpGain = 15, fallback = "Death Strike" }),
    HOWLING_BLAST   = SpellMeta(49184, "HB",   { f = 1, u = 1, rpGain = 15, fallback = "Howling Blast" }),
    DEATH_AND_DECAY = SpellMeta(43265, "DND",  { b = 1, f = 1, u = 1, rpGain = 15, fallback = "Death and Decay" }),
    DEATH_COIL      = SpellMeta(47541, "DC",   { rpCost = 40, fallback = "Death Coil" }),
    DEATH_COIL_SELF = SpellMeta(47541, "SELF", { rpCost = 40, fallback = "Death Coil" }),
    FROST_STRIKE    = SpellMeta(49143, "FS",   { rpCost = 40, fallback = "Frost Strike" }),
    RUNE_STRIKE     = SpellMeta(56815, "RS",   { rpCost = 20, offGCD = true, fallback = "Rune Strike" }),
    HORN_OF_WINTER  = SpellMeta(57330, "HOW",  { rpGain = 10, fallback = "Horn of Winter" }),
    BONE_SHIELD     = SpellMeta(49222, "BONE", { u = 1, rpGain = 10, fallback = "Bone Shield" }),
    GHOUL_FRENZY    = SpellMeta(63560, "GF",   { u = 1, rpGain = 10, fallback = "Ghoul Frenzy" }),
    RAISE_DEAD      = SpellMeta(46584, "GHL",  { fallback = "Raise Dead" }),
}
Rotation.Spells = RS

-- Verified 3.3.5a talent spell IDs for localized passive/mechanic detection
local TAL_BLADE_BARRIER   = GetSpellInfo(49182) or "Blade Barrier"
local TAL_DRM             = GetSpellInfo(49467) or "Death Rune Mastery"
local TAL_ANNIHILATION    = GetSpellInfo(51468) or "Annihilation"
local TAL_CHILL_GRAVE     = GetSpellInfo(49149) or "Chill of the Grave"
local TAL_BOTN            = GetSpellInfo(54639) or "Blood of the North"
local TAL_EPIDEMIC        = GetSpellInfo(49036) or "Epidemic"
local TAL_MORBIDITY       = GetSpellInfo(48963) or "Morbidity"
local TAL_DIRGE           = GetSpellInfo(49599) or "Dirge"
local TAL_REAPING         = GetSpellInfo(49208) or "Reaping"
local TAL_DESOLATION      = GetSpellInfo(66799) or "Desolation"
local TAL_MASTER_GHOULS   = GetSpellInfo(52143) or "Master of Ghouls"

-- Spells that count toward CLEU multi-target AoE detection
local AOE_CLEU_SPELLS = {
    [50842] = true, -- Pestilence
    [48721] = true, -- Blood Boil (Rank 1)
    [49940] = true, -- Blood Boil (Rank 3)
    [49941] = true, -- Blood Boil (Rank 4)
    [43265] = true, -- Death and Decay
    [52212] = true, -- Death and Decay (damage tick)
    [49184] = true, -- Howling Blast (Rank 1)
    [51409] = true, -- Howling Blast (Rank 2)
    [51410] = true, -- Howling Blast (Rank 3)
    [51411] = true, -- Howling Blast (Rank 4)
    [55050] = true, -- Heart Strike (Rank 1)
    [55258] = true, -- Heart Strike (Rank 2)
    [55259] = true, -- Heart Strike (Rank 3)
    [55260] = true, -- Heart Strike (Rank 4)
    [55261] = true, -- Heart Strike (Rank 5)
    [55262] = true, -- Heart Strike (Rank 6)
}

local AOE_CLEU_NAMES = {
    [RS.PESTILENCE.name]      = true,
    [RS.BLOOD_BOIL.name]      = true,
    [RS.DEATH_AND_DECAY.name] = true,
    [RS.HOWLING_BLAST.name]   = true,
    [RS.HEART_STRIKE.name]    = true,
}

-- Cached talent & glyph state
Rotation.talents = {
    hasBladeBarrier   = false,
    hasDRM            = false,
    annihilationMax   = false,
    cotgBonus         = 0,
    hasBotN           = false,
    epidemicRank      = 0,
    diseaseDuration   = 15,
    dndCD             = 30,
    dirgeBonus        = 0,
    hasReaping        = false,
    hasDesolation     = false,
    hasMasterOfGhouls = false,

    hasHeartStrike      = false,
    hasScourgeStrike    = false,
    hasHowlingBlast     = false,
    hasFrostStrike      = false,
    hasBoneShield       = false,
    hasGhoulFrenzy      = false,
    hasRuneTap          = false,
    hasVampiricBlood    = false,
    hasUnbreakableArmor = false,
    hasLichborne        = false,

    hasGlyphDisease       = false,
    hasGlyphFrostStrike   = false,
    hasGlyphHowlingBlast  = false,
    hasGlyphScourgeStrike = false,
    frostStrikeCost       = 40,
}

-- CLEU AoE tracking & rune idle-time history
Rotation.aoeTargets = {}
Rotation.aoeTargetCount = 0
Rotation.aoeDetectedUntil = 0
Rotation.lastPestilenceTime = 0
Rotation.runeReadyAt = { 0, 0, 0, 0, 0, 0 }

function Rotation:CheckTalents()
    local t = self.talents
    local activeGroup = (GetActiveTalentGroup and GetActiveTalentGroup(false, false)) or 1

    local function FindRank(tabIndex, targetName)
        local num = (GetNumTalents and GetNumTalents(tabIndex)) or 0
        for i = 1, num do
            local name, _, _, _, rank = GetTalentInfo(tabIndex, i, false, false, activeGroup)
            if name == targetName then
                return rank or 0
            end
        end
        return 0
    end

    local bbRank   = FindRank(1, TAL_BLADE_BARRIER)
    local drmRank  = FindRank(1, TAL_DRM)
    local annRank  = FindRank(2, TAL_ANNIHILATION)
    local cotgRank = FindRank(2, TAL_CHILL_GRAVE)
    local botnRank = FindRank(2, TAL_BOTN)
    local epiRank  = FindRank(3, TAL_EPIDEMIC)
    local morbRank = FindRank(3, TAL_MORBIDITY)
    local dirRank  = FindRank(3, TAL_DIRGE)
    local reapRank = FindRank(3, TAL_REAPING)
    local desoRank = FindRank(3, TAL_DESOLATION)
    local mogRank  = FindRank(3, TAL_MASTER_GHOULS)

    t.hasBladeBarrier   = (bbRank > 0)
    t.hasDRM            = (drmRank >= 2)
    t.annihilationMax   = (annRank >= 3)
    t.cotgBonus         = cotgRank * 2.5
    t.hasBotN           = (botnRank >= 2)
    t.epidemicRank      = epiRank
    t.diseaseDuration   = 15 + (epiRank * 3)
    t.dndCD             = 30 - (morbRank * 5)
    t.dirgeBonus        = dirRank * 2.5
    t.hasReaping        = (reapRank >= 2)
    t.hasDesolation     = (desoRank > 0)
    t.hasMasterOfGhouls = (mogRank > 0)

    t.hasHeartStrike      = ns:PlayerKnowsSpell(55050)
    t.hasScourgeStrike    = ns:PlayerKnowsSpell(55090)
    t.hasHowlingBlast     = ns:PlayerKnowsSpell(49184)
    t.hasFrostStrike      = ns:PlayerKnowsSpell(49143)
    t.hasBoneShield       = ns:PlayerKnowsSpell(49222)
    t.hasGhoulFrenzy      = ns:PlayerKnowsSpell(63560)
    t.hasRuneTap          = ns:PlayerKnowsSpell(48982)
    t.hasVampiricBlood    = ns:PlayerKnowsSpell(55233)
    t.hasUnbreakableArmor = ns:PlayerKnowsSpell(51271)
    t.hasLichborne        = ns:PlayerKnowsSpell(49039)

    local g = ns.glyphs or {}
    t.hasGlyphDisease       = (g.disease == true)
    t.hasGlyphFrostStrike   = (g.frostStrike == true)
    t.hasGlyphHowlingBlast  = (g.howlingBlast == true)
    t.hasGlyphScourgeStrike = (g.scourgeStrike == true)
    t.frostStrikeCost       = t.hasGlyphFrostStrike and 32 or 40
end

-- Presence-aware DK GCD: 1.0s in Unholy Presence, 1.5s in Blood/Frost Presence
function Rotation:GetGCD()
    if ns.presence == "UNHOLY" then
        return 1.0
    end
    return 1.5
end

-- === CLEU MULTI-TARGET AOE DETECTOR ===

function Rotation:IsAoEModeActive(now)
    now = now or GetTime()
    local st = ns.state

    -- PvP never enters PvE AoE rotation
    if ns.mode == "PVP" then
        st.aoeMode = false
        return false
    end

    if ns.aoeManual then
        st.aoeMode = true
        return true
    end

    -- Prune stale GUID entries older than AOE_WINDOW_SEC
    local count = 0
    for guid, ts in pairs(self.aoeTargets) do
        if (now - ts) > AOE_WINDOW_SEC then
            self.aoeTargets[guid] = nil
        else
            count = count + 1
        end
    end
    self.aoeTargetCount = count

    if count >= 3 then
        self.aoeDetectedUntil = now + AOE_HOLD_SEC
    end

    local active = (self.aoeDetectedUntil and self.aoeDetectedUntil > now) and true or false
    st.aoeMode = active
    return active
end

-- === 6-RUNE + DEATH RUNE + 2.5s GRACE SIMULATOR HELPERS ===

-- Count ready runes of each type at sim.time (or explicit atTime)
function Rotation:CountRunes(sim, atTime)
    local t = atTime or sim.time
    local b, f, u, d = 0, 0, 0, 0
    local runes = sim.runes
    for i = 1, 6 do
        local r = runes[i]
        if r.readyAt <= t + 0.05 then
            local rt = r.rType
            if rt == 1 then b = b + 1
            elseif rt == 2 then u = u + 1
            elseif rt == 3 then f = f + 1
            elseif rt == 4 then d = d + 1
            end
        end
    end
    return b, f, u, d
end

-- Count ready native Blood/Frost/Unholy runes (ignoring Death runes)
function Rotation:CountNativeRunes(sim, atTime)
    local b, f, u = self:CountRunes(sim, atTime)
    return b, f, u
end

-- Check if (reqB, reqF, reqU) can be paid at sim.time (using native runes first, then Death runes)
function Rotation:CanPayRunes(sim, reqB, reqF, reqU, atTime)
    reqB = reqB or 0
    reqF = reqF or 0
    reqU = reqU or 0
    local b, f, u, d = self:CountRunes(sim, atTime)
    local needD = 0
    if b < reqB then needD = needD + (reqB - b) end
    if f < reqF then needD = needD + (reqF - f) end
    if u < reqU then needD = needD + (reqU - u) end
    return (d >= needD)
end

-- Check if (reqB, reqF, reqU) can be paid strictly using native runes (no Death runes)
function Rotation:CanPayNativeRunes(sim, reqB, reqF, reqU, atTime)
    local b, f, u = self:CountRunes(sim, atTime)
    return (b >= (reqB or 0)) and (f >= (reqF or 0)) and (u >= (reqU or 0))
end

-- Return the earliest simulated time (> sim.time) when ANY currently recharging rune finishes
function Rotation:GetNextRuneReadyTime(sim)
    local earliest = nil
    local runes = sim.runes
    for i = 1, 6 do
        local ra = runes[i].readyAt
        if ra > sim.time + 0.05 then
            if not earliest or ra < earliest then
                earliest = ra
            end
        end
    end
    return earliest
end

-- Check whether a queued spell is out of range of the current hostile target
function Rotation:IsSpellOutOfRange(spell)
    if not spell or not spell.name or spell.name == "" then
        return false
    end
    if not ns.state or not ns.state.hasHostileTarget then
        return false
    end
    -- Self-targeted, pet, and ground-targeted spells are never flagged out of range
    if spell == RS.DEATH_COIL_SELF
        or spell == RS.HORN_OF_WINTER
        or spell == RS.BONE_SHIELD
        or spell == RS.GHOUL_FRENZY
        or spell == RS.RAISE_DEAD
        or spell == RS.DEATH_AND_DECAY then
        return false
    end
    if IsSpellInRange then
        local r = IsSpellInRange(spell.name, "target")
        if r == 0 then
            return true
        end
    end
    return false
end

-- Check whether we should preserve a Blood/Death rune for an imminent Glyph of Disease Pestilence
function Rotation:ShouldHoldBloodForPest(sim)
    local tal = self.talents
    if not tal.hasGlyphDisease then return false end
    if sim.ffRem <= 0.1 or sim.bpRem <= 0.1 then return false end
    if not self:ShouldApplyDiseases(sim) then return false end

    local refreshCut = (ns.db and ns.db.diseaseRefresh) or 5.0
    local minDis = min(sim.ffRem, sim.bpRem)
    if minDis > (refreshCut + 2.5) then
        return false
    end

    -- Check how many Blood/Death runes will be ready before the shorter disease expires
    local checkAt = sim.time + max(0, minDis - 1.0)
    local b, _, _, d = self:CountRunes(sim, checkAt)
    if (b + d) <= 1 then
        return true
    end
    return false
end

-- Anti-starve guard: prevents spending Frost/Unholy runes on Scourge Strike / DnD right before
-- Frost Fever or Blood Plague needs a manual Icy Touch + Plague Strike refresh.
function Rotation:ShouldHoldRunesForDiseases(sim)
    if not self:ShouldApplyDiseases(sim) then return false end

    local tal = self.talents
    local refreshCut = (ns.db and ns.db.diseaseRefresh) or 5.0
    local hasFF = (sim.ffRem > 0.1)
    local hasBP = (sim.bpRem > 0.1)

    -- If Glyph of Disease is active and both diseases are up, Pestilence handles the refresh
    -- as long as at least one Blood/Death rune will be ready before expiry
    if tal.hasGlyphDisease and hasFF and hasBP then
        local minDis = min(sim.ffRem, sim.bpRem)
        local checkAt = sim.time + max(0, minDis - 1.0)
        local b, _, _, d = self:CountRunes(sim, checkAt)
        if (b + d) >= 1 then
            return false
        end
    end

    -- Hold F+U if either disease is already inside the refresh window
    if sim.ffRem <= refreshCut or sim.bpRem <= refreshCut then
        return true
    end

    -- Hold F+U if spending a Frost or Unholy rune now would leave 0 runes ready before expiry
    local guardWindow = refreshCut + 5.0
    if hasFF and sim.ffRem <= guardWindow then
        local checkFF = sim.time + max(0, sim.ffRem - 1.0)
        local _, f, _, d = self:CountRunes(sim, checkFF)
        if (f + d) <= 1 then
            return true
        end
    end
    if hasBP and sim.bpRem <= guardWindow then
        local checkBP = sim.time + max(0, sim.bpRem - 1.0)
        local _, _, u, d = self:CountRunes(sim, checkBP)
        if (u + d) <= 1 then
            return true
        end
    end

    return false
end

-- Spend a single rune slot matching wantedType (1=B, 2=U, 3=F), falling back to Death (4)
-- Applies 3.3.5a 2.5s rune grace period and Death Rune conversions
local function ConsumeOneRune(sim, wantedType, allowDeath, convertToDeath)
    local runes = sim.runes
    local bestIdx = nil
    local bestReadyAt = 999999

    -- Pass 1: native rune matching wantedType (pick longest-ready rune first)
    for i = 1, 6 do
        local r = runes[i]
        if r.rType == wantedType and r.readyAt <= sim.time + 0.05 then
            if r.readyAt < bestReadyAt then
                bestReadyAt = r.readyAt
                bestIdx = i
            end
        end
    end

    -- Pass 2: Death rune fallback
    if not bestIdx and allowDeath then
        for i = 1, 6 do
            local r = runes[i]
            if r.rType == 4 and r.readyAt <= sim.time + 0.05 then
                if r.readyAt < bestReadyAt then
                    bestReadyAt = r.readyAt
                    bestIdx = i
                end
            end
        end
    end

    if not bestIdx then
        return false
    end

    local r = runes[bestIdx]
    local idle = sim.time - r.readyAt
    local grace = 0
    if idle > 0 and idle <= RUNE_GRACE_MAX then
        grace = idle
    end

    r.readyAt = sim.time + (RUNE_BASE_CD - grace)

    if convertToDeath then
        r.rType = 4
    else
        -- Spent Death runes revert to their native baseType
        r.rType = r.baseType
    end

    return true
end

function Rotation:SpendRunes(sim, reqB, reqF, reqU, convertBloodToDeath, convertFUToDeath, nativeOnly)
    local allowDeath = not nativeOnly
    for _ = 1, (reqB or 0) do
        ConsumeOneRune(sim, 1, allowDeath, convertBloodToDeath and true or false)
    end
    for _ = 1, (reqF or 0) do
        ConsumeOneRune(sim, 3, allowDeath, convertFUToDeath and true or false)
    end
    for _ = 1, (reqU or 0) do
        ConsumeOneRune(sim, 2, allowDeath, convertFUToDeath and true or false)
    end
end

-- === RUNIC POWER & DISEASE HELPERS ===

function Rotation:CanSpendRP(sim, cost, ignoreReserve)
    if not cost or cost <= 0 then return true end
    if ignoreReserve then
        return (sim.rp >= cost)
    end
    return (sim.rp - cost) >= (sim.rpReserve or 0)
end

function Rotation:IsNearRPCap(sim, margin)
    margin = margin or 15
    return (sim.rp >= (sim.rpMax - margin))
end

-- TTD gate for applying/refreshing diseases (never skips in PvP or Tanking)
function Rotation:ShouldApplyDiseases(sim)
    if sim.mode == "PVP" or sim.mode == "TANK" then
        return true
    end
    if sim.targetTTD == nil then
        return true
    end
    local minTTD = (ns.db and ns.db.diseaseMinTTD) or 9
    return ((sim.targetTTD - sim.time) >= minTTD)
end

-- Shared disease maintenance resolver across specs (pre-expiry 5.0s lead time by default)
-- opts: { useChains, allowHowlingBlastFF, forceFF }
function Rotation:PickDiseaseAction(sim, opts)
    opts = opts or {}
    local tal = self.talents
    local refreshCut = (ns.db and ns.db.diseaseRefresh) or 5.0
    local shouldApply = opts.forceFF or self:ShouldApplyDiseases(sim)
    if not shouldApply then
        return nil
    end

    local hasFF = (sim.ffRem > 0.1)
    local hasBP = (sim.bpRem > 0.1)

    -- 1. Glyph of Disease refresh via single Pestilence when both diseases are active
    if tal.hasGlyphDisease and hasFF and hasBP then
        local minDis = min(sim.ffRem, sim.bpRem)
        if minDis > refreshCut then
            return nil
        end
        if self:CanPayRunes(sim, 1, 0, 0) then
            local flash = (minDis <= 2.5) and "URGENT" or "READY"
            return RS.PESTILENCE, flash, "pest_refresh"
        end
        -- If a Blood/Death rune will be ready before diseases drop, wait for Pestilence;
        -- otherwise fall through to manual Icy Touch / Plague Strike rescue
        local checkAt = sim.time + max(0, minDis - 0.75)
        local b, _, _, d = self:CountRunes(sim, checkAt)
        if (b + d) >= 1 then
            return nil
        end
    end

    -- 2. Missing or expiring Frost Fever (<= refreshCut, default 5.0s lead time)
    if sim.ffRem <= refreshCut then
        if opts.allowHowlingBlastFF and tal.hasGlyphHowlingBlast and tal.hasHowlingBlast and sim.rimeRem > 0.1 and sim.hbCD <= 0.1 then
            return RS.HOWLING_BLAST, "PROC", "ff_rime_hb"
        end
        if self:CanPayRunes(sim, 0, 1, 0) then
            local flash = (sim.ffRem <= 2.5 or (not hasFF and sim.mode == "TANK")) and "URGENT" or "READY"
            if opts.useChains then
                return RS.CHAINS_OF_ICE, flash, hasFF and "ff_chains_refresh" or "ff_chains"
            end
            return RS.ICY_TOUCH, flash, hasFF and "ff_refresh" or "ff_missing"
        end
    end

    -- 3. Missing or expiring Blood Plague (<= refreshCut, default 5.0s lead time)
    if sim.bpRem <= refreshCut and self:CanPayRunes(sim, 0, 0, 1) then
        local flash = (sim.bpRem <= 2.5) and "URGENT" or "READY"
        return RS.PLAGUE_STRIKE, flash, hasBP and "bp_refresh" or "bp_missing"
    end

    return nil
end

-- === SIMULATION TIMELINE ADVANCEMENT ===

function Rotation:AdvanceSim(sim, dt)
    if not dt or dt <= 0 then return end
    sim.time = sim.time + dt

    local function dec(v)
        v = (v or 0) - dt
        return (v > 0) and v or 0
    end

    sim.ffRem           = dec(sim.ffRem)
    sim.bpRem           = dec(sim.bpRem)
    sim.desolationRem   = dec(sim.desolationRem)
    sim.kmRem           = dec(sim.kmRem)
    sim.rimeRem         = dec(sim.rimeRem)
    sim.bladeBarrierRem = dec(sim.bladeBarrierRem)
    sim.boneShieldRem   = dec(sim.boneShieldRem)
    sim.ghoulFrenzyRem  = dec(sim.ghoulFrenzyRem)
    sim.howRem          = dec(sim.howRem)
    sim.lichborneRem    = dec(sim.lichborneRem)

    sim.dndCD           = dec(sim.dndCD)
    sim.hbCD            = dec(sim.hbCD)
    sim.howCD           = dec(sim.howCD)
    sim.boneShieldCD    = dec(sim.boneShieldCD)
    sim.ghoulFrenzyCD   = dec(sim.ghoulFrenzyCD)
    sim.raiseDeadCD     = dec(sim.raiseDeadCD)
    sim.amsCD           = dec(sim.amsCD)

    if sim.boneShieldRem <= 0 then sim.boneShieldStacks = 0 end
end

function Rotation:ApplySpellOutcome(sim, spell)
    if not spell then return end
    local tal = self.talents

    -- Off-GCD abilities (Rune Strike) update RP without consuming a GCD
    if spell == RS.RUNE_STRIKE then
        sim.rp = max(0, sim.rp - 20)
        sim.runeStrikeUsable = false
        sim.runeStrikeQueued = true
        return
    end

    local rpGain = spell.rpGain or 0
    local rpCost = spell.rpCost or 0

    if spell == RS.FROST_STRIKE then
        rpCost = tal.frostStrikeCost
    elseif spell == RS.HOWLING_BLAST and sim.rimeRem > 0.1 then
        -- Free Freezing Fog proc consumes no runes
        rpGain = 0
    end

    -- Talented RP bonuses
    if spell == RS.ICY_TOUCH or spell == RS.CHAINS_OF_ICE or spell == RS.OBLITERATE or (spell == RS.HOWLING_BLAST and sim.rimeRem <= 0.1) then
        rpGain = rpGain + tal.cotgBonus
    elseif spell == RS.PLAGUE_STRIKE or spell == RS.SCOURGE_STRIKE or spell == RS.DEATH_STRIKE then
        rpGain = rpGain + tal.dirgeBonus
    end

    -- Spend runes with spec-specific Death Rune conversions
    if spell == RS.BLOOD_STRIKE then
        self:SpendRunes(sim, 1, 0, 0, (tal.hasBotN or tal.hasReaping), false, true)
    elseif spell == RS.PESTILENCE then
        self:SpendRunes(sim, 1, 0, 0, (tal.hasBotN or tal.hasReaping), false, false)
    elseif spell == RS.HEART_STRIKE then
        self:SpendRunes(sim, 1, 0, 0, false, false, false)
    elseif spell == RS.BLOOD_BOIL then
        self:SpendRunes(sim, 1, 0, 0, false, false, false)
    elseif spell == RS.DEATH_STRIKE then
        self:SpendRunes(sim, 0, 1, 1, false, tal.hasDRM, (sim.spec == "BLOOD" and sim.mode == "PVE"))
    elseif spell == RS.OBLITERATE then
        self:SpendRunes(sim, 0, 1, 1, false, tal.hasDRM, false)
    elseif spell == RS.SCOURGE_STRIKE then
        self:SpendRunes(sim, 0, 1, 1, false, false, false)
    elseif spell == RS.HOWLING_BLAST then
        if sim.rimeRem <= 0.1 then
            self:SpendRunes(sim, 0, 1, 1, false, false, false)
        end
    elseif spell == RS.DEATH_AND_DECAY then
        self:SpendRunes(sim, 1, 1, 1, false, false, false)
    elseif spell == RS.ICY_TOUCH or spell == RS.CHAINS_OF_ICE then
        self:SpendRunes(sim, 0, 1, 0, false, false, false)
    elseif spell == RS.PLAGUE_STRIKE or spell == RS.BONE_SHIELD or spell == RS.GHOUL_FRENZY then
        self:SpendRunes(sim, 0, 0, 1, false, false, false)
    end

    -- Blade Barrier refresh check: triggers whenever both Blood-base slots (1 & 2) are recharging
    if tal.hasBladeBarrier then
        local r1, r2 = sim.runes[1], sim.runes[2]
        if r1.readyAt > sim.time + 0.05 and r2.readyAt > sim.time + 0.05 then
            sim.bladeBarrierRem = 10.0
        end
    end

    -- Update Runic Power
    if rpCost > 0 then
        sim.rp = max(0, sim.rp - rpCost)
    end
    if rpGain > 0 then
        sim.rp = min(sim.rpMax, sim.rp + rpGain)
    end

    -- Apply spell-specific buff/debuff/CD effects
    local disDur = tal.diseaseDuration

    if spell == RS.RAISE_DEAD then
        sim.needsPet = false
        sim.hasLivingPet = true
        sim.raiseDeadCD = 30

    elseif spell == RS.ICY_TOUCH or spell == RS.CHAINS_OF_ICE then
        sim.ffRem = disDur
        if sim.kmRem > 0.1 then sim.kmRem = 0 end

    elseif spell == RS.PLAGUE_STRIKE then
        sim.bpRem = disDur

    elseif spell == RS.PESTILENCE then
        if tal.hasGlyphDisease then
            if sim.ffRem > 0.1 then sim.ffRem = disDur end
            if sim.bpRem > 0.1 then sim.bpRem = disDur end
        end
        sim.pestSpreadDone = true

    elseif spell == RS.BLOOD_STRIKE then
        if tal.hasDesolation then
            sim.desolationRem = 20
        end

    elseif spell == RS.SCOURGE_STRIKE then
        if tal.hasGlyphScourgeStrike then
            if sim.ffRem > 0.1 then sim.ffRem = min(disDur + 9, sim.ffRem + 3) end
            if sim.bpRem > 0.1 then sim.bpRem = min(disDur + 9, sim.bpRem + 3) end
        end

    elseif spell == RS.OBLITERATE then
        if not tal.annihilationMax then
            sim.ffRem = 0
            sim.bpRem = 0
        end

    elseif spell == RS.HOWLING_BLAST then
        if sim.rimeRem > 0.1 then
            sim.rimeRem = 0
        else
            sim.hbCD = 8
        end
        if tal.hasGlyphHowlingBlast then
            sim.ffRem = disDur
        end
        if sim.kmRem > 0.1 then sim.kmRem = 0 end

    elseif spell == RS.FROST_STRIKE then
        if sim.kmRem > 0.1 then sim.kmRem = 0 end

    elseif spell == RS.DEATH_AND_DECAY then
        sim.dndCD = tal.dndCD

    elseif spell == RS.HORN_OF_WINTER then
        sim.howCD = 20
        sim.howRem = 120

    elseif spell == RS.BONE_SHIELD then
        sim.boneShieldCD = 60
        sim.boneShieldRem = 300
        sim.boneShieldStacks = 3

    elseif spell == RS.GHOUL_FRENZY then
        sim.ghoulFrenzyCD = 10
        sim.ghoulFrenzyRem = 30
    end

    -- Advance simulated clock by 1 Presence-aware GCD
    self:AdvanceSim(sim, sim.gcd)
end

-- === BUILD LIVE SIMULATION SNAPSHOT ===

function Rotation:BuildSimState(mode, spec)
    local st = ns.state
    local S = ns.Spells
    local now = st.now

    local function myDebuffRem(meta)
        local d = st.myDebuffs[meta.name] or st.myDebuffs[meta.id]
        return d and d.remaining or 0
    end

    local function myBuff(meta)
        return st.playerBuffs[meta.name] or st.playerBuffs[meta.id]
    end

    local function cdRem(meta)
        local rem, _, dur = ns.Trackers:GetSpellCD(meta.name)
        return (dur and dur > 1.6) and rem or 0
    end

    local desoB = myBuff(S.DESOLATION)
    local kmB   = myBuff(S.KILLING_MACHINE)
    local rimeB = myBuff(S.FREEZING_FOG)
    local bbB   = myBuff(S.BLADE_BARRIER)
    local bsB   = myBuff(S.BONE_SHIELD)
    local lbB   = myBuff(S.LICHBORNE)
    local howB  = ns.Trackers:GetHornOrTotemBuff()
    local gfB   = st.petBuffs[S.GHOUL_FRENZY.name] or st.petBuffs[63560]

    -- Copy 6 live runes into simulation table with accurate idle-time tracking for 2.5s grace
    local simRunes = {}
    for slot = 1, 6 do
        local sr = st.runes[slot]
        local baseType = (slot <= 2 and 1) or (slot <= 4 and 2) or 3
        local readyAt = 0
        if sr.ready then
            local recorded = self.runeReadyAt[slot] or 0
            if recorded > 0 then
                readyAt = recorded - now -- negative = how long it has sat ready
            else
                readyAt = -10.0 -- long idle -> no grace bonus on pull
            end
        else
            readyAt = sr.remaining
        end
        simRunes[slot] = {
            slot = slot,
            baseType = baseType,
            rType = sr.rType,
            readyAt = readyAt,
        }
    end

    local sim = {
        time = 0,
        gcd = self:GetGCD(),
        mode = mode,
        spec = spec,
        presence = ns.presence or "BLOOD",
        inCombat = st.inCombat,
        aoeMode = st.aoeMode,
        aoeTargetCount = self.aoeTargetCount or 0,
        playerHPPct = st.playerHPPct,
        targetHP = st.targetHP,
        targetTTD = st.targetTTD,
        isBoss = st.isBoss,
        inMeleeRange = st.inMeleeRange,

        rp = st.rp,
        rpMax = st.rpMax,
        rpReserve = st.activeRPReserve or 0,

        hasLivingPet = st.hasLivingPet,
        needsPet = st.needsPet,
        raiseDeadCD = st.raiseDeadCD or 0,

        runeStrikeUsable = st.runeStrikeUsable,
        runeStrikeQueued = st.runeStrikeQueued,
        pestSpreadDone = ((now - (self.lastPestilenceTime or 0)) < 10.0),

        ffRem = myDebuffRem(S.FROST_FEVER),
        bpRem = myDebuffRem(S.BLOOD_PLAGUE),

        desolationRem = desoB and desoB.remaining or 0,
        kmRem = kmB and kmB.remaining or 0,
        rimeRem = rimeB and rimeB.remaining or 0,
        bladeBarrierRem = bbB and bbB.remaining or 0,
        boneShieldRem = bsB and bsB.remaining or 0,
        boneShieldStacks = bsB and bsB.count or 0,
        ghoulFrenzyRem = gfB and gfB.remaining or 0,
        howRem = howB and (howB.hasTimer and howB.remaining or 120) or 0,
        lichborneRem = lbB and lbB.remaining or 0,

        dndCD = cdRem(RS.DEATH_AND_DECAY),
        hbCD = cdRem(RS.HOWLING_BLAST),
        howCD = cdRem(RS.HORN_OF_WINTER),
        boneShieldCD = cdRem(RS.BONE_SHIELD),
        ghoulFrenzyCD = cdRem(RS.GHOUL_FRENZY),
        amsCD = cdRem(S.AMS),

        runes = simRunes,
    }

    -- Advance past any active GCD so Slot 1 shows the exact next button to press
    if st.gcdRemaining and st.gcdRemaining > 0.05 then
        self:AdvanceSim(sim, st.gcdRemaining)
    end

    return sim
end

function Rotation:ResolveEngine(mode, spec)
    local modeTable = self.engines[mode]
    if modeTable then
        if modeTable[spec] then return modeTable[spec] end
        if modeTable.DEFAULT then return modeTable.DEFAULT end
    end
    -- Graceful fallback to PvE spec engine if Tank/PvP module is not yet loaded
    local pveTable = self.engines.PVE
    return pveTable and (pveTable[spec] or pveTable.UNHOLY) or nil
end

function Rotation:ResolvePrimaryFlash(suggestedFlash, waitTime)
    local st = ns.state
    if suggestedFlash == "NONE" then
        return nil
    end
    if not st.inCombat and not st.hasHostileTarget then
        return nil
    end
    -- Don't flash urgently if the suggested rune won't be ready for > 0.6s
    if waitTime and waitTime > 0.60 and suggestedFlash ~= "URGENT" then
        return nil
    end
    if suggestedFlash == "URGENT" or suggestedFlash == "PROC" or suggestedFlash == "DEFENSE" then
        return suggestedFlash
    end
    if st.inCombat then
        return suggestedFlash or "READY"
    end
    return suggestedFlash
end

function Rotation:Update()
    if ns.testMode or not ns.UI or not ns.UI.frame or not ns.UI.frame:IsShown() then
        return
    end

    local st = ns.state
    local mode = ns.mode or "PVE"
    local spec = ns.spec or "UNHOLY"

    self:IsAoEModeActive(st.now)

    local needReadyGhoul = st.needsPet and (st.raiseDeadCD <= 0.1)

    -- Out of combat with no hostile target: keep queue clean (still surface ready Raise Dead if ghoul missing)
    if not st.hasHostileTarget and not (st.inCombat and needReadyGhoul) then
        for i = 1, 3 do
            ns.UI:SetPrioritySlot(i, nil)
            self.lastQueue[i] = nil
        end
        return
    end

    local engine = self:ResolveEngine(mode, spec)
    if not engine or not engine.PickNext then
        return
    end

    local sim = self:BuildSimState(mode, spec)

    for slot = 1, 3 do
        local spell, flashHint, reason
        local waitTime = 0

        -- Top-priority override: Raise Dead ONLY when Master of Ghouls is talented, pet is dead, AND Raise Dead is READY
        -- (When Raise Dead is on cooldown, bottom alert banner tracks the CD while rotation continues unimpeded)
        if sim.needsPet and sim.raiseDeadCD <= 0.1 then
            spell, flashHint, reason = RS.RAISE_DEAD, "URGENT", "raise_dead"
        elseif not st.hasHostileTarget then
            spell = nil
        else
            spell, flashHint, reason = engine:PickNext(sim, slot)

            -- Dead-GCD lookahead: step forward to next rune, HoW CD, or imminent disease refresh window (up to 5.5s)
            if not spell then
                local startT = sim.time
                local refreshCut = (ns.db and ns.db.diseaseRefresh) or 5.0
                for _ = 1, 3 do
                    local jumpTo = self:GetNextRuneReadyTime(sim)
                    if sim.howCD > 0.05 then
                        local howReadyAt = sim.time + sim.howCD
                        if not jumpTo or howReadyAt < jumpTo then
                            jumpTo = howReadyAt
                        end
                    end
                    -- If holding runes for a disease refresh, also consider the exact refresh trigger timestamp
                    if sim.ffRem > refreshCut then
                        local ffTrig = sim.time + (sim.ffRem - refreshCut)
                        if not jumpTo or ffTrig < jumpTo then
                            jumpTo = ffTrig
                        end
                    end
                    if sim.bpRem > refreshCut then
                        local bpTrig = sim.time + (sim.bpRem - refreshCut)
                        if not jumpTo or bpTrig < jumpTo then
                            jumpTo = bpTrig
                        end
                    end
                    if not jumpTo or (jumpTo - startT) > 5.5 then
                        break
                    end
                    local step = (jumpTo - sim.time) + 0.02
                    if step > 0 then
                        self:AdvanceSim(sim, step)
                        waitTime = sim.time - startT
                    end
                    spell, flashHint, reason = engine:PickNext(sim, slot)
                    if spell then break end
                end
            end
        end

        if spell then
            local cdRem, cdStart, cdDur = ns.Trackers:GetSpellCD(spell.name)
            local outOfRange = self:IsSpellOutOfRange(spell)
            local readyIn = 0
            if slot == 1 then
                if spell.offGCD then
                    readyIn = 0
                else
                    readyIn = sim.time
                    if cdDur and cdDur > 1.6 and cdRem and cdRem > readyIn then
                        readyIn = cdRem
                    end
                end
            end

            local flashMode = nil
            if slot == 1 then
                flashMode = self:ResolvePrimaryFlash(flashHint, readyIn)
            elseif slot == 2 and (flashHint == "URGENT" or flashHint == "PROC") then
                flashMode = flashHint
            end
            ns.UI:SetPrioritySlot(slot, spell.icon, flashMode, cdStart, cdDur, spell.tag, outOfRange, readyIn)
            self.lastQueue[slot] = { tag = spell.tag, name = spell.name, reason = reason or "rotation" }
            self:ApplySpellOutcome(sim, spell)
        else
            ns.UI:SetPrioritySlot(slot, nil)
            self.lastQueue[slot] = nil
        end
    end
end

-- Event listener for talents, rune grace timestamps, CLEU AoE counting, and Pestilence tracking
local rFrame = CreateFrame("Frame", "CLC_DK2_RotationEvents")
rFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
rFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
rFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
rFrame:RegisterEvent("SPELLS_CHANGED")
rFrame:RegisterEvent("GLYPH_ADDED")
rFrame:RegisterEvent("GLYPH_REMOVED")
rFrame:RegisterEvent("GLYPH_UPDATED")
rFrame:RegisterEvent("RUNE_POWER_UPDATE")
rFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
rFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
rFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
rFrame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")

rFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_ENTERING_WORLD"
        or event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "SPELLS_CHANGED"
        or event == "GLYPH_ADDED"
        or event == "GLYPH_REMOVED"
        or event == "GLYPH_UPDATED" then
        Rotation:CheckTalents()

    elseif event == "RUNE_POWER_UPDATE" then
        local runeSlot, usable = ...
        if runeSlot and runeSlot >= 1 and runeSlot <= 6 then
            if usable then
                Rotation.runeReadyAt[runeSlot] = GetTime()
            else
                Rotation.runeReadyAt[runeSlot] = 0
            end
        end

    elseif event == "PLAYER_REGEN_ENABLED" then
        for g in pairs(Rotation.aoeTargets) do
            Rotation.aoeTargets[g] = nil
        end
        Rotation.aoeTargetCount = 0
        Rotation.aoeDetectedUntil = 0
        Rotation.lastPestilenceTime = 0
        ns.state.aoeMode = false

    elseif event == "PLAYER_TARGET_CHANGED" then
        if not ns.testMode and ns.Trackers then
            ns.Trackers:RefreshState()
            Rotation:Update()
        end

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, spellName = ...
        if unit == "player" then
            if spellName == RS.PESTILENCE.name then
                Rotation.lastPestilenceTime = GetTime()
            end
            if not ns.testMode and ns.Trackers then
                ns.Trackers:RefreshState()
                Rotation:Update()
            end
        end

    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if not InCombatLockdown() or ns.mode == "PVP" then return end
        local _, subEvent, srcGUID, _, _, dstGUID, _, _, spellId, spellName = ...
        if not dstGUID then return end

        if subEvent == "UNIT_DIED" then
            Rotation.aoeTargets[dstGUID] = nil
            return
        end

        if srcGUID ~= UnitGUID("player") then return end

        if subEvent == "SPELL_DAMAGE"
            or subEvent == "SPELL_MISSED"
            or subEvent == "SPELL_AURA_APPLIED"
            or subEvent == "SPELL_AURA_REFRESH" then
            if (spellId and AOE_CLEU_SPELLS[spellId]) or (spellName and AOE_CLEU_NAMES[spellName]) then
                Rotation.aoeTargets[dstGUID] = GetTime()
            end
        end
    end
end)
