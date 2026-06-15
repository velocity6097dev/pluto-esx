-- ============================================================
--  client/k9_menu.lua  –  Menu de contrôle K9
-- ============================================================

local isK9MenuOpen = false

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Retourne le premier siège libre dans un véhicule.
--- @param vehicle number
--- @return number|nil
local function GetFirstFreeSeat(vehicle)
    if not vehicle or vehicle == 0 then return nil end
    for _, seat in ipairs({ 1, 2, 0, -1 }) do
        if IsVehicleSeatFree(vehicle, seat) then
            return seat
        end
    end
    return nil
end

--- Fait sortir le chien du véhicule.
local function EjectK9FromVehicle()
    if not currentK9 or not DoesEntityExist(currentK9) then return end
    if not IsPedInAnyVehicle(currentK9, false) then return end

    local veh = GetVehiclePedIsIn(currentK9, false)
    if veh == 0 then return end

    -- Calculer une position de sortie sûre
    local exitPos = GetOffsetFromEntityInWorldCoords(veh, 0.0, -3.2, 0.0)
    local _, groundZ = GetGroundZFor_3dCoord(exitPos.x, exitPos.y, exitPos.z + 6.0, false)
    local finalZ = groundZ and (groundZ + 0.05) or exitPos.z

    SetEntityInvincible(currentK9, true)
    SetPedCanRagdoll(currentK9, false)
    ClearPedTasksImmediately(currentK9)
    TaskLeaveVehicle(currentK9, veh, 16)

    CreateThread(function()
        local deadline = GetGameTimer() + 1800
        while IsPedInAnyVehicle(currentK9, false) and GetGameTimer() < deadline do
            Wait(50)
        end
        SetEntityCoordsNoOffset(currentK9, exitPos.x, exitPos.y, finalZ, false, false, false)
        ClearPedTasks(currentK9)
        Wait(600)
        SetPedCanRagdoll(currentK9, true)
        SetEntityInvincible(currentK9, false)
    end)
end

-- ============================================================
--  Ouverture / fermeture du menu K9
-- ============================================================

--- Ouvre ou ferme le menu K9.
--- @param forceClose boolean?
local function ToggleK9Menu(forceClose)
    if forceClose or isK9MenuOpen then
        isK9MenuOpen = false
        SetNuiFocus(false, false)
        SendNUIMessage({ action = "closeK9Menu" })
        return
    end

    if not LocalPlayerJob or LocalPlayerJob.dept == "none" then return end

    if not currentK9 or not DoesEntityExist(currentK9) then
        Framework.Notify("You don't have a police dog out!", "error")
        return
    end

    isK9MenuOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = "openK9Menu" })
end

-- Keybind F7
RegisterKeyMapping("k9menu", "Open K9 Control Menu", "keyboard", "F7")
RegisterCommand("k9menu", function()
    ToggleK9Menu()
end, false)

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("closeK9Menu", function(data, cb)
    isK9MenuOpen = false
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("k9Action", function(data, cb)
    local action = data.action

    if not currentK9 or not DoesEntityExist(currentK9) then
        Framework.Notify("No police dog found!", "error")
        cb("ok")
        return
    end

    local ped = PlayerPedId()

    if action == "follow" then
        ClearPedTasks(currentK9)
        TaskFollowToOffsetOfEntity(currentK9, ped, 0.5, 0.0, 0.0, 1.0, -1, 1.0, true)
        Framework.Notify("Dog is following.", "primary")

    elseif action == "stay" then
        ClearPedTasks(currentK9)
        TaskStandStill(currentK9, -1)
        Framework.Notify("Dog is staying.", "primary")

    elseif action == "sit" then
        ClearPedTasks(currentK9)
        local dict = "creatures@rottweiler@amb@world_dog_sitting@idle_a"
        RequestAnimDict(dict)
        while not HasAnimDictLoaded(dict) do Wait(0) end
        TaskPlayAnim(currentK9, dict, "idle_b", 8.0, -8.0, -1, 1, 0, false, false, false)
        Framework.Notify("Dog sat down.", "primary")

    elseif action == "lay_down" then
        ClearPedTasks(currentK9)
        local dict = "creatures@rottweiler@amb@sleep_in_kennel@"
        RequestAnimDict(dict)
        while not HasAnimDictLoaded(dict) do Wait(0) end
        TaskPlayAnim(currentK9, dict, "sleep_in_kennel", 8.0, -8.0, -1, 1, 0, false, false, false)
        Framework.Notify("Dog lay down.", "primary")

    elseif action == "bark" then
        local dict = "creatures@rottweiler@amb@world_dog_barking@idle_a"
        RequestAnimDict(dict)
        while not HasAnimDictLoaded(dict) do Wait(0) end
        TaskPlayAnim(currentK9, dict, "idle_a", 8.0, -8.0, -1, 1, 0, false, false, false)
        Framework.Notify("Dog is barking.", "primary")

    elseif action == "attack" then
        local closestPlayer, dist = Framework.GetClosestPlayer()
        if closestPlayer ~= -1 and dist < 10.0 then
            local targetPed = GetPlayerPed(closestPlayer)
            TaskCombatPed(currentK9, targetPed, 0, 16)
            Framework.Notify("K9 is attacking!", "error")
        else
            Framework.Notify("No target nearby!", "error")
        end

    elseif action == "search_veh" then
        local veh = Framework.GetClosestVehicle()
        if veh and veh ~= 0 then
            local vehCoords = GetEntityCoords(veh)
            TaskGoToCoordAnyMeans(currentK9, vehCoords.x, vehCoords.y, vehCoords.z, 1.0, 0, 0, 786603, 3212836864)

            CreateThread(function()
                while true do
                    local k9Coords = GetEntityCoords(currentK9)
                    local dist = #(k9Coords - vehCoords)
                    if dist < 2.5 then
                        ClearPedTasks(currentK9)
                        local dict = "creatures@rottweiler@amb@world_dog_barking@idle_a"
                        RequestAnimDict(dict)
                        while not HasAnimDictLoaded(dict) do Wait(0) end
                        TaskPlayAnim(currentK9, dict, "idle_a", 8.0, -8.0, -1, 1, 0, false, false, false)
                        Wait(3000)
                        Framework.Notify("K9 search complete.", "primary")
                        ClearPedTasks(currentK9)
                        TaskFollowToOffsetOfEntity(currentK9, ped, 0.5, 0.0, 0.0, 1.0, -1, 1.0, true)
                        break
                    end
                    Wait(500)
                end
            end)
        else
            Framework.Notify("No vehicle nearby!", "error")
        end

    elseif action == "toggle_veh" then
        if IsPedInAnyVehicle(currentK9, false) then
            EjectK9FromVehicle()
            Framework.Notify("Dog left the vehicle.", "primary")
        else
            local veh = Framework.GetClosestVehicle()
            if veh and veh ~= 0 then
                local seat = GetFirstFreeSeat(veh)
                if seat then
                    local offset = GetOffsetFromEntityInWorldCoords(veh, 0.0, -3.0, 0.0)
                    SetEntityCoordsNoOffset(currentK9, offset.x, offset.y, offset.z, false, false, false)
                    TaskGoToCoordAnyMeans(currentK9, offset.x, offset.y, offset.z, 2.0, 0, 0, 786603, 3212836864)
                    Wait(250)
                    TaskEnterVehicle(currentK9, veh, -1, seat, 1.0, 1, 0)
                    Framework.Notify("Dog entering vehicle.", "primary")
                else
                    Framework.Notify("No free seats in vehicle!", "error")
                end
            end
        end

    elseif action == "sniff_person" then
        local closestPlayer, dist = Framework.GetClosestPlayer()
        if closestPlayer ~= -1 and dist < 3.0 then
            local targetPed    = GetPlayerPed(closestPlayer)
            local targetCoords = GetEntityCoords(targetPed)
            TaskGoToCoordAnyMeans(currentK9, targetCoords.x, targetCoords.y, targetCoords.z, 1.0, 0, 0, 786603, 3212836864)
            CreateThread(function()
                Wait(2000)
                ClearPedTasks(currentK9)
                TaskFollowToOffsetOfEntity(currentK9, ped, 0.5, 0.0, 0.0, 1.0, -1, 1.0, true)
                Framework.Notify("K9 sniffed the person.", "primary")
            end)
        else
            Framework.Notify("No person nearby!", "error")
        end

    elseif action == "dismiss" then
        TriggerEvent("plt_departments:client:RemoveK9")
        ToggleK9Menu(true)
    end

    cb("ok")
end)

-- ============================================================
--  Événements réseau
-- ============================================================

--- Spawn du chien K9.
RegisterNetEvent("plt_departments:client:SpawnK9", function(data)
    if currentK9 and DoesEntityExist(currentK9) then
        Framework.Notify(T("already_have_dog"), "error")
        return
    end

    local nodeId = data and data.nodeId
    if not nodeId then return end

    Framework.TriggerCallback("plt_departments:server:spawnK9", function(modelHash, spawnCoords)
        if not modelHash or not spawnCoords then return end

        RequestModel(modelHash)
        while not HasModelLoaded(modelHash) do Wait(10) end

        currentK9 = CreatePed(28, modelHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, spawnCoords.h or 0.0, true, true)
        SetPedAsEnemy(currentK9, false)
        SetEntityInvincible(currentK9, false)
        SetPedCanRagdoll(currentK9, true)
        SetModelAsNoLongerNeeded(modelHash)

        -- Suivre le joueur par défaut
        local ped = PlayerPedId()
        TaskFollowToOffsetOfEntity(currentK9, ped, 0.5, 0.0, 0.0, 1.0, -1, 1.0, true)

        Framework.Notify(T("dog_deployed"), "success")
    end, nodeId)
end)

AddEventHandler("plt_departments:client:SpawnK9", function(data)
    TriggerEvent("plt_departments:client:SpawnK9", data)
end)

--- Retrait du chien K9.
RegisterNetEvent("plt_departments:client:RemoveK9", function()
    if currentK9 and DoesEntityExist(currentK9) then
        DeleteEntity(currentK9)
        currentK9 = nil
        Framework.Notify(T("dog_returned"), "primary")
    end
end)

AddEventHandler("plt_departments:client:RemoveK9", function()
    TriggerEvent("plt_departments:client:RemoveK9")
end)

--- Fermeture forcée du menu K9.
RegisterNetEvent("plt_departments:client:closeK9Menu", function()
    ToggleK9Menu(true)
end)
