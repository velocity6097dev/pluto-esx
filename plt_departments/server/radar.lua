-- ============================================================
--  server/radar.lua  –  Radars de vitesse côté serveur
-- ============================================================

local activeRadars = {}  -- { [radarId] = radarData }

-- ============================================================
--  Chargement des radars depuis la DB
-- ============================================================

local function LoadRadars()
    local rows = MySQL.query.await("SELECT * FROM plt_radars WHERE active = 1") or {}
    activeRadars = {}
    for _, row in ipairs(rows) do
        activeRadars[row.id] = {
            id      = row.id,
            coords  = json.decode(row.coords or "{}"),
            heading = row.heading or 0.0,
            limit   = row.speed_limit or 80,
            name    = row.name or "Radar",
            deptId  = row.dept_id,
        }
    end
end

AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    LoadRadars()
end)

-- ============================================================
--  Synchronisation
-- ============================================================

local function SyncRadarsToAll()
    TriggerClientEvent("plt_departments:client:syncRadars", -1, activeRadars)
end

local function SyncRadarsToPlayer(src)
    TriggerClientEvent("plt_departments:client:syncRadars", src, activeRadars)
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Enregistrer un nouveau radar.
RegisterNetEvent("plt_departments:server:registerRadar", function(coords, heading, limit, deptId, name)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local id = MySQL.insert.await(
        "INSERT INTO plt_radars (coords, heading, speed_limit, dept_id, name, active) VALUES (?, ?, ?, ?, ?, 1)",
        { json.encode(coords), heading, limit or 80, deptId, name or "Mobile Radar" }
    )

    if id then
        activeRadars[id] = {
            id      = id,
            coords  = coords,
            heading = heading,
            limit   = limit or 80,
            name    = name or "Mobile Radar",
            deptId  = deptId,
        }
        SyncRadarsToAll()
    end
end)

--- Supprimer un radar.
RegisterNetEvent("plt_departments:server:removeRadar", function(radarId)
    local src = source
    MySQL.update.await("UPDATE plt_radars SET active = 0 WHERE id = ?", { radarId })
    activeRadars[radarId] = nil
    SyncRadarsToAll()
end)

--- Mettre à jour un champ d'un radar.
RegisterNetEvent("plt_departments:server:updateRadarField", function(radarId, field, value)
    local src = source
    local allowed = { speed_limit = true, name = true }
    if not allowed[field] then return end

    MySQL.update.await(
        "UPDATE plt_radars SET " .. field .. " = ? WHERE id = ?",
        { value, radarId }
    )

    if activeRadars[radarId] then
        if field == "speed_limit" then
            activeRadars[radarId].limit = tonumber(value) or 80
        elseif field == "name" then
            activeRadars[radarId].name = value
        end
        SyncRadarsToAll()
    end
end)

--- Traiter une infraction radar.
RegisterNetEvent("plt_departments:server:processRadarViolation", function(radarId, netVehId, speed)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local radar = activeRadars[radarId]
    if not radar then return end

    local veh   = NetToVeh(netVehId)
    local plate = veh and DoesEntityExist(veh) and GetVehicleNumberPlateText(veh) or "UNKNOWN"

    -- Notifier les officiers en service dans ce département
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        TriggerClientEvent("plt_departments:client:playRadarFlash", pid)
    end

    -- Créer un appel dispatch automatique
    TriggerEvent("plt_departments:server:createDispatchCall", {
        code     = "10-11",
        title    = "Speed Violation",
        location = radar.name,
        coords   = radar.coords,
        time     = string.format("%02d:%02d", GetClockHours(), GetClockMinutes()),
        info     = string.format("Vehicle [%s] detected at %d km/h (limit: %d km/h)", plate, speed, radar.limit),
    })
end)

-- ============================================================
--  Callback
-- ============================================================

Framework.CreateCallback("plt_departments:server:getActiveRadars", function(src, cb)
    cb(activeRadars)
end)
