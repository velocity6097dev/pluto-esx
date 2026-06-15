-- ============================================================
--  server/impound.lua  –  Fourrière
-- ============================================================

--- Récupérer un véhicule de la fourrière.
RegisterNetEvent("plt_departments:server:unimpoundVehicle", function(plate, spawnPoint)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    -- Vérifier que le véhicule est bien en fourrière
    local row = MySQL.single.await(
        "SELECT * FROM plt_impound WHERE plate=? AND released=0 LIMIT 1",
        { plate }
    )

    if not row then
        Framework.Notify(src, "Vehicle not found in impound.", "error")
        return
    end

    -- Vérifier si une amende est requise
    local fine = tonumber(row.fine) or 0
    if fine > 0 then
        local hasMoney = player.functions.GetMoney("bank") >= fine
        if not hasMoney then
            Framework.Notify(src, T("not_enough_money_bank"), "error")
            return
        end
        player.functions.RemoveMoney("bank", fine, "impound_fee")
        Framework.Notify(src, T("paid_unimpound", { amount = fine }), "primary")
    end

    -- Marquer comme récupéré
    MySQL.update.await(
        "UPDATE plt_impound SET released=1 WHERE id=?",
        { row.id }
    )

    -- Spawner le véhicule si un point de spawn est fourni
    if spawnPoint then
        -- Le spawn est géré côté client via le garage NUI
        TriggerClientEvent("plt_departments:client:spawnImpoundedVehicle", src, {
            plate      = plate,
            model      = row.model or "police",
            spawnPoint = spawnPoint,
        })
    end

    Framework.Notify(src, T("vehicle_unimpounded"), "success")
end)

--- Récupérer les véhicules en fourrière (avec filtre par département).
Framework.CreateCallback("plt_departments:server:getImpoundedVehicles", function(src, cb)
    local rows = MySQL.query.await(
        "SELECT * FROM plt_impound WHERE released=0 ORDER BY seized_at DESC"
    ) or {}
    cb(rows)
end)
