-- ============================================================
--  server/mails.lua  –  Système de mails des départements
-- ============================================================

-- ============================================================
--  Événements réseau
-- ============================================================

--- Envoyer un mail à un département.
RegisterNetEvent("plt_departments:server:sendMail", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player or not data then return end

    MySQL.insert.await(
        [[INSERT INTO plt_dept_mails (job, subject, body, sender_cid, sent_at)
          VALUES (?, ?, ?, ?, NOW())]],
        {
            data.job     or "",
            data.subject or "",
            data.body    or "",
            player.citizenid,
        }
    )
    Framework.Notify(src, "Mail sent.", "success")
end)

--- Supprimer un mail.
RegisterNetEvent("plt_departments:server:deleteMail", function(mailId)
    local src = source
    MySQL.update.await("DELETE FROM plt_dept_mails WHERE id=?", { mailId })
    Framework.Notify(src, "Mail deleted.", "primary")
end)

--- Marquer un mail comme lu.
RegisterNetEvent("plt_departments:server:markMailRead", function(mailId)
    MySQL.update.await("UPDATE plt_dept_mails SET is_read=1 WHERE id=?", { mailId })
end)

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("plt_departments:server:getMails", function(src, cb, job)
    if not job then cb({}); return end
    local rows = MySQL.query.await(
        "SELECT * FROM plt_dept_mails WHERE job=? ORDER BY sent_at DESC LIMIT 50",
        { job }
    ) or {}
    cb(rows)
end)
