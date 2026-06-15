-- ============================================================
--  server/warrants_bolos.lua  –  BOLOs, Mandats, Dossiers
-- ============================================================

-- ============================================================
--  BOLOs
-- ============================================================

--- Ajoute un BOLO. Retourne l'ID créé.
exports("AddBolo", function(data)
    if not data then return nil end
    local id = MySQL.insert.await(
        [[INSERT INTO plt_bolos (type, title, description, plate, owner, last_seen, issued_by, issued_date)
          VALUES (?, ?, ?, ?, ?, ?, ?, NOW())]],
        {
            data.type        or "vehicle",
            data.title       or "",
            data.description or "",
            data.plate       or nil,
            data.owner       or nil,
            data.lastSeen    or nil,
            data.issuedBy    or nil,
        }
    )
    -- Synchroniser avec tous les clients ALPR
    TriggerClientEvent("plt_departments:client:SyncBolos", -1, GetAllBolos())
    return id
end)

--- Met à jour un BOLO existant.
exports("UpdateBolo", function(id, data)
    if not id or not data then return false end
    MySQL.update.await(
        [[UPDATE plt_bolos SET type=?, title=?, description=?, plate=?, owner=?, last_seen=?, issued_by=?
          WHERE id=?]],
        {
            data.type        or "vehicle",
            data.title       or "",
            data.description or "",
            data.plate       or nil,
            data.owner       or nil,
            data.lastSeen    or nil,
            data.issuedBy    or nil,
            id,
        }
    )
    TriggerClientEvent("plt_departments:client:SyncBolos", -1, GetAllBolos())
    return true
end)

--- Archive (supprime logiquement) un BOLO.
exports("DeleteBolo", function(id)
    if not id then return false end
    MySQL.update.await("UPDATE plt_bolos SET archived=1 WHERE id=?", { id })
    TriggerClientEvent("plt_departments:client:SyncBolos", -1, GetAllBolos())
    return true
end)

--- Retourne tous les BOLOs actifs.
function GetAllBolos()
    local rows = MySQL.query.await("SELECT * FROM plt_bolos WHERE archived=0") or {}
    local bolos = {}
    for _, row in ipairs(rows) do
        bolos[tostring(row.id)] = {
            id          = row.id,
            type        = row.type,
            title       = row.title,
            description = row.description,
            plate       = row.plate,
            owner       = row.owner,
            lastSeen    = row.last_seen,
            issuedBy    = row.issued_by,
            issuedDate  = row.issued_date,
        }
    end
    return bolos
end

-- ============================================================
--  Mandats d'arrêt
-- ============================================================

--- Ajoute un mandat. Retourne l'ID créé.
exports("AddWarrant", function(data)
    if not data then return nil end
    local id = MySQL.insert.await(
        [[INSERT INTO plt_warrants (subject, charges, description, issued_by, issued_date)
          VALUES (?, ?, ?, ?, NOW())]],
        {
            data.subject     or "",
            data.charges     or "",
            data.description or "",
            data.issuedBy    or nil,
        }
    )
    return id
end)

--- Met à jour un mandat existant.
exports("UpdateWarrant", function(id, data)
    if not id or not data then return false end
    MySQL.update.await(
        [[UPDATE plt_warrants SET subject=?, charges=?, description=?, issued_by=?
          WHERE id=?]],
        {
            data.subject     or "",
            data.charges     or "",
            data.description or "",
            data.issuedBy    or nil,
            id,
        }
    )
    return true
end)

--- Marque un mandat comme complété / supprimé.
exports("DeleteWarrant", function(id)
    if not id then return false end
    MySQL.update.await("UPDATE plt_warrants SET completed=1 WHERE id=?", { id })
    return true
end)

-- ============================================================
--  Événements réseau – BOLOs (depuis le Boss Menu)
-- ============================================================

RegisterNetEvent("plt_departments:server:addBolo", function(data)
    local src = source
    if not data then return end
    local id = exports.plt_departments:AddBolo(data)
    Framework.Notify(src, T("bolo_issued"), "success")
    -- Renvoyer les BOLOs mis à jour au client
    TriggerClientEvent("plt_departments:client:SyncBolos", src, GetAllBolos())
end)

RegisterNetEvent("plt_departments:server:updateBolo", function(id, data)
    local src = source
    exports.plt_departments:UpdateBolo(id, data)
    Framework.Notify(src, T("bolo_updated"), "success")
end)

RegisterNetEvent("plt_departments:server:archiveBolo", function(id)
    local src = source
    exports.plt_departments:DeleteBolo(id)
    Framework.Notify(src, T("bolo_archived"), "success")
end)

-- ============================================================
--  Événements réseau – Mandats
-- ============================================================

RegisterNetEvent("plt_departments:server:addWarrant", function(data)
    local src = source
    if not data then return end
    exports.plt_departments:AddWarrant(data)
    Framework.Notify(src, T("warrant_issued"), "success")
end)

RegisterNetEvent("plt_departments:server:updateWarrant", function(id, data)
    local src = source
    exports.plt_departments:UpdateWarrant(id, data)
    Framework.Notify(src, T("warrant_updated"), "success")
end)

RegisterNetEvent("plt_departments:server:completeWarrant", function(id)
    local src = source
    MySQL.update.await("UPDATE plt_warrants SET completed=1 WHERE id=?", { id })
    Framework.Notify(src, T("warrant_completed"), "success")
end)

RegisterNetEvent("plt_departments:server:deleteWarrant", function(id)
    local src = source
    exports.plt_departments:DeleteWarrant(id)
    Framework.Notify(src, T("warrant_deleted"), "success")
end)

-- ============================================================
--  Événements réseau – Dossiers (Case Files)
-- ============================================================

RegisterNetEvent("plt_departments:server:addCaseFile", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player or not data then return end

    MySQL.insert.await(
        [[INSERT INTO plt_case_files (job, title, description, author_cid, status, created_at)
          VALUES (?, ?, ?, ?, 'open', NOW())]],
        { data.job, data.title or "", data.description or "", player.citizenid }
    )
    Framework.Notify(src, T("case_file_created"), "success")
end)

RegisterNetEvent("plt_departments:server:updateCaseFile", function(id, data)
    local src = source
    if not id or not data then return end
    MySQL.update.await(
        "UPDATE plt_case_files SET title=?, description=?, status=? WHERE id=?",
        { data.title or "", data.description or "", data.status or "open", id }
    )
    Framework.Notify(src, T("case_file_updated"), "success")
end)

RegisterNetEvent("plt_departments:server:archiveCaseFile", function(id)
    local src = source
    MySQL.update.await("UPDATE plt_case_files SET status='archived' WHERE id=?", { id })
    Framework.Notify(src, T("case_file_archived"), "success")
end)

-- ============================================================
--  Événements réseau – Articles / News
-- ============================================================

RegisterNetEvent("plt_departments:server:postArticle", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player or not data then return end

    MySQL.insert.await(
        "INSERT INTO plt_dept_news (job, title, content, author_cid, posted_at) VALUES (?, ?, ?, ?, NOW())",
        { data.job, data.title or "", data.content or "", player.citizenid }
    )
    Framework.Notify(src, T("article_posted"), "success")
end)

RegisterNetEvent("plt_departments:server:deleteArticle", function(id)
    local src = source
    MySQL.update.await("DELETE FROM plt_dept_news WHERE id=?", { id })
    Framework.Notify(src, T("article_deleted"), "success")
end)

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("plt_departments:server:getBolos", function(src, cb)
    cb(GetAllBolos())
end)

Framework.CreateCallback("plt_departments:server:getWarrants", function(src, cb)
    local rows = MySQL.query.await("SELECT * FROM plt_warrants WHERE completed=0") or {}
    cb(rows)
end)

Framework.CreateCallback("plt_departments:server:getCaseFiles", function(src, cb, job)
    local rows = MySQL.query.await(
        "SELECT * FROM plt_case_files WHERE job=? AND status != 'archived' ORDER BY created_at DESC",
        { job }
    ) or {}
    cb(rows)
end)

Framework.CreateCallback("plt_departments:server:checkBolo", function(src, cb, plate)
    if not plate then cb(false); return end
    local clean = plate:gsub("%s+", ""):upper()
    local row = MySQL.single.await(
        "SELECT id FROM plt_bolos WHERE plate=? AND archived=0 LIMIT 1",
        { clean }
    )
    cb(row ~= nil)
end)

-- ============================================================
--  Synchronisation des BOLOs au démarrage
-- ============================================================

AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    -- Sync BOLOs vers tous les clients après un délai
    SetTimeout(3000, function()
        TriggerClientEvent("plt_departments:client:SyncBolos", -1, GetAllBolos())
    end)
end)

-- Sync quand un joueur rejoint
AddEventHandler("playerSpawned", function()
    local src = source
    SetTimeout(2000, function()
        TriggerClientEvent("plt_departments:client:SyncBolos", src, GetAllBolos())
    end)
end)
