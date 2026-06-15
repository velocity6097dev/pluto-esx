-- ============================================================
--  server/dispatch.lua  –  Dispatch côté serveur
-- ============================================================

-- Les appels dispatch sont gérés dans server/main.lua
-- Ce fichier peut contenir des fonctions supplémentaires si nécessaire

--- Crée un appel dispatch et le diffuse aux officiers en service.
--- Peut être appelé depuis d'autres ressources via exports.
local function CreateDispatchCall(callData, sourceDept)
    if not callData then return end

    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        -- Diffuser à tous les joueurs en service (ou filtrer par département)
        TriggerClientEvent("plt_departments:client:addDispatchCall", pid, callData)
    end
end

exports("CreateDispatchCall", CreateDispatchCall)
