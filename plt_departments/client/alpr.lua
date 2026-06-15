-- ============================================================
--  client/alpr.lua  –  Système ALPR (Automatic License Plate Reader)
-- ============================================================

local isAlprActive   = false
local isAlprOpen     = false
local speedLimit     = 80       -- Limite de vitesse en km/h
local boloList       = {}       -- BOLOs synchronisés depuis le serveur
local lastScannedPlate = nil    -- Dernière plaque scannée
local lockedPlate    = nil      -- Plaque verrouillée (dépassement)
local lockedTime     = 0        -- Timestamp du verrouillage
local lastBoloSound  = 0        -- Anti-spam son BOLO
local isScanPending  = false    -- Scan en cours

local ALPR_SIZES     = { "normal", "small", "large" }
local currentSizeIdx = 1

-- ============================================================
--  Synchronisation des BOLOs
-- ============================================================

RegisterNetEvent("plt_departments:client:SyncBolos", function(bolos)
    boloList = bolos
end)

-- ============================================================
--  Vérification du véhicule ALPR
-- ============================================================

--- Vérifie si le joueur est dans un véhicule de département équipé ALPR.
--- @return boolean
local function IsInAlprVehicle()
    local pd = Framework.GetPlayerData()
    if not pd then return false end

    local onDuty = LocalPlayerJob and LocalPlayerJob.onDuty
    if not onDuty then return false end

    local dept = (LocalPlayerJob and LocalPlayerJob.dept) or "none"

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 then return false end

    local vehModel = GetEntityModel(veh)

    if not DepartmentData or not DepartmentData.nodes then return false end

    for _, node in ipairs(DepartmentData.nodes) do
        if node.type == "vehicle" or node.type == "helipad" then
            local nodeDept = GetDepartmentForNode(node.id, DepartmentData)
            if nodeDept and tostring(nodeDept) == tostring(dept) then
                if node.vehicles then
                    for _, v in ipairs(node.vehicles) do
                        if v.model and v.model ~= "" then
                            local modelHash = type(v.model) == "string"
                                and GetHashKey(v.model) or v.model
                            if modelHash == vehModel then
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

--- Effectue un raycast devant le véhicule pour détecter un véhicule cible.
--- @param vehicle number
--- @return number|nil Véhicule détecté
local function ScanVehicleAhead(vehicle)
    local pos    = GetEntityCoords(vehicle)
    local ahead  = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, 50.0, 0.0)
    local handle = StartShapeTestRay(
        pos.x, pos.y, pos.z,
        ahead.x, ahead.y, ahead.z,
        10, vehicle, 0
    )
    local _, hit, _, _, hitEntity = GetShapeTestResult(handle)
    if hit == 1 and IsEntityAVehicle(hitEntity) then
        return hitEntity
    end
    return nil
end

-- ============================================================
--  Commandes
-- ============================================================

-- Suggestion de commande dans le chat
CreateThread(function()
    Wait(1000)
    local cmd = (Config.OfficerCommands and Config.OfficerCommands.alpr) or "alpr"
    TriggerEvent("chat:addSuggestion", "/" .. cmd,
        "Toggle ALPR or Configure (Optional: [speed/size])",
        { { name = "parameter", help = "Speed (e.g. 80) or Size (small/normal/large)" } }
    )
end)

--- Commande principale ALPR.
local function HandleAlprCommand(param)
    if not LocalPlayerJob or LocalPlayerJob.dept == "none" then return end

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 then
        Framework.Notify(T("alpr_vehicle_required"), "error")
        return
    end

    if not IsInAlprVehicle() then
        local onDuty = LocalPlayerJob and LocalPlayerJob.onDuty
        if not onDuty then
            Framework.Notify("You must be ON DUTY to use ALPR systems!", "error")
        else
            Framework.Notify("This vehicle is not equipped with ALPR systems!", "error")
        end
        return
    end

    -- Paramètre numérique = changer la limite de vitesse
    if param then
        local num = tonumber(param)
        if num then
            speedLimit = num
            if not isAlprActive then
                isAlprActive = true
                isAlprOpen   = true
            end
            SendNUIMessage({ action = "openALPR", speedLock = speedLimit })
            Framework.Notify(T("alpr_speed_set", { speed = num }), "success")
            return
        end

        -- Paramètre texte = changer la taille
        local lower = param:lower()
        if lower == "small" or lower == "normal" or lower == "large" then
            if not isAlprActive then
                isAlprActive = true
                isAlprOpen   = true
            end
            SendNUIMessage({ action = "setAlprSize", size = lower })
            Framework.Notify(T("alpr_size_set", { size = lower:upper() }), "success")
            return
        end
    end

    -- Toggle ALPR
    isAlprOpen = not isAlprOpen
    if isAlprOpen then
        isAlprActive = true
        SendNUIMessage({ action = "openALPR", speedLock = speedLimit })
    else
        isAlprActive = false
        SetNuiFocus(false, false)
        SendNUIMessage({ action = "closeALPR" })
    end
end

-- Commande configurée
RegisterCommand(
    (Config.OfficerCommands and Config.OfficerCommands.alpr) or "alpr",
    function(source, args) HandleAlprCommand(args[1]) end,
    false
)

-- Commande interne (keybind)
RegisterCommand("!alpr_toggle", function() HandleAlprCommand() end, false)
RegisterKeyMapping("!alpr_toggle", "Toggle ALPR System", "keyboard", "F11")

-- Commande de changement de taille cyclique
RegisterCommand(
    (Config.OfficerCommands and Config.OfficerCommands.alprsize) or "alprsize",
    function()
        if not isAlprActive then
            Framework.Notify(T("alpr_must_be_active"), "error")
            return
        end
        currentSizeIdx = (currentSizeIdx % #ALPR_SIZES) + 1
        local size = ALPR_SIZES[currentSizeIdx]
        SendNUIMessage({ action = "setAlprSize", size = size })
        Framework.Notify(T("alpr_size_msg", { size = size:upper() }), "primary")
    end,
    false
)

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("setSpeedLock", function(data, cb)
    speedLimit = tonumber(data.speed) or speedLimit
    cb("ok")
end)

RegisterNUICallback("closeALPR", function(data, cb)
    isAlprOpen   = false
    isAlprActive = false
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("closeAlprMove", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
--  Thread principal ALPR
-- ============================================================

CreateThread(function()
    while true do
        local waitMs = 1000

        if isAlprActive then
            waitMs = 200

            if IsInAlprVehicle() then
                local ped = PlayerPedId()
                local veh = GetVehiclePedIsIn(ped, false)

                -- Vitesse du joueur
                local mySpeed = math.floor(GetEntitySpeed(veh) * 3.6)

                -- Véhicule devant
                local targetVeh   = ScanVehicleAhead(veh)
                local targetSpeed = 0
                local targetPlate = "UNKNOWN"
                local isLocked    = false

                if targetVeh then
                    targetSpeed = math.floor(GetEntitySpeed(targetVeh) * 3.6)
                    targetPlate = GetVehicleNumberPlateText(targetVeh)

                    -- Verrouillage si dépassement
                    if targetSpeed > speedLimit then
                        lockedPlate = targetPlate
                        lockedTime  = GetGameTimer()
                    end
                end

                -- Vérifier si la plaque verrouillée est encore valide (5 min)
                if lockedPlate then
                    if GetGameTimer() - lockedTime < 300000 then
                        targetPlate = lockedPlate
                        isLocked    = true
                    else
                        lockedPlate = nil
                    end
                end

                -- Mise à jour de l'UI
                SendNUIMessage({
                    action      = "updateALPR",
                    mySpeed     = mySpeed,
                    targetSpeed = targetSpeed,
                    targetPlate = targetPlate,
                    isLocked    = isLocked,
                })

                -- Scanner BOLO
                if targetVeh then
                    local plate = GetVehicleNumberPlateText(targetVeh)
                    if plate then
                        local cleanPlate = plate:gsub("%s+", "")

                        if cleanPlate ~= lastScannedPlate then
                            lastScannedPlate = cleanPlate
                            isScanPending    = true

                            SendNUIMessage({
                                action = "updateBoloScanner",
                                plate  = plate,
                                status = "SCANNING",
                            })
                        elseif isScanPending then
                            -- Attendre 5 secondes avant de valider le scan
                            if GetGameTimer() - lockedTime >= 5000 then
                                isScanPending = false
                                Framework.TriggerCallback("plt_departments:server:checkBolo", function(isBolo)
                                    if isBolo then
                                        local now = GetGameTimer()
                                        if now > lastBoloSound then
                                            PlaySoundFrontend(-1, "BASE_JUMP_PASSED", "HUD_AWARDS", 1)
                                            lastBoloSound = now + 10000
                                        end
                                    end
                                    SendNUIMessage({
                                        action = "updateBoloScanner",
                                        plate  = plate,
                                        isBolo = isBolo,
                                        status = isBolo and "WANTED" or "CLEAR",
                                    })
                                end, plate)
                            end
                        end
                    end
                else
                    -- Aucun véhicule devant : réinitialiser
                    if lastScannedPlate ~= nil then
                        lastScannedPlate = nil
                        isScanPending    = false
                        SendNUIMessage({
                            action = "updateBoloScanner",
                            plate  = nil,
                            isBolo = false,
                            status = "READY",
                        })
                    end
                end
            else
                -- Plus dans un véhicule ALPR : fermer
                isAlprActive = false
                isAlprOpen   = false
                SetNuiFocus(false, false)
                SendNUIMessage({ action = "closeALPR" })
            end
        end

        Wait(waitMs)
    end
end)
