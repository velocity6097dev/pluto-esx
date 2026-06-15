-- ============================================================
--  server/radio.lua  –  Système radio des départements
-- ============================================================

local playerFrequencies = {}  -- { [src] = freq }

-- ============================================================
--  Événements réseau
-- ============================================================

--- Rejoindre une fréquence radio.
RegisterNetEvent("plt_departments:s6", function(freq)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    playerFrequencies[src] = freq

    Framework.Notify(src, T("joined_freq", { freq = freq }), "success")

    -- Intégration pma-voice si disponible
    if GetResourceState("pma-voice") == "started" then
        pcall(function()
            exports["pma-voice"]:setPlayerRadioChannel(src, freq)
        end)
    end
end)

--- Quitter la fréquence radio.
RegisterNetEvent("plt_departments:s7", function()
    local src = source
    playerFrequencies[src] = nil
    Framework.Notify(src, T("disconnected_freq"), "primary")

    if GetResourceState("pma-voice") == "started" then
        pcall(function()
            exports["pma-voice"]:setPlayerRadioChannel(src, 0)
        end)
    end
end)

--- Déplacer un joueur vers une fréquence (boss action).
RegisterNetEvent("plt_departments:s8", function(freq)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    playerFrequencies[src] = freq
    Framework.Notify(src, T("moved_to_freq", { freq = freq }), "primary")

    if GetResourceState("pma-voice") == "started" then
        pcall(function()
            exports["pma-voice"]:setPlayerRadioChannel(src, freq)
        end)
    end
end)

--- Nettoyage à la déconnexion.
AddEventHandler("playerDropped", function()
    local src = source
    playerFrequencies[src] = nil
end)
