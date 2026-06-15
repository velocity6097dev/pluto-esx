-- ============================================================
--  health.lua  –  Système de santé / blessures / mort
-- ============================================================

-- ── État des blessures par zone corporelle ─────────────────
local injuries = {
    head      = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
    chest     = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
    left_arm  = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
    right_arm = { level = 0, bullet = false, bandaged = false, hunger = false, isFractured = false, fractureTime = 0 },
    left_leg  = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
    right_leg = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
    bleeding  = 0,
}

-- ── Drapeaux d'état ────────────────────────────────────────
local isPerformingAction  = false   -- action médicale en cours (CPR, soin…)
local isDowned            = false   -- joueur à terre
local isReviving          = false   -- réanimation en cours
local isLimping           = false   -- boiterie active
local isHeadBlurred       = false   -- flou d'écran (blessure tête)
local ragdollProtected    = false   -- protection ragdoll active
local isInVehicleDowned   = false   -- à terre dans un véhicule
local isDeadRestricted    = false   -- restrictions mort actives
local ragdollEndTime      = 0       -- timestamp fin de ragdoll
local lastHealthCache     = 0       -- timestamp dernier cache santé
local ragdollTimer        = 0       -- timer ragdoll
local cachedHealth        = nil     -- santé sauvegardée (serveur)
local healthApplied       = false   -- santé restaurée après spawn
local lastCachedValue     = nil     -- dernière valeur envoyée au serveur
local lastCacheTime       = 0       -- timestamp dernier envoi
local deadRestrictionsOn  = false   -- restrictions inventaire/voix actives
local voiceMuted          = false   -- micro coupé

-- ── Animations de mort ─────────────────────────────────────
local ANIM_DEAD_DICT     = "dead"
local ANIM_DEAD_NAME     = "dead_a"
local ANIM_VEH_DICT      = "veh@low@front_ps@idle_duck"
local ANIM_VEH_NAME      = "sit"
local UNCONSCIOUS_HASH   = -1569615261  -- hash du modèle inconscient

-- ── Cache de tenue (pour retirer/remettre les vêtements) ───
local outfitCache = { model = nil, top = nil, bottom = nil }

-- ── Table de correspondance os → zone corporelle ───────────
local boneToZone = {
    [31086] = "head",    [39317] = "head",    [12844] = "head",
    [24816] = "chest",   [24817] = "chest",   [24818] = "chest",   [10706] = "chest",
    [64729] = "left_arm",[45509] = "left_arm",[61163] = "left_arm",[18905] = "left_arm",
    [40269] = "right_arm",[28252] = "right_arm",[57005] = "right_arm",[58271] = "right_arm",
    [63923] = "left_leg",[2108]  = "left_leg",[14201] = "left_leg",
    [52301] = "right_leg",[36864] = "right_leg",[20781] = "right_leg",[35502] = "right_leg",
}

local fractureTickTimer = GetGameTimer()

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Retourne les restrictions de mort depuis la config.
local function GetDeadRestrictions()
    local cfg = Config.Health and Config.Health.DeadRestrictions
    if type(cfg) ~= "table" then
        return { DisableVoice = false, DisableInventory = false }
    end
    return {
        DisableVoice      = (true == cfg.DisableVoice),
        DisableInventory  = (true == cfg.DisableInventory),
    }
end

--- Coupe ou rétablit le micro Mumble.
--- @param mute boolean
local function SetVoiceMuted(mute)
    local restrictions = GetDeadRestrictions()
    if not restrictions.DisableVoice then mute = false end
    if mute == voiceMuted then return end

    local ok = pcall(function()
        MumbleSetPlayerMuted(PlayerId(), mute)
    end)
    if ok then voiceMuted = mute end
end

--- Ferme tous les inventaires compatibles.
local function CloseAllInventories()
    TriggerEvent("inventory:client:closeInventory")
    TriggerEvent("qb-inventory:client:closeInventory")
    TriggerEvent("qs-inventory:client:closeInv")
    TriggerEvent("qs-inventory:client:closeInventory")
    TriggerEvent("origin_inventory:client:closeInventory")
    TriggerEvent("origen_inventory:client:closeInventory")

    if GetResourceState("ox_inventory") == "started" then
        pcall(function() exports.ox_inventory:closeInventory() end)
    end
end

--- Active ou désactive les restrictions d'inventaire (états stateful).
--- @param restrict boolean
local function SetInventoryRestricted(restrict)
    local restrictions = GetDeadRestrictions()
    if not restrictions.DisableInventory then restrict = false end

    local state = LocalPlayer and LocalPlayer.state
    if state then
        state:set("dead",         restrict,      true)
        state:set("invBusy",      restrict,      true)
        state:set("invOpen",      false,         false)
        state:set("invHotkeys",   not restrict,  false)
        state:set("canUseWeapons",not restrict,  false)
    end

    if restrict then CloseAllInventories() end
end

--- Active ou désactive toutes les restrictions liées à la mort.
--- @param restrict boolean
local function SetDeadRestrictions(restrict)
    if restrict then
        SetVoiceMuted(true)
        SetInventoryRestricted(true)
    else
        SetVoiceMuted(false)
        SetInventoryRestricted(false)
    end
    deadRestrictionsOn = restrict
end

--- Valide et borne une valeur de santé entre 100 et 200.
--- @param value any
--- @return number|nil
local function ClampHealth(value)
    local n = tonumber(value)
    if not n then return nil end
    n = math.floor(n)
    if n < 100 then n = 100 end
    if n > 200 then n = 200 end
    return n
end

--- Demande la santé sauvegardée au serveur.
local function FetchSavedHealth()
    Framework.TriggerCallback("amb_server:getSavedHealth", function(result)
        cachedHealth  = ClampHealth(result)
        healthApplied = false
    end)
end

--- Applique la santé sauvegardée au ped local (après spawn).
local function ApplySavedHealth()
    if healthApplied or not cachedHealth then return end

    local ped = PlayerPedId()
    if not (ped and ped ~= 0 and DoesEntityExist(ped)) then return end

    CreateThread(function()
        Wait(750)
        local p = PlayerPedId()
        if not (p and p ~= 0 and DoesEntityExist(p)) then return end
        SetEntityHealth(p, cachedHealth)
        healthApplied = true
        lastCachedValue = cachedHealth
    end)
end

--- Retourne les composants vestimentaires d'un ped pour un slot donné.
local function GetPedComponent(ped, slot)
    return {
        drawable = GetPedDrawableVariation(ped, slot),
        texture  = GetPedTextureVariation(ped, slot),
        palette  = GetPedPaletteVariation(ped, slot),
    }
end

--- Sauvegarde la tenue actuelle (haut ou bas) pour la restaurer après soin.
--- @param part string  "top" ou "bottom"
local function CacheOutfit(part)
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return end

    local model = GetEntityModel(ped)
    if outfitCache.model ~= model then
        outfitCache.model  = model
        outfitCache.top    = nil
        outfitCache.bottom = nil
    end

    if part == "top" and not outfitCache.top then
        outfitCache.top = {
            torso      = GetPedComponent(ped, 3),
            undershirt = GetPedComponent(ped, 8),
            top        = GetPedComponent(ped, 11),
        }
    elseif part == "bottom" and not outfitCache.bottom then
        outfitCache.bottom = GetPedComponent(ped, 4)
    end
end

--- Restaure la tenue sauvegardée.
local function RestoreOutfit()
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return end
    if not outfitCache.top and not outfitCache.bottom then return end

    if outfitCache.model then
        if GetEntityModel(ped) ~= outfitCache.model then
            outfitCache.model  = nil
            outfitCache.top    = nil
            outfitCache.bottom = nil
            return
        end
    end

    local function applyComp(slot, comp)
        if not comp then return end
        SetPedComponentVariation(ped, slot, comp.drawable, comp.texture or 0, comp.palette or 0)
    end

    if outfitCache.top then
        applyComp(3,  outfitCache.top.torso)
        applyComp(8,  outfitCache.top.undershirt)
        applyComp(11, outfitCache.top.top)
    end

    if outfitCache.bottom then
        applyComp(4, outfitCache.bottom)
    end

    outfitCache.model  = nil
    outfitCache.top    = nil
    outfitCache.bottom = nil
end

--- Détermine le mode de mort selon le hash du modèle.
--- @param modelHash number
--- @return string  "unconscious" ou "dead"
local function GetDeathModeFromModel(modelHash)
    if modelHash == UNCONSCIOUS_HASH then return "unconscious" end
    return "dead"
end

--- Vérifie si le ped est considéré à terre selon le seuil de santé.
--- @param ped    number
--- @param isDead boolean  (résultat de IsPedDeadOrDying)
local function IsDownedByThreshold(ped, isDead)
    local threshold = tonumber(Config.Health and Config.Health.DownedThreshold) or 0
    local hp = GetEntityHealth(ped)

    if threshold <= 0 then return isDead == true end
    return (isDead == true) or (threshold >= hp)
end

--- Démarre ou arrête le timer de protection ragdoll.
--- @param duration number  Durée en ms (0 = désactiver)
local function SetRagdollProtection(duration)
    duration = tonumber(duration) or 0
    if duration < 0 then duration = 0 end
    ragdollEndTime    = GetGameTimer() + math.max(0, duration)
    ragdollProtected  = duration > 0
end

--- Retourne true si la protection ragdoll est encore active.
local function IsRagdollProtected()
    if ragdollProtected then
        if GetGameTimer() >= ragdollEndTime then
            ragdollProtected = false
        end
    end
    return ragdollProtected
end

-- ============================================================
--  Type de blessure (export)
-- ============================================================

--- Retourne le type de blessure global : "fatal", "severe", "minor" ou "none".
local function GetInjuryType()
    if isDowned then return "fatal" end

    if injuries.bleeding and injuries.bleeding > 0 then
        return "severe"
    end

    local total = 0
    for _, zone in pairs(injuries) do
        if type(zone) == "table" and zone.level then
            total = total + zone.level
        end
    end

    if total > 0 then return "minor" end
    return "minor"
end

GetInjuryType = GetInjuryType
exports("GetInjuryType", GetInjuryType)

-- ============================================================
--  Cache santé (thread)
-- ============================================================

CreateThread(function()
    while true do
        Wait(2000)
        local ped = PlayerPedId()
        if ped and ped ~= 0 and DoesEntityExist(ped) then
            local hp = ClampHealth(GetEntityHealth(ped))
            if hp then
                local now     = GetGameTimer()
                local changed = (lastCachedValue == nil)
                local elapsed = now - lastCacheTime

                if changed or elapsed >= 10000 then
                    TriggerServerEvent("amb_server:cacheHealth", hp)
                    lastCachedValue = hp
                    lastCacheTime   = now
                end
            end
        end
    end
end)

-- ============================================================
--  Événements de chargement joueur
-- ============================================================

RegisterNetEvent("QBCore:Client:OnPlayerLoaded")
AddEventHandler("QBCore:Client:OnPlayerLoaded", function()
    FetchSavedHealth()
end)

RegisterNetEvent("esx:playerLoaded")
AddEventHandler("esx:playerLoaded", function()
    FetchSavedHealth()
end)

AddEventHandler("playerSpawned", function()
    ApplySavedHealth()
end)

-- ============================================================
--  Réanimation locale (RevivePlayer)
-- ============================================================

--- Réanime le ped local : ressuscite, repositionne, ragdoll court.
local function ReviveLocalPlayer()
    local playerId = PlayerId()
    local ped      = PlayerPedId()

    if not IsPedInAnyVehicle(ped, false) then
        SetEntityVelocity(ped, 0.0, 0.0, 0.0)
    end

    SetPlayerControl(playerId, true, 0)

    -- Désactive les contrôles de mouvement pendant 120 frames max
    CreateThread(function()
        local frames = 0
        while isDowned and frames < 120 do
            DisableControlAction(0, 24, true)  -- attaque
            DisableControlAction(0, 25, true)  -- viser
            DisableControlAction(0, 30, true)  -- avancer
            DisableControlAction(0, 31, true)  -- reculer
            DisableControlAction(0, 32, true)  -- gauche
            DisableControlAction(0, 33, true)  -- droite
            DisableControlAction(0, 34, true)  -- monter
            DisableControlAction(0, 35, true)  -- descendre
            DisableControlAction(0, 21, true)  -- sprint
            DisableControlAction(0, 22, true)  -- sauter
            DisableControlAction(0, 23, true)  -- entrer véhicule
            DisableControlAction(0, 44, true)  -- couverture

            EnableControlAction(0, 1,   true)  -- regarder gauche/droite
            EnableControlAction(0, 2,   true)  -- regarder haut/bas
            EnableControlAction(0, 245, true)  -- appeler EMS
            EnableControlAction(0, 38,  true)  -- E
            EnableControlAction(0, 246, true)  -- F
            EnableControlAction(0, 47,  true)  -- G

            SetPlayerControl(PlayerId(), true, 0)
            frames = frames + 1
            Wait(0)
        end
    end)
end

--- Retourne le siège occupé par un ped dans un véhicule (-1 si introuvable).
local function GetPedSeatInVehicle(ped, vehicle)
    if not DoesEntityExist(vehicle) then return -1 end

    local seats = GetVehicleModelNumberOfSeats(GetEntityModel(vehicle))
    for seat = -1, seats - 2 do
        if GetPedInVehicleSeat(vehicle, seat) == ped then
            return seat
        end
    end
    return -1
end

--- Ressuscite le ped local (NetworkResurrectLocalPlayer) et le repositionne.
--- @param ped number
--- @return number  Nouveau handle du ped
local function ResurrectPed(ped)
    local hp      = GetEntityHealth(ped)
    local isDead  = IsPedDeadOrDying(ped, true)

    if hp <= 0 or isDead then
        local coords  = GetEntityCoords(ped)
        local heading = GetEntityHeading(ped)
        local inVeh   = IsPedInAnyVehicle(ped, false)
        local vehicle = inVeh and GetVehiclePedIsIn(ped, false) or 0
        local seat    = inVeh and GetPedSeatInVehicle(ped, vehicle) or -1

        NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading, true, false)
        Wait(0)

        ped = PlayerPedId()

        if inVeh and DoesEntityExist(vehicle) then
            SetPedIntoVehicle(ped, vehicle, seat)
        else
            SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)
            SetEntityHeading(ped, heading)
        end

        SetEntityVisible(ped, true, false)
        ResetEntityAlpha(ped)

        if not inVeh then
            SetPedCanRagdoll(ped, true)
            SetPedToRagdoll(ped, 2000, 2000, 0, false, false, false)
        end
    else
        if not IsPedInAnyVehicle(ped, false) then
            SetPedCanRagdoll(ped, true)
            SetPedToRagdoll(ped, 2000, 2000, 0, false, false, false)
        end
    end

    return ped
end

--- Attend que le ped soit stable (vitesse < 0.5 et hors ragdoll).
local function WaitForPedStable()
    Wait(1000)
    local count = 0
    local ped   = PlayerPedId()

    while count < 250 do
        if GetEntitySpeed(ped) > 0.5 or IsPedRagdoll(ped) then
            Wait(10)
            count = count + 1
            ped   = PlayerPedId()
        else
            break
        end
    end
end

-- ============================================================
--  Boucle principale de santé (thread)
-- ============================================================

CreateThread(function()
    while true do
        local waitMs = 1000
        local ped    = PlayerPedId()

        if not isDowned then
            -- ── Décompte des fractures (1 s/tick) ──────────────
            local now = GetGameTimer()
            if now - fractureTickTimer >= 1000 then
                fractureTickTimer = now

                for zone, data in pairs(injuries) do
                    if type(data) == "table" and data.isFractured then
                        if data.fractureTime > 0 then
                            data.fractureTime = data.fractureTime - 1
                        else
                            data.isFractured = false
                            TriggerEvent("amb_client:Notify",
                                _L("fracture_healed", { part = zone:gsub("_", " ") }),
                                "success"
                            )
                        end
                    end
                end
            end

            -- ── Jambes fracturées / blessées → boiterie ────────
            local legFractured = injuries.left_leg.isFractured or injuries.right_leg.isFractured
            local legInjured   = injuries.left_leg.level > 0 or injuries.right_leg.level > 0

            if legInjured or legFractured then
                waitMs = 0
                DisableControlAction(0, 21, true)  -- sprint

                if not isLimping then
                    Framework.RequestAnimSet("move_m@limping@a")
                    SetPedMovementClipset(ped, "move_m@limping@a", 1.0)
                    isLimping = true
                end
            else
                if isLimping then
                    ResetPedMovementClipset(ped, 0)
                    isLimping = false
                end
            end

            -- ── Bras fracturés → désactiver sprint ──────────────
            local armFractured = injuries.left_arm.isFractured or injuries.right_arm.isFractured
            if armFractured then
                waitMs = 0
                DisableControlAction(0, 21, true)
            end

            -- ── Bras blessés → tremblement caméra ───────────────
            local armInjured = injuries.left_arm.level > 0 or injuries.right_arm.level > 0
            if armInjured or armFractured then
                if IsControlPressed(0, 25) then  -- viser
                    waitMs = 0
                    local shake = (injuries.left_arm.level + injuries.right_arm.level) * 0.5
                    if armFractured then shake = shake + 1.5 end
                    ShakeGameplayCam("HAND_SHAKE", shake)
                end
            end

            -- ── Tête blessée → flou d'écran ─────────────────────
            if injuries.head.level > 0 then
                waitMs = 0
                if not isHeadBlurred then
                    TriggerScreenblurFadeIn(1000.0)
                    isHeadBlurred = true
                end
            else
                if isHeadBlurred then
                    TriggerScreenblurFadeOut(1000.0)
                    isHeadBlurred = false
                end
            end

            -- ── Saignement → perte de PV + décal de sang ────────
            if injuries.bleeding > 0 then
                local bleedInterval = Config.Health.BleedInterval or 2000
                local bleedRate     = Config.Health.BleedRate     or 1
                waitMs = bleedInterval

                local damage = bleedRate * injuries.bleeding
                SetEntityHealth(ped, GetEntityHealth(ped) - damage)

                local minDecal = Config.Health.BleedDecalMin or 2
                if injuries.bleeding > minDecal then
                    local pos = GetEntityCoords(ped)
                    AddDecal(1010,
                        pos.x, pos.y, pos.z - 1.0,
                        0.0, 0.0, 0.0, 0.0, 1.0, 0.0,
                        0.2, 0.2, 255, 0, 0, 255,
                        60.0, false, false, false
                    )
                end
            end

        else
            -- ── Joueur à terre ──────────────────────────────────
            waitMs = 0

            if not deadRestrictionsOn then
                SetDeadRestrictions(true)
            end

            -- Maintenir la santé au-dessus de 115 (pas de mort définitive)
            local hp = GetEntityHealth(ped)
            if hp < 115 then SetEntityHealth(ped, 115) end

            SetEntityInvincible(ped, true)
            SetEntityProofs(ped, true, true, true, true, true, true, true, true)

            -- Charger le dict d'animation approprié
            if IsPedInAnyVehicle(ped, false) then
                if not HasAnimDictLoaded(ANIM_VEH_DICT) then
                    Framework.RequestAnimDict(ANIM_VEH_DICT)
                end
            else
                if not HasAnimDictLoaded(ANIM_DEAD_DICT) then
                    Framework.RequestAnimDict(ANIM_DEAD_DICT)
                end
            end

            -- Gestion ragdoll / animation de mort
            if not isReviving then
                local now = GetGameTimer()
                if now < ragdollEndTime then
                    -- Phase ragdoll initiale
                    SetPedCanRagdoll(ped, true)
                    if not IsPedRagdoll(ped) then
                        SetPedToRagdoll(ped, 1000, 1000, 0, false, false, false)
                    end
                else
                    -- Phase animation de mort
                    if not IsPlayerControlOn(PlayerId()) then
                        SetPlayerControl(PlayerId(), true, 0)
                    end

                    SetPedCanRagdoll(ped, false)
                    SetPedCanRagdollFromPlayerImpact(ped, false)
                    SetEntityVelocity(ped, 0.0, 0.0, 0.0)

                    if IsPedInAnyVehicle(ped, false) then
                        if HasAnimDictLoaded(ANIM_VEH_DICT) then
                            if not IsEntityPlayingAnim(ped, ANIM_VEH_DICT, ANIM_VEH_NAME, 3) then
                                TaskPlayAnim(ped, ANIM_VEH_DICT, ANIM_VEH_NAME, 8.0, -8.0, -1, 1, 0, false, false, false)
                            end
                        end
                    else
                        if HasAnimDictLoaded(ANIM_DEAD_DICT) then
                            if not IsEntityPlayingAnim(ped, ANIM_DEAD_DICT, ANIM_DEAD_NAME, 3) then
                                TaskPlayAnim(ped, ANIM_DEAD_DICT, ANIM_DEAD_NAME, 8.0, -8.0, -1, 1, 0, false, false, false)
                            end
                        end
                    end
                end
            end
        end

        Wait(waitMs)
    end
end)

-- ============================================================
--  Événements réseau
-- ============================================================

--- Reçoit les données de blessures depuis le serveur.
RegisterNetEvent("amb_client:receiveInjuryData")
AddEventHandler("amb_client:receiveInjuryData", function(data)
    if not data then return end
    for zone, zoneData in pairs(data) do
        if injuries[zone] ~= nil then
            injuries[zone] = zoneData
        end
    end
end)

--- Réinitialise toutes les blessures (réanimation).
RegisterNetEvent("amb_client:resetInjuries")
AddEventHandler("amb_client:resetInjuries", function()
    for zone in pairs(injuries) do
        if zone == "bleeding" then
            injuries.bleeding = 0
        else
            injuries[zone] = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 }
        end
    end
end)

--- Met à jour une zone de blessure spécifique.
RegisterNetEvent("amb_client:updateInjury")
AddEventHandler("amb_client:updateInjury", function(zone, data)
    if injuries[zone] ~= nil then
        injuries[zone] = data
    end
end)

--- Déclenché quand le joueur passe à l'état "downed".
RegisterNetEvent("amb_client:setDowned")
AddEventHandler("amb_client:setDowned", function(downed, ragdollMs)
    isDowned = downed

    if downed then
        isReviving   = false
        ragdollEndTime = GetGameTimer() + (tonumber(ragdollMs) or 1500)

        ReviveLocalPlayer()
    else
        -- Réanimation
        isReviving = true
        SetDeadRestrictions(false)
        SetEntityInvincible(PlayerPedId(), false)
        SetEntityProofs(PlayerPedId(), false, false, false, false, false, false, false, false)

        local ped = ResurrectPed(PlayerPedId())
        WaitForPedStable()

        isReviving = false
        isDowned   = false
    end
end)

-- ============================================================
--  Export : RevivePlayer (réanimation locale)
-- ============================================================

local function RevivePlayer()
    if not isDowned then return end

    isDowned = false
    SetDeadRestrictions(false)
    SetEntityInvincible(PlayerPedId(), false)
    SetEntityProofs(PlayerPedId(), false, false, false, false, false, false, false, false)

    local ped = ResurrectPed(PlayerPedId())
    WaitForPedStable()
end

exports("RevivePlayer", RevivePlayer)
