-- ============================================================
--  server/officer_menu.lua  –  Actions officier côté serveur
-- ============================================================

-- ============================================================
--  Menottes
-- ============================================================

RegisterNetEvent("plt_departments:server:CuffPlayer", function(targetServerId, isSoftCuff, isZipTie, action)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    -- Vérifier si l'item menottes est requis
    if Config.Handcuffs and Config.Handcuffs.RequireItem then
        if not Inventory.HasItem(src, Config.Handcuffs.ItemName, 1) then
            Framework.Notify(src, T("need_handcuffs"), "error")
            return
        end
    end

    -- Vérifier si la clé est requise pour démenotter
    if action == "uncuff" and Config.Handcuffs and Config.Handcuffs.RequireKey then
        if not Inventory.HasItem(src, Config.Handcuffs.KeyItemName, 1) then
            Framework.Notify(src, T("need_handcuff_key"), "error")
            return
        end
    end

    local targetPlayer = Framework.GetPlayer(targetServerId)
    if not targetPlayer then return end

    if action == "cuff" then
        -- Menotter
        TriggerClientEvent("plt_departments:client:setCuffed", targetServerId, true, isSoftCuff, isZipTie)
        Player(targetServerId).state:set("isCuffed", true, true)
        Framework.Notify(targetServerId, T("being_handcuffed"), "primary")
    elseif action == "uncuff" then
        -- Démenotter
        TriggerClientEvent("plt_departments:client:setCuffed", targetServerId, false)
        Player(targetServerId).state:set("isCuffed", false, true)
        Framework.Notify(targetServerId, T("you_were_uncuffed"), "success")
    else
        -- Toggle
        local isCuffed = Player(targetServerId).state.isCuffed
        if isCuffed then
            TriggerClientEvent("plt_departments:client:setCuffed", targetServerId, false)
            Player(targetServerId).state:set("isCuffed", false, true)
            Framework.Notify(targetServerId, T("you_were_uncuffed"), "success")
        else
            TriggerClientEvent("plt_departments:client:setCuffed", targetServerId, true, isSoftCuff, isZipTie)
            Player(targetServerId).state:set("isCuffed", true, true)
            Framework.Notify(targetServerId, T("being_handcuffed"), "primary")
        end
    end
end)

-- ============================================================
--  Escorte
-- ============================================================

RegisterNetEvent("plt_departments:server:setPlayerEscort", function(targetServerId, officerServerId, isEscorting, isZipTie, reason)
    local src = source

    if isEscorting then
        -- Démarrer l'escorte
        Player(targetServerId).state:set("isEscorted", src, true)
        TriggerClientEvent("plt_departments:client:StartOfficerEscort", src)
        LocalPlayer.state:set("blockHandsUp", true, true)
    else
        -- Arrêter l'escorte
        Player(targetServerId).state:set("isEscorted", false, true)
        TriggerClientEvent("plt_departments:client:StopOfficerEscort", src)
        Player(src).state:set("blockHandsUp", false, true)
    end
end)

-- ============================================================
--  Mise en véhicule
-- ============================================================

RegisterNetEvent("plt_departments:server:putInVehicle", function(targetServerId, netVehId, seat)
    local src = source
    TriggerClientEvent("plt_departments:client:setInVehicle", targetServerId, netVehId, seat)
end)

RegisterNetEvent("plt_departments:server:removeFromVehicle", function(targetServerId)
    local src = source
    TriggerClientEvent("plt_departments:client:exitVehicle", targetServerId)
end)

-- ============================================================
--  Fouille d'un joueur
-- ============================================================

RegisterNetEvent("plt_departments:server:searchPlayer", function(targetServerId)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    Inventory.OpenPlayerInventory(src, targetServerId)
end)

-- ============================================================
--  K9 – Spawn
-- ============================================================

Framework.CreateCallback("plt_departments:server:spawnK9", function(src, cb, nodeId)
    local player = Framework.GetPlayer(src)
    if not player then cb(nil, nil); return end

    -- Modèle par défaut : rottweiler
    local modelHash = GetHashKey("a_c_rottweiler")

    -- Chercher les coordonnées de spawn K9 dans les données du département
    local spawnCoords = nil
    local deptData = exports.plt_departments:GetDepartmentsData()
    if deptData and deptData.nodes then
        for _, node in ipairs(deptData.nodes) do
            if node.id == nodeId and node.k9SpawnCoords then
                spawnCoords = node.k9SpawnCoords
                break
            end
        end
    end

    -- Fallback : position du joueur
    if not spawnCoords then
        local ped = GetPlayerPed(src)
        if ped and ped ~= 0 then
            local coords = GetEntityCoords(ped)
            spawnCoords = {
                x = coords.x + 2.0,
                y = coords.y,
                z = coords.z,
                h = GetEntityHeading(ped),
            }
        end
    end

    cb(modelHash, spawnCoords)
end)

-- ============================================================
--  Uniforme
-- ============================================================

Framework.CreateCallback("plt_departments:server:getUniform", function(src, cb, nodeId)
    local player = Framework.GetPlayer(src)
    if not player then cb(nil); return end

    -- Récupérer l'uniforme du rang depuis la DB
    local row = MySQL.single.await(
        "SELECT outfit FROM plt_dept_outfits WHERE job = ? AND grade = ?",
        { player.job.name, player.job.grade }
    )

    if row and row.outfit then
        cb(json.decode(row.outfit))
    else
        cb(nil)
    end
end)
