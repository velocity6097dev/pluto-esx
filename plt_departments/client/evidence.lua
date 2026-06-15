-- ============================================================
--  client/evidence.lua  –  Système de preuves (douilles, etc.)
-- ============================================================

local evidenceItems = {}  -- { [evidenceId] = { coords, type, ... } }

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Affiche un texte 3D à l'écran (coordonnées 2D calculées depuis 3D).
--- @param x number
--- @param y number
--- @param z number
--- @param text string
local function DrawText3D(x, y, z, text)
    local onScreen, screenX, screenY = World3dToScreen2d(x, y, z)
    if not onScreen then return end

    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(screenX, screenY)

    local len = string.len(text) / 370
    DrawRect(screenX, screenY + 0.0125, 0.015 + len, 0.03, 41, 11, 41, 68)
end

-- Exposer globalement pour les autres fichiers
DrawText3D = DrawText3D

--- Vérifie si le joueur a une torche active (si RequireTorch est activé).
--- @param ped number
--- @return boolean
local function HasActiveTorch(ped)
    if not Config.Evidence or not Config.Evidence.RequireTorch then
        return true
    end

    local torchItem = Config.Evidence.TorchItem or "weapon_flashlight"
    local torchUpper = torchItem:upper()
    if not torchUpper:find("WEAPON_") then
        torchUpper = "WEAPON_" .. torchUpper
    end

    local torchHash  = GetHashKey(torchUpper)
    local torchHash2 = GetHashKey(torchItem)
    local weapon     = GetSelectedPedWeapon(ped)

    if weapon ~= torchHash and weapon ~= torchHash2 then
        return false
    end

    -- Vérifier si la lampe est allumée ou si le joueur vise
    local flashOn = IsFlashLightOn(ped)
    local aiming  = IsPlayerFreeAiming(PlayerId())
        or IsControlPressed(0, 24)
        or IsControlPressed(0, 25)

    return flashOn or aiming
end

--- Vérifie si le joueur est dans un département avec un nœud evidence.
--- @return boolean
local function HasEvidenceNode()
    if not LocalPlayerJob or LocalPlayerJob.dept == "none" then return false end
    if not DepartmentData or not DepartmentData.nodes then return false end

    for _, node in ipairs(DepartmentData.nodes) do
        if node.type == "evidence" then
            local nodeDept = GetDepartmentForNode(node.id, DepartmentData)
            if nodeDept and tostring(nodeDept) == tostring(LocalPlayerJob.dept) then
                return true
            end
        end
    end
    return false
end

-- ============================================================
--  Synchronisation des preuves
-- ============================================================

RegisterNetEvent("plt_departments:client:syncEvidence", function(data)
    evidenceItems = data
end)

RegisterNetEvent("plt_departments:client:addEvidence", function(id, data)
    evidenceItems[id] = data
end)

RegisterNetEvent("plt_departments:client:removeEvidence", function(id)
    evidenceItems[id] = nil
end)

-- ============================================================
--  Thread : détection de tirs (génération de douilles)
-- ============================================================

CreateThread(function()
    while true do
        local waitMs = 1000
        local ped    = PlayerPedId()

        -- Vérifier si le département a un nœud evidence
        local hasNode = false
        if DepartmentData and DepartmentData.nodes then
            for _, node in ipairs(DepartmentData.nodes) do
                if node.type == "evidence" then
                    hasNode = true
                    break
                end
            end
        end

        if hasNode then
            waitMs = 0
            if IsPedShooting(ped) then
                local weapon = GetSelectedPedWeapon(ped)
                -- Exclure les armes non-létales
                if weapon ~= -1569615261 and weapon ~= 911657153 then
                    local coords = GetEntityCoords(ped)
                    TriggerServerEvent("plt_departments:server:dropCasing", weapon, {
                        x = coords.x,
                        y = coords.y,
                        z = coords.z - 0.95,
                    })
                end
            end
        end

        Wait(waitMs)
    end
end)

-- ============================================================
--  Thread : affichage et collecte des preuves
-- ============================================================

CreateThread(function()
    while true do
        local waitMs = 1000
        local ped    = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if HasEvidenceNode() and HasActiveTorch(ped) then
            waitMs = 0

            local closestId   = nil
            local closestDist = 2.0

            for id, item in pairs(evidenceItems) do
                local itemPos = vector3(item.coords.x, item.coords.y, item.coords.z)
                local dist    = #(coords - itemPos)

                if dist < 5.0 then
                    -- Afficher le marqueur
                    DrawMarker(2,
                        item.coords.x, item.coords.y, item.coords.z + 0.1,
                        0, 0, 0, 0, 180.0, 0,
                        0.1, 0.1, 0.1,
                        255, 255, 255, 150,
                        false, true, 2, false, nil, nil, false
                    )

                    if dist < closestDist then
                        closestDist = dist
                        closestId   = id
                    end
                end
            end

            -- Afficher le prompt de collecte
            if closestId then
                local item = evidenceItems[closestId]
                DrawText3D(
                    item.coords.x, item.coords.y, item.coords.z + 0.3,
                    "[~b~E~w~] Collect Evidence"
                )

                if IsControlJustPressed(0, 38) then
                    TriggerServerEvent("plt_departments:server:pickUpEvidence", closestId)
                end
            end
        end

        Wait(waitMs)
    end
end)

-- ============================================================
--  PC Forensique
-- ============================================================

RegisterNetEvent("plt_departments:client:openForensicPC", function()
    SetNuiFocus(true, true)
    SendNUIMessage({ action = "openForensicPC" })
end)

RegisterNUICallback("closeForensicPC", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("getAvailableEvidence", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getPlayerEvidence", function(items)
        cb(items)
    end)
end)

RegisterNUICallback("printEvidenceReport", function(data, cb)
    TriggerServerEvent("plt_departments:server:printEvidenceReport", data)
    cb("ok")
end)

--- Afficher un rapport forensique.
RegisterNetEvent("plt_departments:client:viewForensicReport", function(report)
    if not report then return end
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = "viewForensicReport",
        report = report,
    })
end)

RegisterNUICallback("closeForensicReport", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
--  Initialisation : récupérer les preuves existantes
-- ============================================================

CreateThread(function()
    while not (Framework.GetPlayerData() and Framework.GetPlayerData().citizenid) do
        Wait(100)
    end
    Framework.TriggerCallback("plt_departments:server:getEvidence", function(data)
        evidenceItems = data or {}
    end)
end)
