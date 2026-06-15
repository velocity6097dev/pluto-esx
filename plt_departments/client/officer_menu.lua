-- ============================================================
--  client/officer_menu.lua  –  Menu officier + menottes + escorte
-- ============================================================

local isOfficerMenuOpen = false

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Supprime une entité si elle existe.
local function SafeDeleteEntity(entity)
    if entity and type(entity) == "number" and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

--- Affiche un texte 3D avec fond semi-transparent.
local function DrawText3DWithBG(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    local len = string.len(text) / 370
    DrawRect(0.0, 0.0125, 0.017 + len, 0.03, 0, 0, 0, 75)
    ClearDrawOrigin()
end

--- Vérifie si le joueur local est dans un département valide.
--- @param playerData table? Données du joueur (optionnel)
--- @return boolean
local function IsInValidDepartment(playerData)
    if not LocalPlayerJob or LocalPlayerJob.dept == "none" then
        return false
    end

    local pd = playerData or Framework.GetPlayerData()
    if not pd then return false end

    if type(GetFrameworkJobFromNodeId) ~= "function" then
        return true
    end

    local deptJob = tostring(GetFrameworkJobFromNodeId(LocalPlayerJob.dept) or ""):lower()
    local pdJob   = tostring((pd.job and pd.job.name) or ""):lower()

    if deptJob == "" or pdJob == "" then return false end
    return deptJob == pdJob
end

-- ============================================================
--  Exports
-- ============================================================

exports("isOfficerMenuOpen", function()
    return isOfficerMenuOpen
end)

exports("OpenOfficerMenu", function()
    if not isOfficerMenuOpen then
        TriggerEvent("plt_departments:client:openOfficerMenu")
    end
end)

exports("ToggleOfficerMenu", function(forceClose)
    TriggerEvent("plt_departments:client:toggleOfficerMenu", forceClose)
end)

exports("RequestCuffPlayer", function(targetServerId, isSoftCuff, isZipTie)
    TriggerServerEvent("plt_departments:server:CuffPlayer",
        targetServerId, true == isSoftCuff, true == isZipTie, "cuff")
end)

exports("RequestUncuffPlayer", function(targetServerId, isSoftCuff)
    TriggerServerEvent("plt_departments:server:CuffPlayer",
        targetServerId, true == isSoftCuff, false, "uncuff")
end)

exports("RequestToggleCuffPlayer", function(targetServerId, isSoftCuff, isZipTie)
    TriggerServerEvent("plt_departments:server:CuffPlayer",
        targetServerId, true == isSoftCuff, true == isZipTie)
end)

exports("RequestSeizeVehicle", function(vehicle, reason, fine)
    if not DoesEntityExist(vehicle) then return end
    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    TriggerServerEvent("plt_departments:server:seizeVehicle",
        netId,
        reason or "No reason provided",
        fine or 0)
end)

-- ============================================================
--  Ouverture / fermeture du menu officier
-- ============================================================

--- Ouvre ou ferme le menu officier.
--- @param forceClose boolean? Si true, force la fermeture
local function ToggleOfficerMenu(forceClose)
    if forceClose or isOfficerMenuOpen then
        isOfficerMenuOpen = false
        SetNuiFocus(false, false)
        SendNUIMessage({ action = "closeOfficerMenu" })
        return
    end

    local pd = Framework.GetPlayerData()
    if not pd then return end
    if not IsInValidDepartment(pd) then return end

    -- Récupérer le label du rang
    local playerName  = pd.name
    local rankLabel   = (pd.job and pd.job.gradeLabel) or "Officer"

    -- Chercher le rang dans les données du département
    if DepartmentData and DepartmentData.nodes then
        local deptId = LocalPlayerJob.dept
        for _, link in ipairs(DepartmentData.links) do
            local neighbor = nil
            if link.from == deptId then neighbor = link.to
            elseif link.to == deptId then neighbor = link.from end

            if neighbor then
                for _, node in ipairs(DepartmentData.nodes) do
                    if node.id == neighbor and node.type == "rank" and node.ranks then
                        for _, rank in ipairs(node.ranks) do
                            if rank.level == LocalPlayerJob.grade then
                                rankLabel = rank.name
                                break
                            end
                        end
                        break
                    end
                end
            end
        end
    end

    isOfficerMenuOpen = true
    SetNuiFocus(true, true)

    -- Pousser les traductions
    SendNUIMessage({
        action       = "updateLocale",
        translations = PLTGetLocaleTable(),
    })

    SendNUIMessage({
        action       = "openOfficerMenu",
        playerName   = playerName,
        myCitizenId  = pd.citizenid,
        rankLabel    = rankLabel,
        radioCodes   = Config.RadioCodes,
        animations   = Config.Animations,
        fakePlayers  = (Config.ShowFakePlayers and Config.FakePlayers) or nil,
    })
end

-- Keybind F6
RegisterKeyMapping("officermenu", "Open Officer Menu", "keyboard", "F6")
RegisterCommand("officermenu", function()
    ToggleOfficerMenu()
end, false)

-- Événements
AddEventHandler("plt_departments:client:openOfficerMenu", function()
    if not isOfficerMenuOpen then ToggleOfficerMenu() end
end)

AddEventHandler("plt_departments:client:toggleOfficerMenu", function(forceClose)
    ToggleOfficerMenu(forceClose)
end)

-- Callback NUI fermeture
RegisterNUICallback("closeOfficerMenu", function(data, cb)
    isOfficerMenuOpen = false
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
--  Système de menottes
-- ============================================================

-- États locaux
local isCuffed       = false
local isEscorting    = false
local isBeingEscorted = false
local isEnteringVeh  = false
local isExitingVeh   = false

--- Démarre l'animation d'escorte pour l'officier.
local function StartEscortAnimation()
    local ped     = PlayerPedId()
    local animDict = "amb@world_human_drinking@coffee@female@base"
    RequestAnimDict(animDict)
    while not HasAnimDictLoaded(animDict) do Wait(10) end
    TaskPlayAnim(ped, animDict, "base", 8.0, 8.0, -1, 51, 0, false, false, false)
end

--- Arrête l'animation d'escorte.
local function StopEscortAnimation()
    local ped = PlayerPedId()
    StopAnimTask(ped, "amb@world_human_drinking@coffee@female@base", "base", 2.0)
end

--- Boucle d'animation d'escorte (officier qui tient le suspect).
--- @param targetServerId number
local function RunEscortLoop(targetServerId)
    local walkDict  = "anim@move_m@prisoner_cuffed"
    local runDict   = "anim@move_m@trash"
    local arrestDict = "mp_arresting"
    local ped       = PlayerPedId()

    while isEscorting do
        local targetPlayer = GetPlayerFromServerId(targetServerId)
        if targetPlayer <= 0 then break end
        local targetPed = GetPlayerPed(targetPlayer)
        if not targetPed then break end

        -- Attacher le suspect à l'officier
        if not IsEntityAttachedToEntity(ped, targetPed) then
            AttachEntityToEntity(ped, targetPed, 11816,
                0.38, 0.4, 0.0, 0.0, 0.0, 0.0,
                false, false, true, true, 2, true)
        end

        -- Adapter l'animation selon le mouvement
        if IsPedWalking(targetPed) then
            if not IsEntityPlayingAnim(ped, walkDict, "walk", 3) then
                RequestAnimDict(walkDict)
                RequestAnimDict(arrestDict)
                while not HasAnimDictLoaded(walkDict) or not HasAnimDictLoaded(arrestDict) do Wait(10) end
                TaskPlayAnim(ped, walkDict, "walk", 8.0, -8, -1, 1, 0.0, false, false, false)
                TaskPlayAnim(ped, arrestDict, "idle", 8.0, -8, -1, 49, 0.0, false, false, false)
            end
        elseif IsPedRunning(targetPed) or IsPedSprinting(targetPed) then
            if not IsEntityPlayingAnim(ped, runDict, "run", 3) then
                RequestAnimDict(runDict)
                RequestAnimDict(arrestDict)
                while not HasAnimDictLoaded(runDict) or not HasAnimDictLoaded(arrestDict) do Wait(10) end
                TaskPlayAnim(ped, runDict, "run", 8.0, -8, -1, 1, 0.0, false, false, false)
                TaskPlayAnim(ped, arrestDict, "idle", 8.0, -8, -1, 49, 0.0, false, false, false)
            end
        else
            if not IsEntityPlayingAnim(ped, arrestDict, "idle", 3) then
                RequestAnimDict(arrestDict)
                while not HasAnimDictLoaded(arrestDict) do Wait(10) end
                TaskPlayAnim(ped, arrestDict, "idle", 8.0, -8, -1, 49, 0.0, false, false, false)
            end
            StopAnimTask(ped, walkDict, "walk", -8.0)
            StopAnimTask(ped, runDict, "run", -8.0)
        end

        Wait(0)
    end

    RemoveAnimDict(walkDict)
    RemoveAnimDict(runDict)
    RemoveAnimDict(arrestDict)
end

-- Événements réseau – escorte
RegisterNetEvent("plt_departments:client:StartOfficerEscort", function()
    StartEscortAnimation()
end)

RegisterNetEvent("plt_departments:client:StopOfficerEscort", function()
    StopEscortAnimation()
end)

-- Gestion de l'état "isEscorted" via StateBag
local myServerId = GetPlayerServerId(PlayerId())
AddStateBagChangeHandler("isEscorted", ("player:%s"):format(myServerId), function(bagName, key, value)
    isBeingEscorted = value

    local ped = PlayerPedId()
    if IsEntityAttached(ped) then
        DetachEntity(ped, true, false)
        StopAnimTask(ped, "anim@move_m@prisoner_cuffed", "walk", -8.0)
        StopAnimTask(ped, "anim@move_m@trash", "run", -8.0)
    end

    if value then
        isEscorting = true
        CreateThread(function()
            RunEscortLoop(value)
        end)
    else
        isEscorting = false
    end
end)

-- Bloquer l'ouverture de porte pendant l'escorte
local isDoorBlocking = false
AddEventHandler("CEventOpenDoor", function()
    if not LocalPlayer.state.blockHandsUp then return end
    if isDoorBlocking then return end
    isDoorBlocking = true
    while IsPedOpeningADoor(PlayerPedId()) do Wait(100) end
    isDoorBlocking = false
    if LocalPlayer.state.blockHandsUp then
        TriggerServerEvent("plt_departments:server:setPlayerEscort",
            GetPlayerServerId(PlayerId()), nil, false, false, nil)
    end
end)

-- ============================================================
--  Menottes – côté client (animation + état)
-- ============================================================

RegisterNetEvent("plt_departments:client:setCuffed", function(cuffed, isSoftCuff, isZipTie)
    local ped = PlayerPedId()
    isCuffed = cuffed

    if cuffed then
        -- Bloquer les actions
        LocalPlayer.state:set("isCuffed", true, true)
        LocalPlayer.state:set("blockHandsUp", true, true)

        -- Animation menottes
        local animDict = "mp_arresting"
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do Wait(10) end
        TaskPlayAnim(ped, animDict, "idle", 8.0, -8.0, -1, 49, 0, false, false, false)
    else
        -- Libérer
        LocalPlayer.state:set("isCuffed", false, true)
        LocalPlayer.state:set("blockHandsUp", false, true)
        ClearPedTasks(ped)
    end
end)

RegisterNetEvent("plt_departments:client:toggleCuffed", function(isSoftCuff, isZipTie)
    local currentState = LocalPlayer.state.isCuffed
    TriggerEvent("plt_departments:client:setCuffed", not currentState, isSoftCuff, isZipTie)
end)

-- ============================================================
--  Mise en véhicule / sortie de véhicule
-- ============================================================

RegisterNetEvent("plt_departments:client:setInVehicle", function(netVehId, seat)
    local veh = NetToVeh(netVehId)
    if not DoesEntityExist(veh) then return end

    local ped = PlayerPedId()
    isEnteringVeh = true
    ClearPedTasks(ped)
    TaskEnterVehicle(ped, veh, 10000, seat, 1.0, 1, 0)

    CreateThread(function()
        local attempts = 0
        while not IsPedInAnyVehicle(ped, false) and attempts < 100 do
            Wait(100)
            attempts = attempts + 1
        end
        isEnteringVeh = false
        if not IsPedInAnyVehicle(ped, false) then
            SetPedIntoVehicle(ped, veh, seat)
        end
    end)
end)

RegisterNetEvent("plt_departments:client:exitVehicle", function()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return end

    local veh = GetVehiclePedIsIn(ped, false)
    isExitingVeh = true
    TaskLeaveVehicle(ped, veh, 16)

    CreateThread(function()
        local attempts = 0
        while IsPedInAnyVehicle(ped, false) and isCuffed and attempts < 100 do
            Wait(100)
            attempts = attempts + 1
        end
        isExitingVeh = false
    end)
end)

-- ============================================================
--  Placement d'objets (cônes, barrières, etc.)
-- ============================================================

local placedObjects  = {}
local isPlacingObject = false
local previewObject  = nil

local PLACEABLE_OBJECTS = {
    spawn_cone    = -1036807324,
    spawn_barrier = -143315610,
    spawn_spikes  = -874338148,
    spawn_light   = -350795026,
}

--- Convertit des angles Euler en vecteur directionnel.
local function EulerToDirection(rot)
    local rad = {
        x = math.rad(rot.x),
        y = math.rad(rot.y),
        z = math.rad(rot.z),
    }
    return {
        x = -math.sin(rad.z) * math.abs(math.cos(rad.x)),
        y =  math.cos(rad.z) * math.abs(math.cos(rad.x)),
        z =  math.sin(rad.x),
    }
end

--- Retourne le point de collision de la caméra.
local function GetCameraAimPoint(distance)
    local rot    = GetGameplayCamRot(2)
    local origin = GetGameplayCamCoord()
    local dir    = EulerToDirection(rot)

    local target = vector3(
        origin.x + dir.x * distance,
        origin.y + dir.y * distance,
        origin.z + dir.z * distance
    )

    local ped    = PlayerPedId()
    local entity = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped

    local handle = StartExpensiveSynchronousShapeTestLosProbe(
        origin.x, origin.y, origin.z,
        target.x, target.y, target.z,
        -1, entity, 0
    )
    local _, hit, hitCoords, _, hitEntity = GetShapeTestResult(handle)
    return hit == 1, hitCoords, hitEntity
end

--- Démarre le mode placement d'un objet.
--- @param objectType string Clé dans PLACEABLE_OBJECTS
RegisterNetEvent("plt_departments:client:startObjectPlacement", function(objectType)
    local model = PLACEABLE_OBJECTS[objectType]
    if not model then return end
    if isPlacingObject then
        if previewObject then
            SafeDeleteEntity(previewObject)
            previewObject = nil
        end
    end

    isPlacingObject = true

    SendNUIMessage({
        action       = "togglePlacementHelp",
        visible      = true,
        header       = T("object_placement_header"),
        confirmLabel = T("place_object"),
        rotateLabel  = T("rotate_object"),
    })

    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    local ped     = PlayerPedId()
    local pos     = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    previewObject = CreateObject(model, pos.x, pos.y, pos.z, false, true, false)
    SetEntityAlpha(previewObject, 150, false)
    SetEntityCollision(previewObject, false, false)

    CreateThread(function()
        while isPlacingObject do
            local hit, hitCoords = GetCameraAimPoint(100.0)
            if hit then
                SetEntityCoords(previewObject, hitCoords.x, hitCoords.y, hitCoords.z)
                PlaceObjectOnGroundProperly(previewObject)
                SetEntityHeading(previewObject, heading)
            end

            -- Rotation
            if IsControlPressed(0, 174) then heading = heading + 2.0
            elseif IsControlPressed(0, 175) then heading = heading - 2.0 end
            if heading >= 360.0 then heading = heading - 360.0 end
            if heading < 0.0 then heading = heading + 360.0 end

            -- Distance check
            local pedCoords = GetEntityCoords(PlayerPedId())
            local dist = hit and #(pedCoords - hitCoords) or 999.0

            if dist > 5.0 then
                SetEntityDrawOutline(previewObject, true)
                SetEntityDrawOutlineColor(255, 0, 0, 255)
            else
                SetEntityDrawOutline(previewObject, false)
            end

            -- Confirmer (E)
            if IsControlJustPressed(0, 38) then
                if dist <= 5.0 and hit then
                    local finalCoords  = GetEntityCoords(previewObject)
                    local finalHeading = GetEntityHeading(previewObject)

                    SafeDeleteEntity(previewObject)
                    previewObject = nil

                    local obj = CreateObject(model, finalCoords.x, finalCoords.y, finalCoords.z, true, true, true)
                    PlaceObjectOnGroundProperly(obj)
                    SetEntityHeading(obj, finalHeading)
                    SetEntityInvincible(obj, true)
                    FreezeEntityPosition(obj, true)
                    table.insert(placedObjects, obj)

                    isPlacingObject = false
                    Framework.Notify(T("object_placed"), "success")
                    SendNUIMessage({ action = "togglePlacementHelp", visible = false })
                else
                    Framework.Notify(T("too_far_away"), "error")
                end
            end

            -- Annuler (G ou Backspace)
            if IsControlJustPressed(0, 47) or IsControlJustPressed(0, 177) then
                SafeDeleteEntity(previewObject)
                previewObject = nil
                isPlacingObject = false
                Framework.Notify(T("placement_cancelled"), "error")
                SendNUIMessage({ action = "togglePlacementHelp", visible = false })
            end

            Wait(0)
        end
    end)
end)

-- Supprimer l'objet le plus proche
RegisterNetEvent("plt_departments:client:removeNearestObject", function()
    local ped    = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local closest = nil
    local closestDist = 5.0

    for i, obj in ipairs(placedObjects) do
        if DoesEntityExist(obj) then
            local dist = #(coords - GetEntityCoords(obj))
            if dist < closestDist then
                closestDist = dist
                closest = i
            end
        end
    end

    if closest then
        SafeDeleteEntity(placedObjects[closest])
        table.remove(placedObjects, closest)
        Framework.Notify(T("object_removed"), "primary")
    else
        Framework.Notify(T("no_objects_nearby"), "error")
    end
end)

-- Supprimer tous les objets placés
RegisterNetEvent("plt_departments:client:clearAllObjects", function()
    for _, obj in ipairs(placedObjects) do
        SafeDeleteEntity(obj)
    end
    placedObjects = {}
    Framework.Notify(T("all_objects_cleared"), "primary")
end)

-- ============================================================
--  Vérification de plaque (DMV)
-- ============================================================

RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.plate or "plate", function(source, args)
    if not IsInValidDepartment() then
        Framework.Notify(T("no_command_permission"), "error")
        return
    end

    local plate = args[1]
    if not plate then
        -- Vérifier le véhicule le plus proche
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh == 0 then
            veh = Framework.GetClosestVehicle()
        end
        if veh and veh ~= 0 then
            plate = Framework.GetPlate(veh)
        end
    end

    if not plate or plate == "" then
        Framework.Notify(T("no_vehicle_nearby"), "error")
        return
    end

    Framework.Notify(T("connecting_dmv"), "primary")
    Framework.TriggerCallback("plt_departments:server:checkPlate", function(result)
        if result then
            SendNUIMessage({
                action = "showPlateResult",
                data   = result,
                title  = T("vehicle_registration"),
            })
        else
            Framework.Notify(T("plate_check_failed"), "error")
        end
    end, plate)
end, false)

-- ============================================================
--  Commandes de saisie de véhicule
-- ============================================================

RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.seize or "seize", function(source, args)
    if not IsInValidDepartment() then
        Framework.Notify(T("no_command_permission"), "error")
        return
    end

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        veh = Framework.GetClosestVehicle()
    end

    if not veh or veh == 0 then
        Framework.Notify(T("no_vehicle_nearby"), "error")
        return
    end

    local reason = table.concat(args, " ")
    if reason == "" then reason = "No reason provided" end

    local netId = NetworkGetNetworkIdFromEntity(veh)
    TriggerServerEvent("plt_departments:server:seizeVehicle", netId, reason, 0)
end, false)
