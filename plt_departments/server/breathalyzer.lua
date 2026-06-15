-- ============================================================
--  server/breathalyzer.lua  –  Éthylotest côté serveur
-- ============================================================

local pendingTests = {}  -- { [officerSrc] = targetSrc }

--- Demande de test d'haleine.
RegisterNetEvent("plt_departments:server:requestBreathTest", function(targetServerId)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    pendingTests[src] = targetServerId

    -- Notifier l'officier et le sujet
    TriggerClientEvent("plt_departments:client:startBreathTest", src, src, false)
    TriggerClientEvent("plt_departments:client:startBreathTest", targetServerId, src, true)
end)

--- Synchronisation de la progression du test.
RegisterNetEvent("plt_departments:server:syncBreathProgress", function(officerId, progress, indicatorPos)
    local src = source
    TriggerClientEvent("plt_departments:client:updateBreathProgress", officerId, progress, indicatorPos)
end)

--- Résultat du test d'haleine.
RegisterNetEvent("plt_departments:server:sendBreathResult", function(officerId, bac)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local targetName = player.name

    -- Envoyer le résultat à l'officier
    TriggerClientEvent("plt_departments:client:breathTestResult", officerId, bac, targetName)

    -- Nettoyer
    pendingTests[officerId] = nil

    -- Si le joueur a de l'alcool dans le sang, déclencher l'animation
    if bac > 0 then
        TriggerClientEvent("plt_departments:client:consumeAlcohol", src)
    end
end)
