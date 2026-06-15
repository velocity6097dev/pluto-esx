-- ============================================================
--  client/breathalyzer.lua  –  Éthylotest
-- ============================================================

-- ============================================================
--  Événements réseau
-- ============================================================

--- Déclenché quand l'officier utilise l'éthylotest (item).
RegisterNetEvent("plt_departments:client:useBreathalyzer", function()
    local closestPlayer, dist = Framework.GetClosestPlayer()
    if closestPlayer ~= -1 and dist < 2.0 then
        local targetServerId = GetPlayerServerId(closestPlayer)
        TriggerServerEvent("plt_departments:server:requestBreathTest", targetServerId)
        Framework.Notify("Requesting breath test from nearest person...", "primary")
    else
        Framework.Notify(T("no_one_nearby"), "error")
    end
end)

--- Démarre le test d'haleine (côté joueur testé ou officier).
--- @param officerId number  Source de l'officier
--- @param isPlayer boolean  true = ce joueur est le sujet du test
RegisterNetEvent("plt_departments:client:startBreathTest", function(officerId, isPlayer)
    SetNuiFocus(isPlayer, isPlayer)
    SendNUIMessage({
        action   = "openBreathalyzer",
        officerId = officerId,
        isPlayer  = isPlayer,
    })

    -- Animation de souffler si c'est le joueur testé
    if isPlayer then
        local ped      = PlayerPedId()
        local animDict = "mp_player_int_upperfinger"
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do Wait(10) end
        TaskPlayAnim(ped, animDict, "mp_player_int_upperfinger",
            8.0, -8.0, -1, 49, 0, false, false, false)
    end
end)

--- Mise à jour de la progression du test.
--- @param progress number  0.0 – 1.0
--- @param indicatorPos number  Position de l'indicateur
RegisterNetEvent("plt_departments:client:updateBreathProgress", function(progress, indicatorPos)
    SendNUIMessage({
        action       = "syncBreathProgress",
        progress     = progress,
        indicatorPos = indicatorPos,
    })
end)

--- Résultat du test d'haleine.
--- @param result number  Taux d'alcool (0.0 = négatif)
--- @param targetName string  Nom du sujet
RegisterNetEvent("plt_departments:client:breathTestResult", function(result, targetName)
    SendNUIMessage({
        action     = "showBreathResult",
        result     = result,
        targetName = targetName,
    })
end)

--- Animation de consommation d'alcool.
RegisterNetEvent("plt_departments:client:consumeAlcohol", function()
    local ped      = PlayerPedId()
    local animDict = "amb@world_human_drinking@coffee@male@base"
    local animName = "base"

    RequestAnimDict(animDict)
    while not HasAnimDictLoaded(animDict) do Wait(0) end

    TaskPlayAnim(ped, animDict, animName, 8.0, 8.0, 5000, 49, 0, false, false, false)
    Wait(5000)
    StopAnimTask(ped, animDict, animName, 1.0)

    -- Effet d'ivresse temporaire
    ShakeGameplayCam("DRUNK_SHAKE", 1.0)
    SetTimeout(30000, function()
        StopGameplayCamShaking(true)
    end)
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

--- Synchronisation de la progression (joueur → serveur → officier).
RegisterNUICallback("syncBreathProgress", function(data, cb)
    TriggerServerEvent("plt_departments:server:syncBreathProgress",
        data.officerId, data.progress, data.indicatorPos)
    cb("ok")
end)

--- Test terminé : envoyer le résultat au serveur.
RegisterNUICallback("breathalyzerComplete", function(data, cb)
    SetNuiFocus(false, false)

    local officerId = data.officerId
    local success   = data.success
    local bac       = 0.0

    if success then
        -- Générer un taux aléatoire entre 0 et 0.25
        bac = math.random(0, 25) / 100
    end

    TriggerServerEvent("plt_departments:server:sendBreathResult", officerId, bac)

    -- Arrêter l'animation
    local ped = PlayerPedId()
    StopAnimTask(ped, "mp_player_int_upperfinger", "mp_player_int_upperfinger", 1.0)

    cb("ok")
end)

--- Fermeture de l'éthylotest.
RegisterNUICallback("closeBreathalyzer", function(data, cb)
    SetNuiFocus(false, false)
    local ped = PlayerPedId()
    StopAnimTask(ped, "mp_player_int_upperfinger", "mp_player_int_upperfinger", 1.0)
    cb("ok")
end)
