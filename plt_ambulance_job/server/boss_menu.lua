-- ============================================================
--  server/boss_menu.lua  –  Boss menu EMS serveur
-- ============================================================

local newsData    = {}   -- { [jobName] = { { id, title, body, author, date } } }
local pcrData     = {}   -- { [jobName] = { { id, patientName, notes, author, date } } }
local dutyLogs    = {}   -- { [jobName] = { { name, action, time } } }
local mailData    = {}   -- { [jobName] = { { id, subject, body, from, date, read } } }
local memberCache = {}   -- { [jobName] = { players } }

local function GetJobNews(jobName)
    if not newsData[jobName] then newsData[jobName] = {} end
    return newsData[jobName]
end

local function GetJobPCRs(jobName)
    if not pcrData[jobName] then pcrData[jobName] = {} end
    return pcrData[jobName]
end

local function GetJobDutyLogs(jobName)
    if not dutyLogs[jobName] then dutyLogs[jobName] = {} end
    return dutyLogs[jobName]
end

local function GetJobMails(jobName)
    if not mailData[jobName] then mailData[jobName] = {} end
    return mailData[jobName]
end

local function GetJobMembers(jobName)
    local members = {}
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        local player = Framework.GetPlayer(pid)
        if player and player.job and player.job.name == jobName then
            table.insert(members, {
                citizenid  = player.citizenid or player.identifier,
                name       = player.name,
                grade      = player.job.grade,
                gradeLabel = player.job.gradeLabel,
                isOnline   = true,
            })
        end
    end
    return members
end

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("amb_server:getBossMenuData", function(src, cb)
    local player = Framework.GetPlayer(src)
    if not player then cb(nil); return end

    local jobName = player.job and player.job.name or "ambulance"

    -- Vérifier les permissions boss
    local grade = tonumber(player.job and player.job.grade) or 0
    local minBossGrade = Config.BossGrade or 3
    if grade < minBossGrade and not Framework.HasPermission(src, Config.Permission or "admin") then
        cb(nil)
        return
    end

    local members = GetJobMembers(jobName)

    cb({
        data         = {},
        externalDepts = {},
        members      = members,
        news         = GetJobNews(jobName),
        pcrs         = GetJobPCRs(jobName),
        dutyLogs     = GetJobDutyLogs(jobName),
        balances     = { bank = 0 },
        finances     = {},
        transactions = {},
    })
end)

Framework.CreateCallback("amb_server:getPlayers", function(src, cb)
    local players = {}
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        local player = Framework.GetPlayer(pid)
        if player then
            table.insert(players, {
                source    = pid,
                citizenid = player.citizenid or player.identifier,
                name      = player.name,
                job       = player.job,
            })
        end
    end
    cb(players)
end)

Framework.CreateCallback("amb_server:getMails", function(src, cb, jobName)
    local job = jobName or "ambulance"
    cb(GetJobMails(job))
end)

Framework.CreateCallback("amb_server:searchDMR", function(src, cb, data)
    -- Recherche basique dans les joueurs connectés
    local results = {}
    local query = (data and data.query or ""):lower()

    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        local player = Framework.GetPlayer(pid)
        if player then
            local name = (player.name or ""):lower()
            if name:find(query) or (player.citizenid or ""):lower():find(query) then
                table.insert(results, {
                    citizenid = player.citizenid or player.identifier,
                    name      = player.name,
                    job       = player.job,
                })
            end
        end
    end
    cb(results)
end)

Framework.CreateCallback("amb_server:getDMRDetails", function(src, cb, data)
    if not data or not data.citizenid then cb(nil); return end

    local player = Framework.GetPlayerByCitizenId(data.citizenid)
    if not player then cb(nil); return end

    cb({
        citizenid  = player.citizenid or player.identifier,
        name       = player.name,
        job        = player.job,
        injuries   = playerInjuries and playerInjuries[player.source] or {},
    })
end)

Framework.CreateCallback("amb_server:searchPatients", function(src, cb, data)
    local results = {}
    local query = (data and data.query or ""):lower()

    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        local player = Framework.GetPlayer(pid)
        if player then
            local name = (player.name or ""):lower()
            if name:find(query) then
                table.insert(results, {
                    citizenid = player.citizenid or player.identifier,
                    name      = player.name,
                    source    = pid,
                })
            end
        end
    end
    cb(results)
end)

Framework.CreateCallback("amb_server:getPatientDetails", function(src, cb, data)
    if not data or not data.citizenid then cb(nil); return end

    local player = Framework.GetPlayerByCitizenId(data.citizenid)
    if not player then cb(nil); return end

    cb({
        citizenid = player.citizenid or player.identifier,
        name      = player.name,
        injuries  = playerInjuries and playerInjuries[player.source] or {},
        allergies = {},
    })
end)

Framework.CreateCallback("amb_server:updatePatientAllergy", function(src, cb, data)
    if not data then cb({ success = false, message = "No data" }); return end
    -- Stocker les allergies (simplifié)
    cb({ success = true })
end)

Framework.CreateCallback("amb_server:hireById", function(src, cb, data)
    if not data or not data.citizenid then
        cb({ success = false, message = "Invalid data" })
        return
    end

    local player = Framework.GetPlayerByCitizenId(data.citizenid)
    if not player then
        cb({ success = false, message = "Player not found or offline" })
        return
    end

    local jobName  = data.jobName or "ambulance"
    local grade    = tonumber(data.grade) or 0

    player.functions.SetJob(jobName, grade)
    Framework.Notify(player.source, "You have been hired as " .. jobName, "success")

    cb({ success = true, message = "Player hired successfully" })
end)

-- ============================================================
--  Événements réseau
-- ============================================================

RegisterNetEvent("amb_server:addPCR", function(data)
    local src = source
    if not IsEMSJob(src) then return end
    if not data then return end

    local player = Framework.GetPlayer(src)
    local jobName = player and player.job and player.job.name or "ambulance"

    local pcrs = GetJobPCRs(jobName)
    table.insert(pcrs, {
        id          = #pcrs + 1,
        patientName = data.patientName or "Unknown",
        notes       = data.notes or "",
        author      = player and player.name or "Unknown",
        date        = os.date("%Y-%m-%d %H:%M"),
    })

    TriggerClientEvent("amb_client:SyncData", src, {
        balances     = { bank = 0 },
        finances     = {},
        news         = GetJobNews(jobName),
        pcrs         = pcrs,
        dutyLogs     = GetJobDutyLogs(jobName),
        members      = GetJobMembers(jobName),
        transactions = {},
    })
end)

RegisterNetEvent("amb_server:financeAction", function(data)
    local src = source
    if not data then return end
    -- Gestion des finances (simplifié)
    Framework.Notify(src, "Finance action processed.", "success")
end)

RegisterNetEvent("amb_server:addNews", function(data)
    local src = source
    if not data then return end

    local player = Framework.GetPlayer(src)
    local jobName = player and player.job and player.job.name or "ambulance"

    local news = GetJobNews(jobName)
    table.insert(news, {
        id     = #news + 1,
        title  = data.title or "News",
        body   = data.body or "",
        author = player and player.name or "Unknown",
        date   = os.date("%Y-%m-%d %H:%M"),
    })

    TriggerClientEvent("amb_client:SyncNews", -1, news)
end)

RegisterNetEvent("amb_server:deleteNews", function(id)
    local src = source
    local player = Framework.GetPlayer(src)
    local jobName = player and player.job and player.job.name or "ambulance"

    local news = GetJobNews(jobName)
    for i, item in ipairs(news) do
        if item.id == id then
            table.remove(news, i)
            break
        end
    end

    TriggerClientEvent("amb_client:SyncNews", -1, news)
end)

RegisterNetEvent("amb_server:hirePlayer", function(data)
    local src = source
    if not data or not data.targetSrc then return end

    local tid = tonumber(data.targetSrc)
    if not tid then return end

    local player = Framework.GetPlayer(tid)
    if not player then return end

    local jobName = data.jobName or "ambulance"
    local grade   = tonumber(data.grade) or 0

    player.functions.SetJob(jobName, grade)
    Framework.Notify(tid, "You have been hired as " .. jobName, "success")
    Framework.Notify(src, "Player hired successfully.", "success")
end)

RegisterNetEvent("amb_server:manageMember", function(data)
    local src = source
    if not data or not data.citizenid then return end

    local player = Framework.GetPlayerByCitizenId(data.citizenid)
    if not player then
        Framework.Notify(src, "Player not found or offline.", "error")
        return
    end

    if data.action == "fire" then
        player.functions.SetJob("unemployed", 0)
        Framework.Notify(player.source, "You have been fired.", "error")
        Framework.Notify(src, "Player fired.", "success")
    elseif data.action == "promote" then
        local newGrade = (tonumber(player.job and player.job.grade) or 0) + 1
        player.functions.SetJob(player.job.name, newGrade)
        Framework.Notify(player.source, "You have been promoted!", "success")
        Framework.Notify(src, "Player promoted.", "success")
    elseif data.action == "demote" then
        local newGrade = math.max(0, (tonumber(player.job and player.job.grade) or 0) - 1)
        player.functions.SetJob(player.job.name, newGrade)
        Framework.Notify(player.source, "You have been demoted.", "error")
        Framework.Notify(src, "Player demoted.", "success")
    end
end)

RegisterNetEvent("amb_server:sendMail", function(data)
    local src = source
    if not data then return end

    local player = Framework.GetPlayer(src)
    local jobName = data.dept or (player and player.job and player.job.name) or "ambulance"

    local mails = GetJobMails(jobName)
    local newMail = {
        id      = #mails + 1,
        subject = data.subject or "No Subject",
        body    = data.body or "",
        from    = player and player.name or "Unknown",
        date    = os.date("%Y-%m-%d %H:%M"),
        read    = false,
    }
    table.insert(mails, newMail)

    -- Notifier les membres du département
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        local p = Framework.GetPlayer(pid)
        if p and p.job and p.job.name == jobName then
            TriggerClientEvent("amb_client:SyncMail", pid)
        end
    end
end)

RegisterNetEvent("amb_server:markMailRead", function(id)
    local src = source
    local player = Framework.GetPlayer(src)
    local jobName = player and player.job and player.job.name or "ambulance"

    local mails = GetJobMails(jobName)
    for _, mail in ipairs(mails) do
        if mail.id == id then
            mail.read = true
            break
        end
    end
end)

RegisterNetEvent("amb_server:deleteMail", function(id)
    local src = source
    local player = Framework.GetPlayer(src)
    local jobName = player and player.job and player.job.name or "ambulance"

    local mails = GetJobMails(jobName)
    for i, mail in ipairs(mails) do
        if mail.id == id then
            table.remove(mails, i)
            break
        end
    end
end)
