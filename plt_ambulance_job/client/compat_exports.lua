-- ============================================================
--  compat_exports.lua  –  Exports et événements de compatibilité
-- ============================================================

-- Variables d'état globales au module
local knockoutDisabled   = false   -- désactive la boucle de knockout
local knockoutLoopActive = false   -- indique si la boucle tourne déjà
local pendingDiagnosis   = nil     -- { targetSrc, promise } en attente
local radioWasMuted      = false   -- radio coupée à cause de la mort

-- ============================================================
--  Fonctions utilitaires internes
-- ============================================================

--- Retourne le ped, le server-id et la distance du joueur le plus proche.
--- @param maxDist number  Distance maximale (défaut 3.0)
--- @return ped, serverId, distance
local function GetClosestPlayer(maxDist)
    local players   = GetActivePlayers()
    local myPed     = PlayerPedId()
    local myCoords  = GetEntityCoords(myPed)
    local maxDist   = maxDist or 3.0

    local closestPed      = nil
    local closestServerId = nil
    local closestDist     = maxDist

    for _, playerId in ipairs(players) do
        if playerId ~= PlayerId() then
            local ped = GetPlayerPed(playerId)
            if DoesEntityExist(ped) then
                local dist = #(GetEntityCoords(ped) - myCoords)
                if closestDist >= dist then
                    closestDist      = dist
                    closestPed       = ped
                    closestServerId  = GetPlayerServerId(playerId)
                end
            end
        end
    end

    return closestPed, closestServerId, closestDist
end

--- Déclenche un callback serveur et attend la réponse (synchrone via promise).
--- @param name string  Nom du callback
--- @param ...          Arguments supplémentaires
local function TriggerCallback(name, ...)
    local p = promise.new()

    Framework.TriggerCallback(name, function(result)
        p:resolve(result)
    end, ...)

    return Citizen.Await(p)
end

--- Demande les blessures d'un joueur au serveur et attend la réponse.
--- @param serverId number  Server-id de la cible
--- @param timeout  number  Délai max en ms (défaut 2500)
local function RequestPlayerDiagnosis(serverId, timeout)
    serverId = tonumber(serverId)
    if not serverId then return nil end
    if pendingDiagnosis then return nil end

    local p = promise.new()
    pendingDiagnosis = { targetSrc = serverId, promise = p }

    TriggerServerEvent("amb_server:requestInjuries", serverId)

    -- Thread de timeout : résout la promise avec nil si le serveur ne répond pas
    CreateThread(function()
        Wait(timeout or 2500)
        if pendingDiagnosis and pendingDiagnosis.promise == p then
            pendingDiagnosis = nil
            p:resolve(nil)
        end
    end)

    local result = Citizen.Await(p)
    TriggerServerEvent("amb_server:stopDiagnosisSync", serverId)
    return result
end

--- Retourne le véhicule le plus proche du joueur local.
--- @param maxDist number  Distance maximale (défaut 6.0)
local function GetClosestVehicleNearby(maxDist)
    local ped    = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local dist   = maxDist or 6.0
    return GetClosestVehicle(coords.x, coords.y, coords.z, dist, 0, 71)
end

--- Retourne le premier siège libre d'un véhicule, ou nil si aucun.
--- @param vehicle number  Handle du véhicule
local function GetFirstFreeSeat(vehicle)
    if not DoesEntityExist(vehicle) then return nil end

    local model     = GetEntityModel(vehicle)
    local seatCount = GetVehicleModelNumberOfSeats(model)

    for seat = 0, seatCount - 2 do
        if IsVehicleSeatFree(vehicle, seat) then
            return seat
        end
    end

    return nil
end

-- ============================================================
--  Événements réseau entrants
-- ============================================================

--- Reçoit les données de diagnostic depuis le serveur.
RegisterNetEvent("amb_client:receiveDiagnosisData", function(data)
    if pendingDiagnosis then
        local p = pendingDiagnosis.promise
        pendingDiagnosis = nil
        p:resolve(data)
    end
end)

--- Active ou désactive le knockout côté client.
RegisterNetEvent("amb_client:compat:setKnockoutDisabled", function(state)
    knockoutDisabled = (true == state)
end)

--- Applique ou annule un knockout manuel.
RegisterNetEvent("amb_client:compat:manualKnockout", function(knockOut)
    if knockOut then
        TriggerEvent("hospital:client:SetDeathStatus", true)
    else
        exports.plt_ambulance_job:RevivePlayer()
        TriggerServerEvent("amb_server:SetDowned", false)
    end
end)

--- Applique un sédatif : met le ped en ragdoll pendant 12 secondes.
RegisterNetEvent("amb_client:compat:applySedative", function()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return end
    SetPedToRagdoll(ped, 12000, 12000, 0, false, false, false)
end)

--- Téléporte le joueur local dans un véhicule réseau.
RegisterNetEvent("amb_client:compat:warpIntoVehicle", function(netVehicle, seat)
    local vehicle = NetToVeh(netVehicle)
    if DoesEntityExist(vehicle) and seat then
        TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, seat)
    end
end)

--- Attache le joueur local à un brancard (fernocot) et joue l'animation.
RegisterNetEvent("amb_client:compat:loadOnStretcher", function(netObject)
    local stretcher = NetToObj(netObject)
    if not DoesEntityExist(stretcher) then return end

    local offset  = Config.FernocotLieOffset  or { x = 0.0, y = 0.0, z = 1.2 }
    local heading = Config.FernocotLieHeading or 0.0
    local anim    = Config.FernocotLieAnim    or {
        dict = "amb@world_human_sunbathe@male@back@base",
        name = "base"
    }

    Framework.RequestAnimDict(anim.dict)

    AttachEntityToEntity(
        PlayerPedId(), stretcher, 0,
        offset.x, offset.y, offset.z,
        0.0, 0.0, 180.0 + heading,
        false, false, false, false, 0, true
    )

    TaskPlayAnim(
        PlayerPedId(), anim.dict, anim.name,
        8.0, -8.0, -1, 1, 0, false, false, false
    )
end)

-- ============================================================
--  Exports publics
-- ============================================================

--- Vérifie si un joueur est mort.
--- Sans argument : joueur local. Avec un server-id numérique : joueur distant.
--- Avec true : joueur local via son server-id.
exports("isPlayerDead", function(arg)
    -- Joueur local (aucun argument)
    if not arg then
        local ped  = PlayerPedId()
        local dead = IsPedDeadOrDying(ped, true)
        if not dead then dead = GetEntityHealth(ped) <= 120 end
        return dead
    end

    local targetId = tonumber(arg)
    if not targetId then return false end

    -- Vérifier si c'est le joueur local
    local myServerId = GetPlayerServerId(PlayerId())
    if targetId == myServerId then
        local ped  = PlayerPedId()
        local dead = IsPedDeadOrDying(ped, true)
        if not dead then dead = GetEntityHealth(ped) <= 120 end
        return dead
    end

    -- Joueur distant : demander au serveur
    local result = TriggerCallback("amb_server:isPlayerDowned", targetId)
    return (true == result)
end)

--- Lance un diagnostic sur un joueur.
--- nil  → joueur le plus proche (3 m)
--- true → joueur local (via server-id)
--- number → server-id spécifique
exports("diagnosePlayer", function(arg)
    if arg == nil then
        local ped = GetClosestPlayer(3.0)
        if not ped then return nil end
        if StartDiagnosis then
            StartDiagnosis(ped)
            return true
        end
        return nil
    end

    if arg == true then
        local serverId = GetPlayerServerId(PlayerId())
        return RequestPlayerDiagnosis(serverId)
    end

    local serverId = tonumber(arg)
    if not serverId then return nil end
    return RequestPlayerDiagnosis(serverId)
end)

--- Soigne un patient proche (EMS uniquement).
--- @param injuryType string  "shot" | "stabbed" | "beat" | "burned"
exports("treatPatient", function(injuryType)
    if not exports.plt_ambulance_job:IsEMS() then return false end

    local ped, serverId = GetClosestPlayer(3.0)
    if not ped or not serverId then return false end

    -- Correspondance type de blessure → zone du corps
    local bodyZones = {
        shot    = "chest",
        stabbed = "left_arm",
        beat    = "right_arm",
        burned  = "chest",
    }

    local zone = bodyZones[tostring(injuryType or ""):lower()] or "chest"

    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)

    local success = Framework.ProgressBar(_L("progress_apply_treatment"), 5000)
    ClearPedTasks(PlayerPedId())

    if not success then return false end

    TriggerServerEvent("amb_server:HealPlayer", serverId, zone, 1)
    return true
end)

--- Réanime le joueur le plus proche (EMS uniquement).
exports("reviveTarget", function()
    if not exports.plt_ambulance_job:IsEMS() then return false end

    local ped = GetClosestPlayer(3.0)
    if not ped then return false end

    if not RevivePlayerAction then return false end

    RevivePlayerAction(ped)
    return true
end)

--- Soigne le joueur le plus proche ou utilise un medkit si non-EMS.
exports("healTarget", function()
    local targetPed = nil

    if exports.plt_ambulance_job:IsEMS() then
        targetPed = GetClosestPlayer(3.0)
    end

    if targetPed and OpenTreatmentMenu then
        OpenTreatmentMenu(targetPed)
        return true
    end

    TriggerEvent("amb_client:useMedication", "plt_medkit")
    return true
end)

--- Administre un sédatif au joueur le plus proche.
exports("useSedative", function()
    local _, serverId = GetClosestPlayer(3.0)
    if not serverId then return false end

    TriggerServerEvent("amb_server:compat:sedateTarget", serverId)
    return true
end)

--- Place le joueur le plus proche dans le véhicule le plus proche.
exports("placeInVehicle", function()
    local _, serverId = GetClosestPlayer(4.0)
    if not serverId then return false end

    local vehicle = GetClosestVehicleNearby(6.0)
    if not DoesEntityExist(vehicle) then return false end

    local seat = GetFirstFreeSeat(vehicle)
    if seat == nil then return false end

    TriggerServerEvent("amb_server:compat:placeInVehicle", serverId, VehToNet(vehicle), seat)
    return true
end)

--- Charge le joueur le plus proche sur le brancard le plus proche.
exports("loadStretcher", function()
    local _, serverId = GetClosestPlayer(3.0)
    if not serverId then return false end

    local modelName = Config.FernocotModel or "fernocot"
    local modelHash = GetHashKey(modelName)
    local coords    = GetEntityCoords(PlayerPedId())

    local stretcher = GetClosestObjectOfType(
        coords.x, coords.y, coords.z,
        5.0, modelHash, false, false, false
    )

    if not stretcher or stretcher == 0 then return false end

    TriggerServerEvent("amb_server:compat:loadOnStretcher", serverId, ObjToNet(stretcher))
    return true
end)

--- Ouvre le menu des tenues (qb-clothing, illenium-appearance ou esx_skin).
exports("openOutfits", function()
    if GetResourceState("qb-clothing") == "started" then
        TriggerEvent("qb-clothing:client:openOutfitMenu")
        return true
    end

    if GetResourceState("illenium-appearance") == "started" then
        TriggerEvent("illenium-appearance:client:openOutfitMenu")
        return true
    end

    if GetResourceState("esx_skin") == "started" then
        TriggerEvent("esx_skin:openSaveableMenu")
        return true
    end

    return false
end)

--- Supprime le brancard attaché au véhicule donné (ou le plus proche).
--- @param vehicle number|nil  Handle du véhicule (optionnel)
exports("deleteStretcherFromVehicle", function(vehicle)
    -- Utilise le véhicule fourni s'il existe, sinon cherche le plus proche
    if not (vehicle and DoesEntityExist(vehicle)) then
        vehicle = GetClosestVehicleNearby(6.0)
    end

    if not (vehicle and DoesEntityExist(vehicle)) then return false end

    local modelName = Config.FernocotModel or "fernocot"
    local modelHash = GetHashKey(modelName)
    local coords    = GetEntityCoords(vehicle)

    local stretcher = GetClosestObjectOfType(
        coords.x, coords.y, coords.z,
        7.0, modelHash, false, false, false
    )

    if not stretcher or stretcher == 0 then return false end

    DeleteEntity(stretcher)
    return true
end)

--- Vérifie si un joueur est actuellement sur un brancard.
--- @param playerId number|nil  ID local du joueur (défaut : joueur local)
exports("isPlayerUsingStretcher", function(playerId)
    local localId = tonumber(playerId)
    if localId == nil then localId = PlayerId() end

    local ped = GetPlayerPed(localId)
    if not (DoesEntityExist(ped) and IsEntityAttached(ped)) then
        return false
    end

    local attachedTo = GetEntityAttachedTo(ped)
    if not DoesEntityExist(attachedTo) then return false end

    local modelName = Config.FernocotModel or "fernocot"
    return GetEntityModel(attachedTo) == GetHashKey(modelName)
end)

--- Réinitialise les blessures du joueur local (et les vitaux si demandé).
--- @param resetVitals boolean
exports("clearPlayerInjury", function(resetVitals)
    exports.plt_ambulance_job:RevivePlayer()
    if resetVitals then
        TriggerServerEvent("amb_server:compat:resetVitals")
    end
    return true
end)

--- Active/désactive la boucle de knockout automatique.
--- @param disabled boolean  true = désactivé
exports("disableKnockoutLoop", function(disabled)
    knockoutDisabled = (true == disabled)

    -- La boucle ne se crée qu'une seule fois
    if knockoutLoopActive then
        return knockoutDisabled
    end

    knockoutLoopActive = true

    CreateThread(function()
        while true do
            if knockoutDisabled then
                -- Surveille si le joueur est mort malgré le knockout désactivé
                local ped  = PlayerPedId()
                local dead = IsPedDeadOrDying(ped, true)
                if not dead then dead = GetEntityHealth(ped) <= 110 end

                if dead then
                    exports.plt_ambulance_job:RevivePlayer()
                    TriggerServerEvent("amb_server:SetDowned", false)
                    Wait(1500)
                end

                Wait(300)
            else
                Wait(1200)
            end
        end
    end)

    return knockoutDisabled
end)

--- Assomme ou réanime manuellement le joueur local.
--- @param knockOut boolean  true = assommer, false = réanimer
exports("manuallyKnockout", function(knockOut)
    if knockOut then
        TriggerEvent("hospital:client:SetDeathStatus", true)
        return true
    end

    exports.plt_ambulance_job:RevivePlayer()
    TriggerServerEvent("amb_server:SetDowned", false)
    return true
end)

-- ============================================================
--  Gestion de la radio lors de la mort
-- ============================================================

--- Retourne true si le joueur est considéré comme mort.
local function IsLocalPlayerDead()
    local ped = PlayerPedId()
    if not (ped and ped ~= 0 and DoesEntityExist(ped)) then return false end

    -- Vérification via les états stateful (QBCore / ESX)
    local state = LocalPlayer and LocalPlayer.state
    if state then
        if state.isDead == true or state.inlaststand == true or state.dead == true then
            return true
        end
    end

    local dead = IsPedDeadOrDying(ped, true)
    if not dead then dead = GetEntityHealth(ped) <= 120 end
    return dead
end

--- Coupe ou rétablit la radio selon l'état de vie du joueur.
--- Retourne true si la radio a été coupée (joueur mort), false sinon.
local function ForceMuteRadio()
    local isDead = IsLocalPlayerDead()

    if not isDead then
        -- Rétablir la radio si elle avait été coupée
        local state = LocalPlayer and LocalPlayer.state
        if state then state:set("radioMutedByDeath", false, true) end

        if radioWasMuted then
            pcall(function() MumbleSetPlayerMuted(PlayerId(), false) end)

            if GetResourceState("pma-voice") == "started" then
                pcall(function()
                    exports["pma-voice"]:setVoiceProperty("radioEnabled", true)
                end)
            end

            radioWasMuted = false
        end

        return false
    end

    -- Couper la radio (joueur mort)
    local state = LocalPlayer and LocalPlayer.state
    if state then state:set("radioMutedByDeath", true, true) end

    pcall(function() MumbleSetPlayerMuted(PlayerId(), true) end)

    if GetResourceState("pma-voice") == "started" then
        pcall(function() exports["pma-voice"]:setRadioChannel(0) end)
        pcall(function() exports["pma-voice"]:setVoiceProperty("radioEnabled", false) end)
    end

    -- Compatibilité multi-ressources radio
    TriggerEvent("qb-radio:client:LeaveChannel")
    TriggerEvent("qb-radio:client:disconnect")
    TriggerEvent("qbx_radio:client:leaveChannel")
    TriggerEvent("esx_radio:leaveRadio")
    TriggerEvent("gcphone:removeRadio")
    TriggerEvent("tgiann-radio:client:CloseRadio")

    radioWasMuted = true
    return true
end

exports("ShouldForceRadioMute", function()
    return IsLocalPlayerDead()
end)

exports("ForceMuteRadioIfDead", function()
    return ForceMuteRadio()
end)

-- Boucle principale : vérifie la radio toutes les 1 ou 2 secondes
CreateThread(function()
    while true do
        local muted = ForceMuteRadio()
        Wait(muted and 1000 or 2000)
    end
end)
