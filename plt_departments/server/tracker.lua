-- ============================================================
--  server/tracker.lua  –  Traceurs GPS côté serveur
-- ============================================================

local activeTrackers = {}  -- { [plate] = { plate, model, placedBy, coords } }

-- ============================================================
--  Usable item
-- ============================================================

Framework.RegisterUsableItem("gps_tracker", function(src)
    TriggerClientEvent("plt_departments:client:useGPSTracker", src)
end)

-- ============================================================
--  Événements réseau
-- ============================================================

--- Placer un traceur sur un véhicule.
RegisterNetEvent("plt_departments:server:placeTracker", function(plate, model)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    -- Retirer l'item traceur
    if not Inventory.RemoveItem(src, "gps_tracker", 1) then
        Framework.Notify(src, "You don't have a GPS tracker!", "error")
        return
    end

    activeTrackers[plate] = {
        plate     = plate,
        model     = model,
        placedBy  = player.citizenid,
        placedAt  = os.time(),
        coords    = nil,
    }

    Framework.Notify(src, "GPS tracker placed on vehicle [" .. plate .. "]", "success")
end)

--- Retirer un traceur.
RegisterNetEvent("plt_departments:server:removeTracker", function(plate)
    local src = source
    activeTrackers[plate] = nil
    Framework.Notify(src, "Tracker removed.", "primary")
end)

--- Demander la liste des traceurs (met à jour les coordonnées).
RegisterNetEvent("plt_departments:server:getTrackers", function()
    local src = source

    -- Mettre à jour les coordonnées des véhicules tracés
    for plate, tracker in pairs(activeTrackers) do
        -- Chercher le véhicule par plaque
        local vehicles = GetAllVehicles()
        for _, veh in ipairs(vehicles) do
            local vehPlate = GetVehicleNumberPlateText(veh):gsub("%s+", "")
            if vehPlate == plate:gsub("%s+", "") then
                local coords = GetEntityCoords(veh)
                tracker.coords = { x = coords.x, y = coords.y, z = coords.z }
                break
            end
        end
    end

    TriggerClientEvent("plt_departments:client:receiveTrackers", src, activeTrackers)
end)
