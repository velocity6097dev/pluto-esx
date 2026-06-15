-- ============================================================
-- plt_ambulance_job | client/boss_menu.lua
-- ============================================================

-- Sync des actualités
RegisterNetEvent("amb_client:SyncNews")
AddEventHandler("amb_client:SyncNews", function(news)
    SendNUIMessage({
        action = "amb_syncNews",
        news   = news,
    })
end)

-- Sync des données générales
RegisterNetEvent("amb_client:SyncData")
AddEventHandler("amb_client:SyncData", function(data)
    SendNUIMessage({
        action       = "amb_syncData",
        balances     = data.balances,
        finances     = data.finances,
        news         = data.news,
        pcrs         = data.pcrs,
        dutyLogs     = data.dutyLogs,
        members      = data.members,
        transactions = data.transactions,
    })
end)

-- Ajouter un PCR
RegisterNUICallback("amb_addPCR", function(data, cb)
    TriggerServerEvent("amb_server:addPCR", data)
    cb("ok")
end)

-- Rechercher dans le DMR
RegisterNUICallback("amb_searchDMR", function(data, cb)
    Framework.TriggerCallback("amb_server:searchDMR", function(result)
        cb(result or {})
    end, data)
end)

-- Détails DMR
RegisterNUICallback("amb_getDMRDetails", function(data, cb)
    Framework.TriggerCallback("amb_server:getDMRDetails", function(result)
        cb(result or {})
    end, data)
end)

-- Action financière
RegisterNUICallback("financeAction", function(data, cb)
    TriggerServerEvent("amb_server:financeAction", data)
    cb("ok")
end)

-- Joueurs assurés
RegisterNUICallback("amb_getInsuredPlayers", function(data, cb)
    Framework.TriggerCallback("amb_server:getInsuredPlayers", function(result)
        cb(result or {})
    end, data.jobName)
end)

-- Annuler une assurance
RegisterNUICallback("amb_cancelInsurance", function(data, cb)
    TriggerServerEvent("amb_server:cancelInsurance", data)
    cb("ok")
end)

-- Ajouter une actualité
RegisterNUICallback("amb_addNews", function(data, cb)
    TriggerServerEvent("amb_server:addNews", data)
    cb("ok")
end)

-- Supprimer une actualité
RegisterNUICallback("amb_deleteNews", function(data, cb)
    TriggerServerEvent("amb_server:deleteNews", data.id)
    cb("ok")
end)

-- Récupérer les joueurs en ligne
RegisterNUICallback("amb_getPlayers", function(data, cb)
    Framework.TriggerCallback("amb_server:getPlayers", function(result)
        cb(result)
    end)
end)

-- Embaucher un joueur
RegisterNUICallback("amb_hirePlayer", function(data, cb)
    TriggerServerEvent("amb_server:hirePlayer", data)
    cb("ok")
end)

-- Embaucher par ID
RegisterNUICallback("amb_hireById", function(data, cb)
    Framework.TriggerCallback("amb_server:hireById", function(result)
        cb(result or {
            success = false,
            message = "Unknown error",
        })
    end, data)
end)

-- Gérer un membre
RegisterNUICallback("amb_manageMember", function(data, cb)
    TriggerServerEvent("amb_server:manageMember", data)
    cb("ok")
end)

-- Récupérer les mails
RegisterNUICallback("amb_getMails", function(data, cb)
    Framework.TriggerCallback("amb_server:getMails", function(result)
        cb(result)
    end, data.dept)
end)

-- Envoyer un mail
RegisterNUICallback("amb_sendMail", function(data, cb)
    TriggerServerEvent("amb_server:sendMail", data)
    cb("ok")
end)

-- Marquer un mail comme lu
RegisterNUICallback("amb_markMailRead", function(data, cb)
    TriggerServerEvent("amb_server:markMailRead", data.id)
    cb("ok")
end)

-- Supprimer un mail
RegisterNUICallback("amb_deleteMail", function(data, cb)
    TriggerServerEvent("amb_server:deleteMail", data.id)
    cb("ok")
end)

-- Rechercher des patients
RegisterNUICallback("amb_searchPatients", function(data, cb)
    Framework.TriggerCallback("amb_server:searchPatients", function(result)
        cb(result)
    end, data)
end)

-- Détails d'un patient
RegisterNUICallback("amb_getPatientDetails", function(data, cb)
    Framework.TriggerCallback("amb_server:getPatientDetails", function(result)
        cb(result)
    end, data)
end)

-- Mettre à jour une allergie patient
RegisterNUICallback("amb_updatePatientAllergy", function(data, cb)
    Framework.TriggerCallback("amb_server:updatePatientAllergy", function(result)
        cb(result or {
            success = false,
            message = "Update failed",
        })
    end, data)
end)

-- Sync mail (notification UI)
RegisterNetEvent("amb_client:SyncMail")
AddEventHandler("amb_client:SyncMail", function()
    SendNUIMessage({
        action = "amb_client:SyncMail",
    })
end)

-- ============================================================
-- Ouvrir le Boss Menu
-- ============================================================

function OpenBossMenu(jobName)
    Framework.TriggerCallback("amb_server:getBossMenuData", function(data)
        if not data then
            Framework.Notify(_("boss_menu_data_error"), "error")
            return
        end

        local playerData = Framework.GetPlayerData()

        SendNUIMessage({
            action        = "amb_openBossMenu",
            data          = data.data,
            externalDepts = data.externalDepts or {},
            jobName       = jobName,
            playerName    = (playerData and playerData.name) or "MEDICAL",
            playerRank    = (playerData and playerData.job and playerData.job.gradeLabel) or "DOCTOR",
            members       = data.members,
            news          = data.news,
            pcrs          = data.pcrs,
            dutyLogs      = data.dutyLogs or {},
            balances      = data.balances,
            finances      = data.finances,
            transactions  = data.transactions,
        })

        SetNuiFocus(true, true)
    end)
end
