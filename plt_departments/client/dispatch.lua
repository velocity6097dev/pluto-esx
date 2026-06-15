-- ============================================================
--  client/dispatch.lua  –  Système de dispatch
-- ============================================================

local isDispatchOpen = false

-- ============================================================
--  Fonctions internes
-- ============================================================

--- Ouvre ou ferme le dispatch.
--- @param forceOpen boolean? Si fourni, force l'état
local function ToggleDispatch(forceOpen)
    if forceOpen ~= nil then
        isDispatchOpen = forceOpen
    else
        isDispatchOpen = not isDispatchOpen
    end
    SendNUIMessage({
        action = "toggleDispatch",
        show   = isDispatchOpen,
    })
end

--- Vérifie si le joueur est en service dans un département.
local function IsOnDutyInDept()
    return LocalPlayerJob and LocalPlayerJob.dept ~= "none"
end

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("toggleDispatch", function(data, cb)
    if not IsOnDutyInDept() then cb("ok"); return end
    ToggleDispatch()
    cb("ok")
end)

RegisterNUICallback("lockDispatch", function(data, cb)
    -- Vérifier si le menu officier est ouvert avant de retirer le focus
    local officerMenuOpen = exports.plt_departments:isOfficerMenuOpen()
    if not officerMenuOpen then
        SetNuiFocus(false, false)
    end
    Framework.Notify("Dispatch position locked.", "success")
    cb("ok")
end)

RegisterNUICallback("closeDispatch", function(data, cb)
    local officerMenuOpen = exports.plt_departments:isOfficerMenuOpen()
    if not officerMenuOpen then
        SetNuiFocus(false, false)
    end
    cb("ok")
end)

RegisterNUICallback("setDispatchGPS", function(data, cb)
    if not data.x or not data.y then return end
    SetNewWaypoint(data.x, data.y)
    Framework.Notify("GPS set to call location.", "success")
    cb("ok")
end)

-- ============================================================
--  Commandes
-- ============================================================

-- Ouvrir/fermer le dispatch
RegisterCommand("dispatch", function()
    if not IsOnDutyInDept() then return end
    ToggleDispatch()
end, false)

-- Mode déplacement du dispatch (avec souris)
RegisterCommand("dispatchmove", function()
    if not IsOnDutyInDept() then return end
    ToggleDispatch(true)
    SetNuiFocus(true, true)
    Framework.Notify("Mouse activated. Drag dispatch and click the lock icon to finish.", "primary")
end, false)

-- Navigation dans les appels
RegisterCommand("dispatch_prev", function()
    if not isDispatchOpen or not IsOnDutyInDept() then return end
    SendNUIMessage({ action = "scrollDispatch", direction = "prev" })
end, false)

RegisterCommand("dispatch_next", function()
    if not isDispatchOpen or not IsOnDutyInDept() then return end
    SendNUIMessage({ action = "scrollDispatch", direction = "next" })
end, false)

-- GPS vers l'appel actif
RegisterCommand("dispatch_gps", function()
    if not isDispatchOpen or not IsOnDutyInDept() then return end
    SendNUIMessage({ action = "setGPSActive" })
end, false)

-- Keybinds
RegisterKeyMapping("dispatch_prev", "Scroll Dispatch Left",       "keyboard", "LEFT")
RegisterKeyMapping("dispatch_next", "Scroll Dispatch Right",      "keyboard", "RIGHT")
RegisterKeyMapping("dispatch_gps",  "Set GPS to Active Call",     "keyboard", "E")

-- ============================================================
--  Appel 911
-- ============================================================

RegisterCommand("911", function(source, args)
    if #args == 0 then
        Framework.Notify(T("911_no_description"), "error")
        return
    end

    local description = table.concat(args, " ")
    local ped         = PlayerPedId()
    local coords      = GetEntityCoords(ped)

    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local location = GetStreetNameFromHashKey(streetHash)
    if crossingHash ~= 0 then
        location = location .. " | " .. GetStreetNameFromHashKey(crossingHash)
    end

    local time = string.format("%02d:%02d", GetClockHours(), GetClockMinutes())

    TriggerServerEvent("plt_departments:server:createDispatchCall", {
        code     = "911",
        title    = T("911_call_title"),
        location = location,
        coords   = coords,
        time     = time,
        info     = description,
    })

    Framework.Notify(T("911_sent"), "success")
end, false)

-- ============================================================
--  Détection automatique de coups de feu
-- ============================================================

CreateThread(function()
    local lastShotTime = 0

    while true do
        local ped = PlayerPedId()

        if IsPedShooting(ped) then
            local weapon = GetSelectedPedWeapon(ped)
            -- Exclure les armes non-létales (taser, etc.)
            if weapon ~= 1305450630 and weapon ~= 1198879012 then
                local now = GetGameTimer()
                if now - lastShotTime > 30000 then
                    lastShotTime = now

                    local coords = GetEntityCoords(ped)
                    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
                    local location = GetStreetNameFromHashKey(streetHash)
                    if crossingHash ~= 0 then
                        location = location .. " | " .. GetStreetNameFromHashKey(crossingHash)
                    end

                    local time = string.format("%02d:%02d", GetClockHours(), GetClockMinutes())

                    TriggerServerEvent("plt_departments:server:createDispatchCall", {
                        code     = "10-71",
                        title    = "Shots Fired",
                        location = location,
                        coords   = coords,
                        time     = time,
                        info     = "Automatic weapon fire reported by citizens.",
                    })
                end
            end
        end

        Wait(1)
    end
end)

-- ============================================================
--  Événements réseau
-- ============================================================

--- Réception d'un nouvel appel dispatch depuis le serveur.
RegisterNetEvent("plt_departments:client:addDispatchCall", function(call)
    if not IsOnDutyInDept() then return end
    SendNUIMessage({
        action = "addDispatchCall",
        call   = call,
    })
end)

-- ============================================================
--  Commande de test (debug)
-- ============================================================

RegisterCommand("testcall", function()
    local time = string.format("%02d:%02d", GetClockHours(), GetClockMinutes())
    TriggerServerEvent("plt_departments:server:createDispatchCall", {
        code     = "10-71",
        title    = "Shots Fired",
        location = "Mission Row",
        coords   = GetEntityCoords(PlayerPedId()),
        time     = time,
        info     = "Automatic weapon fire reported by citizens.",
    })
end, false)
