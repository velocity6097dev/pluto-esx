-- ============================================================
--  server/doors.lua  –  Gestion des portes
-- ============================================================

local doorStates = {}  -- { [nodeId] = locked (bool) }

--- Basculer l'état d'une porte.
RegisterNetEvent("plt_departments:s5", function(nodeId, locked)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    doorStates[nodeId] = locked

    -- Synchroniser avec tous les clients
    TriggerClientEvent("plt_departments:client:updateDoor", -1, nodeId, locked)
end)

--- Récupérer l'état de toutes les portes.
Framework.CreateCallback("plt_departments:server:getDoorStates", function(src, cb)
    cb(doorStates)
end)

--- Sync au chargement du joueur.
AddEventHandler("playerSpawned", function()
    local src = source
    SetTimeout(3000, function()
        for nodeId, locked in pairs(doorStates) do
            TriggerClientEvent("plt_departments:client:updateDoor", src, nodeId, locked)
        end
    end)
end)
