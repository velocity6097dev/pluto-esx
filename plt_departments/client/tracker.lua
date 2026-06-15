-- ============================================================
--  client/tracker.lua  –  Traceur GPS
-- ============================================================

-- ============================================================
--  Placement d'un traceur
-- ============================================================

--- Lance la barre de progression pour placer un traceur sur un véhicule.
--- @param plate string  Plaque du véhicule
--- @param model string  Modèle du véhicule
local function PlaceTrackerOnVehicle(plate, model)
    Framework.Progressbar(
        "place_tracker",
        "PLACING GPS TRACKER...",
        5000,
        false,
        true,
        {
            disableMovement    = true,
            disableCarMovement = true,
            disableMouse       = false,
            disableCombat      = true,
        },
        {
            animDict = "amb@medic@standing@tendtodead@base",
            animName = "base",
            flags    = 1,
        },
        {},
        {},
        function()
            -- Succès
            TriggerServerEvent("plt_departments:server:placeTracker", plate, model)
        end,
        function()
            -- Annulé
            Framework.Notify("Placement cancelled.", "error")
        end
    )
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Déclenché quand l'item GPS Tracker est utilisé.
RegisterNetEvent("plt_departments:client:useGPSTracker", function()
    local ped    = PlayerPedId()
    local coords = GetEntityCoords(ped)

    -- Chercher le véhicule le plus proche
    local veh = GetClosestVehicle(coords.x, coords.y, coords.z, 3.5, 0, 71)
    if not veh or veh == 0 then
        Framework.Notify("No vehicle nearby.", "error")
        return
    end

    local plate = GetVehicleNumberPlateText(veh)
    local model = GetDisplayNameFromVehicleModel(GetEntityModel(veh))

    PlaceTrackerOnVehicle(plate, model)
end)

--- Réception de la liste des traceurs actifs.
RegisterNetEvent("plt_departments:client:receiveTrackers", function(trackers)
    SendNUIMessage({
        action   = "receiveTrackers",
        trackers = trackers,
    })
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

--- Localiser un véhicule tracé.
RegisterNUICallback("locateTrackedVehicle", function(data, cb)
    local plate  = data.plate
    local coords = data.coords

    if not coords then
        Framework.Notify("Vehicle signal lost.", "error")
        cb("error")
        return
    end

    Framework.Notify("Vehicle [" .. plate .. "] located.", "success")

    -- Créer un blip temporaire
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 161)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 1.2)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Tracked Vehicle [" .. plate .. "]")
    EndTextCommandSetBlipName(blip)
    SetBlipRoute(blip, true)

    -- Supprimer le blip après 15 secondes
    SetTimeout(15000, function()
        RemoveBlip(blip)
    end)

    cb("ok")
end)

--- Retirer un traceur.
RegisterNUICallback("removeTracker", function(data, cb)
    TriggerServerEvent("plt_departments:server:removeTracker", data.plate)
    cb("ok")
end)

--- Demander la liste des traceurs.
RegisterNUICallback("getTrackers", function(data, cb)
    TriggerServerEvent("plt_departments:server:getTrackers")
    cb("ok")
end)
