-- ============================================================
-- plt_ambulance_job | client/main.lua
-- ============================================================

-- ============================================================
-- Alias localisation
-- ============================================================

_ = function(key, vars)
    if type(_L) == "function" then return _L(key, vars) end
    local template = (Config and Config.Locale and Config.Locale[key]) or key
    if not vars then return template end
    for k, v in pairs(vars) do
        template = template:gsub("{" .. tostring(k) .. "}", tostring(v))
    end
    return template
end

-- ============================================================
-- Variables globales
-- ============================================================

local blips            = {}
local xrayZones        = {}
local deletedEntities  = {}
local targetZones      = {}
local currentJob       = nil
local locationZones    = {}
local checkinZones     = {}
local pedEntities      = {}
local xrayPropEntities = {}
local monitorPanels    = {}
local monitorStates    = {}
local isOnBed          = false
local currentBedAnim   = nil
local idCounter        = 0
local checkInLocations = {}
local spawnedVehicles  = {}

DepartmentData  = { nodes = {}, links = {} }
MemberData      = {}
LocalPlayerJob  = { dept = "none", grade = 0, onDuty = false }
IsAdmin         = false

local isAdmin   = false
local adminBypass = false

-- ============================================================
-- Utilitaires
-- ============================================================

local function GetNextId()
    idCounter = idCounter + 1
    return idCounter
end

local function IsCurrentId(id)
    return id == idCounter
end

local function Trim(value)
    local str = tostring(value or "")
    if not value then str = "" end
    str = str:gsub("^%s+", "")
    return str:gsub("%s+$", "")
end

local function ClearAllTargetZones()
    for key, zone in pairs(targetZones) do
        if type(zone) == "number" then
            if DoesEntityExist(zone) then
                DeleteEntity(zone)
            else
                exports.ox_target:removeZone(zone)
            end
        end
    end
    targetZones = {}
end

local function ClearAllBlips()
    for _, blip in pairs(blips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
    blips = {}
end

local function ClearAllPedEntities()
    for _, ped in pairs(pedEntities) do
        if DoesEntityExist(ped) then DeleteEntity(ped) end
    end
    pedEntities = {}
    for _, panelId in pairs(monitorPanels) do
        TriggerEvent("plt_xray:client:destroyPanel", panelId)
    end
    monitorPanels    = {}
    xrayPropEntities = {}
end

local function ClearLocationZones()
    for _, zone in pairs(locationZones) do
        exports.ox_target:removeZone(zone)
    end
    locationZones = {}
end

local function GiveVehicleKeys(vehicle)
    if not vehicle or vehicle == 0 then return end
    if not DoesEntityExist(vehicle) then return end
    local plate = Trim(GetVehicleNumberPlateText(vehicle))
    if plate == "" then return end
    local keysResource = GetResourceState("qb-vehiclekeys")
    if keysResource == "started" then
        TriggerEvent("vehiclekeys:client:SetOwner", plate)
        TriggerEvent("qb-vehiclekeys:client:AddKeys", plate)
        TriggerServerEvent("qb-vehiclekeys:server:AcquireVehicleKeys", plate)
    else
        local qbxKeys = GetResourceState("qbx_vehiclekeys")
        if qbxKeys == "started" then
            exports.qbx_vehiclekeys:GiveKeys(plate)
        end
    end
end

local function CreateMonitorPanel(entity, nodeId, bedCoords)
    if not DoesEntityExist(entity) then return end
    local xrayState = GetResourceState("plt_xray")
    if xrayState == "started" then
        TriggerEvent("plt_xray:client:createMonitorPanel", entity, nodeId, bedCoords)
    else
        print("^3[plt_ambulance] plt_xray not started yet; monitor panel queued for refresh.^7")
    end
end

-- ============================================================
-- Sauvegarde / Restauration de la tenue
-- ============================================================

local function SavePlayerOutfit()
    local ped = PlayerPedId()
    currentJob = {}
    for i = 0, 11 do
        currentJob[i] = {
            drawable = GetPedDrawableVariation(ped, i),
            texture  = GetPedTextureVariation(ped, i),
            palette  = GetPedPaletteVariation(ped, i),
        }
    end
    currentJob.props = {}
    for i = 0, 7 do
        currentJob.props[i] = {
            drawable = GetPedPropIndex(ped, i),
            texture  = GetPedPropTextureIndex(ped, i),
        }
    end
end

local function RestorePlayerOutfit()
    local ped = PlayerPedId()
    if not currentJob then
        if Framework.Type == "qb" then
            TriggerEvent("qb-clothing:client:loadPlayerSkin")
        end
        return
    end
    for i = 0, 11 do
        local comp = currentJob[i]
        if comp then
            SetPedComponentVariation(ped, i, comp.drawable, comp.texture, comp.palette)
        end
    end
    for i = 0, 7 do
        local prop = currentJob.props[i]
        if prop then
            if prop.drawable == -1 then
                ClearPedProp(ped, i)
            else
                SetPedPropIndex(ped, i, prop.drawable, prop.texture, true)
            end
        end
    end
    currentJob = nil
end

-- ============================================================
-- Notifications
-- ============================================================

RegisterNetEvent("amb_client:Notify")
AddEventHandler("amb_client:Notify", function(message, notifType)
    if not Config.ShowNotifications then return end
    local title = _("notify_title_alert")
    if notifType == "error" then
        title = _("notify_title_error")
    elseif notifType == "success" then
        title = _("notify_title_success")
    elseif notifType == "primary" or notifType == "info" then
        title = _("notify_title_info")
    elseif notifType == "warning" then
        title = _("notify_title_warning")
    end
    SendNUIMessage({
        action  = "amb_showNotification",
        title   = title,
        message = message,
    })
end)

RegisterNetEvent("amb_client:PushLocaleToUI")
AddEventHandler("amb_client:PushLocaleToUI", function(locale)
    SendNUIMessage({
        action = "amb_setLocale",
        locale = locale or {},
    })
end)

-- ============================================================
-- Données département / membres
-- ============================================================

local function GetFrameworkJobName(deptId)
    if not DepartmentData or not DepartmentData.nodes then return deptId end
    for _, node in ipairs(DepartmentData.nodes) do
        if node.type == "department" and node.id == deptId then
            if node.frameworkJob and node.frameworkJob ~= "" then
                return node.frameworkJob
            end
            return deptId
        end
    end
    return deptId
end

local function IsInDepartment(deptId)
    if not deptId then return true end
    local playerData = Framework.GetPlayerData()
    if not playerData then return false end
    if IsAdmin and Config.AdminBypass then return true end
    local jobName   = (playerData.job and playerData.job.name) or "none"
    local citizenId = playerData.citizenid
    local memberJob = (MemberData[citizenId] and MemberData[citizenId].job) or "none"
    local mappedId  = GetFrameworkJobName(deptId)
    if tostring(jobName) == tostring(deptId)
    or tostring(jobName) == tostring(mappedId)
    or tostring(memberJob) == tostring(deptId) then
        return true
    end
    for _, emsJob in ipairs(Config.Medical.EMSJobs) do
        if (jobName == emsJob or memberJob == emsJob) then
            if tostring(deptId) ~= tostring(emsJob)
            and tostring(mappedId) ~= tostring(emsJob) then
                goto continue
            end
            return true
        end
        ::continue::
    end
    return false
end

local function IsEMSJob()
    if not DepartmentData or not DepartmentData.nodes then return false end
    local playerData = Framework.GetPlayerData()
    if not playerData then return false end
    if IsAdmin and Config.AdminBypass then return true end
    local jobName   = (playerData.job and playerData.job.name) or "none"
    local citizenId = playerData.citizenid
    local memberJob = (MemberData[citizenId] and MemberData[citizenId].job) or "none"
    for _, emsJob in ipairs(Config.Medical.EMSJobs) do
        if jobName == emsJob or memberJob == emsJob then return true end
    end
    for _, node in ipairs(DepartmentData.nodes) do
        if node.type == "department" then
            local fwJob = (node.frameworkJob and node.frameworkJob ~= "") and node.frameworkJob or node.id
            if tostring(jobName) == tostring(node.id)
            or tostring(jobName) == tostring(fwJob)
            or tostring(memberJob) == tostring(node.id) then
                return true
            end
        end
    end
    return false
end

IsEMS = IsEMSJob
exports("IsEMS", IsEMS)

-- ============================================================
-- Permissions
-- ============================================================

local function CheckPermissions()
    Framework.TriggerCallback("amb_server:checkPermissions", function(result)
        adminBypass = result == true
        IsAdmin     = result == true
    end, Config.Permission)
end

exports("IsAdmin", function() return IsAdmin end)

-- ============================================================
-- Vecteurs / Maths
-- ============================================================

local function HeadingToDirection(heading)
    local rad = math.rad(heading)
    return vector3(-math.sin(rad), math.cos(rad), 0.0)
end

local function NormalizeVector(v)
    local len = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    if len <= 1e-4 then return vector3(0.0, 0.0, 0.0) end
    return vector3(v.x / len, v.y / len, v.z / len)
end

local function RotateVectorAroundAxis(vec, axis, angleDeg)
    local rad  = math.rad(angleDeg)
    local cosA = math.cos(rad)
    local sinA = math.sin(rad)
    local cross = vector3(
        axis.y * vec.z - axis.z * vec.y,
        axis.z * vec.x - axis.x * vec.z,
        axis.x * vec.y - axis.y * vec.x
    )
    local dot = axis.x * vec.x + axis.y * vec.y + axis.z * vec.z
    return vec * cosA + cross * sinA + axis * dot * (1 - cosA)
end

local function GetScreenVectorsFromCoords(data)
    local forward = NormalizeVector(HeadingToDirection(data.h or 0.0))
    local up      = vector3(0.0, 0.0, 1.0)
    local pitch   = tonumber(data.pitch) or 0.0
    if math.abs(pitch) > 0.001 then
        local right = NormalizeVector(vector3(
            forward.y * up.z - forward.z * up.y,
            forward.z * up.x - forward.x * up.z,
            forward.x * up.y - forward.y * up.x
        ))
        forward = NormalizeVector(RotateVectorAroundAxis(forward, right, pitch))
        up      = NormalizeVector(RotateVectorAroundAxis(up, right, pitch))
    end
    return forward, up
end

-- ============================================================
-- Labels
-- ============================================================

local function GetCleanLabel(label, fallback)
    if not label or label == "" then return fallback end
    local lower    = label:lower()
    local reserved = {
        "new location", "new department", "new boss",
        "new vehicle", "new armory", "new door",
        "new rank", "new permission"
    }
    for _, r in ipairs(reserved) do
        if lower:find(r) then return fallback end
    end
    if label:lower() == fallback:lower() then return fallback end
    return label
end

GetCleanLabel = GetCleanLabel
exports("GetFramework", function() return Framework end)

-- ============================================================
-- Graph / Nodes
-- ============================================================

local function GetLinkedNodeByType(startId, nodeType, data)
    if not data or not data.links or not data.nodes then return nil end
    local startStr = tostring(startId)
    local visited  = { [startStr] = true }
    local queue    = { startStr }
    while #queue > 0 do
        local current = table.remove(queue, 1)
        for _, link in ipairs(data.links) do
            local neighbor = nil
            local toStr    = tostring(link.to)
            local fromStr  = tostring(link.from)
            if toStr == current then
                neighbor = fromStr
            elseif fromStr == current then
                neighbor = toStr
            end
            if neighbor and not visited[neighbor] then
                for _, node in ipairs(data.nodes) do
                    if tostring(node.id) == neighbor then
                        if node.type == nodeType then return node end
                        visited[neighbor] = true
                        table.insert(queue, neighbor)
                        break
                    end
                end
            end
        end
    end
    return nil
end

GetLinkedNodeByType = GetLinkedNodeByType

local function GetDepartmentForNode(nodeId, data)
    if not data or not data.links then return nil end
    local idStr = tostring(nodeId)
    for _, node in ipairs(data.nodes) do
        if tostring(node.id) == idStr then
            if node.type == "department" then return node.id end
        end
    end
    local visited = { [idStr] = true }
    local queue   = { idStr }
    while #queue > 0 do
        local current = table.remove(queue, 1)
        for _, link in ipairs(data.links) do
            local neighbor = nil
            local toStr    = tostring(link.to)
            local fromStr  = tostring(link.from)
            if toStr == current then
                neighbor = fromStr
            elseif fromStr == current then
                neighbor = toStr
            end
            if neighbor and not visited[neighbor] then
                for _, node in ipairs(data.nodes) do
                    if tostring(node.id) == neighbor then
                        if node.type == "department" then return node.id end
                        visited[neighbor] = true
                        table.insert(queue, neighbor)
                        break
                    end
                end
            end
        end
    end
    return nil
end

GetDepartmentForNode = GetDepartmentForNode

local function HasPermissionForNode(nodeId, locType, data)
    if adminBypass and Config.AdminBypass then return true end
    local dept = GetDepartmentForNode(nodeId, data)
    if not dept then return true end
    local playerData = Framework.GetPlayerData()
    if not playerData then return false end
    local citizenId  = playerData.citizenid
    local jobName    = (playerData.job and playerData.job.name) or "none"
    local gradeLevel = 0
    if playerData.job then
        local gradeType = type(playerData.job.grade)
        if gradeType == "table" and playerData.job.grade.level then
            gradeLevel = playerData.job.grade.level
        elseif playerData.job.grade then
            gradeLevel = playerData.job.grade
        end
    end
    gradeLevel = tonumber(gradeLevel) or 0
    if MemberData[citizenId] then
        local memberJobStr = tostring(MemberData[citizenId].job)
        if memberJobStr == tostring(dept) then
            jobName    = MemberData[citizenId].job
            gradeLevel = tonumber(MemberData[citizenId].grade) or gradeLevel
        end
    end
    if not IsInDepartment(dept) then return false end
    local rankNode  = GetLinkedNodeByType(dept, "rank", data)
    local isBossMenu = locType:lower() == "boss_menu"
    if not rankNode then
        if isBossMenu then return false end
        return true
    end
    if isBossMenu then
        local hasRank = false
        if rankNode.ranks and type(rankNode.ranks) == "table" then
            for _, rank in ipairs(rankNode.ranks) do
                if tonumber(rank.level) == gradeLevel then
                    hasRank = true
                    if rank.bossMenu == true then return true end
                    break
                end
            end
        end
        if hasRank then return false end
    end
    local permNode = GetLinkedNodeByType(rankNode.id, "permission", data)
    if not permNode then
        if isBossMenu then return false end
        return true
    end
    local permKey   = nil
    local lowerType = locType:lower()
    if lowerType == "duty" then
        permKey = _("permission_duty")
    elseif lowerType == "garage" or lowerType == "helipad" or lowerType == "vehicle" then
        permKey = _("permission_garage")
    elseif lowerType == "inventory" then
        permKey = _("permission_inventory")
    elseif lowerType == "stash" or lowerType == "wardrobe" then
        permKey = _("permission_stash")
    elseif lowerType == "boss_menu" or lowerType == "boss menu" then
        permKey = _("permission_boss_menu")
    elseif lowerType == "xray" or lowerType == "x-ray" then
        permKey = _("permission_xray")
    end
    if not permKey then return true end
    local rankKey = "rank_" .. tostring(gradeLevel)
    if permNode.rankPerms and type(permNode.rankPerms) == "table" then
        local rankPerms = permNode.rankPerms[rankKey]
        if rankPerms and type(rankPerms) == "table" then
            return rankPerms[permKey] == true
        end
    end
    if isBossMenu then return false end
    return true
end

HasPermissionForNode = HasPermissionForNode

-- ============================================================
-- Zones cibles (target zones)
-- ============================================================

local function AddInteractionZone(nodeId, locType, coords, label, jobName, interactionType, requestId)
    if requestId and not IsCurrentId(requestId) then return end

    local zoneKey    = "plt_amb_" .. nodeId .. "_" .. locType
    local displayName = locType:gsub("_", " "):gsub("(%a)([%w_']*)", function(a, b)
        return a:upper() .. b:lower()
    end)
    local cleanLabel = GetCleanLabel(label, displayName)

    local function canInteract()
        local pd = Framework.GetPlayerData()
        if not pd then return false end
        if adminBypass then return true end
        if not IsInDepartment(jobName) then return false end
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then return false end
        if locType == "duty" then return true end
        return pd.job.onduty == true
    end

    if interactionType == "ped" then
        local existing = targetZones[zoneKey]
        if type(existing) == "number" and DoesEntityExist(existing) then
            DeleteEntity(existing)
        end
        local pedModel  = (Config.LocalDoctor and Config.LocalDoctor.DoctorPedModel) or "s_m_m_doctor_01"
        local modelHash = GetHashKey(pedModel)
        RequestModel(modelHash)
        local attempts = 0
        while not HasModelLoaded(modelHash) and attempts < 100 do
            Wait(10)
            attempts = attempts + 1
        end
        if requestId and not IsCurrentId(requestId) then return end
        if HasModelLoaded(modelHash) then
            local ped = CreatePed(4, modelHash, coords.x, coords.y, coords.z, coords.h or 0.0, false, false)
            SetEntityAsMissionEntity(ped, true, true)
            SetEntityInvincible(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
            FreezeEntityPosition(ped, true)
            targetZones[zoneKey] = ped
            SetModelAsNoLongerNeeded(modelHash)
        end
    end

    if requestId and not IsCurrentId(requestId) then return end

    local zone = exports.ox_target:addSphereZone({
        coords  = vector3(coords.x, coords.y, coords.z),
        radius  = 1.2,
        debug   = false,
        options = {
            {
                icon     = "fas fa-hand-pointer",
                label    = cleanLabel,
                onSelect = function()
                    TriggerEvent("amb_client:Interact", {
                        locType = locType,
                        job     = jobName,
                        nodeId  = nodeId,
                        coords  = coords,
                    })
                end,
                canInteract = canInteract,
                distance    = 3.0,
            }
        }
    })
    locationZones[zoneKey] = zone
end

-- ============================================================
-- Blips
-- ============================================================

local function AddBlip(coords, label, sprite, color, scale)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite or 61)
    SetBlipColour(blip, color or 2)
    SetBlipScale(blip, scale or 0.8)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(label or "EMS")
    EndTextCommandSetBlipName(blip)
    return blip
end

-- ============================================================
-- Lits de traitement
-- ============================================================

local function GetBedCoords(nodeData)
    local beds = {}
    local function addBed(b)
        if not (b and b.x and b.y and b.z) then return end
        table.insert(beds, {
            x = tonumber(b.x) or b.x,
            y = tonumber(b.y) or b.y,
            z = tonumber(b.z) or b.z,
            h = tonumber(b.h) or 0.0,
        })
    end
    if not nodeData then return beds end
    local bed = nodeData.bed
    if type(bed) == "table" then
        if bed.x and bed.y and bed.z then addBed(bed)
        else for _, b in ipairs(bed) do addBed(b) end end
    end
    local bedsField = nodeData.beds
    if type(bedsField) == "table" then
        if bedsField.x and bedsField.y and bedsField.z then addBed(bedsField)
        else for _, b in ipairs(bedsField) do addBed(b) end end
    end
    return beds
end

local function IsPlayerNearBed(bedCoords, excludePed)
    local pos = vector3(bedCoords.x, bedCoords.y, bedCoords.z)
    for _, playerId in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(playerId)
        if ped and ped ~= 0 and ped ~= excludePed then
            if DoesEntityExist(ped) and not IsPedInAnyVehicle(ped, false) then
                if #(GetEntityCoords(ped) - pos) <= 1.2 then return true end
            end
        end
    end
    return false
end

local function GetFreeBed(beds, playerPed)
    if not beds or #beds == 0 then return nil end
    for _, bed in ipairs(beds) do
        if not IsPlayerNearBed(bed, playerPed) then return bed end
    end
    return beds[1]
end

-- ============================================================
-- Médecin local (check-in)
-- ============================================================

local function SetupCheckInZone(nodeId, checkinCoords, beds, locationName, hasEMS, minEMS, requestId)
    if requestId and not IsCurrentId(requestId) then return end

    local zoneKey  = "plt_amb_checkin_" .. nodeId
    local healTime = (Config.LocalDoctor and Config.LocalDoctor.HealTime) or 15000
    local lieAnim  = (Config.LocalDoctor and Config.LocalDoctor.LieAnim) or {
        dict = "amb@world_human_sunbathe@male@back@base",
        name = "base",
    }
    minEMS = minEMS or 1

    checkInLocations[nodeId] = {
        checkinCoords = checkinCoords,
        beds          = beds,
        locationName  = locationName,
        healTime      = healTime,
        lieAnim       = lieAnim,
        minEMS        = minEMS,
    }

    if pedEntities[zoneKey] and DoesEntityExist(pedEntities[zoneKey]) then
        DeleteEntity(pedEntities[zoneKey])
    end

    local function onCheckIn()
        Framework.TriggerCallback("amb_server:getEMSOnDutyCount", function(emsCount)
            if emsCount >= minEMS then
                Framework.Notify(_("local_doctor_busy", { count = emsCount }), "info")
                return
            end
            local playerPed = PlayerPedId()
            local freeBed   = GetFreeBed(beds, playerPed)
            if not freeBed then
                Framework.Notify(_("no_checkin_bed"), "error")
                return
            end
            SetEntityCoords(playerPed, freeBed.x, freeBed.y, freeBed.z, false, false, false, false)
            SetEntityHeading(playerPed, freeBed.h or 0.0)
            FreezeEntityPosition(playerPed, true)
            Framework.RequestAnimDict(lieAnim.dict)
            TaskPlayAnim(playerPed, lieAnim.dict, lieAnim.name, 8.0, -8.0, -1, 1, 0.0, false, false, false)
            Framework.Notify(_("local_doctor_treating"), "info")
            CreateThread(function()
                local startTime = GetGameTimer()
                while true do
                    local elapsed = GetGameTimer() - startTime
                    if elapsed >= healTime then break end
                    Wait(0)
                    if IsControlJustPressed(0, 73) then
                        FreezeEntityPosition(PlayerPedId(), false)
                        ClearPedTasks(PlayerPedId())
                        Framework.Notify(_("treatment_cancelled"), "error")
                        return
                    end
                end
                if DoesEntityExist(PlayerPedId()) then
                    FreezeEntityPosition(PlayerPedId(), false)
                    ClearPedTasks(PlayerPedId())
                    exports.plt_ambulance_job:RevivePlayer()
                    Framework.Notify(_("healed"), "success")
                end
            end)
        end)
    end

    local zone = exports.ox_target:addSphereZone({
        coords  = vector3(checkinCoords.x, checkinCoords.y, checkinCoords.z),
        radius  = 1.5,
        debug   = false,
        options = {
            {
                icon     = "fas fa-user-md",
                label    = _("checkin_local_doctor"),
                onSelect = onCheckIn,
                distance = 3.0,
            }
        }
    })
    checkinZones[zoneKey] = zone

    local pedModel  = (Config.LocalDoctor and Config.LocalDoctor.DoctorPedModel) or "s_m_m_doctor_01"
    local modelHash = GetHashKey(pedModel)
    RequestModel(modelHash)
    local attempts = 0
    while not HasModelLoaded(modelHash) and attempts < 100 do
        Wait(10)
        attempts = attempts + 1
    end
    if requestId and not IsCurrentId(requestId) then return end
    if HasModelLoaded(modelHash) then
        local ped = CreatePed(4, modelHash, checkinCoords.x, checkinCoords.y, checkinCoords.z, checkinCoords.h or 0.0, false, false)
        if requestId and not IsCurrentId(requestId) then
            if DoesEntityExist(ped) then DeleteEntity(ped) end
            return
        end
        SetEntityAsMissionEntity(ped, true, true)
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        FreezeEntityPosition(ped, true)
        pedEntities[zoneKey] = ped
        SetModelAsNoLongerNeeded(modelHash)
    end
end

-- ============================================================
-- Garages / Véhicules
-- ============================================================

local function SpawnDeptVehicle(vehicleData, requestId)
    if requestId and not IsCurrentId(requestId) then return end
    if not vehicleData then return end

    local spawnCoords = vehicleData.spawnCoords
    if not spawnCoords then return end

    local modelName = vehicleData.model or "ambulance"
    local modelHash = GetHashKey(modelName)
    RequestModel(modelHash)
    local attempts = 0
    while not HasModelLoaded(modelHash) and attempts < 200 do
        Wait(10)
        attempts = attempts + 1
    end
    if requestId and not IsCurrentId(requestId) then return end
    if not HasModelLoaded(modelHash) then
        Framework.Notify(_("vehicle_spawned") .. " (model error)", "error")
        return
    end
    local h = spawnCoords.h or spawnCoords.w or 0.0
    local vehicle = CreateVehicle(modelHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, h, true, false)
    SetModelAsNoLongerNeeded(modelHash)
    if not DoesEntityExist(vehicle) then return end
    SetVehicleNumberPlateText(vehicle, vehicleData.plate or "EMS")
    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleHasBeenOwnedByPlayer(vehicle, true)
    NetworkRequestControlOfEntity(vehicle)
    GiveVehicleKeys(vehicle)
    table.insert(spawnedVehicles, vehicle)
    Framework.Notify(_("vehicle_spawned"), "success")
end

local function StoreNearbyVehicle()
    local ped     = PlayerPedId()
    local coords  = GetEntityCoords(ped)
    local vehicle = GetClosestVehicle(coords.x, coords.y, coords.z, 10.0, 0, 71)
    if not DoesEntityExist(vehicle) then
        Framework.Notify(_("vehicle_stored"), "error")
        return
    end
    if IsPedInAnyVehicle(ped, false) then
        TaskLeaveVehicle(ped, vehicle, 0)
        Wait(1500)
    end
    SetEntityAsMissionEntity(vehicle, true, true)
    DeleteEntity(vehicle)
    Framework.Notify(_("vehicle_stored"), "success")
end

-- ============================================================
-- Inventaire / Stash
-- ============================================================

local function OpenDeptInventory(nodeId)
    local stashId = "plt_amb_stash_" .. tostring(nodeId)
    if Config.Inventory == "ox" then
        exports.ox_inventory:openInventory("stash", {
            id        = stashId,
            slots     = 50,
            maxWeight = 100000,
        })
    elseif Config.Inventory == "qb" then
        TriggerServerEvent("qb-inventory:server:OpenInventory", "stash", stashId, {
            maxweight = 100000,
            slots     = 50,
        })
        TriggerEvent("qb-inventory:client:openInventory")
    else
        Framework.Notify(_("no_inventory_access"), "error")
    end
end

-- ============================================================
-- Vestiaire
-- ============================================================

local function OpenWardrobe()
    if GetResourceState("qb-clothing") == "started" then
        TriggerEvent("qb-clothing:client:openOutfitMenu")
    elseif GetResourceState("illenium-appearance") == "started" then
        TriggerEvent("illenium-appearance:client:openOutfitMenu")
    elseif GetResourceState("esx_skin") == "started" then
        TriggerEvent("esx_skin:openSaveableMenu")
    else
        Framework.Notify(_("no_inventory_access"), "error")
    end
end

-- ============================================================
-- Duty
-- ============================================================

local function ToggleDuty(jobName)
    local playerData = Framework.GetPlayerData()
    if not playerData then return end
    local onDuty    = not (playerData.job and playerData.job.onduty)
    TriggerServerEvent("amb_server:setDuty", onDuty, jobName)
    local statusKey = onDuty and "duty_status_on" or "duty_status_off"
    Framework.Notify(_("duty_now", { status = _(statusKey) }), onDuty and "success" or "error")
end

-- ============================================================
-- Interaction principale
-- ============================================================

RegisterNetEvent("amb_client:Interact")
AddEventHandler("amb_client:Interact", function(data)
    if not data then return end
    local locType   = data.locType
    local nodeId    = data.nodeId
    local jobName   = data.job
    local coords    = data.coords
    if not locType then return end
    local lowerType = locType:lower()

    if lowerType == "duty" then
        ToggleDuty(jobName)

    elseif lowerType == "inventory" then
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then
            Framework.Notify(_("no_inventory_access"), "error")
            return
        end
        OpenDeptInventory(nodeId)

    elseif lowerType == "stash" then
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then
            Framework.Notify(_("no_inventory_access"), "error")
            return
        end
        OpenDeptInventory(nodeId)

    elseif lowerType == "wardrobe" then
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then
            Framework.Notify(_("no_inventory_access"), "error")
            return
        end
        OpenWardrobe()

    elseif lowerType == "garage" or lowerType == "helipad" or lowerType == "vehicle" then
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then
            Framework.Notify(_("no_garage_access"), "error")
            return
        end
        TriggerEvent("amb_client:OpenGarageMenu", nodeId, jobName, coords)

    elseif lowerType == "boss_menu" then
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then
            Framework.Notify(_("not_your_department"), "error")
            return
        end
        TriggerEvent("amb_client:OpenBossMenu", nodeId)

    elseif lowerType == "xray" or lowerType == "x-ray" then
        if not HasPermissionForNode(nodeId, locType, DepartmentData) then
            Framework.Notify(_("not_your_department"), "error")
            return
        end
        TriggerEvent("plt_xray:client:openTerminal", nodeId)

    elseif lowerType == "pharmacy" then
        TriggerEvent("amb_client:openPharmacy", { jobName = jobName })
    end
end)

-- ============================================================
-- Boss Menu
-- ============================================================

RegisterNetEvent("amb_client:OpenBossMenu")
AddEventHandler("amb_client:OpenBossMenu", function(nodeId)
    OpenBossMenu(nodeId)
end)

RegisterNUICallback("amb_closeBossMenu", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
-- Garage Menu
-- ============================================================

RegisterNetEvent("amb_client:OpenGarageMenu")
AddEventHandler("amb_client:OpenGarageMenu", function(nodeId, jobName, coords)
    Framework.TriggerCallback("amb_server:getGarageVehicles", function(vehicles)
        if not vehicles or #vehicles == 0 then
            Framework.Notify(_("no_garage_access"), "error")
            return
        end
        SendNUIMessage({
            action   = "amb_openGarage",
            vehicles = vehicles,
            nodeId   = nodeId,
        })
        SetNuiFocus(true, true)
    end, nodeId)
end)

RegisterNUICallback("spawnGarageVehicle", function(data, cb)
    TriggerServerEvent("amb_server:spawnGarageVehicle", data.nodeId, data.vehicleIndex)
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("storeGarageVehicle", function(data, cb)
    StoreNearbyVehicle()
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("closeGarage", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- Spawn véhicule depuis le serveur
RegisterNetEvent("amb_client:spawnVehicle")
AddEventHandler("amb_client:spawnVehicle", function(vehicleData)
    if not vehicleData then return end
    local requestId = GetNextId()
    CreateThread(function()
        SpawnDeptVehicle(vehicleData, requestId)
    end)
end)

-- ============================================================
-- Synchronisation des données
-- ============================================================

RegisterNetEvent("amb_client:syncDepartmentData")
AddEventHandler("amb_client:syncDepartmentData", function(data)
    if not data then return end
    DepartmentData = data
end)

RegisterNetEvent("amb_client:syncMemberData")
AddEventHandler("amb_client:syncMemberData", function(data)
    MemberData = data or {}
end)

RegisterNetEvent("amb_client:syncPlayerJob")
AddEventHandler("amb_client:syncPlayerJob", function(dept, grade, onDuty)
    LocalPlayerJob.dept   = dept   or "none"
    LocalPlayerJob.grade  = grade  or 0
    LocalPlayerJob.onDuty = onDuty or false
end)

-- ============================================================
-- Chargement des zones depuis le serveur
-- ============================================================

RegisterNetEvent("amb_client:loadLocations")
AddEventHandler("amb_client:loadLocations", function(data)
    if not data then return end

    local requestId = GetNextId()

    -- Nettoyer les anciennes zones
    ClearLocationZones()
    ClearAllBlips()
    ClearAllPedEntities()
    ClearAllTargetZones()

    if Config.Target == "ox_target" then
        for _, zone in pairs(checkinZones) do
            exports.ox_target:removeZone(zone)
        end
    end
    checkinZones     = {}
    checkInLocations = {}

    if not data.nodes then return end

    for _, node in ipairs(data.nodes) do
        if not node.type or not node.coords then goto nextNode end

        local coords   = node.coords
        local nodeType = node.type:lower()

        -- Blip
        if node.blip and node.blip.enabled ~= false then
            local blipCoords = vector3(
                tonumber(coords.x) or 0.0,
                tonumber(coords.y) or 0.0,
                tonumber(coords.z) or 0.0
            )
            local blip = AddBlip(
                blipCoords,
                node.label or node.type,
                node.blip.sprite or 61,
                node.blip.color  or 2,
                node.blip.scale  or 0.8
            )
            table.insert(blips, blip)
        end

        local dept = GetDepartmentForNode(node.id, data)

        -- Zones d'interaction standard
        if nodeType == "location" or nodeType == "duty"
        or nodeType == "inventory" or nodeType == "stash"
        or nodeType == "wardrobe"  or nodeType == "garage"
        or nodeType == "helipad"   or nodeType == "vehicle"
        or nodeType == "boss_menu" or nodeType == "xray"
        or nodeType == "x-ray"    or nodeType == "pharmacy" then
            local interactionType = (nodeType == "duty") and "ped" or nil
            CreateThread(function()
                AddInteractionZone(
                    node.id, node.type, coords,
                    node.label, dept, interactionType, requestId
                )
            end)
        end

        -- Médecin local
        if nodeType == "checkin" or nodeType == "check_in" or nodeType == "local_doctor" then
            local beds          = GetBedCoords(node)
            local checkinCoords = node.checkinCoords or coords
            local hasEMS        = (node.hasEMS ~= false)
            local minEMS        = tonumber(node.minEMS) or 1
            CreateThread(function()
                SetupCheckInZone(
                    node.id, checkinCoords, beds,
                    node.label or "Hospital",
                    hasEMS, minEMS, requestId
                )
            end)
        end

        -- Lits / X-Ray
        if nodeType == "bed" or nodeType == "xray_bed" then
            local beds = GetBedCoords(node)
            for bedIdx, bed in ipairs(beds) do
                local bedNodeId = node.id .. "_bed_" .. bedIdx
                CreateThread(function()
                    if nodeType == "xray_bed" and node.xrayProp then
                        local propHash = GetHashKey(node.xrayProp)
                        RequestModel(propHash)
                        local att = 0
                        while not HasModelLoaded(propHash) and att < 100 do
                            Wait(10); att = att + 1
                        end
                        if requestId and not IsCurrentId(requestId) then return end
                        if HasModelLoaded(propHash) then
                            local prop = CreateObject(propHash, bed.x, bed.y, bed.z, true, true, false)
                            SetEntityHeading(prop, bed.h or 0.0)
                            FreezeEntityPosition(prop, true)
                            xrayPropEntities[bedNodeId] = prop
                            SetModelAsNoLongerNeeded(propHash)
                            if node.monitorProp then
                                CreateMonitorPanel(prop, node.id, bed)
                            end
                        end
                    end
                    AddInteractionZone(
                        bedNodeId, "bed", bed,
                        node.label or _("bed_lie"),
                        dept, nil, requestId
                    )
                end)
            end
        end

        ::nextNode::
    end
end)

-- ============================================================
-- Médecin local : check-in via qb-target
-- ============================================================

RegisterNetEvent("amb_client:LocalDoctorCheckIn")
AddEventHandler("amb_client:LocalDoctorCheckIn", function(data)
    if not data or not data.nodeId then return end
    local loc = checkInLocations[data.nodeId]
    if not loc then return end

    Framework.TriggerCallback("amb_server:getEMSOnDutyCount", function(emsCount)
        local minEMS = loc.minEMS or 1
        if emsCount >= minEMS then
            Framework.Notify(_("local_doctor_busy", { count = emsCount }), "info")
            return
        end
        local playerPed = PlayerPedId()
        local freeBed   = GetFreeBed(loc.beds, playerPed)
        if not freeBed then
            Framework.Notify(_("no_checkin_bed"), "error")
            return
        end
        SetEntityCoords(playerPed, freeBed.x, freeBed.y, freeBed.z, false, false, false, false)
        SetEntityHeading(playerPed, freeBed.h or 0.0)
        FreezeEntityPosition(playerPed, true)
        Framework.RequestAnimDict(loc.lieAnim.dict)
        TaskPlayAnim(playerPed, loc.lieAnim.dict, loc.lieAnim.name, 8.0, -8.0, -1, 1, 0.0, false, false, false)
        Framework.Notify(_("local_doctor_treating"), "info")
        CreateThread(function()
            local startTime = GetGameTimer()
            while true do
                local elapsed = GetGameTimer() - startTime
                if elapsed >= loc.healTime then break end
                Wait(0)
                if IsControlJustPressed(0, 73) then
                    FreezeEntityPosition(PlayerPedId(), false)
                    ClearPedTasks(PlayerPedId())
                    Framework.Notify(_("treatment_cancelled"), "error")
                    return
                end
            end
            if DoesEntityExist(PlayerPedId()) then
                FreezeEntityPosition(PlayerPedId(), false)
                ClearPedTasks(PlayerPedId())
                exports.plt_ambulance_job:RevivePlayer()
                Framework.Notify(_("healed"), "success")
            end
        end)
    end)
end)

-- ============================================================
-- Lit de traitement (s'allonger / se lever)
-- ============================================================

AddEventHandler("amb_client:useBed", function(nodeId, coords)
    local ped = PlayerPedId()
    if isOnBed then
        FreezeEntityPosition(ped, false)
        if currentBedAnim then
            StopAnimTask(ped, currentBedAnim.dict, currentBedAnim.name, 1.0)
        end
        ClearPedTasks(ped)
        isOnBed        = false
        currentBedAnim = nil
        return
    end
    local lieAnim = (Config.LocalDoctor and Config.LocalDoctor.LieAnim) or {
        dict = "amb@world_human_sunbathe@male@back@base",
        name = "base",
    }
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    SetEntityHeading(ped, coords.h or 0.0)
    FreezeEntityPosition(ped, true)
    Framework.RequestAnimDict(lieAnim.dict)
    TaskPlayAnim(ped, lieAnim.dict, lieAnim.name, 8.0, -8.0, -1, 1, 0.0, false, false, false)
    isOnBed        = true
    currentBedAnim = lieAnim
    Framework.Notify(_("lying_on_bed_exit"), "info")
    CreateThread(function()
        while isOnBed do
            Wait(0)
            if IsControlJustPressed(0, 73) then
                TriggerEvent("amb_client:useBed", nodeId, coords)
                break
            end
        end
    end)
end)

-- ============================================================
-- Téléportation à l'hôpital
-- ============================================================

RegisterNetEvent("amb_client:teleportToHospital")
AddEventHandler("amb_client:teleportToHospital", function(spawnCoords)
    if not spawnCoords then return end
    local ped = PlayerPedId()
    SetEntityCoords(ped, spawnCoords.x, spawnCoords.y, spawnCoords.z, false, false, false, false)
    if spawnCoords.h then SetEntityHeading(ped, spawnCoords.h) end
    Framework.Notify(_("transported_to_hospital"), "info")
end)

-- ============================================================
-- Réanimation / Mort
-- ============================================================

RegisterNetEvent("amb_client:onPlayerRevive")
AddEventHandler("amb_client:onPlayerRevive", function()
    if isOnBed then
        local ped = PlayerPedId()
        FreezeEntityPosition(ped, false)
        ClearPedTasks(ped)
        isOnBed        = false
        currentBedAnim = nil
    end
end)

RegisterNetEvent("amb_client:onPlayerDeath")
AddEventHandler("amb_client:onPlayerDeath", function(mode)
    if Config.Medical and Config.Medical.AutoDispatch ~= false then
        pcall(function()
            if SendDeathDispatch then SendDeathDispatch() end
        end)
    end
end)

-- ============================================================
-- Commandes
-- ============================================================

RegisterCommand(Config.CommandName or "manageems", function()
    local playerData = Framework.GetPlayerData()
    if not playerData then return end
    if not adminBypass and not IsEMSJob() then
        Framework.Notify(_("command_no_permission"), "error")
        return
    end
    TriggerEvent("amb_client:OpenBossMenu", nil)
end, false)

RegisterCommand("setjob", function(source, args)
    if not adminBypass then
        Framework.Notify(_("no_command_permission"), "error")
        return
    end
    local targetId = tonumber(args[1])
    local jobName  = args[2]
    local grade    = tonumber(args[3]) or 0
    if not targetId or not jobName then
        Framework.Notify(_("setjob_usage"), "error")
        return
    end
    TriggerServerEvent("amb_server:setJob", targetId, jobName, grade)
end, false)

-- ============================================================
-- Initialisation
-- ============================================================

local function Init()
    CheckPermissions()
    TriggerServerEvent("amb_server:requestDepartmentData")
    TriggerServerEvent("amb_server:requestMemberData")
    TriggerServerEvent("amb_server:requestPlayerJob")
end

AddEventHandler("onClientResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    Init()
end)

AddEventHandler("onResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    CreateThread(function()
        Wait(500)
        Init()
    end)
end)
