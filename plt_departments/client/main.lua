-- ============================================================
--  client/main.lua  –  Logique principale client
-- ============================================================

-- Vérification de la lib client
if not PLTLibClient or not PLTLibClient.RegisterCoreCallbacks then
    error("plt_departments client lib missing: lib/client/lib.lua")
end

-- ============================================================
--  Variables locales
-- ============================================================

local registeredTargetZones = {}   -- { [zoneKey] = zoneId/true }
local doorObjects           = {}   -- { [nodeId] = entityHandle }
local k9BedObjects          = {}   -- { [nodeId] = entityHandle }
local interactionPeds       = {}   -- { [nodeId] = entityHandle }
local interactionPedCoords  = {}   -- { [nodeId] = coords }

local currentArmoryNodeId   = nil
local savedCivilianClothes  = nil  -- Sauvegarde des vêtements civils

-- Référence globale au chien K9 actif
currentK9 = nil

-- ============================================================
--  Données de session
-- ============================================================

DepartmentData = {
    nodes = {},
    links = {},
}

LocalPlayerJob = {
    dept   = "none",
    grade  = 0,
    onDuty = false,
}

-- ============================================================
--  Exports de lecture d'état
-- ============================================================

exports("GetLocalPlayerJob",   function() return LocalPlayerJob end)
exports("IsPlayerOnDuty",      function() return LocalPlayerJob.onDuty end)
exports("GetPlayerDepartment", function() return LocalPlayerJob.dept end)
exports("GetPlayerGrade",      function() return LocalPlayerJob.grade end)

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Retourne le système de target configuré.
--- @return string "ox_target" | "qb-target"
local function GetTargetSystem()
    if Config and Config.Target then
        local t = tostring(Config.Target):lower()
        if t == "qb-target" or t == "qb_target" then return "qb-target" end
        if t == "ox_target" or t == "ox-target" then return "ox_target" end
    end
    if GetResourceState("ox_target") == "started" then return "ox_target" end
    if GetResourceState("qb-target") == "started" then return "qb-target" end
    return "ox_target"
end

--- Supprime une entité si elle existe.
--- @param entity number
local function SafeDeleteEntity(entity)
    if entity and type(entity) == "number" and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

--- Affiche un texte 3D dans le monde.
local function DrawText3DWorld(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(1)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

--- Formate un label de nœud (snake_case → Title Case).
--- @param nodeId string
--- @param fallback string
--- @param noParens boolean?
--- @return string
local function FormatNodeLabel(nodeId, fallback, noParens)
    if not nodeId or nodeId == "" then
        return T(fallback)
    end

    -- Vérifier si c'est un label spécial (new location, new department, etc.)
    local specialPrefixes = {
        "new location", "new department", "new boss", "new vehicle",
        "new armory", "new door", "new rank", "new permission"
    }
    local lowerNodeId = nodeId:lower()
    for _, prefix in ipairs(specialPrefixes) do
        if lowerNodeId:find(prefix) then
            return T(fallback)
        end
    end

    -- Si nodeId == fallback (insensible à la casse), retourner la traduction
    if lowerNodeId == fallback:lower() then
        return T(fallback)
    end

    -- Formater le nodeId en Title Case
    local formatted = nodeId:gsub("_", " "):gsub("(%a)([%w_']*)", function(a, b)
        return a:upper() .. b:lower()
    end)

    if noParens then
        return T(nodeId)
    end

    return T(nodeId) .. " (" .. T(fallback) .. ")"
end

-- ============================================================
--  Gestion des zones de target
-- ============================================================

--- Supprime toutes les zones de target enregistrées.
local function ClearAllTargetZones()
    local targetSystem = GetTargetSystem()

    if targetSystem == "qb-target" then
        for key, _ in pairs(registeredTargetZones) do
            if type(key) == "string" and key:find("plt_dept_") then
                pcall(function()
                    exports["qb-target"]:RemoveZone(key)
                end)
            end
        end
    elseif targetSystem == "ox_target" then
        for _, zoneId in pairs(registeredTargetZones) do
            if type(zoneId) == "number" or type(zoneId) == "string" then
                pcall(function()
                    exports.ox_target:removeZone(zoneId)
                end)
            end
        end
    end

    registeredTargetZones = {}
end

--- Enregistre une zone de target pour un nœud.
--- @param nodeId string
--- @param locType string
--- @param coords table {x, y, z, h?}
--- @param label string
--- @param job string
--- @param entity number? Entité optionnelle (pour attacher la zone)
local function RegisterTargetZone(nodeId, locType, coords, label, job, entity)
    local zoneKey = "plt_dept_" .. nodeId .. "_" .. locType
    local targetSystem = GetTargetSystem()

    -- Supprimer l'ancienne zone si elle existe
    if registeredTargetZones[zoneKey] then
        if targetSystem == "ox_target" then
            pcall(function() exports.ox_target:removeZone(registeredTargetZones[zoneKey]) end)
        elseif targetSystem == "qb-target" then
            pcall(function() exports["qb-target"]:RemoveZone(zoneKey) end)
        end
        registeredTargetZones[zoneKey] = nil
    end

    -- Construire les options
    local canInteract = function()
        local pd = Framework.GetPlayerData()
        if not pd then return false end
        local onDuty = (LocalPlayerJob and LocalPlayerJob.onDuty) or (pd.job and pd.job.onduty)
        local dept   = (LocalPlayerJob and LocalPlayerJob.dept) or "none"
        local jobName = (pd.job and pd.job.name) or "none"

        if tostring(dept) ~= tostring(job) then return false end

        -- Ces types sont accessibles même hors service
        if locType == "duty" or locType == "boss_menu" or locType == "garage"
            or locType == "helipad" or locType == "impound" or locType == "stash" then
            return true
        end
        return true
    end

    local options = {}

    -- Icônes par type
    local icons = {
        duty      = "fas fa-user-shield",
        stash     = "fas fa-box-open",
        garage    = "fas fa-car",
        helipad   = "fas fa-helicopter",
        armory    = "fas fa-gun",
        impound   = "fas fa-truck-pickup",
        boss_menu = "fas fa-briefcase",
    }

    if locType == "wardrobe_node" then
        table.insert(options, {
            type        = "client",
            event       = "plt_departments:client:ApplyUniform",
            icon        = "fas fa-tshirt",
            label       = T("put_on_uniform"),
            nodeId      = nodeId,
            canInteract = canInteract,
        })
        table.insert(options, {
            type        = "client",
            event       = "plt_departments:client:RestoreCivilian",
            icon        = "fas fa-user",
            label       = T("take_off_uniform"),
            canInteract = canInteract,
        })
    elseif locType == "k9" then
        table.insert(options, {
            type        = "client",
            event       = "plt_departments:client:SpawnK9",
            icon        = "fas fa-dog",
            label       = T("spawn_k9"),
            nodeId      = nodeId,
            job         = job,
            canInteract = canInteract,
        })
        table.insert(options, {
            type        = "client",
            event       = "plt_departments:client:RemoveK9",
            icon        = "fas fa-times",
            label       = T("remove_k9"),
            canInteract = canInteract,
        })
    else
        table.insert(options, {
            type        = "client",
            event       = "plt_departments:c1",
            icon        = icons[locType] or "fas fa-hand-pointer",
            label       = label,
            locType     = locType,
            job         = job,
            nodeId      = nodeId,
            coords      = coords,
            canInteract = canInteract,
        })
    end

    if #options == 0 then return end

    local distance = 3.0

    -- Attacher à une entité si fournie
    if entity and DoesEntityExist(entity) then
        if targetSystem == "ox_target" then
            local oxOptions = {}
            for _, opt in ipairs(options) do
                table.insert(oxOptions, {
                    icon        = opt.icon,
                    label       = opt.label,
                    distance    = distance,
                    canInteract = opt.canInteract,
                    onSelect    = function()
                        if opt.type == "client" then
                            TriggerEvent(opt.event, opt)
                        else
                            TriggerServerEvent(opt.event, opt)
                        end
                    end,
                })
            end
            exports.ox_target:addLocalEntity(entity, oxOptions)
        elseif targetSystem == "qb-target" then
            local qbOptions = {}
            for _, opt in ipairs(options) do
                table.insert(qbOptions, {
                    type        = opt.type or "client",
                    event       = opt.event or "",
                    icon        = opt.icon,
                    label       = opt.label,
                    canInteract = opt.canInteract,
                    action      = function()
                        if opt.event and opt.event ~= "" then
                            if opt.type == "client" then
                                TriggerEvent(opt.event, opt)
                            else
                                TriggerServerEvent(opt.event, opt)
                            end
                        end
                    end,
                })
            end
            exports["qb-target"]:AddTargetEntity(entity, { options = qbOptions, distance = distance })
        end
        return
    end

    -- Zone sphérique / box
    if targetSystem == "ox_target" then
        local oxOptions = {}
        for _, opt in ipairs(options) do
            table.insert(oxOptions, {
                icon        = opt.icon,
                label       = opt.label,
                distance    = distance,
                canInteract = opt.canInteract,
                onSelect    = function()
                    if opt.type == "client" then
                        TriggerEvent(opt.event, opt)
                    else
                        TriggerServerEvent(opt.event, opt)
                    end
                end,
            })
        end
        local zoneId = exports.ox_target:addSphereZone({
            coords   = vector3(coords.x, coords.y, coords.z),
            radius   = 1.2,
            debug    = false,
            options  = oxOptions,
            distance = distance,
        })
        registeredTargetZones[zoneKey] = zoneId

    elseif targetSystem == "qb-target" then
        local qbOptions = {}
        for _, opt in ipairs(options) do
            table.insert(qbOptions, {
                type        = opt.type or "client",
                event       = opt.event or "",
                icon        = opt.icon,
                label       = opt.label,
                canInteract = opt.canInteract,
                action      = function()
                    if opt.event and opt.event ~= "" then
                        if opt.type == "client" then
                            TriggerEvent(opt.event, opt)
                        else
                            TriggerServerEvent(opt.event, opt)
                        end
                    end
                end,
            })
        end
        exports["qb-target"]:AddBoxZone(
            zoneKey,
            vector3(coords.x, coords.y, coords.z),
            1.5, 1.5,
            {
                name     = zoneKey,
                heading  = coords.h or 0.0,
                debugPoly = false,
                minZ     = coords.z - 1.0,
                maxZ     = coords.z + 1.0,
                useZ     = true,
            },
            { options = qbOptions, distance = distance }
        )
        registeredTargetZones[zoneKey] = true
    end
end

-- ============================================================
--  Événement d'interaction (déclenché par les zones de target)
-- ============================================================

RegisterNetEvent("plt_departments:c1", function(data)
    PLTLibClient.HandleInteract(data)
end)

AddEventHandler("plt_departments:c1", function(data)
    PLTLibClient.HandleInteract(data)
end)

-- ============================================================
--  Gestion des vêtements
-- ============================================================

--- Sauvegarde les vêtements civils actuels du joueur.
local function SaveCivilianClothes()
    local ped = PlayerPedId()
    savedCivilianClothes = { props = {} }
    for i = 0, 11 do
        savedCivilianClothes[i] = {
            drawable = GetPedDrawableVariation(ped, i),
            texture  = GetPedTextureVariation(ped, i),
            palette  = GetPedPaletteVariation(ped, i),
        }
    end
    for i = 0, 7 do
        savedCivilianClothes.props[i] = {
            drawable = GetPedPropIndex(ped, i),
            texture  = GetPedPropTextureIndex(ped, i),
        }
    end
end

--- Restaure les vêtements civils sauvegardés.
local function RestoreCivilianClothes()
    local ped = PlayerPedId()
    if not savedCivilianClothes then
        -- Fallback : recharger le skin via le framework
        if Framework.Type == "qb" then
            TriggerEvent("qb-clothing:client:loadPlayerSkin")
        elseif Framework.Type == "esx" then
            Framework.Core.TriggerServerCallback("esx_skin:getPlayerSkin", function(skin)
                TriggerEvent("skinchanger:loadSkin", skin)
            end)
        end
        return
    end

    for i = 0, 11 do
        local comp = savedCivilianClothes[i]
        if comp then
            SetPedComponentVariation(ped, i, comp.drawable, comp.texture, comp.palette)
        end
    end
    for i = 0, 7 do
        local prop = savedCivilianClothes.props[i]
        if prop then
            if prop.drawable == -1 then
                ClearPedProp(ped, i)
            else
                SetPedPropIndex(ped, i, prop.drawable, prop.texture, true)
            end
        end
    end
    savedCivilianClothes = nil
end

--- Applique l'uniforme du rang actuel.
RegisterNetEvent("plt_departments:client:ApplyUniform", function(data)
    local nodeId = data and data.nodeId
    if not nodeId then return end

    Framework.TriggerCallback("plt_departments:server:getUniform", function(outfit)
        if not outfit then
            Framework.Notify(T("no_outfits_rank"), "error")
            return
        end
        SaveCivilianClothes()
        local ped = PlayerPedId()
        for comp, val in pairs(outfit) do
            if type(comp) == "number" then
                SetPedComponentVariation(ped, comp, val.drawable, val.texture, val.palette or 0)
            end
        end
        if outfit.props then
            for i, prop in pairs(outfit.props) do
                if prop.drawable == -1 then
                    ClearPedProp(ped, tonumber(i))
                else
                    SetPedPropIndex(ped, tonumber(i), prop.drawable, prop.texture, true)
                end
            end
        end
        Framework.Notify(T("uniform_applied"), "success")
    end, nodeId)
end)

AddEventHandler("plt_departments:client:ApplyUniform", function(data)
    TriggerEvent("plt_departments:client:ApplyUniform", data)
end)

--- Restaure les vêtements civils.
RegisterNetEvent("plt_departments:client:RestoreCivilian", function()
    RestoreCivilianClothes()
    Framework.Notify(T("civilian_clothes_restored"), "primary")
end)

AddEventHandler("plt_departments:client:RestoreCivilian", function()
    TriggerEvent("plt_departments:client:RestoreCivilian")
end)

-- ============================================================
--  Notifications
-- ============================================================

RegisterNetEvent("plt_departments:client:Notify", function(key, notifType, title)
    if not Config.ShowNotifications then return end

    if not title then
        title = T("notification_title")
        if notifType == "error" then
            title = T("attention_title")
        elseif notifType == "success" then
            title = T("success_title")
        elseif notifType == "primary" then
            title = T("info_title")
        end
    end

    SendNUIMessage({
        action  = "showNotification",
        title   = title,
        message = T(key),
    })
end)

-- ============================================================
--  Synchronisation des données du département
-- ============================================================

RegisterNetEvent("plt_departments:client:syncDepartmentData", function(data)
    if not data then return end
    DepartmentData = data

    -- Nettoyer les anciennes zones
    ClearAllTargetZones()

    -- Reconstruire les zones de target
    if data.nodes then
        for _, node in ipairs(data.nodes) do
            if node.coords and node.type then
                local label = FormatNodeLabel(node.id, node.type)
                RegisterTargetZone(node.id, node.type, node.coords, label, node.dept or "none")
            end
        end
    end

    -- Envoyer les données à la NUI
    SendNUIMessage({
        action = "syncData",
        data   = data,
    })
end)

--- Mise à jour du job local du joueur.
RegisterNetEvent("plt_departments:client:updateJob", function(jobData)
    if not jobData then return end
    LocalPlayerJob = {
        dept   = jobData.dept   or "none",
        grade  = jobData.grade  or 0,
        onDuty = jobData.onDuty or false,
    }
    SendNUIMessage({
        action = "updateJob",
        job    = LocalPlayerJob,
    })
end)

-- ============================================================
--  Gestion des portes
-- ============================================================

RegisterNetEvent("plt_departments:client:updateDoor", function(nodeId, locked)
    local obj = doorObjects[nodeId]
    if obj and DoesEntityExist(obj) then
        if locked then
            SetEntityAsMissionEntity(obj, true, true)
            FreezeEntityPosition(obj, true)
        else
            FreezeEntityPosition(obj, false)
        end
    end
    Framework.Notify(locked and T("door_locked") or T("door_unlocked"), "primary")
end)

-- ============================================================
--  Gestion du lit K9 (prop)
-- ============================================================

--- Supprime le prop du lit K9 actif (macintosh).
function RemoveMacintosh(coords)
    SafeDeleteEntity(doorObjects["macintosh"])
    doorObjects["macintosh"] = nil

    if coords then
        local existing = GetClosestObjectOfType(coords.x, coords.y, coords.z, 2.0, -1853013031, false, false, false)
        SafeDeleteEntity(existing)
    end
end

--- Supprime tous les lits K9.
function RemoveK9Beds()
    for nodeId, entity in pairs(k9BedObjects) do
        if type(entity) == "number" then
            SafeDeleteEntity(entity)
        end
        k9BedObjects[nodeId] = "canceled"
    end
end

--- Supprime tous les peds d'interaction.
function RemoveInteractionPeds()
    for _, entity in pairs(interactionPeds) do
        if type(entity) == "number" then
            SafeDeleteEntity(entity)
        end
    end
    interactionPeds = {}
    interactionPedCoords = {}
end

--- Spawn le prop du lit K9 à une position.
--- @param coords table {x, y, z, h?}
function SpawnMacintosh(coords)
    RemoveMacintosh(coords)
    if not coords then return end

    local pos = type(coords) == "vector3"
        and { x = coords.x, y = coords.y, z = coords.z }
        or coords

    local model = -1853013031
    CreateThread(function()
        RequestModel(model)
        local attempts = 0
        while not HasModelLoaded(model) and attempts < 100 do
            Wait(10)
            attempts = attempts + 1
        end
        if HasModelLoaded(model) then
            local obj = CreateObject(model, pos.x, pos.y, pos.z - 1.0, false, false, false)
            doorObjects["macintosh"] = obj
            SetEntityHeading(obj, pos.h or 0.0)
            PlaceObjectOnGroundProperly(obj)
            SetEntityHeading(obj, pos.h or 0.0)
            FreezeEntityPosition(obj, true)
            SetEntityInvincible(obj, true)
        end
    end)
end

--- Spawn un lit K9 pour un nœud.
--- @param nodeId string
--- @param coords table
--- @param job string?
--- @param label string?
local function SpawnK9Bed(nodeId, coords, job, label)
    if not coords then return end

    -- Supprimer l'ancien
    if k9BedObjects[nodeId] then
        if type(k9BedObjects[nodeId]) == "number" then
            SafeDeleteEntity(k9BedObjects[nodeId])
        end
    end

    -- Supprimer l'existant à cette position
    local existing = GetClosestObjectOfType(coords.x, coords.y, coords.z, 2.0, -1109800045, false, false, false)
    SafeDeleteEntity(existing)

    k9BedObjects[nodeId] = "loading"

    local model = -1109800045
    CreateThread(function()
        RequestModel(model)
        local attempts = 0
        while not HasModelLoaded(model) and attempts < 100 do
            Wait(10)
            attempts = attempts + 1
        end

        if HasModelLoaded(model) then
            local obj = CreateObject(model, coords.x, coords.y, coords.z - 1.0, false, false, false)
            SetEntityHeading(obj, coords.h or 0.0)
            PlaceObjectOnGroundProperly(obj)
            SetEntityHeading(obj, coords.h or 0.0)
            FreezeEntityPosition(obj, true)
            SetEntityInvincible(obj, true)

            if k9BedObjects[nodeId] == "loading" then
                k9BedObjects[nodeId] = obj
                -- Enregistrer la zone de target K9
                if job then
                    RegisterTargetZone(nodeId, "k9", coords, label or "K9 Unit", job, obj)
                end
            else
                SafeDeleteEntity(obj)
            end
        else
            if k9BedObjects[nodeId] == "loading" then
                k9BedObjects[nodeId] = nil
            end
        end
    end)
end

-- ============================================================
--  Export : définir le nodeId de l'armurerie active
-- ============================================================

function PLTSetArmoryNodeId(nodeId)
    currentArmoryNodeId = nodeId
end
exports("PLTSetArmoryNodeId", PLTSetArmoryNodeId)

-- ============================================================
--  Nettoyage à l'arrêt de la ressource
-- ============================================================

AddEventHandler("onResourceStop", function(resourceName)
    if GetCurrentResourceName() == resourceName then
        RemoveMacintosh()
        RemoveK9Beds()
        RemoveInteractionPeds()
        ClearAllTargetZones()
    end
end)

-- ============================================================
--  Initialisation au chargement du joueur
-- ============================================================

CreateThread(function()
    -- Attendre que le joueur soit chargé
    while not (Framework.GetPlayerData() and Framework.GetPlayerData().citizenid) do
        Wait(100)
    end

    -- Enregistrer les callbacks core
    PLTLibClient.RegisterCoreCallbacks()

    -- Pousser les traductions vers la NUI
    PLTPushLocaleToNUI()
end)

-- ============================================================
--  Export : pousser les traductions vers la NUI
-- ============================================================

function PLTPushLocaleToNUI()
    SendNUIMessage({
        action       = "updateLocale",
        translations = PLTGetLocaleTable(),
    })
end
exports("PLTPushLocaleToNUI", PLTPushLocaleToNUI)

-- ============================================================
--  Gestion du debug des marqueurs
-- ============================================================

RegisterNetEvent("plt_departments:client:toggleDebugMarkers", function(state)
    Framework.Notify(T("dept_debug_markers", { state = state and "ON" or "OFF" }), "primary")
end)

-- ============================================================
--  Fourrière – spawn côté client
-- ============================================================

RegisterNetEvent("plt_departments:client:spawnImpoundedVehicle", function(data)
    if not data or not data.model or not data.spawnPoint then return end
    local sp = data.spawnPoint
    Framework.SpawnVehicle(data.model, function(veh)
        if not veh or veh == 0 then return end
        SetEntityHeading(veh, sp.h or 0.0)
        SetPedIntoVehicle(PlayerPedId(), veh, -1)
        Framework.Notify(T("vehicle_unimpounded"), "success")
    end, vector3(sp.x, sp.y, sp.z), true)
end)

-- ============================================================
--  Sync des portes au chargement
-- ============================================================

CreateThread(function()
    while not (Framework.GetPlayerData() and Framework.GetPlayerData().citizenid) do
        Wait(100)
    end
    Wait(2000)
    Framework.TriggerCallback("plt_departments:server:getDoorStates", function(states)
        if not states then return end
        for nodeId, locked in pairs(states) do
            TriggerEvent("plt_departments:client:updateDoor", nodeId, locked)
        end
    end)
end)

-- ============================================================
--  Commandes officier (cuff, escort, put in vehicle)
-- ============================================================

-- Commande /cuff
RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.cuff or "cuff", function()
    if not IsInValidDepartment and not (LocalPlayerJob and LocalPlayerJob.dept ~= "none") then
        Framework.Notify(T("no_command_permission"), "error")
        return
    end
    local closestPlayer, dist = Framework.GetClosestPlayer()
    if closestPlayer == -1 or dist > 3.0 then
        Framework.Notify(T("no_one_nearby"), "error")
        return
    end
    local targetSrc = GetPlayerServerId(closestPlayer)
    TriggerServerEvent("plt_departments:server:CuffPlayer", targetSrc, false, false, "cuff")
end, false)

-- Commande /escort
RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.escort or "escort", function()
    if not (LocalPlayerJob and LocalPlayerJob.dept ~= "none") then return end
    local closestPlayer, dist = Framework.GetClosestPlayer()
    if closestPlayer == -1 or dist > 3.0 then
        Framework.Notify(T("no_one_nearby"), "error")
        return
    end
    local targetSrc = GetPlayerServerId(closestPlayer)
    local isCuffed  = Player(closestPlayer).state and Player(closestPlayer).state.isCuffed
    if not isCuffed then
        Framework.Notify(T("must_be_handcuffed"), "error")
        return
    end
    TriggerServerEvent("plt_departments:server:setPlayerEscort", targetSrc, nil, true, false, nil)
end, false)

-- Commande /putinvehicle
RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.putinvehicle or "putinvehicle", function()
    if not (LocalPlayerJob and LocalPlayerJob.dept ~= "none") then return end
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        Framework.Notify(T("must_be_in_vehicle"), "error")
        return
    end
    local closestPlayer, dist = Framework.GetClosestPlayer()
    if closestPlayer == -1 or dist > 5.0 then
        Framework.Notify(T("no_one_nearby"), "error")
        return
    end
    -- Trouver un siège libre
    local freeSeat = nil
    for _, seat in ipairs({ 0, 1, 2, 3 }) do
        if IsVehicleSeatFree(veh, seat) then
            freeSeat = seat
            break
        end
    end
    if not freeSeat then
        Framework.Notify(T("no_free_seats"), "error")
        return
    end
    local targetSrc = GetPlayerServerId(closestPlayer)
    local netVeh    = NetworkGetNetworkIdFromEntity(veh)
    TriggerServerEvent("plt_departments:server:putInVehicle", targetSrc, netVeh, freeSeat)
end, false)

-- Commande /outofvehicle
RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.outofvehicle or "outofvehicle", function()
    if not (LocalPlayerJob and LocalPlayerJob.dept ~= "none") then return end
    local closestPlayer, dist = Framework.GetClosestPlayer()
    if closestPlayer == -1 or dist > 10.0 then
        Framework.Notify(T("no_one_nearby"), "error")
        return
    end
    local targetSrc = GetPlayerServerId(closestPlayer)
    TriggerServerEvent("plt_departments:server:removeFromVehicle", targetSrc)
end, false)

-- Commande /searchperson
RegisterCommand(Config.OfficerCommands and Config.OfficerCommands.search or "searchperson", function()
    if not (LocalPlayerJob and LocalPlayerJob.dept ~= "none") then return end
    local closestPlayer, dist = Framework.GetClosestPlayer()
    if closestPlayer == -1 or dist > 3.0 then
        Framework.Notify(T("no_one_nearby"), "error")
        return
    end
    local targetSrc = GetPlayerServerId(closestPlayer)
    TriggerServerEvent("plt_departments:server:searchPlayer", targetSrc)
end, false)
