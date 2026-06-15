-- ============================================================
--  dispatch.lua  –  Interface de dispatch EMS
-- ============================================================

print("^2[Dispatch]^7 Dispatch system loaded.")

local isDispatchOpen = false   -- UI dispatch actuellement ouverte

-- ============================================================
--  Fonctions internes
-- ============================================================

--- Ouvre ou ferme l'UI de dispatch.
--- @param forceState boolean|nil  true = forcer ouverture, false = forcer fermeture, nil = toggle
local function ToggleDispatch(forceState)
    if forceState ~= nil then
        isDispatchOpen = forceState
    else
        isDispatchOpen = not isDispatchOpen
    end

    print("^2[Dispatch]^7 Toggling dispatch UI: " .. tostring(isDispatchOpen))

    SendNUIMessage({
        action = "amb_toggleDispatch",
        show   = isDispatchOpen,
    })

    if isDispatchOpen then
        SetNuiFocus(true, true)
    else
        SetNuiFocus(false, false)
    end
end

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("toggleDispatch", function(data, cb)
    ToggleDispatch()
    cb("ok")
end)

--- Verrouille le dispatch (ferme le focus NUI sans fermer l'UI).
RegisterNUICallback("lockDispatch", function(data, cb)
    SetNuiFocus(false, false)
    Framework.Notify(_L("dispatch_locked"), "success")
    cb("ok")
end)

--- Définit un waypoint GPS depuis l'UI dispatch.
RegisterNUICallback("setDispatchGPS", function(data, cb)
    if not (data.x and data.y) then return end

    SetNewWaypoint(data.x, data.y)
    Framework.Notify(_L("gps_set"), "success")
    cb("ok")
end)

-- ============================================================
--  Commandes
-- ============================================================

--- /forcedispatch – ouvre le dispatch sans vérification de job.
RegisterCommand("forcedispatch", function()
    ToggleDispatch(true)
end, false)

--- /dispatch – ouvre le dispatch (EMS uniquement).
RegisterCommand("dispatch", function()
    if exports.plt_ambulance_job:IsEMS() then
        ToggleDispatch()
    else
        Framework.Notify(_L("authorized_only"), "error")
    end
end, false)

-- ============================================================
--  Envoi d'un appel de dispatch (mort / blessé)
-- ============================================================

--- Envoie un appel de dispatch au serveur avec la position actuelle.
local function SendDeathDispatch()
    local ped    = PlayerPedId()
    local coords = GetEntityCoords(ped)

    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local streetName = GetStreetNameFromHashKey(streetHash)

    if crossingHash ~= 0 then
        streetName = streetName .. " / " .. GetStreetNameFromHashKey(crossingHash)
    end

    print("^2[Dispatch]^7 Sending death dispatch for location: " .. streetName)

    TriggerServerEvent("amb_server:sendDispatchCall", {
        title        = _L("patient_downed"),
        coords       = { x = coords.x, y = coords.y },
        locationName = streetName,
    })
end

SendDeathDispatch = SendDeathDispatch

--- Export : envoie un appel de dispatch personnalisé.
--- @param data table|nil  { title, coords, locationName }
exports("SendDeathDispatch", function(data)
    local ped    = PlayerPedId()
    local coords = GetEntityCoords(ped)

    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local streetName = GetStreetNameFromHashKey(streetHash)

    if crossingHash ~= 0 then
        streetName = streetName .. " / " .. GetStreetNameFromHashKey(crossingHash)
    end

    -- Fusionner avec les données fournies
    if type(data) ~= "table" then data = {} end

    data.title        = data.title        or _L("patient_downed")
    data.coords       = data.coords       or { x = coords.x, y = coords.y }
    data.locationName = data.locationName or streetName

    TriggerServerEvent("amb_server:sendDispatchCall", data)
end)

-- ============================================================
--  Événement réseau : ajouter un appel dans l'UI
-- ============================================================

RegisterNetEvent("amb_client:addDispatchCall", function(call)
    SendNUIMessage({
        action = "amb_addDispatchCall",
        call   = call,
    })
end)
