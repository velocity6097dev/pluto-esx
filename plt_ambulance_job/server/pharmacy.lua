-- ============================================================
--  server/pharmacy.lua  –  Pharmacie / assurances / ordonnances
-- ============================================================

local insurances    = {}   -- { [identifier] = { jobName, expiresAt } }
local prescriptions = {}   -- { [identifier] = { items, issuedBy, issuedAt } }

-- ============================================================
--  Callbacks
-- ============================================================

Framework.CreateCallback("amb_server:getPharmacyData", function(src, cb)
    local player = Framework.GetPlayer(src)
    if not player then cb(nil); return end

    local identifier = player.identifier or player.citizenid
    local hasInsurance = insurances[identifier] ~= nil

    local items = Config.Pharmacy and Config.Pharmacy.Items or {
        { name = "plt_bandage",      label = "Bandage",      price = 50,  description = "Basic wound bandage" },
        { name = "plt_medkit",       label = "Medkit",       price = 200, description = "Full medical kit" },
        { name = "plt_surgical_kit", label = "Surgical Kit", price = 500, description = "For bullet extraction" },
        { name = "plt_bp_monitor",   label = "BP Monitor",   price = 300, description = "Blood pressure monitor" },
    }

    local insurancePrice = Config.Pharmacy and Config.Pharmacy.InsurancePrice or 5000

    cb({
        items          = items,
        hasInsurance   = hasInsurance,
        insurancePrice = insurancePrice,
        balance        = Framework.GetItemCount and 0 or 0,
    })
end)

Framework.CreateCallback("amb_server:checkPrescription", function(src, cb)
    local player = Framework.GetPlayer(src)
    if not player then cb(nil); return end

    local identifier = player.identifier or player.citizenid
    local presc = prescriptions[identifier]

    if not presc then
        cb(nil)
        return
    end

    cb({
        items     = presc.items,
        issuedBy  = presc.issuedBy,
        issuedAt  = presc.issuedAt,
    })
end)

Framework.CreateCallback("amb_server:getPlayerData", function(src, cb, targetSrc)
    local tid = tonumber(targetSrc)
    if not tid then cb(nil); return end

    local player = Framework.GetPlayer(tid)
    if not player then cb(nil); return end

    cb({
        name       = player.name,
        citizenid  = player.citizenid or player.identifier,
        job        = player.job,
    })
end)

Framework.CreateCallback("amb_server:getInsuredPlayers", function(src, cb, jobName)
    local result = {}
    for identifier, data in pairs(insurances) do
        if not jobName or data.jobName == jobName then
            table.insert(result, {
                identifier = identifier,
                jobName    = data.jobName,
                expiresAt  = data.expiresAt,
            })
        end
    end
    cb(result)
end)

-- ============================================================
--  Événements réseau
-- ============================================================

RegisterNetEvent("amb_server:purchasePharmacyItem", function(data)
    local src = source
    if not data or not data.itemName then return end

    local player = Framework.GetPlayer(src)
    if not player then return end

    local price = tonumber(data.price) or 0

    -- Vérifier les fonds
    local balance = player.functions.GetMoney("bank") or 0
    if balance < price then
        Framework.Notify(src, "Not enough money!", "error")
        TriggerClientEvent("amb_client:updatePharmacyCash", src, balance)
        return
    end

    -- Débiter et donner l'item
    player.functions.RemoveMoney("bank", price, "pharmacy_purchase")
    Framework.AddItem(src, data.itemName, tonumber(data.amount) or 1)

    local newBalance = player.functions.GetMoney("bank") or 0
    Framework.Notify(src, "Purchased " .. (data.label or data.itemName), "success")
    TriggerClientEvent("amb_client:updatePharmacyCash", src, newBalance)
end)

RegisterNetEvent("amb_server:buyInsurance", function(price, linkedJob)
    local src = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    local cost = tonumber(price) or (Config.Pharmacy and Config.Pharmacy.InsurancePrice or 5000)
    local balance = player.functions.GetMoney("bank") or 0

    if balance < cost then
        Framework.Notify(src, "Not enough money for insurance!", "error")
        return
    end

    player.functions.RemoveMoney("bank", cost, "insurance_purchase")

    local identifier = player.identifier or player.citizenid
    insurances[identifier] = {
        jobName   = linkedJob or "ambulance",
        expiresAt = os.time() + (30 * 24 * 3600),  -- 30 jours
    }

    Framework.Notify(src, "Insurance purchased!", "success")
    TriggerClientEvent("amb_client:updateInsuranceStatus", src, true)
end)

RegisterNetEvent("amb_server:cancelInsurance", function(data)
    local src = source
    if not Framework.HasPermission(src, Config.Permission or "admin") then return end
    if not data or not data.identifier then return end

    insurances[data.identifier] = nil
    Framework.Notify(src, "Insurance cancelled.", "success")
end)

RegisterNetEvent("amb_server:issuePrescription", function(data)
    local src = source
    if not IsEMSJob(src) then return end
    if not data or not data.targetSrc then return end

    local tid = tonumber(data.targetSrc)
    if not tid then return end

    local patient = Framework.GetPlayer(tid)
    if not patient then return end

    local doctor = Framework.GetPlayer(src)
    local identifier = patient.identifier or patient.citizenid

    prescriptions[identifier] = {
        items     = data.items or {},
        issuedBy  = doctor and doctor.name or "Unknown",
        issuedAt  = os.date("%Y-%m-%d %H:%M"),
    }

    TriggerClientEvent("amb_client:viewPrescription", tid, prescriptions[identifier])
    Framework.Notify(src, "Prescription issued.", "success")
end)
