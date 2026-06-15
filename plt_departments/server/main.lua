-- ============================================================
--  server/main.lua  –  Logique serveur principale
-- ============================================================

local departmentData = {}   -- Données des départements (chargées depuis la DB)
local playerJobs     = {}   -- { [source] = { dept, grade, onDuty } }

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Retourne les données du joueur ou nil.
local function GetPLTPlayer(src)
    return Framework.GetPlayer(src)
end

--- Vérifie si un joueur est en service dans un département.
local function IsOnDuty(src)
    return playerJobs[src] and playerJobs[src].onDuty
end

-- ============================================================
--  Chargement des données depuis la DB
-- ============================================================

local function LoadDepartmentData()
    local rows = MySQL.query.await("SELECT * FROM plt_departments")
    if not rows then return end
    departmentData = {}
    for _, row in ipairs(rows) do
        local data = json.decode(row.data or "{}")
        departmentData[row.id] = data
    end
end

-- Charger au démarrage
AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    LoadDepartmentData()
    print("[plt_departments] Server started. Departments loaded: " .. #departmentData)
end)

-- ============================================================
--  Synchronisation des données
-- ============================================================

--- Envoie les données du département à un joueur.
local function SyncPlayerData(src)
    local player = GetPLTPlayer(src)
    if not player then return end

    TriggerClientEvent("plt_departments:client:syncDepartmentData", src, {
        nodes = departmentData.nodes or {},
        links = departmentData.links or {},
    })
end

--- Synchronise tous les joueurs connectés.
local function SyncAllPlayers()
    for _, src in ipairs(GetPlayers()) do
        SyncPlayerData(tonumber(src))
    end
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Demande de synchronisation initiale.
RegisterNetEvent("plt_departments:s0", function()
    local src = source
    SyncPlayerData(src)
end)

--- Basculer le service (on duty / off duty).
RegisterNetEvent("plt_departments:s3", function(job, nodeId)
    local src    = source
    local player = GetPLTPlayer(src)
    if not player then return end

    local currentJob = playerJobs[src]
    if not currentJob then return end

    local newDuty = not currentJob.onDuty
    playerJobs[src].onDuty = newDuty

    player.functions.SetDuty(newDuty)

    TriggerClientEvent("plt_departments:client:updateJob", src, {
        dept   = currentJob.dept,
        grade  = currentJob.grade,
        onDuty = newDuty,
    })

    Framework.Notify(src, newDuty and "You are now ON DUTY." or "You are now OFF DUTY.",
        newDuty and "success" or "primary")
end)

--- Ouvrir le stash du département.
RegisterNetEvent("plt_departments:si", function(job, nodeId)
    local src = source
    local stashId = "plt_dept_stash_" .. tostring(job) .. "_" .. tostring(nodeId)
    Inventory.RegisterStash(stashId, "Department Stash", 50, 100000)
    Inventory.OpenStash(src, stashId, "Department Stash", 50, 100000)
end)

-- ============================================================
--  Callbacks serveur
-- ============================================================

--- Récupérer les données complètes du département.
Framework.CreateCallback("plt_departments:server:GetData", function(src, cb)
    local player = GetPLTPlayer(src)
    if not player then cb({}); return end

    cb({
        departments     = departmentData,
        departmentCatalog = {},
        finances        = {},
        balances        = {},
        members         = {},
        warrants        = {},
        cases           = {},
        bolos           = {},
        dutyLogs        = {},
        transactions    = {},
        autoPay         = {},
        radars          = {},
        news            = {},
        mails           = {},
    })
end)

--- Vérifier une plaque d'immatriculation.
Framework.CreateCallback("plt_departments:server:checkPlate", function(src, cb, plate)
    if not plate then cb(nil); return end
    local cleanPlate = plate:gsub("%s+", ""):upper()

    local row = MySQL.single.await(
        "SELECT * FROM player_vehicles WHERE plate = ?",
        { cleanPlate }
    )

    if row then
        cb({
            plate  = cleanPlate,
            owner  = row.citizenid or "Unknown",
            model  = row.vehicle or "Unknown",
            stolen = row.stolen == 1,
        })
    else
        cb(nil)
    end
end)

--- Récupérer les véhicules en fourrière.
Framework.CreateCallback("plt_departments:server:getImpoundedVehicles", function(src, cb)
    local rows = MySQL.query.await("SELECT * FROM plt_impound") or {}
    cb(rows)
end)

--- Récupérer les radars actifs.
Framework.CreateCallback("plt_departments:server:getActiveRadars", function(src, cb)
    local rows = MySQL.query.await("SELECT * FROM plt_radars WHERE active = 1") or {}
    local radars = {}
    for _, row in ipairs(rows) do
        radars[row.id] = {
            id      = row.id,
            coords  = json.decode(row.coords or "{}"),
            heading = row.heading or 0.0,
            limit   = row.speed_limit or 80,
            name    = row.name or "Radar",
            deptId  = row.dept_id,
        }
    end
    cb(radars)
end)

--- Récupérer tous les départements.
Framework.CreateCallback("plt_departments:server:getAllDepts", function(src, cb)
    local rows = MySQL.query.await("SELECT id, label FROM plt_departments") or {}
    cb(rows)
end)

-- ============================================================
--  Gestion des joueurs
-- ============================================================

AddEventHandler("playerConnecting", function(name, setKickReason, deferrals)
    -- Rien de spécial à faire ici
end)

AddEventHandler("playerDropped", function(reason)
    local src = source
    playerJobs[src] = nil
end)

--- Mise à jour du job quand le framework change le job du joueur.
RegisterNetEvent("plt_departments:server:onJobUpdate", function(job, grade)
    local src    = source
    local player = GetPLTPlayer(src)
    if not player then return end

    playerJobs[src] = {
        dept   = job,
        grade  = grade or 0,
        onDuty = false,
    }

    TriggerClientEvent("plt_departments:client:updateJob", src, playerJobs[src])
end)

-- ============================================================
--  Saisie de véhicule
-- ============================================================

RegisterNetEvent("plt_departments:server:seizeVehicle", function(netVehId, reason, fine)
    local src    = source
    local player = GetPLTPlayer(src)
    if not player then return end

    local veh = NetToVeh(netVehId)
    if not veh or not DoesEntityExist(veh) then return end

    local plate = GetVehicleNumberPlateText(veh)

    -- Enregistrer en fourrière
    MySQL.insert.await(
        "INSERT INTO plt_impound (plate, reason, officer_id, seized_at) VALUES (?, ?, ?, NOW())",
        { plate, reason or "No reason", player.citizenid, }
    )

    -- Supprimer le véhicule
    DeleteEntity(veh)

    Framework.Notify(src, T("vehicle_seized", { plate = plate }), "success")
end)

-- ============================================================
--  Dispatch
-- ============================================================

RegisterNetEvent("plt_departments:server:createDispatchCall", function(callData)
    local src = source
    if not callData then return end

    -- Diffuser l'appel à tous les joueurs en service
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        if playerJobs[pid] and playerJobs[pid].onDuty then
            TriggerClientEvent("plt_departments:client:addDispatchCall", pid, callData)
        end
    end
end)

-- ============================================================
--  Exports serveur
-- ============================================================

exports("GetPlayerDepartment", function(src)
    return playerJobs[src] and playerJobs[src].dept or "none"
end)

exports("AddMoneyToDept", function(job, amount)
    MySQL.update.await(
        "UPDATE plt_dept_finances SET balance = balance + ? WHERE job = ?",
        { amount, job }
    )
    return true
end)

exports("SendDepartmentMail", function(job, subject, body)
    MySQL.insert.await(
        "INSERT INTO plt_dept_mails (job, subject, body, sent_at) VALUES (?, ?, ?, NOW())",
        { job, subject, body }
    )
    return true
end)

exports("IsDepartmentsReady", function()
    return true
end)

exports("GetDepartmentsData", function()
    return departmentData
end)

exports("GetDepartmentCatalog", function()
    return {}
end)

exports("ResolveDepartmentFromJob", function(job)
    return job
end)

exports("CuffPlayer", function(targetSrc, isSoftCuff, isZipTie)
    TriggerClientEvent("plt_departments:client:setCuffed", targetSrc, true, isSoftCuff, isZipTie)
end)

exports("UncuffPlayer", function(targetSrc)
    TriggerClientEvent("plt_departments:client:setCuffed", targetSrc, false)
end)

exports("ToggleCuffPlayer", function(targetSrc, isSoftCuff, isZipTie)
    TriggerClientEvent("plt_departments:client:toggleCuffed", targetSrc, isSoftCuff, isZipTie)
end)

exports("SeizeVehicle", function(netVehId, reason, fine)
    local veh = NetToVeh(netVehId)
    if not veh or not DoesEntityExist(veh) then return false end
    local plate = GetVehicleNumberPlateText(veh)
    MySQL.insert.await(
        "INSERT INTO plt_impound (plate, reason, seized_at) VALUES (?, ?, NOW())",
        { plate, reason or "No reason" }
    )
    DeleteEntity(veh)
    return true
end)

exports("RequestSeizeVehicle", function(netVehId, reason, fine)
    return exports.plt_departments:SeizeVehicle(netVehId, reason, fine)
end)
