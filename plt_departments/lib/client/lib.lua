-- ============================================================
--  lib/client/lib.lua  –  Bibliothèque client PLT Departments
-- ============================================================

-- Initialisation des namespaces globaux
PLTClientNodes = PLTClientNodes or {}
PLTLibClient   = PLTLibClient   or {}

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Convertit une valeur en string, retourne nil si nil.
local function SafeToString(v)
    if v == nil then return nil end
    return tostring(v)
end

-- ============================================================
--  PLTClientNodes – Navigation dans le graphe de nœuds
-- ============================================================

--- Retourne un nœud par son ID dans DepartmentData.
--- @param nodeId any
--- @param data table DepartmentData
--- @return table|nil
function PLTClientNodes.GetNodeById(nodeId, data)
    if not data or not data.nodes then return nil end
    local id = SafeToString(nodeId)
    if not id then return nil end
    for _, node in ipairs(data.nodes) do
        if SafeToString(node.id) == id then
            return node
        end
    end
    return nil
end

--- Remonte le graphe de liens pour trouver le département parent d'un nœud.
--- @param nodeId any
--- @param data table DepartmentData
--- @return string|nil  ID du nœud département
function PLTClientNodes.ResolveDepartment(nodeId, data)
    if not data or not data.nodes or not data.links then return nil end
    local id = SafeToString(nodeId)
    if not id then return nil end

    -- Vérification directe : le nœud est-il lui-même un département ?
    local startNode = PLTClientNodes.GetNodeById(id, data)
    if startNode and startNode.type == "department" then
        return startNode.id
    end

    -- BFS sur les liens
    local visited = { [id] = true }
    local queue   = { id }

    while #queue > 0 do
        local current = table.remove(queue, 1)
        for _, link in ipairs(data.links) do
            local neighbor = nil
            if SafeToString(link.to) == current then
                neighbor = SafeToString(link.from)
            elseif SafeToString(link.from) == current then
                neighbor = SafeToString(link.to)
            end

            if neighbor and not visited[neighbor] then
                visited[neighbor] = true
                local node = PLTClientNodes.GetNodeById(neighbor, data)
                if node then
                    if node.type == "department" then
                        return node.id
                    end
                    table.insert(queue, neighbor)
                end
            end
        end
    end
    return nil
end

--- Retourne le nœud armurerie du département auquel appartient nodeId.
--- @param nodeId any
--- @param data table DepartmentData
--- @return table|nil
function PLTClientNodes.GetDepartmentArmoryNode(nodeId, data)
    if not data or not data.nodes then return nil end
    local deptId = PLTClientNodes.ResolveDepartment(nodeId, data)
    if not deptId then return nil end

    for _, node in ipairs(data.nodes) do
        if node.type == "armory" then
            local nodeDept = PLTClientNodes.ResolveDepartment(node.id, data)
            if nodeDept and tostring(nodeDept) == tostring(deptId) then
                return node
            end
        end
    end
    return nil
end

--- Retourne le nœud armurerie lié directement à nodeId, ou celui du département.
--- @param nodeId any
--- @param data table DepartmentData
--- @return table|nil
function PLTClientNodes.GetLinkedArmoryNode(nodeId, data)
    if not data or not data.nodes or not data.links then return nil end
    local id = SafeToString(nodeId)
    if not id then return nil end

    -- Chercher un lien direct vers un nœud armurerie
    for _, link in ipairs(data.links) do
        local neighbor = nil
        if SafeToString(link.from) == id then
            neighbor = SafeToString(link.to)
        elseif SafeToString(link.to) == id then
            neighbor = SafeToString(link.from)
        end
        if neighbor then
            local node = PLTClientNodes.GetNodeById(neighbor, data)
            if node and node.type == "armory" then
                return node
            end
        end
    end

    -- Fallback : armurerie du département
    return PLTClientNodes.GetDepartmentArmoryNode(nodeId, data)
end

-- ============================================================
--  Fonctions globales utilitaires
-- ============================================================

--- Retourne le frameworkJob associé à un nodeId de département.
--- @param nodeId any
--- @return string
function GetFrameworkJobFromNodeId(nodeId)
    if not DepartmentData or not DepartmentData.nodes then
        return tostring(nodeId)
    end
    local id = tostring(nodeId):lower()
    for _, node in ipairs(DepartmentData.nodes) do
        if tostring(node.id):lower() == id and node.type == "department" then
            if node.frameworkJob and node.frameworkJob ~= "" then
                return tostring(node.frameworkJob):lower()
            end
            break
        end
    end
    return id
end

--- Retourne l'ID du département parent d'un nœud.
--- @param nodeId any
--- @param data table DepartmentData
--- @return string|nil
function GetDepartmentForNode(nodeId, data)
    if PLTClientNodes and PLTClientNodes.ResolveDepartment then
        return PLTClientNodes.ResolveDepartment(nodeId, data)
    end
    return nil
end

-- ============================================================
--  Système de sécurité (challenge/nonce)
-- ============================================================

local _auth = {
    verified = false,
    nonce    = nil,
}

local _isOpeningBossMenu = false

-- Noms d'événements internes (obfusqués dans l'original)
local Events = {
    challengeClient  = "plt_departments:c:k",
    challengeReply   = "plt_departments:s:k",
    keepAlive        = "plt_departments:s:p",
    requestSync      = "plt_departments:s0",
    toggleDuty       = "plt_departments:s3",
    takeArmory       = "plt_departments:s4",
    updateDoor       = "plt_departments:s5",
    joinRadio        = "plt_departments:s6",
    leaveRadio       = "plt_departments:s7",
    moveRadio        = "plt_departments:s8",
    saveData         = "plt_departments:s9",
    hirePlayer       = "plt_departments:sa",
    updateRankSalary = "plt_departments:sb",
    manageDivision   = "plt_departments:sc",
    toggleMemberDiv  = "plt_departments:sd",
    financeAction    = "plt_departments:se",
    distributeSalary = "plt_departments:sf",
    toggleAutoPay    = "plt_departments:sg",
    submitReport     = "plt_departments:sh",
    openStash        = "plt_departments:si",
}

--- Déclenche un événement serveur sécurisé (nécessite que le challenge soit validé).
--- @param eventName string
--- @param ... any
--- @return boolean
function PLTLibClient.SecureTriggerServer(eventName, ...)
    if not _auth.verified then return false end
    TriggerServerEvent(eventName, ...)
    return true
end

-- ============================================================
--  Gestion du challenge d'authentification
-- ============================================================

RegisterNetEvent(Events.challengeClient, function(nonce)
    _auth.nonce    = nonce
    _auth.verified = false
    TriggerServerEvent(Events.challengeReply, nonce)
end)

RegisterNetEvent(Events.keepAlive, function()
    -- Maintien de la connexion
end)

--- Enregistre les callbacks de base du core (appelé depuis main.lua).
function PLTLibClient.RegisterCoreCallbacks()
    -- Demande de synchronisation initiale
    TriggerServerEvent(Events.requestSync)
end

-- Réception de la validation du challenge
RegisterNetEvent("plt_departments:c:verified", function()
    _auth.verified = true
end)

-- ============================================================
--  Gestion des interactions (HandleInteract)
-- ============================================================

--- Gère l'interaction avec un nœud (duty, stash, garage, armurerie, etc.)
--- @param data table  Données du nœud (locType, job, nodeId, coords)
function PLTLibClient.HandleInteract(data)
    if _isOpeningBossMenu then return end

    local locType = data.locType
    local job     = data.job
    local nodeId  = data.nodeId
    local coords  = data.coords

    if locType == "duty" then
        -- Ouvrir le mini-jeu de badge
        SetNuiFocus(true, true)
        SendNUIMessage({ action = "startSwipeMinigame" })

    elseif locType == "stash" then
        TriggerServerEvent(Events.openStash, job, nodeId)

    elseif locType == "evidence" then
        TriggerEvent("plt_departments:client:openForensicPC")

    elseif locType == "garage" or locType == "impound" or locType == "helipad" or locType == "armory" then
        Framework.TriggerCallback("plt_departments:server:GetData", function(serverData)
            if not serverData then return end
            local departments = serverData.departments
            local weapons     = {}
            local items       = {}
            local vehicles    = {}
            local spawnPoints = {}

            local deptId    = GetDepartmentForNode(nodeId, departments)
            local deptLabel = nil
            local armoryNode = nil

            -- Récupérer le label du département
            if deptId then
                local deptNode = PLTClientNodes.GetNodeById(deptId, departments)
                if deptNode and deptNode.label and deptNode.label ~= "" then
                    deptLabel = tostring(deptNode.label)
                end
            end

            -- Trouver le nœud armurerie lié
            if locType == "armory" then
                armoryNode = PLTClientNodes.GetLinkedArmoryNode(nodeId, departments)
            end

            -- Parcourir les nœuds pour collecter les données
            for _, node in ipairs(departments.nodes) do
                local matches = false
                if locType == "helipad" and node.type == "helipad" then
                    matches = true
                elseif locType == "garage" and node.type == "vehicle" then
                    matches = true
                elseif locType == "armory" and node.type == "armory" then
                    matches = true
                elseif locType == "impound" and (node.type == "vehicle" or node.type == "helipad") then
                    matches = true
                end

                if matches then
                    local nodeDept = GetDepartmentForNode(node.id, departments)
                    local isMyDept = nodeDept and deptId and tostring(nodeDept) == tostring(deptId)

                    -- Armurerie : collecter armes et items
                    if locType == "armory" and armoryNode then
                        local targetNode = (armoryNode.id == node.id) and node or nil
                        if not targetNode and isMyDept and node.type == "armory" then
                            targetNode = node
                        end
                        if targetNode then
                            -- Armes
                            if targetNode.weapons then
                                for _, w in ipairs(targetNode.weapons) do
                                    local minGrade = tonumber(w.minGrade) or 0
                                    if LocalPlayerJob.grade >= minGrade then
                                        table.insert(weapons, {
                                            name     = w.model,
                                            label    = w.label,
                                            category = "Firearms",
                                            grade    = minGrade,
                                            limit    = tonumber(w.limit) or 0,
                                        })
                                    end
                                end
                            end
                            -- Items
                            if targetNode.items then
                                for _, it in ipairs(targetNode.items) do
                                    local minGrade = tonumber(it.minGrade) or 0
                                    if LocalPlayerJob.grade >= minGrade then
                                        table.insert(items, {
                                            name     = it.model,
                                            label    = it.label,
                                            category = "Equipment",
                                            grade    = minGrade,
                                            limit    = tonumber(it.limit) or 0,
                                        })
                                    end
                                end
                            end
                        end
                    elseif isMyDept then
                        -- Véhicules / hélipads
                        if (locType == "garage" or locType == "helipad") and node.vehicles then
                            for _, v in ipairs(node.vehicles) do
                                local minGrade = tonumber(v.minGrade) or 0
                                if LocalPlayerJob.grade >= minGrade then
                                    table.insert(vehicles, v)
                                end
                            end
                        end
                        -- Points de spawn
                        local pts = (locType == "impound") and node.impoundSpawnPoints or node.spawnPoints
                        if pts then
                            for _, pt in ipairs(pts) do
                                table.insert(spawnPoints, pt)
                            end
                        end
                    end
                end
            end

            -- Ouvrir l'UI appropriée
            if locType == "armory" then
                if PLTSetArmoryNodeId then
                    PLTSetArmoryNodeId(armoryNode and armoryNode.id or nodeId)
                end
                SetNuiFocus(true, true)
                if PLTPushLocaleToNUI then PLTPushLocaleToNUI() end
                local title = ((deptLabel or job):upper()) .. " ARMORY"
                SendNUIMessage({
                    action   = "openArmory",
                    deptName = title,
                    weapons  = weapons,
                    items    = items,
                })

            elseif locType == "impound" then
                Framework.TriggerCallback("plt_departments:server:getImpoundedVehicles", function(impounded)
                    if #impounded > 0 then
                        SetNuiFocus(true, true)
                        if PLTPushLocaleToNUI then PLTPushLocaleToNUI() end
                        SendNUIMessage({
                            action      = "openGarage",
                            vehicles    = impounded,
                            spawnPoints = spawnPoints,
                            deptName    = (job:upper()) .. " IMPOUND",
                        })
                    else
                        Framework.Notify(T("no_impounded_vehicles"), "primary")
                    end
                end)

            else
                if #vehicles > 0 then
                    SetNuiFocus(true, true)
                    if PLTPushLocaleToNUI then PLTPushLocaleToNUI() end
                    local suffix = (locType == "helipad") and " HELIPAD" or " GARAGE"
                    SendNUIMessage({
                        action      = "openGarage",
                        vehicles    = vehicles,
                        spawnPoints = spawnPoints,
                        deptName    = (job:upper()) .. suffix,
                    })
                else
                    local key = (locType == "helipad") and "no_aircraft_configured" or "no_vehicles_configured"
                    Framework.Notify(T(key), "error")
                end
            end
        end)

    elseif locType == "store" then
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and DoesEntityExist(veh) then
            DeleteEntity(veh)
            Framework.Notify(T("vehicle_stored"), "success")
        else
            Framework.Notify(T("must_be_in_vehicle"), "error")
        end

    elseif locType == "boss_menu" then
        Framework.TriggerCallback("plt_departments:server:GetData", function(serverData)
            if not serverData then return end
            local departments = serverData.departments

            -- Trouver le nœud rank lié au département
            local rankNode = nil
            for _, link in ipairs(departments.links) do
                local neighbor = nil
                if link.from == job then neighbor = link.to
                elseif link.to == job then neighbor = link.from end
                if neighbor then
                    local node = PLTClientNodes.GetNodeById(neighbor, departments)
                    if node and node.type == "rank" then
                        rankNode = node
                        break
                    end
                end
            end

            if not rankNode or not rankNode.ranks then
                Framework.Notify(T("no_boss_perms"), "error")
                return
            end

            -- Trouver le rang du joueur
            local playerRank = nil
            for _, rank in ipairs(rankNode.ranks) do
                if rank.level == LocalPlayerJob.grade then
                    playerRank = rank
                    break
                end
            end

            if playerRank and playerRank.bossMenu then
                PLTLibClient.OpenBossMenuUI(
                    departments,
                    coords,
                    job,
                    serverData.departmentCatalog,
                    serverData.finances,
                    serverData.balances,
                    serverData.members,
                    serverData.warrants,
                    serverData.cases,
                    serverData.bolos,
                    serverData.dutyLogs,
                    serverData.transactions,
                    serverData.autoPay,
                    serverData.radars,
                    serverData.news,
                    serverData.mails
                )
            else
                Framework.Notify(T("no_boss_perms"), "error")
            end
        end)
    end
end

-- ============================================================
--  Ouverture du Boss Menu
-- ============================================================

--- Ouvre l'interface du Boss Menu.
function PLTLibClient.OpenBossMenuUI(departments, coords, job, catalog, finances, balances,
                                      members, warrants, cases, bolos, dutyLogs, transactions,
                                      autoPay, radars, news, mails)
    if _isOpeningBossMenu then return end
    if not departments or type(departments) ~= "table" then return end

    finances     = finances     or {}
    balances     = balances     or {}
    members      = members      or {}
    warrants     = warrants     or {}
    cases        = cases        or {}
    bolos        = bolos        or {}
    dutyLogs     = dutyLogs     or {}
    transactions = transactions or {}
    autoPay      = autoPay      or {}
    radars       = radars       or {}
    news         = news         or {}
    mails        = mails        or {}

    _isOpeningBossMenu = true

    SetNuiFocus(true, true)
    if PLTPushLocaleToNUI then PLTPushLocaleToNUI() end

    SendNUIMessage({
        action           = "openBossMenu",
        departments      = departments,
        job              = job,
        catalog          = catalog,
        finances         = finances,
        balances         = balances,
        members          = members,
        warrants         = warrants,
        cases            = cases,
        bolos            = bolos,
        dutyLogs         = dutyLogs,
        transactions     = transactions,
        autoPay          = autoPay,
        radars           = radars,
        news             = news,
        mails            = mails,
        theme            = Config.BossMenuTheme or "modern",
        fakePlayers      = Config.ShowFakePlayers and Config.FakePlayers or nil,
        defaultNodes     = Config.DefaultNodes,
        defaultBalance   = Config.DefaultDeptBalance,
    })

    _isOpeningBossMenu = false
end

-- ============================================================
--  Callbacks NUI – Boss Menu
-- ============================================================

RegisterNUICallback("closeBossMenu", function(data, cb)
    SetNuiFocus(false, false)
    _isOpeningBossMenu = false
    cb("ok")
end)

RegisterNUICallback("bossMenuAction", function(data, cb)
    local action = data.action
    if not action then cb("ok"); return end

    if action == "toggleDuty" then
        PLTLibClient.SecureTriggerServer(Events.toggleDuty, data.job, data.nodeId)
    elseif action == "saveData" then
        PLTLibClient.SecureTriggerServer(Events.saveData, data)
    elseif action == "hirePlayer" then
        PLTLibClient.SecureTriggerServer(Events.hirePlayer, data.targetId, data.job, data.grade)
    elseif action == "updateRankSalary" then
        PLTLibClient.SecureTriggerServer(Events.updateRankSalary, data.job, data.grade, data.salary)
    elseif action == "manageDivision" then
        PLTLibClient.SecureTriggerServer(Events.manageDivision, data)
    elseif action == "toggleMemberDivision" then
        PLTLibClient.SecureTriggerServer(Events.toggleMemberDiv, data)
    elseif action == "financeAction" then
        PLTLibClient.SecureTriggerServer(Events.financeAction, data)
    elseif action == "distributeSalaries" then
        PLTLibClient.SecureTriggerServer(Events.distributeSalary, data.job)
    elseif action == "toggleAutoPay" then
        PLTLibClient.SecureTriggerServer(Events.toggleAutoPay, data.job, data.type)
    elseif action == "submitReport" then
        PLTLibClient.SecureTriggerServer(Events.submitReport, data)
    end

    cb("ok")
end)

-- ============================================================
--  Localisation
-- ============================================================

--- Retourne la table de traductions pour la locale configurée.
--- @return table
function PLTGetLocaleTable()
    local locale = Config.Locale or "en"
    if Config.Translations and Config.Translations[locale] then
        return Config.Translations[locale]
    end
    return Config.Translations and Config.Translations["en"] or {}
end

--- Traduit une clé avec remplacement de variables optionnel.
--- @param key string
--- @param vars table? Variables à remplacer (ex: {speed = 80})
--- @return string
function T(key, vars)
    local translations = PLTGetLocaleTable()
    local str = translations[key] or key
    if vars and type(vars) == "table" then
        for k, v in pairs(vars) do
            str = str:gsub("{" .. k .. "}", tostring(v))
        end
    end
    return str
end

-- ============================================================
--  NUI Callbacks – Boss Menu (Membres)
-- ============================================================

RegisterNUICallback("promoteMember", function(data, cb)
    TriggerServerEvent("plt_departments:server:promoteMember", data.citizenid, data.job)
    cb("ok")
end)

RegisterNUICallback("demoteMember", function(data, cb)
    TriggerServerEvent("plt_departments:server:demoteMember", data.citizenid, data.job)
    cb("ok")
end)

RegisterNUICallback("fireMember", function(data, cb)
    TriggerServerEvent("plt_departments:server:fireMember", data.citizenid, data.job)
    cb("ok")
end)

RegisterNUICallback("hirePlayer", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sa", data.citizenid, data.job, data.grade)
    cb("ok")
end)

RegisterNUICallback("giveHonor", function(data, cb)
    TriggerServerEvent("plt_departments:server:giveHonor", data.citizenid, data.job, {
        title       = data.title,
        description = data.description,
    })
    cb("ok")
end)

RegisterNUICallback("removeHonor", function(data, cb)
    TriggerServerEvent("plt_departments:server:removeHonor", data.honorId)
    cb("ok")
end)

RegisterNUICallback("getMembers", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getMembers", function(members)
        cb(members)
    end, data.job)
end)

RegisterNUICallback("getMemberHonors", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getMemberHonors", function(honors)
        cb(honors)
    end, data.citizenid)
end)

RegisterNUICallback("getDutyLogs", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getDutyLogs", function(logs)
        cb(logs)
    end, data.job)
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (BOLOs)
-- ============================================================

RegisterNUICallback("addBolo", function(data, cb)
    TriggerServerEvent("plt_departments:server:addBolo", data)
    cb("ok")
end)

RegisterNUICallback("updateBolo", function(data, cb)
    TriggerServerEvent("plt_departments:server:updateBolo", data.id, data)
    cb("ok")
end)

RegisterNUICallback("archiveBolo", function(data, cb)
    TriggerServerEvent("plt_departments:server:archiveBolo", data.id)
    cb("ok")
end)

RegisterNUICallback("getBolos", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getBolos", function(bolos)
        cb(bolos)
    end)
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Mandats)
-- ============================================================

RegisterNUICallback("addWarrant", function(data, cb)
    TriggerServerEvent("plt_departments:server:addWarrant", data)
    cb("ok")
end)

RegisterNUICallback("updateWarrant", function(data, cb)
    TriggerServerEvent("plt_departments:server:updateWarrant", data.id, data)
    cb("ok")
end)

RegisterNUICallback("completeWarrant", function(data, cb)
    TriggerServerEvent("plt_departments:server:completeWarrant", data.id)
    cb("ok")
end)

RegisterNUICallback("deleteWarrant", function(data, cb)
    TriggerServerEvent("plt_departments:server:deleteWarrant", data.id)
    cb("ok")
end)

RegisterNUICallback("getWarrants", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getWarrants", function(warrants)
        cb(warrants)
    end)
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Dossiers)
-- ============================================================

RegisterNUICallback("addCaseFile", function(data, cb)
    TriggerServerEvent("plt_departments:server:addCaseFile", data)
    cb("ok")
end)

RegisterNUICallback("updateCaseFile", function(data, cb)
    TriggerServerEvent("plt_departments:server:updateCaseFile", data.id, data)
    cb("ok")
end)

RegisterNUICallback("archiveCaseFile", function(data, cb)
    TriggerServerEvent("plt_departments:server:archiveCaseFile", data.id)
    cb("ok")
end)

RegisterNUICallback("getCaseFiles", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getCaseFiles", function(cases)
        cb(cases)
    end, data.job)
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Finances)
-- ============================================================

RegisterNUICallback("depositToDept", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:se", {
        action = "deposit",
        job    = data.job,
        amount = data.amount,
    })
    cb("ok")
end)

RegisterNUICallback("withdrawFromDept", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:se", {
        action = "withdraw",
        job    = data.job,
        amount = data.amount,
    })
    cb("ok")
end)

RegisterNUICallback("distributeSalaries", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sf", data.job)
    cb("ok")
end)

RegisterNUICallback("toggleAutoPay", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sg", data.job, data.type)
    cb("ok")
end)

RegisterNUICallback("getFinances", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getFinances", function(finances)
        cb(finances)
    end, data.job)
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Mails)
-- ============================================================

RegisterNUICallback("sendMail", function(data, cb)
    TriggerServerEvent("plt_departments:server:sendMail", data)
    cb("ok")
end)

RegisterNUICallback("deleteMail", function(data, cb)
    TriggerServerEvent("plt_departments:server:deleteMail", data.mailId)
    cb("ok")
end)

RegisterNUICallback("markMailRead", function(data, cb)
    TriggerServerEvent("plt_departments:server:markMailRead", data.mailId)
    cb("ok")
end)

RegisterNUICallback("getMails", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getMails", function(mails)
        cb(mails)
    end, data.job)
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (News / Articles)
-- ============================================================

RegisterNUICallback("postArticle", function(data, cb)
    TriggerServerEvent("plt_departments:server:postArticle", data)
    cb("ok")
end)

RegisterNUICallback("deleteArticle", function(data, cb)
    TriggerServerEvent("plt_departments:server:deleteArticle", data.id)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Rangs / Salaires)
-- ============================================================

RegisterNUICallback("updateRankSalary", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sb", data.job, data.grade, data.salary)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Divisions)
-- ============================================================

RegisterNUICallback("createDivision", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sc", {
        action = "create",
        job    = data.job,
        name   = data.name,
    })
    cb("ok")
end)

RegisterNUICallback("removeDivision", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sc", {
        action     = "remove",
        divisionId = data.divisionId,
    })
    cb("ok")
end)

RegisterNUICallback("assignDivision", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sd", {
        citizenid  = data.citizenid,
        job        = data.job,
        divisionId = data.divisionId,
    })
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Boss Menu (Données département)
-- ============================================================

RegisterNUICallback("saveDeptData", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s9", data)
    cb("ok")
end)

RegisterNUICallback("submitOfficerReport", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:sh", data)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Armurerie
-- ============================================================

RegisterNUICallback("takeArmoryItem", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s4", data)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Garage / Véhicules
-- ============================================================

RegisterNUICallback("spawnVehicle", function(data, cb)
    if not data or not data.model then cb("error"); return end

    local spawnPoints = data.spawnPoints or {}
    local spawnCoord  = spawnPoints[1]

    if not spawnCoord then
        Framework.Notify(T("no_spawn_points"), "error")
        cb("error")
        return
    end

    SetNuiFocus(false, false)

    local coords = vector3(spawnCoord.x, spawnCoord.y, spawnCoord.z)
    Framework.SpawnVehicle(data.model, function(veh)
        if not veh or veh == 0 then
            Framework.Notify(T("vehicle_spawned") .. " (failed)", "error")
            return
        end
        SetEntityHeading(veh, spawnCoord.h or 0.0)
        SetPedIntoVehicle(PlayerPedId(), veh, -1)
        if data.props then
            Framework.SetVehicleProperties(veh, data.props)
        end
        Framework.Notify(T("vehicle_spawned"), "success")
    end, coords, true)

    cb("ok")
end)

RegisterNUICallback("storeVehicle", function(data, cb)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 and DoesEntityExist(veh) then
        DeleteEntity(veh)
        Framework.Notify(T("vehicle_stored"), "success")
    else
        Framework.Notify(T("must_be_in_vehicle"), "error")
    end
    cb("ok")
end)

RegisterNUICallback("unimpoundVehicle", function(data, cb)
    if not data or not data.plate then cb("error"); return end
    TriggerServerEvent("plt_departments:server:unimpoundVehicle", data.plate, data.spawnPoint)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Duty (badge swipe)
-- ============================================================

RegisterNUICallback("toggleDuty", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s3", data.job, data.nodeId)
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("closeSwipeMinigame", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Radio
-- ============================================================

RegisterNUICallback("joinRadioFreq", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s6", data.freq)
    cb("ok")
end)

RegisterNUICallback("leaveRadioFreq", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s7")
    cb("ok")
end)

RegisterNUICallback("moveRadioFreq", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s8", data.freq)
    cb("ok")
end)

-- ============================================================
--  NUI Callbacks – Portes
-- ============================================================

RegisterNUICallback("toggleDoor", function(data, cb)
    PLTLibClient.SecureTriggerServer("plt_departments:s5", data.nodeId, data.locked)
    cb("ok")
end)
