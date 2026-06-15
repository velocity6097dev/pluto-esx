-- ============================================================
--  server/evidence.lua  –  Preuves côté serveur
-- ============================================================

local evidenceItems = {}  -- { [id] = { coords, type, weaponHash, ... } }
local evidenceCounter = 0

-- ============================================================
--  Chargement des preuves depuis la DB
-- ============================================================

local function LoadEvidence()
    local rows = MySQL.query.await("SELECT * FROM plt_evidence WHERE collected = 0") or {}
    evidenceItems = {}
    for _, row in ipairs(rows) do
        evidenceItems[row.id] = {
            id         = row.id,
            coords     = json.decode(row.coords or "{}"),
            weaponHash = row.weapon_hash,
            type       = row.evidence_type or "casing",
            createdAt  = row.created_at,
        }
    end
end

AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    LoadEvidence()
end)

-- ============================================================
--  Synchronisation
-- ============================================================

local function SyncEvidenceToAll()
    TriggerClientEvent("plt_departments:client:syncEvidence", -1, evidenceItems)
end

local function SyncEvidenceToPlayer(src)
    TriggerClientEvent("plt_departments:client:syncEvidence", src, evidenceItems)
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Dépôt d'une douille.
RegisterNetEvent("plt_departments:server:dropCasing", function(weaponHash, coords)
    local src = source

    -- Limiter le nombre de douilles
    local maxCasings = (Config.Evidence and Config.Evidence.MaxCasings) or 50
    local count = 0
    for _ in pairs(evidenceItems) do count = count + 1 end
    if count >= maxCasings then return end

    local lifetime = (Config.Evidence and Config.Evidence.CasingLifeTime or 30) * 60 * 1000

    local id = MySQL.insert.await(
        "INSERT INTO plt_evidence (coords, weapon_hash, evidence_type, created_at) VALUES (?, ?, 'casing', NOW())",
        { json.encode(coords), weaponHash }
    )

    if id then
        evidenceItems[id] = {
            id         = id,
            coords     = coords,
            weaponHash = weaponHash,
            type       = "casing",
        }

        -- Notifier tous les clients
        TriggerClientEvent("plt_departments:client:addEvidence", -1, id, evidenceItems[id])

        -- Supprimer après le délai configuré
        SetTimeout(lifetime, function()
            if evidenceItems[id] then
                evidenceItems[id] = nil
                MySQL.update.await("UPDATE plt_evidence SET collected = 1 WHERE id = ?", { id })
                TriggerClientEvent("plt_departments:client:removeEvidence", -1, id)
            end
        end)
    end
end)

--- Ramasser une preuve.
RegisterNetEvent("plt_departments:server:pickUpEvidence", function(evidenceId)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local item = evidenceItems[evidenceId]
    if not item then return end

    -- Vérifier si le joueur a un sac à preuves
    local evidenceItem = (Config.Evidence and Config.Evidence.EvidenceItem) or "evidence_bag"
    if not Inventory.HasItem(src, evidenceItem, 1) then
        Framework.Notify(src, T("need_evidence_bag"), "error")
        return
    end

    -- Retirer le sac et donner la preuve
    Inventory.RemoveItem(src, evidenceItem, 1)

    local metadata = {
        weaponHash = item.weaponHash,
        type       = item.type,
        evidenceId = evidenceId,
        collectedBy = player.citizenid,
        collectedAt = os.time(),
    }

    local success = Inventory.AddItem(src, "evidence_sample", 1, metadata)
    if success then
        evidenceItems[evidenceId] = nil
        MySQL.update.await("UPDATE plt_evidence SET collected = 1 WHERE id = ?", { evidenceId })
        TriggerClientEvent("plt_departments:client:removeEvidence", -1, evidenceId)
        Framework.Notify(src, T("evidence_collected", { item = item.type }), "success")
    else
        Framework.Notify(src, T("failed_collect_evidence"), "error")
    end
end)

--- Imprimer un rapport forensique.
RegisterNetEvent("plt_departments:server:printEvidenceReport", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local metadata = {
        weaponHash  = data.weaponHash,
        type        = data.type,
        analyzedBy  = player.citizenid,
        analyzedAt  = os.time(),
        reportId    = math.random(100000, 999999),
    }

    local success = Inventory.AddItem(src, "forensic_report", 1, metadata)
    if success then
        Framework.Notify(src, T("forensic_report_printed"), "success")
    else
        Framework.Notify(src, T("failed_print_report"), "error")
    end
end)

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("plt_departments:server:getEvidence", function(src, cb)
    cb(evidenceItems)
end)

Framework.CreateCallback("plt_departments:server:getPlayerEvidence", function(src, cb)
    local items = Inventory.GetItems(src)
    local evidenceSamples = {}
    for _, item in ipairs(items) do
        if item.name == "evidence_sample" and item.info then
            table.insert(evidenceSamples, {
                slot       = item.slot,
                weaponHash = item.info.weaponHash,
                type       = item.info.type,
                evidenceId = item.info.evidenceId,
            })
        end
    end
    cb(evidenceSamples)
end)
