local addonName, ns = ...
if not ns.isDK then return end

local Trackers = {}
ns.Trackers = Trackers

local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local GetSpellCooldown = GetSpellCooldown
local IsUsableSpell = IsUsableSpell
local IsCurrentSpell = IsCurrentSpell
local IsSpellInRange = IsSpellInRange
local GetNumTalents = GetNumTalents
local GetTalentInfo = GetTalentInfo
local GetRuneType = GetRuneType
local GetRuneCooldown = GetRuneCooldown
local UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff
local UnitExists = UnitExists
local UnitIsDead = UnitIsDead
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitIsPlayer = UnitIsPlayer
local UnitCanAttack = UnitCanAttack
local UnitGUID = UnitGUID
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitPower = UnitPower
local UnitPowerMax = UnitPowerMax
local UnitCastingInfo = UnitCastingInfo
local UnitChannelInfo = UnitChannelInfo
local IsMounted = IsMounted
local UnitOnTaxi = UnitOnTaxi
local UnitHasVehicleUI = UnitHasVehicleUI
local UnitInVehicle = UnitInVehicle
local GetPetActionInfo = GetPetActionInfo
local GetPetActionCooldown = GetPetActionCooldown
local GetInventoryItemCooldown = GetInventoryItemCooldown
local GetInventoryItemTexture = GetInventoryItemTexture
local GetInventoryItemLink = GetInventoryItemLink
local GetItemCount = GetItemCount
local GetItemCooldown = GetItemCooldown
local GetNumSkillLines = GetNumSkillLines
local GetSkillLineInfo = GetSkillLineInfo
local InCombatLockdown = InCombatLockdown
local tonumber = tonumber
local pairs = pairs
local ipairs = ipairs
local strlower = string.lower
local strfind = string.find
local strmatch = string.match

local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Localized 3.3.5a Death Knight spell names & icons cached once via GetSpellInfo
local function SpellMeta(spellID, fallbackName)
    local name, _, icon = GetSpellInfo(spellID)
    return {
        id = spellID,
        name = (name and name ~= "") and name or (fallbackName or ""),
        icon = icon or QUESTION_ICON,
    }
end

local S = {
    -- Core Diseases & Target Debuffs
    FROST_FEVER         = SpellMeta(55095, "Frost Fever"),
    BLOOD_PLAGUE        = SpellMeta(55078, "Blood Plague"),
    EBON_PLAGUE         = SpellMeta(51735, "Ebon Plague"),
    CRYPT_FEVER         = SpellMeta(50510, "Crypt Fever"),
    CHAINS_OF_ICE       = SpellMeta(45524, "Chains of Ice"),
    UNHOLY_BLIGHT       = SpellMeta(50536, "Unholy Blight"),
    DESECRATION         = SpellMeta(55741, "Desecration"),
    RAZORICE            = SpellMeta(51714, "Frost Vulnerability"),
    MARK_OF_BLOOD       = SpellMeta(49005, "Mark of Blood"),

    -- Rotational Strikes & Rune Abilities
    ICY_TOUCH           = SpellMeta(45477, "Icy Touch"),
    PLAGUE_STRIKE       = SpellMeta(45462, "Plague Strike"),
    PESTILENCE          = SpellMeta(50842, "Pestilence"),
    BLOOD_STRIKE        = SpellMeta(45902, "Blood Strike"),
    HEART_STRIKE        = SpellMeta(55050, "Heart Strike"),
    BLOOD_BOIL          = SpellMeta(48721, "Blood Boil"),
    SCOURGE_STRIKE      = SpellMeta(55090, "Scourge Strike"),
    OBLITERATE          = SpellMeta(49020, "Obliterate"),
    DEATH_STRIKE        = SpellMeta(49998, "Death Strike"),
    DEATH_COIL          = SpellMeta(47541, "Death Coil"),
    FROST_STRIKE        = SpellMeta(49143, "Frost Strike"),
    HOWLING_BLAST       = SpellMeta(49184, "Howling Blast"),
    DEATH_AND_DECAY     = SpellMeta(43265, "Death and Decay"),
    CORPSE_EXPLOSION    = SpellMeta(49158, "Corpse Explosion"),

    -- Self Buffs, Runeforges, Presences & Procs
    DESOLATION          = SpellMeta(66803, "Desolation"),
    KILLING_MACHINE     = SpellMeta(51124, "Killing Machine"),
    FREEZING_FOG        = SpellMeta(59052, "Freezing Fog"),      -- Rime proc buff
    RIME                = SpellMeta(59057, "Rime"),
    UNHOLY_STRENGTH     = SpellMeta(53365, "Unholy Strength"),   -- Rune of the Fallen Crusader
    CINDERGLACIER       = SpellMeta(53386, "Cinderglacier"),     -- Rune of Cinderglacier
    SCENT_OF_BLOOD      = SpellMeta(50422, "Scent of Blood"),
    ABOMINATIONS_MIGHT  = SpellMeta(53138, "Abomination's Might"),
    IMPROVED_ICY_TALONS = SpellMeta(55610, "Improved Icy Talons"),
    ICY_TALONS          = SpellMeta(50887, "Icy Talons"),
    T10_ADVANTAGE       = SpellMeta(70657, "Advantage"),         -- T10 DPS 4pc
    T10_BLOOD_ARMOR     = SpellMeta(70654, "Blood Armor"),       -- T10 Tank 4pc
    BLADE_BARRIER       = SpellMeta(64859, "Blade Barrier"),
    BONE_SHIELD         = SpellMeta(49222, "Bone Shield"),
    HORN_OF_WINTER      = SpellMeta(57330, "Horn of Winter"),
    STRENGTH_OF_EARTH   = SpellMeta(58643, "Strength of Earth"), -- Shaman totem equivalent
    GHOUL_FRENZY        = SpellMeta(63560, "Ghoul Frenzy"),
    PATH_OF_FROST       = SpellMeta(3714,  "Path of Frost"),
    BLOOD_PRESENCE      = SpellMeta(48266, "Blood Presence"),
    FROST_PRESENCE      = SpellMeta(48263, "Frost Presence"),
    UNHOLY_PRESENCE     = SpellMeta(48265, "Unholy Presence"),

    -- Interrupts, Control, Pet & Tank Utility
    MIND_FREEZE         = SpellMeta(47528, "Mind Freeze"),
    STRANGULATE         = SpellMeta(47476, "Strangulate"),
    DEATH_GRIP          = SpellMeta(49576, "Death Grip"),
    DARK_COMMAND        = SpellMeta(56222, "Dark Command"),
    RUNE_STRIKE         = SpellMeta(56815, "Rune Strike"),
    GNAW                = SpellMeta(47481, "Gnaw"),
    GHOUL_LEAP          = SpellMeta(47482, "Leap"),
    GHOUL_HUDDLE        = SpellMeta(47484, "Huddle"),
    HUNGERING_COLD      = SpellMeta(49203, "Hungering Cold"),
    RAISE_ALLY          = SpellMeta(61999, "Raise Ally"),
    DEATH_GATE          = SpellMeta(50977, "Death Gate"),

    -- Major Cooldowns & Defensives
    GARGOYLE            = SpellMeta(49206, "Summon Gargoyle"),
    UNBREAKABLE_ARMOR   = SpellMeta(51271, "Unbreakable Armor"),
    BLOOD_TAP           = SpellMeta(45529, "Blood Tap"),
    HYSTERIA            = SpellMeta(49016, "Hysteria"),
    DANCING_RUNE_WEAPON = SpellMeta(49028, "Dancing Rune Weapon"),
    ERW                 = SpellMeta(47568, "Empower Rune Weapon"),
    ARMY_OF_THE_DEAD    = SpellMeta(42650, "Army of the Dead"),
    RAISE_DEAD          = SpellMeta(46584, "Raise Dead"),
    AMS                 = SpellMeta(48707, "Anti-Magic Shell"),
    IBF                 = SpellMeta(48792, "Icebound Fortitude"),
    VAMPIRIC_BLOOD      = SpellMeta(55233, "Vampiric Blood"),
    RUNE_TAP            = SpellMeta(48982, "Rune Tap"),
    DEATH_PACT          = SpellMeta(48743, "Death Pact"),
    LICHBORNE           = SpellMeta(49039, "Lichborne"),
    AMZ                 = SpellMeta(51052, "Anti-Magic Zone"),

    -- Raid Haste Buffs (for TTD & Gargoyle Snapshot glow)
    HEROISM             = SpellMeta(32182, "Heroism"),
    BLOODLUST           = SpellMeta(2825,  "Bloodlust"),

    -- Engineering Gloves & Combat Potions
    HYPERSPEED          = SpellMeta(54758, "Hyperspeed Acceleration"),
    SPEED_BUFF          = SpellMeta(53908, "Speed"),
    INDESTRUCTIBLE_BUFF = SpellMeta(53762, "Indestructible"),

    -- Death Knight Racials (3.3.5a)
    BLOOD_FURY          = SpellMeta(20572, "Blood Fury"),
    BERSERKING          = SpellMeta(26297, "Berserking"),
    ARCANE_TORRENT      = SpellMeta(50613, "Arcane Torrent"), -- Runic Power version
    EMFH                = SpellMeta(59752, "Every Man for Himself"),
    WOTF                = SpellMeta(7744,  "Will of the Forsaken"),
    WAR_STOMP           = SpellMeta(20549, "War Stomp"),
    STONEFORM           = SpellMeta(20594, "Stoneform"),
    GIFT_OF_THE_NAARU   = SpellMeta(28880, "Gift of the Naaru"),
    PVP_TRINKET_ICON    = SpellMeta(42292, "PvP Trinket"),
}
ns.Spells = S

-- Data-driven table for standard DK spellbook abilities, procs, pet CDs, and utility.
-- Modes:
--   "USABLE_CD"   : Shows CD if >1.6s, otherwise lit when IsUsableSpell (runes/RP ready)
--   "CD"          : Shows CD if >1.6s, otherwise lit (ready)
--   "BUFF"        : Tracks player buff (active timer + stacks; optional flash = "PROC")
--   "DEBUFF_MINE" : Tracks player's debuff on current target
--   "DEBUFF_ANY"  : Tracks any player's debuff on current target
--   "PET_CD"      : Tracks pet action bar spell cooldown (requires living pet)
local SPELL_TRACKERS = {
    -- Rotational Strikes & Rune Abilities
    BLOOD_BOIL       = { meta = S.BLOOD_BOIL,       mode = "USABLE_CD" },
    BLOOD_STRIKE     = { meta = S.BLOOD_STRIKE,     mode = "USABLE_CD" },
    CORPSE_EXPLOSION = { meta = S.CORPSE_EXPLOSION, mode = "CD",        talent = true },
    DEATH_COIL       = { meta = S.DEATH_COIL,       mode = "USABLE_CD" },
    DEATH_STRIKE     = { meta = S.DEATH_STRIKE,     mode = "USABLE_CD" },
    FROST_STRIKE     = { meta = S.FROST_STRIKE,     mode = "USABLE_CD", talent = true },
    HEART_STRIKE     = { meta = S.HEART_STRIKE,     mode = "USABLE_CD", talent = true },
    ICY_TOUCH        = { meta = S.ICY_TOUCH,        mode = "USABLE_CD" },
    OBLITERATE       = { meta = S.OBLITERATE,       mode = "USABLE_CD" },
    PESTILENCE       = { meta = S.PESTILENCE,       mode = "USABLE_CD" },
    PLAGUE_STRIKE    = { meta = S.PLAGUE_STRIKE,    mode = "USABLE_CD" },
    SCOURGE_STRIKE   = { meta = S.SCOURGE_STRIKE,   mode = "USABLE_CD", talent = true },

    -- Utility & Raid Cooldowns
    DEATH_GATE       = { meta = S.DEATH_GATE,       mode = "CD" },
    PATH_OF_FROST    = { meta = S.PATH_OF_FROST,    mode = "BUFF" },
    RAISE_ALLY       = { meta = S.RAISE_ALLY,       mode = "CD" },
    RAISE_DEAD_CD    = { meta = S.RAISE_DEAD,       mode = "CD" },
    BLOOD_PRESENCE   = { meta = S.BLOOD_PRESENCE,   mode = "BUFF" },
    FROST_PRESENCE   = { meta = S.FROST_PRESENCE,   mode = "BUFF" },
    UNHOLY_PRESENCE  = { meta = S.UNHOLY_PRESENCE,  mode = "BUFF" },

    -- Ghoul Pet Abilities
    GHOUL_LEAP       = { meta = S.GHOUL_LEAP,       mode = "PET_CD" },
    GHOUL_HUDDLE     = { meta = S.GHOUL_HUDDLE,     mode = "PET_CD" },

    -- Additional Debuffs
    DESECRATION      = { meta = S.DESECRATION,      mode = "DEBUFF_ANY" },
    RAZORICE         = { meta = S.RAZORICE,         mode = "DEBUFF_MINE" },
    UNHOLY_BLIGHT    = { meta = S.UNHOLY_BLIGHT,    mode = "DEBUFF_MINE" },

    -- Runeforge, Talent & Tier Set Procs
    ABOMINATIONS_MIGHT  = { meta = S.ABOMINATIONS_MIGHT,  mode = "BUFF" },
    CINDERGLACIER       = { meta = S.CINDERGLACIER,       mode = "BUFF", flash = "PROC" },
    ICY_TALONS          = { meta = S.ICY_TALONS,          mode = "BUFF" },
    IMPROVED_ICY_TALONS = { meta = S.IMPROVED_ICY_TALONS, mode = "BUFF" },
    SCENT_OF_BLOOD      = { meta = S.SCENT_OF_BLOOD,      mode = "BUFF", flash = "PROC" },
    T10_ADVANTAGE       = { meta = S.T10_ADVANTAGE,       mode = "BUFF", flash = "PROC" },
    T10_BLOOD_ARMOR     = { meta = S.T10_BLOOD_ARMOR,     mode = "BUFF", flash = "DEFENSE" },
}

-- Localized talent names for passive talent detection
local TALENT_MASTER_OF_GHOULS = GetSpellInfo(52143) or "Master of Ghouls"
local TALENT_ENDLESS_WINTER   = GetSpellInfo(49137) or "Endless Winter"
local TALENT_BLADE_BARRIER    = GetSpellInfo(49182) or "Blade Barrier"
local TALENT_DESOLATION       = GetSpellInfo(66799) or "Desolation"

-- Localized Engineering profession name (4036 = Apprentice Engineering)
local ENG_SKILL_NAME = GetSpellInfo(4036) or "Engineering"
local ENG_GRAND_MASTER_NAME = GetSpellInfo(51306) or ""
local HYPERSPEED_ENCHANT_ID = 3604

-- Hidden tooltip used to verify Hyperspeed Accelerators & PvP Trinket slot
local scanTooltip = CreateFrame("GameTooltip", "CLC_DK2_ScanTooltip", nil, "GameTooltipTemplate")
scanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")

Trackers.hasEngGloves = false
Trackers.pvpTrinketSlot = nil
Trackers.hasMasterOfGhouls = false
Trackers.hasEndlessWinter2 = false
Trackers.hasBladeBarrier = false
Trackers.hasDesolation = false

local POTION_ITEMS = {
    SPEED          = { itemID = 40211, buff = S.SPEED_BUFF },
    INDESTRUCTIBLE = { itemID = 40093, buff = S.INDESTRUCTIBLE_BUFF },
}

-- Detect player's racial once
local _, playerRace = UnitRace("player")
local PLAYER_RACIAL = nil
if playerRace == "Orc" then
    PLAYER_RACIAL = S.BLOOD_FURY
elseif playerRace == "Troll" then
    PLAYER_RACIAL = S.BERSERKING
elseif playerRace == "BloodElf" then
    PLAYER_RACIAL = S.ARCANE_TORRENT
elseif playerRace == "Human" then
    PLAYER_RACIAL = S.EMFH
elseif playerRace == "Scourge" then
    PLAYER_RACIAL = S.WOTF
elseif playerRace == "Tauren" then
    PLAYER_RACIAL = S.WAR_STOMP
elseif playerRace == "Dwarf" then
    PLAYER_RACIAL = S.STONEFORM
elseif playerRace == "Draenei" then
    PLAYER_RACIAL = S.GIFT_OF_THE_NAARU
end

-- Shared combat state snapshot (read by UI, Trackers, and Rotation Engines)
ns.state = {
    now = 0,
    inCombat = false,
    playerHP = 1,
    playerHPMax = 1,
    playerHPPct = 100,
    rp = 0,
    rpMax = 100,
    rpPct = 0,
    activeRPReserve = 0,
    hasHostileTarget = false,
    targetGUID = nil,
    targetHP = 100,
    targetTTD = nil,
    targetIsPlayer = false,
    targetCastingInterruptible = false,
    inMeleeRange = false,
    lustRemaining = 0,
    hasMasterOfGhouls = false,
    hasLivingPet = false,
    needsPet = false,
    raiseDeadCD = 0,
    needsHornOfWinter = false,
    runeStrikeUsable = false,
    runeStrikeQueued = false,
    aoeMode = false,
    isBoss = false,
    isEncounterAdd = false,
    isAMSBoss = false,
    gcdRemaining = 0,
    potionLockedInCombat = false,
    runes = {
        { slot = 1, rType = 1, start = 0, duration = 10, ready = true, remaining = 0 },
        { slot = 2, rType = 1, start = 0, duration = 10, ready = true, remaining = 0 },
        { slot = 3, rType = 2, start = 0, duration = 10, ready = true, remaining = 0 },
        { slot = 4, rType = 2, start = 0, duration = 10, ready = true, remaining = 0 },
        { slot = 5, rType = 3, start = 0, duration = 10, ready = true, remaining = 0 },
        { slot = 6, rType = 3, start = 0, duration = 10, ready = true, remaining = 0 },
    },
    playerBuffs = {},
    petBuffs = {},
    myDebuffs = {},
    anyDebuffs = {},
}

-- Reusable aura entry pools to avoid per-tick GC churn in 25-man raids
local buffPool = {}
local petBuffPool = {}
local debuffPool = {}

local function WipeTable(t)
    for k in pairs(t) do
        t[k] = nil
    end
end

local function IsBetterAura(existing, candidate)
    if not existing then return true end
    if candidate.hasTimer and not existing.hasTimer then return true end
    if existing.hasTimer and not candidate.hasTimer then return false end
    return (candidate.remaining or 0) > (existing.remaining or 0)
end

-- Check passive talents needed for tracker accuracy
function Trackers:CheckTalents()
    local activeGroup = (GetActiveTalentGroup and GetActiveTalentGroup(false, false)) or 1
    self.hasMasterOfGhouls = false
    self.hasEndlessWinter2 = false
    self.hasBladeBarrier = false
    self.hasDesolation = false

    local function FindTalentRank(tabIndex, targetName)
        local num = (GetNumTalents and GetNumTalents(tabIndex)) or 0
        for i = 1, num do
            local name, _, _, _, rank = GetTalentInfo(tabIndex, i, false, false, activeGroup)
            if name == targetName then
                return rank or 0
            end
        end
        return 0
    end

    self.hasBladeBarrier   = (FindTalentRank(1, TALENT_BLADE_BARRIER) > 0)
    self.hasEndlessWinter2 = (FindTalentRank(2, TALENT_ENDLESS_WINTER) >= 2)
    self.hasMasterOfGhouls = (FindTalentRank(3, TALENT_MASTER_OF_GHOULS) > 0)
    self.hasDesolation     = (FindTalentRank(3, TALENT_DESOLATION) > 0)
end

-- Verify player has Engineering (>=400) AND equipped gloves (slot 10) have Hyperspeed Accelerators
function Trackers:CheckEngineeringGloves()
    local hasEngineering = false
    local numSkills = (GetNumSkillLines and GetNumSkillLines()) or 0

    if numSkills > 0 then
        for i = 1, numSkills do
            local skillName, isHeader, _, skillRank = GetSkillLineInfo(i)
            if not isHeader and skillName == ENG_SKILL_NAME then
                if (skillRank or 0) >= 400 then
                    hasEngineering = true
                end
                break
            end
        end
    else
        if ENG_GRAND_MASTER_NAME ~= "" and GetSpellInfo(ENG_GRAND_MASTER_NAME) ~= nil then
            hasEngineering = true
        end
    end

    if not hasEngineering then
        self.hasEngGloves = false
        return false
    end

    local link = GetInventoryItemLink("player", 10)
    if not link then
        self.hasEngGloves = false
        return false
    end

    local enchantID = tonumber(link:match("item:%d+:(%d+)"))
    if enchantID == HYPERSPEED_ENCHANT_ID then
        self.hasEngGloves = true
        return true
    end

    scanTooltip:ClearLines()
    scanTooltip:SetInventoryItem("player", 10)
    local hyperLower = strlower(S.HYPERSPEED.name or "hyperspeed")
    local numLines = scanTooltip:NumLines() or 0
    for i = 1, numLines do
        local left = _G["CLC_DK2_ScanTooltipTextLeft" .. i]
        local text = left and left:GetText()
        if text and text ~= "" then
            local low = strlower(text)
            if strfind(low, "hyperspeed", 1, true)
                or (hyperLower ~= "" and strfind(low, hyperLower, 1, true))
                or (strfind(low, "haste rating by 340", 1, true) and strfind(low, "use:", 1, true)) then
                self.hasEngGloves = true
                return true
            end
        end
    end

    self.hasEngGloves = false
    return false
end

-- Identify which trinket slot (13 or 14) holds a PvP CC-break medallion (non-Human DKs)
function Trackers:CheckPvPTrinketSlot()
    self.pvpTrinketSlot = nil
    for _, slotID in ipairs({ 13, 14 }) do
        local link = GetInventoryItemLink("player", slotID)
        if link then
            local lowLink = strlower(link)
            if strfind(lowLink, "medallion of the", 1, true)
                or strfind(lowLink, "insignia of the", 1, true)
                or strfind(lowLink, "titan-forged rune", 1, true) then
                self.pvpTrinketSlot = slotID
                return slotID
            end
            scanTooltip:ClearLines()
            scanTooltip:SetInventoryItem("player", slotID)
            local numLines = scanTooltip:NumLines() or 0
            for i = 1, numLines do
                local left = _G["CLC_DK2_ScanTooltipTextLeft" .. i]
                local text = left and left:GetText()
                if text and text ~= "" then
                    local low = strlower(text)
                    if strfind(low, "removes all movement impairing", 1, true) then
                        self.pvpTrinketSlot = slotID
                        return slotID
                    end
                end
            end
        end
    end
    return nil
end

-- Query spell cooldown safely in 3.3.5a using localized spell name
function Trackers:GetSpellCD(spellName)
    if not spellName or spellName == "" then
        return 0, 0, 0
    end
    local start, duration, enabled = GetSpellCooldown(spellName)
    if not start or start == 0 or not duration or duration <= 0 or enabled == 0 then
        return 0, 0, 0
    end
    local rem = (start + duration) - GetTime()
    if rem < 0 then rem = 0 end
    return rem, start, duration
end

-- Query pet action cooldown by localized spell name (Ghoul Gnaw / Leap / Huddle)
function Trackers:GetPetSpellCD(spellName)
    if not spellName or spellName == "" or not UnitExists("pet") or UnitIsDead("pet") then
        return 0, 0, 0, false
    end
    for i = 1, 10 do
        local name = GetPetActionInfo(i)
        if name == spellName then
            local start, duration, enabled = GetPetActionCooldown(i)
            if not start or start == 0 or not duration or duration <= 0 or enabled == 0 then
                return 0, 0, 0, true
            end
            local rem = (start + duration) - GetTime()
            if rem < 0 then rem = 0 end
            return rem, start, duration, true
        end
    end
    return 0, 0, 0, false
end

-- Active Heroism (32182) / Bloodlust (2825) remaining duration on player
function Trackers:GetLustRemaining()
    local buffs = ns.state.playerBuffs
    local b = buffs[32182] or buffs[2825] or buffs[S.HEROISM.name] or buffs[S.BLOODLUST.name]
    if b and b.hasTimer and b.remaining > 0 then
        return b.remaining
    end
    return 0
end

-- Check whether any major Gargoyle Haste snapshot buff is active
function Trackers:HasHasteSnapshotBuff()
    local buffs = ns.state.playerBuffs
    if self:GetLustRemaining() > 0 then return true end
    if buffs[54758] or buffs[S.HYPERSPEED.name] then return true end
    if buffs[53908] or buffs[S.SPEED_BUFF.name] then return true end
    if buffs[26297] or buffs[S.BERSERKING.name] then return true end
    return false
end

-- Check whether Horn of Winter OR Shaman Strength of Earth Totem is active on player
function Trackers:GetHornOrTotemBuff()
    local buffs = ns.state.playerBuffs
    local how = buffs[S.HORN_OF_WINTER.name] or buffs[57330]
    if how then return how, true end
    if ns.db and ns.db.respectStrengthOfEarth ~= false then
        local soe = buffs[S.STRENGTH_OF_EARTH.name] or buffs[58643] or buffs[8076]
        if soe then return soe, false end
    end
    return nil, false
end

-- Compute live cooldown-aware Runic Power Reserve across PvE (AMS), Tank, and PvP modes
function Trackers:ComputeActiveRPReserve(st)
    local mode = ns.mode or "PVE"
    local db = ns.db or {}

    local amsCD = self:GetSpellCD(S.AMS.name)
    local amsReadySoon = (amsCD <= 3.0)

    if mode == "PVP" then
        local res = db.pvpRPReserve or 20
        if res <= 0 then return 0 end
        local ibfCD = self:GetSpellCD(S.IBF.name)
        local dpCD = st.hasLivingPet and self:GetSpellCD(S.DEATH_PACT.name) or 999
        local mfCD = (not self.hasEndlessWinter2) and self:GetSpellCD(S.MIND_FREEZE.name) or 999
        if amsReadySoon or ibfCD <= 3.0 or dpCD <= 3.0 or mfCD <= 2.0 then
            return res
        end
        return 0

    elseif mode == "TANK" then
        local res = db.tankReserveRP or 20
        if res <= 0 then return 0 end
        local ibfCD = self:GetSpellCD(S.IBF.name)
        if amsReadySoon or ibfCD <= 3.0 or st.runeStrikeUsable then
            return res
        end
        return 0

    else -- PVE DPS
        local res = db.amsReserveRP or 20
        if res <= 0 then return 0 end
        if st.isAMSBoss and amsReadySoon then
            return res
        end
        return 0
    end
end

-- Single-pass aura, rune, RP, pet, and target state capture
function Trackers:RefreshState()
    local st = ns.state
    local now = GetTime()
    st.now = now
    st.inCombat = InCombatLockdown() and true or false

    -- Player HP & Runic Power
    local hp = UnitHealth("player") or 1
    local hpMax = UnitHealthMax("player") or 1
    if hpMax <= 0 then hpMax = 1 end
    st.playerHP = hp
    st.playerHPMax = hpMax
    st.playerHPPct = (hp / hpMax) * 100

    local rp = UnitPower("player", 6) or 0
    local rpMax = UnitPowerMax("player", 6) or 100
    if rpMax <= 0 then rpMax = 100 end
    st.rp = rp
    st.rpMax = rpMax
    st.rpPct = (rp / rpMax) * 100

    -- Scan 6 runes (3.3.5a API order: 1-2 Blood, 3-4 Unholy, 5-6 Frost)
    for slot = 1, 6 do
        local r = st.runes[slot]
        local rType = (GetRuneType and GetRuneType(slot)) or ((slot <= 2 and 1) or (slot <= 4 and 2) or 3)
        local start, duration, ready = 0, 10, true
        if GetRuneCooldown then
            start, duration, ready = GetRuneCooldown(slot)
        end
        start = start or 0
        duration = (duration and duration > 0) and duration or 10
        local rem = 0
        if not ready and start > 0 then
            rem = (start + duration) - now
            if rem < 0 then
                rem = 0
                ready = true
            end
        else
            ready = true
        end
        r.slot = slot
        r.rType = rType
        r.start = start
        r.duration = duration
        r.ready = ready and true or false
        r.remaining = rem
    end

    -- Living Ghoul status (only flagged as missing when Master of Ghouls is talented)
    local hasPet = (UnitExists("pet") and not UnitIsDead("pet") and (UnitHealth("pet") or 0) > 0) and true or false
    local suppressPet = (IsMounted and IsMounted())
        or (UnitOnTaxi and UnitOnTaxi("player"))
        or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))
        or (UnitHasVehicleUI and UnitHasVehicleUI("player"))
        or (UnitInVehicle and UnitInVehicle("player"))
    st.hasMasterOfGhouls = self.hasMasterOfGhouls
    st.hasLivingPet = hasPet
    st.needsPet = self.hasMasterOfGhouls and (not hasPet) and (not suppressPet)
    local rdRem, _, rdDur = self:GetSpellCD(S.RAISE_DEAD.name)
    st.raiseDeadCD = (rdDur and rdDur > 1.6) and rdRem or 0

    -- Rune Strike usability & queued check
    local rsUsable = IsUsableSpell and IsUsableSpell(S.RUNE_STRIKE.name)
    st.runeStrikeUsable = (rsUsable and rp >= 20) and true or false
    st.runeStrikeQueued = (IsCurrentSpell and IsCurrentSpell(S.RUNE_STRIKE.name)) and true or false

    -- Exact active GCD probe via Death Coil (0s base cooldown on all DKs)
    local gcdRem = self:GetSpellCD(S.DEATH_COIL.name)
    st.gcdRemaining = (gcdRem <= 1.6) and gcdRem or 0

    -- Scan player buffs (unbounded up to 100 for 25-man raids)
    WipeTable(st.playerBuffs)
    for i = 1, 100 do
        local name, _, icon, count, _, duration, expTime, _, _, _, spellId = UnitBuff("player", i)
        if not name then break end
        local hasTimer = (expTime ~= nil and expTime > 0)
        local rem = hasTimer and (expTime - now) or 0
        if rem < 0 then rem = 0 end
        local entry = buffPool[i]
        if not entry then
            entry = {}
            buffPool[i] = entry
        end
        entry.name = name
        entry.icon = icon
        entry.count = count or 0
        entry.duration = duration or 0
        entry.expirationTime = expTime or 0
        entry.remaining = rem
        entry.hasTimer = hasTimer
        entry.spellId = spellId
        st.playerBuffs[name] = entry
        if spellId then
            st.playerBuffs[spellId] = entry
        end
    end

    -- Scan pet buffs (for Ghoul Frenzy)
    WipeTable(st.petBuffs)
    if hasPet then
        for i = 1, 40 do
            local name, _, icon, count, _, duration, expTime, _, _, _, spellId = UnitBuff("pet", i)
            if not name then break end
            local hasTimer = (expTime ~= nil and expTime > 0)
            local rem = hasTimer and (expTime - now) or 0
            if rem < 0 then rem = 0 end
            local entry = petBuffPool[i]
            if not entry then
                entry = {}
                petBuffPool[i] = entry
            end
            entry.name = name
            entry.icon = icon
            entry.count = count or 0
            entry.duration = duration or 0
            entry.expirationTime = expTime or 0
            entry.remaining = rem
            entry.hasTimer = hasTimer
            entry.spellId = spellId
            st.petBuffs[name] = entry
            if spellId then
                st.petBuffs[spellId] = entry
            end
        end
    end

    st.lustRemaining = self:GetLustRemaining()

    -- Sample boss1..boss4 health for TTD even while target-swapped onto adds
    if st.inCombat and ns.BossDetect and ns.BossDetect.RecordUnitHealth then
        for i = 1, 4 do
            ns.BossDetect:RecordUnitHealth("boss" .. i, now, st.lustRemaining)
        end
    end

    -- Scan target state & debuffs (unbounded up to 100 for 25-man raid bosses)
    WipeTable(st.myDebuffs)
    WipeTable(st.anyDebuffs)

    local hostile = UnitExists("target") and not UnitIsDead("target") and UnitCanAttack("player", "target")
    st.hasHostileTarget = hostile and true or false

    if hostile then
        st.targetGUID = UnitGUID("target")
        st.targetIsPlayer = UnitIsPlayer("target") and true or false
        local thp = UnitHealth("target") or 0
        local thpMax = UnitHealthMax("target") or 1
        if thpMax <= 0 then thpMax = 1 end
        st.targetHP = (thp / thpMax) * 100

        st.isBoss = ns.BossDetect and ns.BossDetect:IsBossUnit("target") or false
        st.isEncounterAdd = ns.BossDetect and ns.BossDetect:IsEncounterAddUnit("target") or false
        st.isAMSBoss = ns.BossDetect and ns.BossDetect:NeedsAMSReserve("target") or false

        -- Melee range check via Plague Strike
        local inRange = IsSpellInRange and IsSpellInRange(S.PLAGUE_STRIKE.name, "target")
        st.inMeleeRange = (inRange == 1)

        -- Interruptible cast check for Mind Freeze glow
        local cName, _, _, _, _, _, _, _, cNotInt = UnitCastingInfo("target")
        if not cName then
            cName, _, _, _, _, _, _, cNotInt = UnitChannelInfo("target")
        end
        st.targetCastingInterruptible = (cName ~= nil and not cNotInt)

        -- TTD calculation (skipped on PvP / player units automatically)
        if st.inCombat and not st.targetIsPlayer and ns.BossDetect and ns.BossDetect.RecordUnitHealth then
            ns.BossDetect:RecordUnitHealth("target", now, st.lustRemaining)
            st.targetTTD = ns.BossDetect:GetUnitTTD("target", now, st.lustRemaining)
        else
            st.targetTTD = nil
        end

        for i = 1, 100 do
            local name, _, icon, count, _, duration, expTime, caster, _, _, spellId = UnitDebuff("target", i)
            if not name then break end
            local hasTimer = (expTime ~= nil and expTime > 0)
            local rem = hasTimer and (expTime - now) or 0
            if rem < 0 then rem = 0 end
            local entry = debuffPool[i]
            if not entry then
                entry = {}
                debuffPool[i] = entry
            end
            entry.name = name
            entry.icon = icon
            entry.count = count or 0
            entry.duration = duration or 0
            entry.expirationTime = expTime or 0
            entry.remaining = rem
            entry.hasTimer = hasTimer
            entry.caster = caster
            entry.spellId = spellId

            if IsBetterAura(st.anyDebuffs[name], entry) then
                st.anyDebuffs[name] = entry
            end
            if spellId and IsBetterAura(st.anyDebuffs[spellId], entry) then
                st.anyDebuffs[spellId] = entry
            end

            if caster == "player" then
                st.myDebuffs[name] = entry
                if spellId then
                    st.myDebuffs[spellId] = entry
                end
            end
        end
    else
        st.targetGUID = nil
        st.targetIsPlayer = false
        st.targetHP = 100
        st.targetTTD = nil
        st.isBoss = false
        st.isEncounterAdd = false
        st.isAMSBoss = ns.BossDetect and ns.BossDetect:NeedsAMSReserve("target") or false
        st.inMeleeRange = false
        st.targetCastingInterruptible = false
    end

    -- Horn of Winter alert check (respects Strength of Earth Totem)
    local howBuff = self:GetHornOrTotemBuff()
    st.needsHornOfWinter = (not howBuff) and (st.inCombat or st.hasHostileTarget) and ns:PlayerKnowsSpell(57330)

    -- Cooldown-aware RP Reserve (AMS / Tank / PvP)
    st.activeRPReserve = self:ComputeActiveRPReserve(st)

    return st
end

-- Helper: standard cooldown + active buff evaluator
local function EvalBuffAndCD(self, spellMeta, buffMeta, activeFlash, readyFlash)
    local st = ns.state
    local b = buffMeta and (st.playerBuffs[buffMeta.name] or st.playerBuffs[buffMeta.id]) or nil
    if b then
        local cdStart = (b.hasTimer and b.duration > 0) and (b.expirationTime - b.duration) or 0
        local cdDur = (b.hasTimer and b.duration > 0) and b.duration or 0
        return spellMeta.icon, b.hasTimer and b.remaining or 0, b.count, true, activeFlash, cdStart, cdDur
    end
    local cdRem, cdStart, cdDur = self:GetSpellCD(spellMeta.name)
    if cdDur and cdDur > 1.6 and cdRem > 0.1 then
        return spellMeta.icon, cdRem, 0, false, nil, cdStart, cdDur
    end
    return spellMeta.icon, 0, 0, true, readyFlash, 0, 0
end

-- Helper: generic data-driven DK spell evaluator
local function EvalGenericSpell(self, entry)
    local meta = entry.meta
    if not meta then return nil end

    if entry.talent and not ns:PlayerKnowsSpell(meta.id) then
        return nil
    end

    local st = ns.state
    local m = entry.mode

    if m == "BUFF" then
        local b = st.playerBuffs[meta.id] or st.playerBuffs[meta.name]
        if b then
            local cdStart = (b.hasTimer and b.duration > 0) and (b.expirationTime - b.duration) or 0
            local cdDur = (b.hasTimer and b.duration > 0) and b.duration or 0
            return b.icon or meta.icon, b.hasTimer and b.remaining or 0, b.count, true, entry.flash, cdStart, cdDur
        end
        return meta.icon, 0, 0, false, nil, 0, 0

    elseif m == "DEBUFF_MINE" then
        local d = st.myDebuffs[meta.id] or st.myDebuffs[meta.name]
        if d then
            local cdStart = (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0
            local cdDur = (d.hasTimer and d.duration > 0) and d.duration or 0
            return d.icon or meta.icon, d.hasTimer and d.remaining or 0, d.count, true, entry.flash, cdStart, cdDur
        end
        return meta.icon, 0, 0, false, nil, 0, 0

    elseif m == "DEBUFF_ANY" then
        local d = st.myDebuffs[meta.id] or st.myDebuffs[meta.name]
            or st.anyDebuffs[meta.id] or st.anyDebuffs[meta.name]
        if d then
            local cdStart = (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0
            local cdDur = (d.hasTimer and d.duration > 0) and d.duration or 0
            return d.icon or meta.icon, d.hasTimer and d.remaining or 0, d.count, true, entry.flash, cdStart, cdDur
        end
        return meta.icon, 0, 0, false, nil, 0, 0

    elseif m == "PET_CD" then
        if not st.hasLivingPet then
            return meta.icon, 0, 0, false, nil, 0, 0
        end
        local cdRem, cdStart, cdDur, found = self:GetPetSpellCD(meta.name)
        if not found then
            return meta.icon, 0, 0, false, nil, 0, 0
        end
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return meta.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return meta.icon, 0, 0, true, nil, 0, 0

    elseif m == "USABLE_CD" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(meta.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return meta.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local usable = IsUsableSpell and IsUsableSpell(meta.name)
        return meta.icon, 0, 0, (usable and true or false), nil, 0, 0

    else -- "CD"
        local cdRem, cdStart, cdDur = self:GetSpellCD(meta.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return meta.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return meta.icon, 0, 0, true, nil, 0, 0
    end
end

-- Dynamic user-defined Custom Spell ID evaluator ("CUSTOM_<spellID>")
function Trackers:EvaluateCustomTracker(spellID)
    local cfg = ns.db and ns.db.customTrackers and ns.db.customTrackers[spellID]
    if not cfg then
        return nil
    end

    local spellName, _, spellIcon = GetSpellInfo(spellID)
    spellName = (spellName and spellName ~= "") and spellName or (cfg.name or "")
    spellIcon = spellIcon or QUESTION_ICON

    local st = ns.state
    local mode = cfg.mode or "AUTO"

    if mode == "BUFF" then
        local b = st.playerBuffs[spellID] or (spellName ~= "" and st.playerBuffs[spellName])
        if b then
            local cdStart = (b.hasTimer and b.duration > 0) and (b.expirationTime - b.duration) or 0
            local cdDur = (b.hasTimer and b.duration > 0) and b.duration or 0
            return b.icon or spellIcon, b.hasTimer and b.remaining or 0, b.count, true, "PROC", cdStart, cdDur
        end
        return spellIcon, 0, 0, false, nil, 0, 0

    elseif mode == "DEBUFF_MINE" then
        local d = st.myDebuffs[spellID] or (spellName ~= "" and st.myDebuffs[spellName])
        if d then
            local cdStart = (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0
            local cdDur = (d.hasTimer and d.duration > 0) and d.duration or 0
            return d.icon or spellIcon, d.hasTimer and d.remaining or 0, d.count, true, nil, cdStart, cdDur
        end
        return spellIcon, 0, 0, false, nil, 0, 0

    elseif mode == "DEBUFF_ANY" then
        local d = st.myDebuffs[spellID] or (spellName ~= "" and st.myDebuffs[spellName])
            or st.anyDebuffs[spellID] or (spellName ~= "" and st.anyDebuffs[spellName])
        if d then
            local cdStart = (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0
            local cdDur = (d.hasTimer and d.duration > 0) and d.duration or 0
            return d.icon or spellIcon, d.hasTimer and d.remaining or 0, d.count, true, nil, cdStart, cdDur
        end
        return spellIcon, 0, 0, false, nil, 0, 0

    elseif mode == "CD" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(spellName)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return spellIcon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return spellIcon, 0, 0, true, nil, 0, 0

    else -- "AUTO" (Buff -> My Debuff -> Cooldown -> Known-spell Ready vs Proc Dimmed)
        local b = st.playerBuffs[spellID] or (spellName ~= "" and st.playerBuffs[spellName])
        if b then
            local cdStart = (b.hasTimer and b.duration > 0) and (b.expirationTime - b.duration) or 0
            local cdDur = (b.hasTimer and b.duration > 0) and b.duration or 0
            return b.icon or spellIcon, b.hasTimer and b.remaining or 0, b.count, true, "PROC", cdStart, cdDur
        end

        local d = st.myDebuffs[spellID] or (spellName ~= "" and st.myDebuffs[spellName])
        if d then
            local cdStart = (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0
            local cdDur = (d.hasTimer and d.duration > 0) and d.duration or 0
            return d.icon or spellIcon, d.hasTimer and d.remaining or 0, d.count, true, nil, cdStart, cdDur
        end

        local cdRem, cdStart, cdDur = self:GetSpellCD(spellName)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return spellIcon, cdRem, 0, false, nil, cdStart, cdDur
        end

        -- Active castable spell in spellbook shows lit when off CD; trinket/sigil proc buffs stay dimmed until active
        local isCastable = ns:PlayerKnowsSpell(spellID)
        return spellIcon, 0, 0, isCastable, nil, 0, 0
    end
end

-- Helper: resolve smart adaptive tracker keys before evaluation
local function ResolveSmartKey(self, key)
    local spec = ns.spec or "UNHOLY"

    if key == "SPEC_TANK_CD" then
        if spec == "BLOOD" and ns:PlayerKnowsSpell(55233) then
            return "VAMPIRIC_BLOOD"
        elseif spec == "FROST" and ns:PlayerKnowsSpell(51271) then
            return "UNBREAKABLE_ARMOR"
        elseif ns:PlayerKnowsSpell(49222) then
            return "BONE_SHIELD"
        elseif ns:PlayerKnowsSpell(55233) then
            return "VAMPIRIC_BLOOD"
        elseif ns:PlayerKnowsSpell(51271) then
            return "UNBREAKABLE_ARMOR"
        end
        return "IBF"

    elseif key == "SPEC_TANK_UTILITY" then
        if spec == "BLOOD" and ns:PlayerKnowsSpell(48982) then
            return "RUNE_TAP"
        elseif spec == "FROST" then
            if ns:PlayerKnowsSpell(49039) then return "LICHBORNE" end
            if ns:PlayerKnowsSpell(49203) then return "HUNGERING_COLD" end
            return "BLOOD_TAP"
        else
            if ns:PlayerKnowsSpell(51052) then return "AMZ" end
            if self.hasMasterOfGhouls then return "PET" end
            return "BLOOD_TAP"
        end

    elseif key == "PVP_CC" then
        if self.hasMasterOfGhouls then
            return "GNAW"
        elseif ns:PlayerKnowsSpell(49203) then
            return "HUNGERING_COLD"
        end
        return "CHAINS_OF_ICE"

    elseif key == "PVP_SURVIVAL" then
        if ns:PlayerKnowsSpell(49039) then
            return "LICHBORNE"
        elseif ns:PlayerKnowsSpell(51052) then
            return "AMZ"
        elseif ns:PlayerKnowsSpell(55233) then
            return "VAMPIRIC_BLOOD"
        elseif ns:PlayerKnowsSpell(48982) then
            return "RUNE_TAP"
        end
        return "DEATH_PACT"

    elseif key == "PVP_BURST" then
        if ns:PlayerKnowsSpell(49206) then
            return "GARGOYLE"
        elseif ns:PlayerKnowsSpell(51271) then
            return "UNBREAKABLE_ARMOR"
        elseif ns:PlayerKnowsSpell(49016) then
            return "HYSTERIA"
        elseif ns:PlayerKnowsSpell(49028) then
            return "DANCING_RUNE_WEAPON"
        end
        return "ERW"
    end

    return key
end

-- Evaluate a single tracker key -> (icon, remaining, stacks, isActive, flashMode, cdStart, cdDur)
function Trackers:EvaluateTracker(rawKey)
    if not rawKey or rawKey == "NONE" then
        return nil
    end

    -- Dynamic Custom Spell ID check ("CUSTOM_<spellID>")
    local customID = strmatch(rawKey, "^CUSTOM_(%d+)$")
    if customID then
        return self:EvaluateCustomTracker(tonumber(customID))
    end

    local key = ResolveSmartKey(self, rawKey)
    local st = ns.state
    local mode = ns.mode or "PVE"
    local refreshCut = (ns.db and ns.db.diseaseRefresh) or 2.5

    -- === TARGET DEBUFFS ===

    if key == "FROST_FEVER" then
        local d = st.myDebuffs[S.FROST_FEVER.name] or st.myDebuffs[55095]
        if d then
            local flash = (d.remaining <= refreshCut) and "URGENT" or nil
            return S.FROST_FEVER.icon, d.remaining, 0, true, flash, d.expirationTime - d.duration, d.duration
        end
        local flash = (st.inCombat and st.hasHostileTarget) and ((mode == "TANK") and "URGENT" or "READY") or nil
        return S.FROST_FEVER.icon, 0, 0, false, flash, 0, 0

    elseif key == "BLOOD_PLAGUE" then
        local d = st.myDebuffs[S.BLOOD_PLAGUE.name] or st.myDebuffs[55078]
        if d then
            local flash = (d.remaining <= refreshCut) and "URGENT" or nil
            return S.BLOOD_PLAGUE.icon, d.remaining, 0, true, flash, d.expirationTime - d.duration, d.duration
        end
        local flash = (st.inCombat and st.hasHostileTarget) and "READY" or nil
        return S.BLOOD_PLAGUE.icon, 0, 0, false, flash, 0, 0

    elseif key == "EBON_PLAGUE" then
        local d = st.myDebuffs[S.EBON_PLAGUE.name] or st.anyDebuffs[S.EBON_PLAGUE.name]
            or st.myDebuffs[S.CRYPT_FEVER.name] or st.anyDebuffs[S.CRYPT_FEVER.name]
        if d then
            return d.icon or S.EBON_PLAGUE.icon, d.hasTimer and d.remaining or 0, 0, true, nil,
                (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0, d.duration or 0
        end
        return S.EBON_PLAGUE.icon, 0, 0, false, nil, 0, 0

    elseif key == "CHAINS_OF_ICE" then
        local d = st.myDebuffs[S.CHAINS_OF_ICE.name] or st.anyDebuffs[S.CHAINS_OF_ICE.name]
        if d then
            return S.CHAINS_OF_ICE.icon, d.hasTimer and d.remaining or 0, 0, true, nil,
                (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0, d.duration or 0
        end
        return S.CHAINS_OF_ICE.icon, 0, 0, false, nil, 0, 0

    elseif key == "MARK_OF_BLOOD" then
        if not ns:PlayerKnowsSpell(49005) then return nil end
        local d = st.myDebuffs[S.MARK_OF_BLOOD.name] or st.anyDebuffs[S.MARK_OF_BLOOD.name]
        if d then
            local cdStart = (d.hasTimer and d.duration > 0) and (d.expirationTime - d.duration) or 0
            local cdDur = (d.hasTimer and d.duration > 0) and d.duration or 0
            return S.MARK_OF_BLOOD.icon, d.hasTimer and d.remaining or 0, 0, true, "DEFENSE", cdStart, cdDur
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.MARK_OF_BLOOD.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.MARK_OF_BLOOD.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.MARK_OF_BLOOD.icon, 0, 0, true, nil, 0, 0

    -- === SELF BUFFS, PRESENCES & PROCS ===

    elseif key == "ACTIVE_PRESENCE" then
        local pres = ns.presence or "NONE"
        if pres == "FROST" then
            local flash = (mode == "PVE") and "URGENT" or nil
            return S.FROST_PRESENCE.icon, 0, 0, true, flash, 0, 0
        elseif pres == "UNHOLY" then
            return S.UNHOLY_PRESENCE.icon, 0, 0, true, nil, 0, 0
        elseif pres == "BLOOD" then
            return S.BLOOD_PRESENCE.icon, 0, 0, true, nil, 0, 0
        end
        return S.BLOOD_PRESENCE.icon, 0, 0, false, "URGENT", 0, 0

    elseif key == "DESOLATION" then
        if not self.hasDesolation then return nil end
        local b = st.playerBuffs[S.DESOLATION.name]
        if b then
            local flash = (b.remaining <= 3.0) and "READY" or nil
            return S.DESOLATION.icon, b.remaining, 0, true, flash, b.expirationTime - b.duration, b.duration
        end
        return S.DESOLATION.icon, 0, 0, false, (st.inCombat and st.hasHostileTarget) and "READY" or nil, 0, 0

    elseif key == "KILLING_MACHINE" then
        local b = st.playerBuffs[51124] or st.playerBuffs[S.KILLING_MACHINE.name]
        if b then
            return S.KILLING_MACHINE.icon, b.remaining, 0, true, "PROC", b.expirationTime - b.duration, b.duration
        end
        return S.KILLING_MACHINE.icon, 0, 0, false, nil, 0, 0

    elseif key == "RIME" then
        local b = st.playerBuffs[59052] or st.playerBuffs[S.FREEZING_FOG.name]
        if b then
            return S.FREEZING_FOG.icon, b.remaining, 0, true, "PROC", b.expirationTime - b.duration, b.duration
        end
        return S.FREEZING_FOG.icon, 0, 0, false, nil, 0, 0

    elseif key == "UNHOLY_STRENGTH" then
        local b = st.playerBuffs[53365] or st.playerBuffs[S.UNHOLY_STRENGTH.name]
        if b then
            return S.UNHOLY_STRENGTH.icon, b.remaining, 0, true, "PROC", b.expirationTime - b.duration, b.duration
        end
        return S.UNHOLY_STRENGTH.icon, 0, 0, false, nil, 0, 0

    elseif key == "BLADE_BARRIER" then
        if not self.hasBladeBarrier then return nil end
        local b = st.playerBuffs[S.BLADE_BARRIER.name] or st.playerBuffs[64859]
        if b then
            local flash = (mode == "TANK" and b.remaining <= 2.5) and "URGENT" or nil
            return S.BLADE_BARRIER.icon, b.remaining, 0, true, flash, b.expirationTime - b.duration, b.duration
        end
        local flash = (mode == "TANK" and st.inCombat) and "URGENT" or nil
        return S.BLADE_BARRIER.icon, 0, 0, false, flash, 0, 0

    elseif key == "BONE_SHIELD" then
        if not ns:PlayerKnowsSpell(49222) then return nil end
        local b = st.playerBuffs[S.BONE_SHIELD.name] or st.playerBuffs[49222]
        if b then
            local flash = (b.count == 1 and (mode == "TANK" or mode == "PVP")) and "READY" or nil
            return S.BONE_SHIELD.icon, b.remaining, b.count, true, flash, b.expirationTime - b.duration, b.duration
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.BONE_SHIELD.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.BONE_SHIELD.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local flash = (st.inCombat or mode == "PVP" or mode == "TANK") and "READY" or nil
        return S.BONE_SHIELD.icon, 0, 0, false, flash, 0, 0

    elseif key == "HORN_OF_WINTER" then
        local b, isOwnHorn = self:GetHornOrTotemBuff()
        if b then
            local flash = (isOwnHorn and b.hasTimer and b.remaining <= 10.0) and "READY" or nil
            local cdStart = (b.hasTimer and b.duration > 0) and (b.expirationTime - b.duration) or 0
            local cdDur = (b.hasTimer and b.duration > 0) and b.duration or 0
            return b.icon or S.HORN_OF_WINTER.icon, b.hasTimer and b.remaining or 0, 0, true, flash, cdStart, cdDur
        end
        return S.HORN_OF_WINTER.icon, 0, 0, false, st.needsHornOfWinter and "READY" or nil, 0, 0

    elseif key == "GHOUL_FRENZY" then
        if not ns:PlayerKnowsSpell(63560) then return nil end
        local pb = st.petBuffs[S.GHOUL_FRENZY.name] or st.petBuffs[63560]
        if pb then
            local flash = (pb.remaining <= 3.0) and "READY" or nil
            return S.GHOUL_FRENZY.icon, pb.remaining, 0, true, flash, pb.expirationTime - pb.duration, pb.duration
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.GHOUL_FRENZY.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.GHOUL_FRENZY.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.GHOUL_FRENZY.icon, 0, 0, false, (st.inCombat and st.hasLivingPet) and "READY" or nil, 0, 0

    elseif key == "PET" then
        if st.hasLivingPet then
            return S.RAISE_DEAD.icon, 0, 0, true, nil, 0, 0
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.RAISE_DEAD.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.RAISE_DEAD.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.RAISE_DEAD.icon, 0, 0, false, st.needsPet and "URGENT" or nil, 0, 0

    -- === SPECIALIZED ROTATIONAL COOLDOWNS ===

    elseif key == "DEATH_AND_DECAY" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.DEATH_AND_DECAY.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.DEATH_AND_DECAY.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local flash = (st.inCombat and st.aoeMode) and "READY" or nil
        return S.DEATH_AND_DECAY.icon, 0, 0, true, flash, 0, 0

    elseif key == "HOWLING_BLAST" then
        if not ns:PlayerKnowsSpell(49184) then return nil end
        local rime = st.playerBuffs[59052] or st.playerBuffs[S.FREEZING_FOG.name]
        if rime then
            return S.HOWLING_BLAST.icon, rime.remaining, 0, true, "PROC", rime.expirationTime - rime.duration, rime.duration
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.HOWLING_BLAST.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.HOWLING_BLAST.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local usable = IsUsableSpell and IsUsableSpell(S.HOWLING_BLAST.name)
        local flash = (st.inCombat and st.aoeMode and usable) and "READY" or nil
        return S.HOWLING_BLAST.icon, 0, 0, (usable and true or false), flash, 0, 0

    -- === INTERRUPTS, CONTROL & TANK UTILITY ===

    elseif key == "MIND_FREEZE" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.MIND_FREEZE.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.MIND_FREEZE.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local hasRP = self.hasEndlessWinter2 or (st.rp >= 20)
        local flash = (st.targetCastingInterruptible and hasRP and (st.inMeleeRange or mode == "PVP")) and "URGENT" or nil
        return S.MIND_FREEZE.icon, 0, 0, hasRP, flash, 0, 0

    elseif key == "STRANGULATE" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.STRANGULATE.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.STRANGULATE.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local flash = (mode == "PVP" and st.targetCastingInterruptible and not st.inMeleeRange) and "URGENT" or nil
        return S.STRANGULATE.icon, 0, 0, true, flash, 0, 0

    elseif key == "DEATH_GRIP" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.DEATH_GRIP.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.DEATH_GRIP.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.DEATH_GRIP.icon, 0, 0, true, nil, 0, 0

    elseif key == "DARK_COMMAND" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.DARK_COMMAND.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.DARK_COMMAND.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.DARK_COMMAND.icon, 0, 0, true, nil, 0, 0

    elseif key == "RUNE_STRIKE" then
        if st.runeStrikeQueued then
            return S.RUNE_STRIKE.icon, 0, 0, true, "READY", 0, 0
        elseif st.runeStrikeUsable then
            return S.RUNE_STRIKE.icon, 0, 0, true, "PROC", 0, 0
        end
        return S.RUNE_STRIKE.icon, 0, 0, false, nil, 0, 0

    elseif key == "GNAW" then
        if not st.hasLivingPet then
            return S.GNAW.icon, 0, 0, false, nil, 0, 0
        end
        local cdRem, cdStart, cdDur, found = self:GetPetSpellCD(S.GNAW.name)
        if not found then
            return S.GNAW.icon, 0, 0, false, nil, 0, 0
        end
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.GNAW.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.GNAW.icon, 0, 0, true, nil, 0, 0

    elseif key == "HUNGERING_COLD" then
        if not ns:PlayerKnowsSpell(49203) then return nil end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.HUNGERING_COLD.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.HUNGERING_COLD.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.HUNGERING_COLD.icon, 0, 0, (st.rp >= 40), nil, 0, 0

    -- === MAJOR COOLDOWNS & DEFENSIVES ===

    elseif key == "GARGOYLE" then
        if not ns:PlayerKnowsSpell(49206) then return nil end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.GARGOYLE.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.GARGOYLE.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local canAfford = (st.rp >= 60)
        local flash = nil
        if st.inCombat and canAfford then
            local hasFC = (st.playerBuffs[53365] or st.playerBuffs[S.UNHOLY_STRENGTH.name]) ~= nil
            if (ns.db and ns.db.unholyGargoyleSnapshotGlow ~= false) and hasFC and self:HasHasteSnapshotBuff() then
                flash = "PROC"
            elseif st.isBoss or mode == "PVP" then
                flash = "READY"
            end
        end
        return S.GARGOYLE.icon, 0, 0, canAfford, flash, 0, 0

    elseif key == "UNBREAKABLE_ARMOR" then
        if not ns:PlayerKnowsSpell(51271) then return nil end
        local readyFlash = (st.inCombat and (st.isBoss or mode == "TANK")) and "READY" or nil
        return EvalBuffAndCD(self, S.UNBREAKABLE_ARMOR, S.UNBREAKABLE_ARMOR, "PROC", readyFlash)

    elseif key == "BLOOD_TAP" then
        return EvalBuffAndCD(self, S.BLOOD_TAP, S.BLOOD_TAP, "PROC", nil)

    elseif key == "HYSTERIA" then
        if not ns:PlayerKnowsSpell(49016) then return nil end
        local readyFlash = (st.inCombat and st.isBoss) and "READY" or nil
        return EvalBuffAndCD(self, S.HYSTERIA, S.HYSTERIA, "PROC", readyFlash)

    elseif key == "DANCING_RUNE_WEAPON" then
        if not ns:PlayerKnowsSpell(49028) then return nil end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.DANCING_RUNE_WEAPON.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.DANCING_RUNE_WEAPON.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local canAfford = (st.rp >= 60)
        local flash = (st.inCombat and st.isBoss and canAfford) and "READY" or nil
        return S.DANCING_RUNE_WEAPON.icon, 0, 0, canAfford, flash, 0, 0

    elseif key == "ERW" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.ERW.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.ERW.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.ERW.icon, 0, 0, true, nil, 0, 0

    elseif key == "ARMY_OF_THE_DEAD" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.ARMY_OF_THE_DEAD.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.ARMY_OF_THE_DEAD.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.ARMY_OF_THE_DEAD.icon, 0, 0, true, nil, 0, 0

    elseif key == "AMS" then
        local b = st.playerBuffs[S.AMS.name] or st.playerBuffs[48707]
        if b then
            return S.AMS.icon, b.remaining, 0, true, "DEFENSE", b.expirationTime - b.duration, b.duration
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.AMS.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.AMS.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local canAfford = (st.rp >= 20)
        local flash = (st.inCombat and canAfford and (st.isAMSBoss or mode == "PVP") and st.activeRPReserve > 0) and "DEFENSE" or nil
        return S.AMS.icon, 0, 0, canAfford, flash, 0, 0

    elseif key == "IBF" then
        local b = st.playerBuffs[S.IBF.name] or st.playerBuffs[48792]
        if b then
            return S.IBF.icon, b.remaining, 0, true, "DEFENSE", b.expirationTime - b.duration, b.duration
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.IBF.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.IBF.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.IBF.icon, 0, 0, (st.rp >= 20), nil, 0, 0

    elseif key == "VAMPIRIC_BLOOD" then
        if not ns:PlayerKnowsSpell(55233) then return nil end
        return EvalBuffAndCD(self, S.VAMPIRIC_BLOOD, S.VAMPIRIC_BLOOD, "DEFENSE", nil)

    elseif key == "RUNE_TAP" then
        if not ns:PlayerKnowsSpell(48982) then return nil end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.RUNE_TAP.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.RUNE_TAP.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local flash = (st.inCombat and st.playerHPPct <= 55) and "DEFENSE" or nil
        return S.RUNE_TAP.icon, 0, 0, true, flash, 0, 0

    elseif key == "DEATH_PACT" then
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.DEATH_PACT.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.DEATH_PACT.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        local canUse = st.hasLivingPet and (st.rp >= 40)
        local flash = (st.inCombat and canUse and st.playerHPPct <= 40) and "URGENT" or nil
        return S.DEATH_PACT.icon, 0, 0, canUse, flash, 0, 0

    elseif key == "LICHBORNE" then
        if not ns:PlayerKnowsSpell(49039) then return nil end
        return EvalBuffAndCD(self, S.LICHBORNE, S.LICHBORNE, "PROC", nil)

    elseif key == "AMZ" then
        if not ns:PlayerKnowsSpell(51052) then return nil end
        local cdRem, cdStart, cdDur = self:GetSpellCD(S.AMZ.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return S.AMZ.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return S.AMZ.icon, 0, 0, true, nil, 0, 0

    -- === ITEMS, GLOVES, POTIONS & RACIALS ===

    elseif key == "ENG_GLOVES" then
        if not self.hasEngGloves then
            return nil
        end
        local b = st.playerBuffs[54758] or st.playerBuffs[S.HYPERSPEED.name]
        if b then
            return S.HYPERSPEED.icon, b.remaining, 0, true, "PROC", b.expirationTime - b.duration, b.duration
        end
        local start, duration, enabled = GetInventoryItemCooldown("player", 10)
        if enabled == 0 then
            return S.HYPERSPEED.icon, 0, 0, false, nil, 0, 0
        end
        if start and start > 0 and duration and duration > 1.5 then
            local rem = (start + duration) - st.now
            if rem > 0 then
                return S.HYPERSPEED.icon, rem, 0, false, nil, start, duration
            end
        end
        return S.HYPERSPEED.icon, 0, 0, true, (st.inCombat and st.isBoss) and "READY" or nil, 0, 0

    elseif key == "POTION" then
        local prefKey = (mode == "TANK") and (ns.db.tankPotionChoice or "INDESTRUCTIBLE") or (ns.db.potionChoice or "SPEED")
        local choice = POTION_ITEMS[prefKey] or POTION_ITEMS.SPEED
        local count = GetItemCount(choice.itemID) or 0
        local b = st.playerBuffs[choice.buff.id] or st.playerBuffs[choice.buff.name]

        if b then
            return choice.buff.icon, b.remaining, count, true, "PROC", b.expirationTime - b.duration, b.duration
        end

        local start, duration, enable = GetItemCooldown(choice.itemID)
        if count > 0 and enable == 0 then
            if st.inCombat then
                st.potionLockedInCombat = true
            end
            return choice.buff.icon, 0, count, false, nil, 0, 0
        end
        if start and start > 0 and duration and duration > 1.5 then
            local rem = (start + duration) - st.now
            if rem > 0 then
                return choice.buff.icon, rem, count, false, nil, start, duration
            end
        end

        local available = (count > 0) and (not st.potionLockedInCombat)
        return choice.buff.icon, 0, count, available, nil, 0, 0

    elseif key == "PVP_TRINKET" then
        if playerRace == "Human" and ns:PlayerKnowsSpell(59752) then
            local cdRem, cdStart, cdDur = self:GetSpellCD(S.EMFH.name)
            if cdDur and cdDur > 1.6 and cdRem > 0.1 then
                return S.EMFH.icon, cdRem, 0, false, nil, cdStart, cdDur
            end
            return S.EMFH.icon, 0, 0, true, nil, 0, 0
        end
        local slotID = self.pvpTrinketSlot or 13
        local icon = GetInventoryItemTexture("player", slotID) or S.PVP_TRINKET_ICON.icon
        local start, duration, enabled = GetInventoryItemCooldown("player", slotID)
        if enabled == 0 then
            return icon, 0, 0, false, nil, 0, 0
        end
        if start and start > 0 and duration and duration > 1.5 then
            local rem = (start + duration) - st.now
            if rem > 0 then
                return icon, rem, 0, false, nil, start, duration
            end
        end
        return icon, 0, 0, true, nil, 0, 0

    elseif key == "TRINKET_1" or key == "TRINKET_2" then
        local slotID = (key == "TRINKET_1") and 13 or 14
        local icon = GetInventoryItemTexture("player", slotID) or QUESTION_ICON
        local start, duration, enabled = GetInventoryItemCooldown("player", slotID)
        if enabled == 0 then
            return icon, 0, 0, false, nil, 0, 0
        end
        if start and start > 0 and duration and duration > 1.5 then
            local rem = (start + duration) - st.now
            if rem > 0 then
                return icon, rem, 0, false, nil, start, duration
            end
        end
        return icon, 0, 0, true, nil, 0, 0

    elseif key == "RACIAL" then
        if not PLAYER_RACIAL then return nil end
        local b = st.playerBuffs[PLAYER_RACIAL.name]
        if b then
            return PLAYER_RACIAL.icon, b.remaining, 0, true, "PROC", b.expirationTime - b.duration, b.duration
        end
        local cdRem, cdStart, cdDur = self:GetSpellCD(PLAYER_RACIAL.name)
        if cdDur and cdDur > 1.6 and cdRem > 0.1 then
            return PLAYER_RACIAL.icon, cdRem, 0, false, nil, cdStart, cdDur
        end
        return PLAYER_RACIAL.icon, 0, 0, true, nil, 0, 0
    end

    -- Data-driven fallback for the full 3.3.5a Death Knight spellbook
    local generic = SPELL_TRACKERS[key]
    if generic then
        return EvalGenericSpell(self, generic)
    end

    return nil
end

-- Called every 0.08s by Core.lua (and immediately on target swap / mode swap)
function Trackers:Update()
    self:RefreshState()

    if ns.testMode or not ns.UI or not ns.UI.frame or not ns.UI.frame:IsShown() then
        return
    end

    local profileKey = ns:GetActiveTrackerProfile()
    local slots = ns.db.trackers and ns.db.trackers[profileKey]
    if not slots then return end

    local numSlots = ns.NUM_TRACKER_SLOTS or 16
    for i = 1, numSlots do
        local key = slots[i]
        if key and key ~= "NONE" then
            local icon, rem, stacks, isActive, flash, cdStart, cdDur = self:EvaluateTracker(key)
            ns.UI:SetTrackerSlot(i, icon, rem, stacks, isActive, flash, cdStart, cdDur)
        else
            ns.UI:SetTrackerSlot(i, nil)
        end
    end
end

-- Event listener for equipment/gloves/trinket checks, talents, pet changes, and potion lockout
local tFrame = CreateFrame("Frame", "CLC_DK2_TrackerEvents")
tFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
tFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
tFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
tFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
tFrame:RegisterEvent("SKILL_LINES_CHANGED")
tFrame:RegisterEvent("SPELLS_CHANGED")
tFrame:RegisterEvent("UNIT_PET")
tFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
tFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
tFrame:RegisterEvent("PLAYER_TARGET_CHANGED")

tFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_ENTERING_WORLD"
        or event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "SKILL_LINES_CHANGED"
        or event == "SPELLS_CHANGED" then
        Trackers:CheckTalents()
        Trackers:CheckEngineeringGloves()
        Trackers:CheckPvPTrinketSlot()

    elseif event == "UNIT_INVENTORY_CHANGED" then
        local unit = ...
        if unit == "player" then
            Trackers:CheckEngineeringGloves()
            Trackers:CheckPvPTrinketSlot()
        end

    elseif event == "UNIT_PET" then
        local unit = ...
        if unit == "player" and not ns.testMode then
            Trackers:Update()
            if ns.Rotation and ns.Rotation.Update then
                ns.Rotation:Update()
            end
        end

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, spellName = ...
        if unit == "player" and InCombatLockdown() then
            if spellName == S.SPEED_BUFF.name or spellName == S.INDESTRUCTIBLE_BUFF.name then
                ns.state.potionLockedInCombat = true
            end
        end

    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.state.potionLockedInCombat = false

    elseif event == "PLAYER_TARGET_CHANGED" then
        if not ns.testMode then
            Trackers:Update()
        end
    end
end)
