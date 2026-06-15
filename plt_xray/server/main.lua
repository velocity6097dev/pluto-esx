-- ============================================================
--  plt_xray | server/main.lua
-- ============================================================

local ESX = exports["es_extended"]:getSharedObject()

local savedConfig = nil

-- ============================================================
--  Helpers
-- ============================================================

local function GetXPlayer(src)
    return ESX.GetPlayerFromId(src)
end

local function GetCharName(src)
    local xPlayer = GetXPlayer(src)
    if not xPlayer then return "Inconnu" end
    return xPlayer.getName() or "Inconnu"
end

local function IsAuthorized(src)
    local xPlayer = GetXPlayer(src)
    if not xPlayer then return false end
    local job = xPlayer.getJob()
    if not job then return false end
    for _, allowed in ipairs(Config.AuthorizedJobs) do
        if job.name == allowed then return true end
    end
    return false
end

local function IsAdmin(src)
    local xPlayer = GetXPlayer(src)
    if not xPlayer then return false end
    local group = xPlayer.getGroup()
    return group == "admin" or group == "superadmin"
end

-- ============================================================
--  Demande de données patient
--  Déclenché quand un joueur est détecté sur le lit de scan
-- ============================================================

RegisterNetEvent("plt_xray:server:requestPatientData")
AddEventHandler("plt_xray:server:requestPatientData", function(targetSrc)
    local src = source

    if type(targetSrc) ~= "number" then return end
    if not IsAuthorized(src) then return end

    local name = GetCharName(targetSrc)

    TriggerClientEvent("plt_xray:client:receivePatientData", src, targetSrc, name)
end)

-- ============================================================
--  Sauvegarde du scan dans le DMR
--  Déclenché après un scan X-Ray réussi
-- ============================================================

RegisterNetEvent("plt_xray:server:saveScanToDMR")
AddEventHandler("plt_xray:server:saveScanToDMR", function(patientSrc, injuries)
    local src = source

    if not patientSrc or not injuries then return end
    if not IsAuthorized(src) then return end

    local scannerName = GetCharName(src)
    local patientName = GetCharName(patientSrc)

    print(string.format(
        "^2[plt_xray] Scan DMR | Médecin: %s (%d) | Patient: %s (%d) | Blessures: %d^7",
        scannerName, src, patientName, patientSrc, #injuries
    ))

    -- Forward vers plt_ambulance_job si disponible
    if GetResourceState("plt_ambulance_job") == "started" then
        TriggerEvent("plt_ambulance:server:addXrayScanToDMR", src, patientSrc, injuries)
    end
end)

-- ============================================================
--  Demande de config sauvegardée
--  Déclenché au démarrage du client
-- ============================================================

RegisterNetEvent("plt_xray:server:requestConfig")
AddEventHandler("plt_xray:server:requestConfig", function()
    local src = source
    TriggerClientEvent("plt_xray:client:updateConfig", src, savedConfig)
end)

-- ============================================================
--  Sauvegarde de la configuration (admin uniquement)
--  Déclenché via /xrayedit ou /xraylocation
-- ============================================================

RegisterNetEvent("plt_xray:server:saveConfig")
AddEventHandler("plt_xray:server:saveConfig", function(newConfig)
    local src = source

    if not newConfig or type(newConfig) ~= "table" then return end

    if not IsAdmin(src) then
        print(string.format("^1[plt_xray] saveConfig refusé — SRC:%d n'est pas admin^7", src))
        return
    end

    savedConfig = newConfig

    print(string.format("^2[plt_xray] Config mise à jour par SRC:%d^7", src))

    -- Diffuser à tous les clients connectés
    TriggerClientEvent("plt_xray:client:updateConfig", -1, savedConfig)
end)

-- ============================================================
--  Relais état moniteur (depuis plt_ambulance_job)
-- ============================================================

RegisterNetEvent("plt_xray:server:setMonitorPower")
AddEventHandler("plt_xray:server:setMonitorPower", function(nodeId, state)
    TriggerClientEvent("plt_xray:client:setMonitorPower", -1, nodeId, state)
end)

-- ============================================================
--  Relais vitaux patient vers les moniteurs
-- ============================================================

RegisterNetEvent("plt_xray:server:updatePatientVitals")
AddEventHandler("plt_xray:server:updatePatientVitals", function(nodeId, vitals)
    if not nodeId or not vitals then return end
    TriggerClientEvent("plt_xray:client:updatePatientVitals", -1, nodeId, vitals)
end)

-- ============================================================
--  Démarrage
-- ============================================================

AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    print("^2[plt_xray] Serveur démarré.^7")
end)
