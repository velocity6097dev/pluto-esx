-- ============================================================
--  server/boss_menu.lua  –  Actions du Boss Menu
-- ============================================================

-- ============================================================
--  Embauche / licenciement
-- ============================================================

RegisterNetEvent("plt_departments:sa", function(targetCitizenId, job, grade)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    -- Vérifier les permissions boss
    local targetPlayer = Framework.GetPlayerByCitizenId(targetCitizenId)
    if targetPlayer then
        targetPlayer.functions.SetJob(job, grade or 0)
        Framework.Notify(src, "Player hired successfully.", "success")
        Framework.Notify(targetPlayer.source, "You have been hired to " .. job, "success")
    else
        -- Joueur hors ligne : mettre à jour en DB
        MySQL.update.await(
            "UPDATE players SET job = ?, job_grade = ? WHERE citizenid = ?",
            { job, grade or 0, targetCitizenId }
        )
        Framework.Notify(src, "Player hired (offline).", "success")
    end
end)

-- ============================================================
--  Mise à jour du salaire d'un rang
-- ============================================================

RegisterNetEvent("plt_departments:sb", function(job, grade, salary)
    local src = source
    MySQL.update.await(
        "UPDATE plt_dept_ranks SET salary = ? WHERE job = ? AND grade = ?",
        { salary, job, grade }
    )
    Framework.Notify(src, "Salary updated.", "success")
end)

-- ============================================================
--  Gestion des divisions
-- ============================================================

RegisterNetEvent("plt_departments:sc", function(data)
    local src = source
    if not data then return end

    if data.action == "create" then
        MySQL.insert.await(
            "INSERT INTO plt_dept_divisions (job, name) VALUES (?, ?)",
            { data.job, data.name }
        )
        Framework.Notify(src, T("division_created", { name = data.name }), "success")
    elseif data.action == "remove" then
        MySQL.update.await(
            "DELETE FROM plt_dept_divisions WHERE id = ?",
            { data.divisionId }
        )
        Framework.Notify(src, T("division_removed"), "success")
    end
end)

RegisterNetEvent("plt_departments:sd", function(data)
    local src = source
    if not data then return end

    MySQL.update.await(
        "UPDATE plt_dept_members SET division_id = ? WHERE citizenid = ? AND job = ?",
        { data.divisionId, data.citizenid, data.job }
    )

    if data.divisionId then
        Framework.Notify(src, T("division_assigned_member"), "success")
    else
        Framework.Notify(src, T("division_removed_member"), "success")
    end
end)

-- ============================================================
--  Finances
-- ============================================================

RegisterNetEvent("plt_departments:se", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    if data.action == "deposit" then
        local amount = tonumber(data.amount) or 0
        if amount <= 0 then return end

        local hasMoney = player.functions.GetMoney("bank") >= amount
        if not hasMoney then
            Framework.Notify(src, T("not_enough_money_bank"), "error")
            return
        end

        player.functions.RemoveMoney("bank", amount, "dept_deposit")
        MySQL.update.await(
            "UPDATE plt_dept_finances SET balance = balance + ? WHERE job = ?",
            { amount, data.job }
        )
        Framework.Notify(src, "Deposited $" .. amount .. " to department.", "success")

    elseif data.action == "withdraw" then
        local amount = tonumber(data.amount) or 0
        if amount <= 0 then return end

        local balance = MySQL.scalar.await(
            "SELECT balance FROM plt_dept_finances WHERE job = ?",
            { data.job }
        ) or 0

        if balance < amount then
            Framework.Notify(src, T("not_enough_dept_funds", { amount = amount }), "error")
            return
        end

        MySQL.update.await(
            "UPDATE plt_dept_finances SET balance = balance - ? WHERE job = ?",
            { amount, data.job }
        )
        player.functions.AddMoney("bank", amount, "dept_withdraw")
        Framework.Notify(src, "Withdrew $" .. amount .. " from department.", "success")
    end
end)

-- ============================================================
--  Distribution des salaires
-- ============================================================

RegisterNetEvent("plt_departments:sf", function(job)
    local src = source

    -- Récupérer les membres en ligne avec leur salaire
    local members = MySQL.query.await(
        "SELECT p.citizenid, p.job_grade, r.salary FROM players p " ..
        "LEFT JOIN plt_dept_ranks r ON r.job = p.job AND r.grade = p.job_grade " ..
        "WHERE p.job = ?",
        { job }
    ) or {}

    if #members == 0 then
        Framework.Notify(src, T("no_employees_salary"), "error")
        return
    end

    local totalCost = 0
    for _, m in ipairs(members) do
        totalCost = totalCost + (tonumber(m.salary) or 0)
    end

    local balance = MySQL.scalar.await(
        "SELECT balance FROM plt_dept_finances WHERE job = ?",
        { job }
    ) or 0

    if balance < totalCost then
        Framework.Notify(src, T("not_enough_dept_funds", { amount = totalCost }), "error")
        return
    end

    -- Distribuer
    for _, m in ipairs(members) do
        local salary = tonumber(m.salary) or 0
        if salary > 0 then
            local targetPlayer = Framework.GetPlayerByCitizenId(m.citizenid)
            if targetPlayer then
                targetPlayer.functions.AddMoney("bank", salary, "dept_salary")
                Framework.Notify(targetPlayer.source, "You received your salary: $" .. salary, "success")
            else
                MySQL.update.await(
                    "UPDATE players SET bank = bank + ? WHERE citizenid = ?",
                    { salary, m.citizenid }
                )
            end
        end
    end

    MySQL.update.await(
        "UPDATE plt_dept_finances SET balance = balance - ? WHERE job = ?",
        { totalCost, job }
    )

    Framework.Notify(src, "Salaries distributed. Total: $" .. totalCost, "success")
end)

-- ============================================================
--  Auto-paiement
-- ============================================================

RegisterNetEvent("plt_departments:sg", function(job, payType)
    local src = source
    MySQL.update.await(
        "UPDATE plt_dept_settings SET auto_pay = ? WHERE job = ?",
        { payType, job }
    )
    Framework.Notify(src, T("auto_pay_updated", { type = payType }), "success")
end)

-- ============================================================
--  Rapport officier
-- ============================================================

RegisterNetEvent("plt_departments:sh", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    MySQL.insert.await(
        "INSERT INTO plt_dept_reports (job, author_cid, target_cid, content, created_at) VALUES (?, ?, ?, ?, NOW())",
        { data.job, player.citizenid, data.targetCid, data.content }
    )
    Framework.Notify(src, T("report_submitted", { cid = data.targetCid }), "success")
end)

-- ============================================================
--  Sauvegarde des données du département
-- ============================================================

RegisterNetEvent("plt_departments:s9", function(data)
    local src = source
    if not data then return end

    MySQL.update.await(
        "UPDATE plt_departments SET data = ? WHERE id = ?",
        { json.encode(data), data.id }
    )
    Framework.Notify(src, "Department data saved.", "success")
end)

-- ============================================================
--  Finances – Callback
-- ============================================================

Framework.CreateCallback("plt_departments:server:getFinances", function(src, cb, job)
    if not job then cb({}); return end

    local balance = MySQL.scalar.await(
        "SELECT balance FROM plt_dept_finances WHERE job=?",
        { job }
    ) or 0

    local transactions = MySQL.query.await(
        "SELECT * FROM plt_dept_transactions WHERE job=? ORDER BY created_at DESC LIMIT 50",
        { job }
    ) or {}

    local autoPay = MySQL.scalar.await(
        "SELECT auto_pay FROM plt_dept_settings WHERE job=?",
        { job }
    )

    cb({
        balance      = balance,
        transactions = transactions,
        autoPay      = autoPay,
    })
end)
