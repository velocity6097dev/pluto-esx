-- ============================================================
--  server/dispatch.lua  –  Système de dispatch EMS
-- ============================================================

local dispatchCalls = {}   -- historique des appels

-- Reçoit un appel de dispatch depuis un client et le diffuse aux EMS
RegisterNetEvent("amb_server:sendDispatchCall", function(data)
    local src = source
    if not data then return end

    local player = Framework.GetPlayer(src)
    local name   = player and player.name or "Unknown"

    local call = {
        id           = #dispatchCalls + 1,
        title        = data.title        or "EMS Call",
        coords       = data.coords       or { x = 0, y = 0 },
        locationName = data.locationName or "Unknown Location",
        caller       = name,
        time         = os.date("%H:%M"),
    }

    table.insert(dispatchCalls, call)

    -- Diffuser à tous les EMS en service
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        if IsEMSJob(pid) then
            TriggerClientEvent("amb_client:addDispatchCall", pid, call)
        end
    end
end)

-- Callback : récupérer l'historique des appels
Framework.CreateCallback("amb_server:getDispatchCalls", function(src, cb)
    cb(dispatchCalls)
end)
