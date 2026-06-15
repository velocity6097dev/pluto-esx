-- ============================================================
--  server/members.lua  –  Gestion des membres (promotion, renvoi, honneurs)
-- ============================================================

-- ============================================================
--  Gestion des membres
-- ============================================================

--- Promouvoir un membre.
RegisterNetEvent("plt_departments:server:promoteMember", function(targetCitizenId, job)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    -- Récupérer le grade actuel
    local row = MySQL.single.await(
        "SELECT job_grade FROM players WHERE citizenid=? AND job=?",
        { targetCitizenId, job }
    )
    if not row then
        Framework.Notify(src, "Member not found.", "error")
        return
    end

    local newGrade = (row.job_grade or 0) + 1

    -- Vérifier que le grade existe
    local rankRow = MySQL.single.await(
        "SELECT grade FROM plt_dept_ranks WHERE job=? AND grade=?",
        { job, newGrade }
    )
    if not rankRow then
        Framework.Notify(src, "Already at maximum rank.", "error")
        return
    end

    -- Appliquer
    local targetPlayer = Framework.GetPlayerByCitizenId(targetCitizenId)
    if targetPlayer then
        targetPlayer.functions.SetJob(job, newGrade)
        Framework.Notify(targetPlayer.source, "You have been promoted!", "success")
    else
        MySQL.update.await(
            "UPDATE players SET job_grade=? WHERE citizenid=? AND job=?",
            { newGrade, targetCitizenId, job }
        )
    end

    Framework.Notify(src, "Member promoted to grade " .. newGrade, "success")
end)

--- Rétrograder un membre.
RegisterNetEvent("plt_departments:server:demoteMember", function(targetCitizenId, job)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local row = MySQL.single.await(
        "SELECT job_grade FROM players WHERE citizenid=? AND job=?",
        { targetCitizenId, job }
    )
    if not row then
        Framework.Notify(src, "Member not found.", "error")
        return
    end

    local newGrade = math.max(0, (row.job_grade or 0) - 1)

    local targetPlayer = Framework.GetPlayerByCitizenId(targetCitizenId)
    if targetPlayer then
        targetPlayer.functions.SetJob(job, newGrade)
        Framework.Notify(targetPlayer.source, "You have been demoted.", "primary")
    else
        MySQL.update.await(
            "UPDATE players SET job_grade=? WHERE citizenid=? AND job=?",
            { newGrade, targetCitizenId, job }
        )
    end

    Framework.Notify(src, "Member demoted to grade " .. newGrade, "success")
end)

--- Renvoyer un membre.
RegisterNetEvent("plt_departments:server:fireMember", function(targetCitizenId, job)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local targetPlayer = Framework.GetPlayerByCitizenId(targetCitizenId)
    if targetPlayer then
        targetPlayer.functions.SetJob("unemployed", 0)
        Framework.Notify(targetPlayer.source, "You have been fired.", "error")
    else
        MySQL.update.await(
            "UPDATE players SET job='unemployed', job_grade=0 WHERE citizenid=?",
            { targetCitizenId }
        )
    end

    Framework.Notify(src, "Member fired.", "success")
end)

--- Attribuer une distinction / honneur à un membre.
RegisterNetEvent("plt_departments:server:giveHonor", function(targetCitizenId, job, honorData)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player or not honorData then return end

    MySQL.insert.await(
        [[INSERT INTO plt_dept_honors (citizenid, job, title, description, given_by, given_at)
          VALUES (?, ?, ?, ?, ?, NOW())]],
        {
            targetCitizenId,
            job,
            honorData.title       or "",
            honorData.description or "",
            player.citizenid,
        }
    )

    local targetPlayer = Framework.GetPlayerByCitizenId(targetCitizenId)
    if targetPlayer then
        Framework.Notify(targetPlayer.source,
            "You received a distinction: " .. (honorData.title or ""), "success")
    end

    Framework.Notify(src, "Distinction awarded.", "success")
end)

--- Retirer une distinction.
RegisterNetEvent("plt_departments:server:removeHonor", function(honorId)
    local src = source
    MySQL.update.await("DELETE FROM plt_dept_honors WHERE id=?", { honorId })
    Framework.Notify(src, "Distinction removed.", "primary")
end)

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("plt_departments:server:getMembers", function(src, cb, job)
    if not job then cb({}); return end

    local rows = MySQL.query.await(
        [[SELECT p.citizenid, p.charinfo, p.job, p.job_grade,
                 r.name as rank_name, r.salary,
                 d.name as division_name
          FROM players p
          LEFT JOIN plt_dept_ranks r ON r.job = p.job AND r.grade = p.job_grade
          LEFT JOIN plt_dept_members m ON m.citizenid = p.citizenid AND m.job = p.job
          LEFT JOIN plt_dept_divisions d ON d.id = m.division_id
          WHERE p.job = ?
          ORDER BY p.job_grade DESC]],
        { job }
    ) or {}

    local members = {}
    for _, row in ipairs(rows) do
        local charinfo = type(row.charinfo) == "string"
            and json.decode(row.charinfo) or (row.charinfo or {})
        local name = (charinfo.firstname or "") .. " " .. (charinfo.lastname or "")
        table.insert(members, {
            citizenid    = row.citizenid,
            name         = name,
            job          = row.job,
            grade        = row.job_grade,
            rankName     = row.rank_name or ("Grade " .. row.job_grade),
            salary       = row.salary or 0,
            divisionName = row.division_name,
            isOnline     = GetPlayerFromIdentifier("license:" .. row.citizenid) ~= nil
                        or GetPlayerFromIdentifier(row.citizenid) ~= nil,
        })
    end

    cb(members)
end)

Framework.CreateCallback("plt_departments:server:getMemberHonors", function(src, cb, citizenid)
    if not citizenid then cb({}); return end
    local rows = MySQL.query.await(
        "SELECT * FROM plt_dept_honors WHERE citizenid=? ORDER BY given_at DESC",
        { citizenid }
    ) or {}
    cb(rows)
end)

Framework.CreateCallback("plt_departments:server:getDutyLogs", function(src, cb, job)
    if not job then cb({}); return end
    local rows = MySQL.query.await(
        [[SELECT l.*, p.charinfo FROM plt_duty_logs l
          LEFT JOIN players p ON p.citizenid = l.citizenid
          WHERE l.job=? ORDER BY l.logged_at DESC LIMIT 100]],
        { job }
    ) or {}
    cb(rows)
end)
