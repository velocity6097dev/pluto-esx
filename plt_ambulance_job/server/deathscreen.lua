-- ============================================================
--  server/deathscreen.lua  –  Gestion mort / réanimation serveur
-- ============================================================

-- Déclenché quand le joueur demande à être réanimé (bleed-out côté client)
RegisterNetEvent("amb_server:bleedOut", function()
    local src = source

    if playerDowned then
        playerDowned[src] = false
    end

    Framework.SetDeathStatus(src, false)

    if playerInjuries then
        playerInjuries[src] = GetDefaultInjuries()
    end

    -- Téléporter à l'hôpital si configuré
    local spawnCoords = Config.Medical and Config.Medical.HospitalSpawn
    if spawnCoords then
        TriggerClientEvent("amb_client:teleportToHospital", src, spawnCoords)
    end

    TriggerClientEvent("amb_client:setDowned", src, false, 0)
    TriggerClientEvent("amb_client:onPlayerRevive", src)
    TriggerClientEvent("amb_client:resetInjuries", src)

    Framework.Notify(src, "You have been transported to the hospital.", "info")
end)
