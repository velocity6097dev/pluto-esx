-- ============================================================
--  server/comms.lua  –  Communications inter-départements
-- ============================================================

local deptMessages = {}  -- { [deptKey] = { messages } }

--- Génère une clé unique pour une paire de départements.
local function GetDeptKey(dept1, dept2)
    local sorted = { tostring(dept1), tostring(dept2) }
    table.sort(sorted)
    return sorted[1] .. "_" .. sorted[2]
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Envoyer un message de département.
RegisterNetEvent("plt_departments:server:sendDeptMessage", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local fromDept = data.fromDept
    local toDept   = data.toDept
    local message  = data.message

    if not fromDept or not toDept or not message then return end

    local key = GetDeptKey(fromDept, toDept)
    if not deptMessages[key] then
        deptMessages[key] = {}
    end

    local msg = {
        id        = #deptMessages[key] + 1,
        from      = player.name,
        fromDept  = fromDept,
        message   = message,
        timestamp = os.time(),
    }

    table.insert(deptMessages[key], msg)

    -- Limiter à 100 messages
    if #deptMessages[key] > 100 then
        table.remove(deptMessages[key], 1)
    end

    -- Diffuser aux joueurs des deux départements
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        local pPlayer = Framework.GetPlayer(pid)
        if pPlayer then
            local pJob = pPlayer.job and pPlayer.job.name
            if pJob == fromDept or pJob == toDept then
                TriggerClientEvent("plt_departments:client:receiveDeptComms", pid,
                    deptMessages[key], fromDept, toDept)
            end
        end
    end
end)

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("plt_departments:server:getDeptComms", function(src, cb, data)
    local player = Framework.GetPlayer(src)
    if not player then cb({}); return end

    local fromDept = data and data.fromDept
    local toDept   = data and data.toDept

    if not fromDept or not toDept then cb({}); return end

    local key = GetDeptKey(fromDept, toDept)
    cb(deptMessages[key] or {})
end)

Framework.CreateCallback("plt_departments:server:getAllDepts", function(src, cb)
    local rows = MySQL.query.await("SELECT id, label FROM plt_departments") or {}
    cb(rows)
end)
