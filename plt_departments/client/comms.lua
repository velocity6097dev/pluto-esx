-- ============================================================
--  client/comms.lua  –  Communications inter-départements
-- ============================================================

-- ============================================================
--  Événements réseau
-- ============================================================

--- Réception des messages de communication du département.
--- @param messages table  Liste des messages
--- @param dept1 string    Département 1
--- @param dept2 string    Département 2
RegisterNetEvent("plt_departments:client:receiveDeptComms", function(messages, dept1, dept2)
    SendNUIMessage({
        action   = "receiveDeptComms",
        messages = messages,
        dept1    = dept1,
        dept2    = dept2,
    })
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

--- Envoyer un message de département.
RegisterNUICallback("sendDeptMessage", function(data, cb)
    TriggerServerEvent("plt_departments:server:sendDeptMessage", data)
    cb("ok")
end)

--- Récupérer les communications du département.
RegisterNUICallback("getDeptComms", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getDeptComms", function(result)
        cb(result)
    end, data)
end)

--- Récupérer la liste de tous les départements.
RegisterNUICallback("getAllDepts", function(data, cb)
    Framework.TriggerCallback("plt_departments:server:getAllDepts", function(result)
        cb(result)
    end)
end)
