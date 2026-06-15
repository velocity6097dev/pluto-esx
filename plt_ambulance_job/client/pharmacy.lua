-- ============================================================
--  pharmacy.lua  –  Interface pharmacie / ordonnances
-- ============================================================

local isPharmacyOpen = false   -- UI pharmacie actuellement ouverte

-- ============================================================
--  Ouvrir la pharmacie
-- ============================================================

RegisterNetEvent("amb_client:openPharmacy", function(data)
    if isPharmacyOpen then return end

    -- Accepte soit une table { jobName = "..." }, soit une string directe
    local linkedJob = (type(data) == "table" and data.jobName) and data.jobName or data

    Framework.TriggerCallback("amb_server:getPharmacyData", function(result)
        if not result then return end

        isPharmacyOpen      = true
        result.linkedJob    = linkedJob

        SetNuiFocus(true, true)
        SendNUIMessage({
            action = "amb_openPharmacy",
            data   = result,
        })
    end)
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("closePharmacy", function(data, cb)
    isPharmacyOpen = false
    SetNuiFocus(false, false)
    cb("ok")
end)

--- Log depuis l'UI (debug).
RegisterNUICallback("luaLog", function(data, cb)
    if data and data.message then
        print("^5[PHARMACY UI] " .. tostring(data.message) .. "^7")
    end
    cb("ok")
end)

--- Acheter un article en pharmacie.
RegisterNUICallback("pharmacyBuyItem", function(data, cb)
    TriggerServerEvent("amb_server:purchasePharmacyItem", data)
    cb("ok")
end)

--- Acheter une assurance.
RegisterNUICallback("buyInsurance", function(data, cb)
    TriggerServerEvent("amb_server:buyInsurance", data.price, data.linkedJob)
    cb("ok")
end)

--- Vérifier une ordonnance.
RegisterNUICallback("checkPrescription", function(data, cb)
    Framework.TriggerCallback("amb_server:checkPrescription", function(result)
        cb(result)
    end)
end)

--- Ouvrir le formulaire d'ordonnance (depuis l'UI).
RegisterNUICallback("openPrescriptionWriter", function(data, cb)
    local targetSrc = GetTargetPlayerId()

    if targetSrc then
        Framework.TriggerCallback("amb_server:getPlayerData", function(playerData)
            if playerData then
                SendNUIMessage({
                    action      = "amb_setPrescriptionWriter",
                    patientName = playerData.name,
                    targetSrc   = targetSrc,
                })
            end
        end, targetSrc)
    end

    cb("ok")
end)

--- Émettre une ordonnance.
RegisterNUICallback("issuePrescription", function(data, cb)
    TriggerServerEvent("amb_server:issuePrescription", data)
    cb("ok")
end)

--- Fermer le visualiseur d'ordonnance.
RegisterNUICallback("closePrescriptionViewer", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

-- ============================================================
--  Événements réseau entrants
-- ============================================================

--- Met à jour le statut d'assurance dans l'UI.
RegisterNetEvent("amb_client:updateInsuranceStatus", function(hasInsurance)
    SendNUIMessage({
        action       = "amb_updateInsuranceStatus",
        hasInsurance = hasInsurance,
    })
end)

--- Met à jour le solde affiché dans l'UI pharmacie.
RegisterNetEvent("amb_client:updatePharmacyCash", function(cash)
    SendNUIMessage({
        action = "amb_updatePharmacyCash",
        cash   = cash,
    })
end)

--- Rafraîchit les données de la pharmacie si l'UI est ouverte.
RegisterNetEvent("amb_client:refreshPharmacyData", function()
    if not isPharmacyOpen then return end

    Framework.TriggerCallback("amb_server:getPharmacyData", function(result)
        if result then
            SendNUIMessage({
                action = "amb_refreshPharmacyData",
                data   = result,
            })
        end
    end)
end)

--- Affiche une ordonnance reçue.
RegisterNetEvent("amb_client:viewPrescription", function(data)
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = "amb_viewPrescription",
        data   = data,
    })
end)

-- ============================================================
--  Export : GetTargetPlayerId
-- ============================================================

--- Retourne le server-id du joueur actuellement ciblé dans le diagnostic.
function GetTargetPlayerId()
    return exports.plt_ambulance_job:GetDiagnosisTarget()
end

GetTargetPlayerId = GetTargetPlayerId
