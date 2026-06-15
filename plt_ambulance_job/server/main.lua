-- ============================================================
--  server/main.lua  –  Logique serveur principale
-- ============================================================

local playerHealth  = {}   -- { [src] = hp }
local playerDowned  = {}   -- { [src] = bool }
local playerInjuries = {}  -- { [src] = { head={}, chest={}, ... } }
local diagnosisSync = {}   -- { [src] = targetSrc }  médecin → patient

-- ============================================================
--  Utilitaires
-- ============================================================

local function GetDefaultInjuries()
    return {
        head      = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
        chest     = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
        left_arm  = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
        right_arm = { level = 0, bullet = false, bandaged = false, hunger = false, isFractured = false, fractureTime = 0 },
        left_leg  = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
        right_leg = { level = 0, bullet = false, bandaged = false, isFractured = false, fractureTime = 0 },
        bleeding  = 0,
    }
end

local function GetPlayerInjuries(src)
    if not playerInjuries[src] then
        playerInjuries[src] = GetDefaultInjuries()
    end
    return playerInjuries[src]
end

local function IsEMSJob(src)
    local player = Framework.GetPlayer(src)
    if not player then return false end
    local jobName = player.job and player.job.name or "none"
    for _, emsJob in ipairs(Config.Medical and Config.Medical.EMSJobs or { "ambulance" }) do
        if jobName == emsJob then return true end
    end
    return false
end

local function GetOnDutyEMSCount()
    local count = 0
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        if IsEMSJob(pid) then
            count = count + 1
        end
    end
    return count
end

-- ============================================================
--  Chargement / sauvegarde santé
-- ============================================================

AddEventHandler("playerDropped", function()
    local src = source
    playerHealth[src]   = nil
    playerDowned[src]   = nil
    playerInjuries[src] = nil
    diagnosisSync[src]  = nil
    -- Nettoyer les syncs de diagnostic où ce joueur était patient
    for doctor, patient in pairs(diagnosisSync) do
        if patient == src then
            diagnosisSync[doctor] = nil
        end
    end
end)

-- Cache la santé envoyée par le client
RegisterNetEvent("amb_server:cacheHealth", function(hp)
    local src = source
    local h = tonumber(hp)
    if h and h >= 100 and h <= 200 then
        playerHealth[src] = h
    end
end)

-- ============================================================
--  Callbacks serveur
-- ============================================================

Framework.CreateCallback("amb_server:getSavedHealth", function(src, cb)
    cb(playerHealth[src] or 200)
end)

Framework.CreateCallback("amb_server:checkPermissions", function(src, cb, perm)
    cb(Framework.HasPermission(src, perm or Config.Permission or "admin"))
end)

Framework.CreateCallback("amb_server:isPlayerDowned", function(src, cb, targetSrc)
    cb(playerDowned[tonumber(targetSrc)] == true)
end)

Framework.CreateCallback("amb_server:getEMSOnDutyCount", function(src, cb)
    cb(GetOnDutyEMSCount())
end)

Framework.CreateCallback("amb_server:hasRequiredItem", function(src, cb, itemName)
    if not itemName then cb(true); return end
    local count = Framework.GetItemCount(src, itemName)
    cb((count or 0) >= 1)
end)

-- ============================================================
--  Gestion de l'état downed
-- ============================================================

RegisterNetEvent("amb_server:SetDowned", function(state)
    local src = source
    playerDowned[src] = (true == state)

    local player = Framework.GetPlayer(src)
    if player then
        Framework.SetDeathStatus(src, state)
    end

    if not state then
        -- Réinitialiser les blessures à la réanimation
        playerInjuries[src] = GetDefaultInjuries()
        TriggerClientEvent("amb_client:resetInjuries", src)
        TriggerClientEvent("amb_client:onPlayerRevive", src)
    end
end)

-- Bleed-out : le timer côté client est écoulé
RegisterNetEvent("amb_server:bleedOut", function()
    local src = source
    playerDowned[src] = false

    -- Téléporter à l'hôpital si configuré
    local spawnCoords = Config.Medical and Config.Medical.HospitalSpawn
    if spawnCoords then
        TriggerClientEvent("amb_client:setDowned", src, false, 0)
        Wait(500)
        TriggerClientEvent("amb_client:teleportToHospital", src, spawnCoords)
    else
        TriggerClientEvent("amb_client:setDowned", src, false, 0)
    end

    playerInjuries[src] = GetDefaultInjuries()
    TriggerClientEvent("amb_client:resetInjuries", src)
    TriggerClientEvent("amb_client:onPlayerRevive", src)
end)

-- Déclenché quand un joueur meurt côté client
RegisterNetEvent("amb_server:playerDied", function(mode)
    local src = source
    playerDowned[src] = true
    Framework.SetDeathStatus(src, true)
    TriggerClientEvent("amb_client:onPlayerDeath", src, mode or "dead")
end)

-- ============================================================
--  Blessures
-- ============================================================

RegisterNetEvent("amb_server:requestInjuries", function(targetSrc)
    local src = source
    local tid = tonumber(targetSrc)
    if not tid then return end

    -- Enregistrer le sync
    diagnosisSync[src] = tid

    local injuries = GetPlayerInjuries(tid)
    TriggerClientEvent("amb_client:receiveDiagnosisData", src, injuries)
end)

RegisterNetEvent("amb_server:stopDiagnosisSync", function(targetSrc)
    local src = source
    diagnosisSync[src] = nil
end)

RegisterNetEvent("amb_server:HealPlayer", function(targetSrc, zone, amount)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    local injuries = GetPlayerInjuries(tid)
    if injuries[zone] then
        injuries[zone].level = math.max(0, (injuries[zone].level or 0) - (amount or 1))
        if injuries[zone].level <= 0 then
            injuries[zone].level    = 0
            injuries[zone].bullet   = false
            injuries[zone].bandaged = false
        end
    end

    -- Vérifier si toutes les blessures sont soignées
    local allHealed = true
    for zoneName, data in pairs(injuries) do
        if type(data) == "table" and (data.level or 0) > 0 then
            allHealed = false
            break
        end
    end
    if (injuries.bleeding or 0) > 0 then allHealed = false end

    -- Notifier le médecin et le patient
    TriggerClientEvent("amb_client:receiveDiagnosisData", src, injuries)
    TriggerClientEvent("amb_client:receiveInjuryData", tid, injuries)

    if allHealed and playerDowned[tid] then
        playerDowned[tid] = false
        Framework.SetDeathStatus(tid, false)
        TriggerClientEvent("amb_client:setDowned", tid, false, 0)
        TriggerClientEvent("amb_client:onPlayerRevive", tid)
        playerInjuries[tid] = GetDefaultInjuries()
    end
end)

RegisterNetEvent("amb_server:applyBandage", function(targetSrc, zone)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    local injuries = GetPlayerInjuries(tid)
    if injuries[zone] then
        injuries[zone].bandaged = true
    end

    TriggerClientEvent("amb_client:receiveDiagnosisData", src, injuries)
    TriggerClientEvent("amb_client:receiveInjuryData", tid, injuries)
end)

RegisterNetEvent("amb_server:ClampBleeding", function(targetSrc)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    local injuries = GetPlayerInjuries(tid)
    injuries.bleeding = 0

    TriggerClientEvent("amb_client:receiveDiagnosisData", src, injuries)
    TriggerClientEvent("amb_client:receiveInjuryData", tid, injuries)
end)

RegisterNetEvent("amb_server:giveFludro", function(targetSrc)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    local injuries = GetPlayerInjuries(tid)
    if injuries.head then
        injuries.head.needsFludro = false
        injuries.head.level = math.max(0, (injuries.head.level or 1) - 1)
    end

    TriggerClientEvent("amb_client:receiveDiagnosisData", src, injuries)
    TriggerClientEvent("amb_client:receiveInjuryData", tid, injuries)
end)

RegisterNetEvent("amb_server:updateHungerWorkflow", function(targetSrc)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    local injuries = GetPlayerInjuries(tid)
    if injuries.right_arm then
        injuries.right_arm.hunger = false
        injuries.right_arm.level  = 0
    end
    if injuries.head then
        injuries.head.needsFludro = true
        injuries.head.level = math.max(1, injuries.head.level or 1)
    end

    TriggerClientEvent("amb_client:receiveDiagnosisData", src, injuries)
    TriggerClientEvent("amb_client:receiveInjuryData", tid, injuries)
end)

RegisterNetEvent("amb_server:removeClothes", function(targetSrc, clothingType)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    if clothingType == "top" then
        TriggerClientEvent("amb_client:removeClothes", tid, "top")
    elseif clothingType == "bottom" then
        TriggerClientEvent("amb_client:removeClothes", tid, "bottom")
    end
end)

-- ============================================================
--  CPR
-- ============================================================

RegisterNetEvent("amb_server:startCombinedCPR", function(targetSrc)
    local src = source
    local tid = tonumber(targetSrc)
    if not tid then return end
    TriggerClientEvent("amb_client:startCPRAnim", tid)
end)

RegisterNetEvent("amb_server:stopCombinedCPR", function(targetSrc)
    local src = source
    local tid = tonumber(targetSrc)
    if not tid then return end
    TriggerClientEvent("amb_client:stopCPRAnim", tid)
end)

RegisterNetEvent("amb_server:finishCPR", function(targetSrc)
    local src = source
    if not IsEMSJob(src) then return end

    local tid = tonumber(targetSrc)
    if not tid then return end

    playerDowned[tid] = false
    Framework.SetDeathStatus(tid, false)
    playerInjuries[tid] = GetDefaultInjuries()

    TriggerClientEvent("amb_client:setDowned", tid, false, 0)
    TriggerClientEvent("amb_client:onPlayerRevive", tid)
    TriggerClientEvent("amb_client:resetInjuries", tid)
    Framework.Notify(tid, "You have been revived!", "success")
end)

-- ============================================================
--  Compatibilité exports
-- ============================================================

RegisterNetEvent("amb_server:compat:sedateTarget", function(targetSrc)
    local src = source
    local tid = tonumber(targetSrc)
    if not tid then return end
    TriggerClientEvent("amb_client:compat:applySedative", tid)
end)

RegisterNetEvent("amb_server:compat:placeInVehicle", function(targetSrc, netVehicle, seat)
    local src = source
    local tid = tonumber(targetSrc)
    if not tid then return end
    TriggerClientEvent("amb_client:compat:warpIntoVehicle", tid, netVehicle, seat)
end)

RegisterNetEvent("amb_server:compat:loadOnStretcher", function(targetSrc, netObject)
    local src = source
    local tid = tonumber(targetSrc)
    if not tid then return end
    TriggerClientEvent("amb_client:compat:loadOnStretcher", tid, netObject)
end)

RegisterNetEvent("amb_server:compat:resetVitals", function()
    local src = source
    playerInjuries[src] = GetDefaultInjuries()
    TriggerClientEvent("amb_client:resetInjuries", src)
end)

-- ============================================================
--  Exports serveur
-- ============================================================

exports("IsPlayerDowned", function(src)
    return playerDowned[tonumber(src)] == true
end)

exports("SetPlayerDowned", function(src, state)
    local tid = tonumber(src)
    if not tid then return end
    playerDowned[tid] = (true == state)
    Framework.SetDeathStatus(tid, state)
    if state then
        TriggerClientEvent("amb_client:onPlayerDeath", tid, "dead")
    else
        playerInjuries[tid] = GetDefaultInjuries()
        TriggerClientEvent("amb_client:onPlayerRevive", tid)
        TriggerClientEvent("amb_client:resetInjuries", tid)
    end
end)

exports("RevivePlayer", function(src)
    local tid = tonumber(src)
    if not tid then return end
    playerDowned[tid] = false
    Framework.SetDeathStatus(tid, false)
    playerInjuries[tid] = GetDefaultInjuries()
    TriggerClientEvent("amb_client:setDowned", tid, false, 0)
    TriggerClientEvent("amb_client:onPlayerRevive", tid)
    TriggerClientEvent("amb_client:resetInjuries", tid)
end)

exports("GetPlayerInjuries", function(src)
    return GetPlayerInjuries(tonumber(src))
end)

exports("IsAmbulanceReady", function()
    return true
end)
