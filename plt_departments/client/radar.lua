-- ============================================================
--  radar.lua  –  Radars de vitesse mobiles
-- ============================================================

local activeRadars  = {}   -- { [radarId] = radarData }
local radarEntities = {}   -- { [radarId] = entityHandle }
local isPlacing     = false

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Retourne le système de cible configuré ("ox_target" ou "qb-target").
local function GetTargetSystem()
    local cfg = Config and Config.Target
    if cfg then
        local lower = tostring(cfg):lower()
        if lower == "qb-target" or lower == "qb_target" then return "qb-target" end
        if lower == "ox_target" or lower == "ox-target" then return "ox_target" end
    end

    if GetResourceState("ox_target") == "started" then return "ox_target" end
    if GetResourceState("qb-target") == "started" then return "qb-target" end
    return "ox_target"
end

--- Convertit des angles Euler en vecteur directionnel.
local function EulerToDirection(rot)
    local rad = { x = math.rad(rot.x), y = math.rad(rot.y), z = math.rad(rot.z) }
    return {
        x = -math.sin(rad.z) * math.abs(math.cos(rad.x)),
        y =  math.cos(rad.z) * math.abs(math.cos(rad.x)),
        z =  math.sin(rad.x),
    }
end

--- Retourne le point de collision de la caméra dans la direction du regard.
--- @param distance number  Distance maximale du raycast
--- @return boolean, vector3, entity
local function GetCameraAimPoint(distance)
    local rot    = GetGameplayCamRot(2)
    local origin = GetGameplayCamCoord()
    local dir    = EulerToDirection(rot)

    local target = vector3(
        origin.x + dir.x * distance,
        origin.y + dir.y * distance,
        origin.z + dir.z * distance
    )

    local ped    = PlayerPedId()
    local entity = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped

    local handle = StartExpensiveSynchronousShapeTestLosProbe(
        origin.x, origin.y, origin.z,
        target.x, target.y, target.z,
        -1, entity, 0
    )

    local _, hit, hitCoords, _, hitEntity = GetShapeTestResult(handle)
    return hit == 1, hitCoords, hitEntity
end

--- Affiche un texte 3D à une position dans le monde.
local function DrawText3DWorld(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(1)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

--- Supprime une entité si elle existe.
local function SafeDeleteEntity(entity)
    if entity and type(entity) == "number" and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Démarre le mode placement d'un radar.
RegisterNetEvent("plt_departments:client:startRadarPlacement", function(deptId)
    if isPlacing then return end
    isPlacing = true

    CreateThread(function()
        local RADAR_MODEL = -6978462
        RequestModel(RADAR_MODEL)
        while not HasModelLoaded(RADAR_MODEL) do Wait(0) end

        local preview = CreateObject(RADAR_MODEL, 0.0, 0.0, 0.0, false, false, false)
        SetEntityAlpha(preview, 150, false)
        SetEntityCollision(preview, false, false)

        local heading = 0.0

        while isPlacing do
            Wait(0)

            local hit, hitCoords = GetCameraAimPoint(100.0)
            if hit then
                SetEntityCoords(preview, hitCoords.x, hitCoords.y, hitCoords.z, false, false, false, false)
                SetEntityHeading(preview, heading)

                -- Rotation avec flèches gauche/droite
                if IsControlPressed(0, 174) then heading = heading + 2.0
                elseif IsControlPressed(0, 175) then heading = heading - 2.0 end

                DrawText3DWorld(hitCoords.x, hitCoords.y, hitCoords.z + 0.5, T("place_radar_help"))

                -- E = confirmer le placement
                if IsControlJustPressed(0, 38) then
                    isPlacing = false
                    SafeDeleteEntity(preview)

                    SetNuiFocus(true, true)
                    SendNUIMessage({
                        action = "openRadarSetup",
                        data   = {
                            deptId  = deptId,
                            coords  = { x = hitCoords.x, y = hitCoords.y, z = hitCoords.z },
                            heading = heading,
                        },
                    })
                    break
                end
            end

            -- ESC = annuler
            if IsControlJustPressed(0, 177) then
                isPlacing = false
                SafeDeleteEntity(preview)
                break
            end
        end
    end)
end)

--- Synchronise les radars actifs depuis le serveur.
RegisterNetEvent("plt_departments:client:syncRadars", function(radars)
    activeRadars = radars

    SendNUIMessage({ action = "syncData", radars = radars })

    -- Supprimer les anciens props
    for _, entity in pairs(radarEntities) do
        SafeDeleteEntity(entity)
    end
    radarEntities = {}

    local RADAR_MODEL = -6978462
    RequestModel(RADAR_MODEL)

    for radarId, radarData in pairs(activeRadars) do
        local obj = CreateObject(RADAR_MODEL,
            radarData.coords.x, radarData.coords.y, radarData.coords.z,
            false, false, false
        )
        SetEntityHeading(obj, radarData.heading)
        FreezeEntityPosition(obj, true)
        radarEntities[radarId] = obj

        -- Ajouter une cible "Désactiver le radar"
        local targetSystem = GetTargetSystem()

        if targetSystem == "ox_target" then
            exports.ox_target:addLocalEntity(obj, {
                {
                    name  = "remove_radar_" .. radarId,
                    label = T("Deactivate Radar"),
                    icon  = "fas fa-trash",
                    distance = 2.0,
                    canInteract = function()
                        return LocalPlayerJob and LocalPlayerJob.dept ~= "none"
                    end,
                    onSelect = function()
                        TriggerServerEvent("plt_departments:server:removeRadar", radarId)
                    end,
                }
            })
        else
            exports["qb-target"]:AddTargetEntity(obj, {
                options = {
                    {
                        type       = "server",
                        event      = "plt_departments:server:removeRadar",
                        icon       = "fas fa-trash",
                        label      = T("deactivate_radar"),
                        radarId    = radarId,
                        canInteract = function()
                            return LocalPlayerJob and LocalPlayerJob.dept ~= "none"
                        end,
                    }
                },
                distance = 2.0,
            })
        end
    end
end)

--- Flash d'écran lors d'une infraction radar.
RegisterNetEvent("plt_departments:client:playRadarFlash", function()
    StartScreenEffect("SuccessNeutral", 0, false)
    Wait(100)
    StopScreenEffect("SuccessNeutral")
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("confirmRadarSetup", function(data, cb)
    SetNuiFocus(false, false)

    -- Générer un nom automatique si vide
    local name = data.name
    if not name or name == "" or name == "Mobile Radar" then
        local streetHash, crossingHash = GetStreetNameAtCoord(data.coords.x, data.coords.y, data.coords.z)
        name = GetStreetNameFromHashKey(streetHash)
        if crossingHash ~= 0 then
            name = name .. " / " .. GetStreetNameFromHashKey(crossingHash)
        end
    end

    TriggerServerEvent("plt_departments:server:registerRadar",
        data.coords, data.heading, data.limit, data.deptId, name
    )
    cb("ok")
end)

RegisterNUICallback("closeRadarSetup", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("removeRadar", function(data, cb)
    TriggerServerEvent("plt_departments:server:removeRadar", data.radarId)
    cb("ok")
end)

RegisterNUICallback("updateRadarField", function(data, cb)
    TriggerServerEvent("plt_departments:server:updateRadarField", data.radarId, data.field, data.value)
    cb("ok")
end)

-- ============================================================
--  Thread : détection de vitesse
-- ============================================================

CreateThread(function()
    local lastViolationTime = 0

    while true do
        local waitMs = 1000
        local ped    = PlayerPedId()
        local vehicle = GetVehiclePedIsIn(ped, false)

        if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
            -- Vérifier si le joueur est en service
            local onDuty = LocalPlayerJob and LocalPlayerJob.dept ~= "none"

            if not onDuty then
                local playerCoords = GetEntityCoords(ped)

                for radarId, radarData in pairs(activeRadars) do
                    local radarPos = vector3(radarData.coords.x, radarData.coords.y, radarData.coords.z)
                    local dist     = #(playerCoords - radarPos)

                    if dist < 20.0 then
                        waitMs = 100
                        local speedKmh = math.floor(GetEntitySpeed(vehicle) * 3.6)
                        local limit    = radarData.limit + 5  -- tolérance de 5 km/h

                        if speedKmh > limit then
                            local now     = GetGameTimer()
                            local elapsed = now - lastViolationTime

                            if elapsed > 5000 then
                                lastViolationTime = now
                                TriggerServerEvent("plt_departments:server:processRadarViolation",
                                    radarId,
                                    NetworkGetNetworkIdFromEntity(vehicle),
                                    speedKmh
                                )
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
--  Initialisation : récupérer les radars actifs au chargement
-- ============================================================

CreateThread(function()
    -- Attendre que le joueur soit chargé
    while not (Framework.GetPlayerData() and Framework.GetPlayerData().citizenid) do
        Wait(100)
    end

    Framework.TriggerCallback("plt_departments:server:getActiveRadars", function(radars)
        activeRadars = radars
        TriggerEvent("plt_departments:client:syncRadars", radars)
    end)
end)
