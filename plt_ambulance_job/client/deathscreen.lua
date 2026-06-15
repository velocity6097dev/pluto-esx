-- ============================================================
--  deathscreen.lua  –  Gestion de l'écran de mort / inconscience
-- ============================================================

-- Variables d'état globales au module
local isDead             = false                          -- joueur actuellement mort/inconscient
local deathTimer         = 0                             -- secondes restantes avant bleed-out / réveil
local emsAlreadyCalled   = false                         -- EMS déjà appelé pendant cette mort
local deathMode          = "dead"                        -- "dead" ou "unconscious"
local deathStartTime     = 0                             -- timestamp GetGameTimer() au moment de la mort
local transportDelay     = 120                           -- délai (s) avant transport hôpital disponible
local debugMode          = not Config.Deathscreen        -- affiche les logs si Deathscreen est désactivé dans Config

-- ============================================================
--  Fonctions utilitaires internes
-- ============================================================

--- Affiche ou masque l'écran de mort via NUI.
--- @param show       boolean  Afficher l'écran
--- @param time       number   Secondes du timer (défaut 0)
--- @param mode       string   "dead" ou "unconscious" (défaut deathMode)
local function ToggleDeathScreen(show, time, mode)
    if not debugMode then return end

    print("^2[DeathScreen]^7 Toggling UI: " .. tostring(show) .. " Time: " .. tostring(time))

    SendNUIMessage({
        action          = "amb_toggleDeathScreen",
        show            = show,
        time            = time or 0,
        mode            = mode or deathMode,
        transportDelay  = transportDelay,
    })

    SetNuiFocus(false, false)
end

--- Cherche le lit de check-in le plus proche dans les données du département.
--- @return table|nil  Coordonnées { x, y, z, h } du lit, ou nil si introuvable
local function GetClosestHospitalBed()
    if not (DepartmentData and DepartmentData.nodes) then return nil end

    local ped        = PlayerPedId()
    local myCoords   = GetEntityCoords(ped)
    local bestCoords = nil
    local bestDist   = 999999.0

    for _, node in ipairs(DepartmentData.nodes) do
        if node.type == "check_in" then
            local bed = node.coordsList and node.coordsList.bed
            if bed and bed.x then
                local dist = #(myCoords - vector3(bed.x, bed.y, bed.z))
                if dist < bestDist then
                    bestDist   = dist
                    bestCoords = bed
                end
            end
        end
    end

    return bestCoords
end

-- ============================================================
--  Événements réseau entrants
-- ============================================================

--- Déclenché par le serveur quand le joueur meurt ou devient inconscient.
--- @param mode string  "dead" ou "unconscious"
RegisterNetEvent("amb_client:onPlayerDeath", function(mode)
    if not debugMode then return end

    print("^2[DeathScreen]^7 onPlayerDeath triggered. Current isDead: " .. tostring(isDead))

    if isDead then return end  -- déjà en cours de traitement

    isDead           = true
    deathMode        = ("unconscious" == mode) and "unconscious" or "dead"
    emsAlreadyCalled = false

    -- Calcul du timer selon le mode
    local unconsciousTimer = tonumber(Config.Health.UnconsciousTimer) or 30
    if deathMode == "unconscious" and unconsciousTimer then
        deathTimer = unconsciousTimer
    else
        deathTimer = Config.Health.DeathTimer or 300
    end

    deathStartTime = GetGameTimer()
    transportDelay = tonumber(Config.Health.HospitalTransportDelay) or 120

    ToggleDeathScreen(true, deathTimer, deathMode)

    -- ── Boucle du timer (décompte chaque seconde) ──────────────
    CreateThread(function()
        while true do
            if not isDead then break end

            Wait(1000)

            if deathTimer > 0 then
                deathTimer = deathTimer - 1
                SendNUIMessage({ action = "amb_updateDeathTimer", time = deathTimer })
            else
                -- Timer écoulé
                if deathMode == "unconscious" then
                    -- Réveil automatique après inconscience
                    exports.plt_ambulance_job:RevivePlayer()
                    isDead           = false
                    emsAlreadyCalled = false
                    ToggleDeathScreen(false)
                else
                    -- Bleed-out : le serveur gère la suite
                    TriggerServerEvent("amb_server:bleedOut")
                    isDead = false
                    ToggleDeathScreen(false)
                end
            end
        end
    end)

    -- ── Boucle d'écoute des touches ───────────────────────────
    CreateThread(function()
        print("^2[DeathScreen]^7 Started key listener loop.")

        local callEMSDelay = Config.Health.CallEMSTimer or 60

        while true do
            if not isDead then break end
            Wait(0)

            -- Touche E (38) : appeler les EMS
            if IsControlJustPressed(0, 38) then
                if not emsAlreadyCalled then
                    local elapsed = (GetGameTimer() - deathStartTime) / 1000

                    if elapsed >= callEMSDelay then
                        emsAlreadyCalled = true

                        if SendDeathDispatch then SendDeathDispatch() end

                        Framework.Notify(_L("ems_notified"), "success")
                        SendNUIMessage({ action = "amb_emsCalled" })
                    else
                        local remaining = math.ceil(callEMSDelay - elapsed)
                        Framework.Notify(_L("wait_before_calling", { seconds = remaining }), "error")
                    end
                end
            end

            -- Touche F (246) : transport à l'hôpital
            if IsControlJustPressed(0, 246) then
                local elapsed = (GetGameTimer() - deathStartTime) / 1000

                if elapsed >= transportDelay then
                    local bed = GetClosestHospitalBed()

                    if bed then
                        local ped = PlayerPedId()
                        SetEntityCoords(ped, bed.x, bed.y, bed.z, false, false, false, false)
                        SetEntityHeading(ped, bed.h or 0.0)

                        exports.plt_ambulance_job:RevivePlayer()
                        isDead           = false
                        emsAlreadyCalled = false
                        deathMode        = "dead"

                        ToggleDeathScreen(false)
                        Framework.Notify(_L("transported_to_hospital"), "success")
                    else
                        Framework.Notify(_L("no_checkin_bed"), "error")
                    end
                else
                    local remaining = math.ceil(transportDelay - elapsed)
                    Framework.Notify(_L("transport_available_in", { seconds = remaining }), "error")
                end
            end
        end
    end)
end)

--- Déclenché par le serveur quand le joueur est réanimé.
RegisterNetEvent("amb_client:onPlayerRevive", function()
    if not debugMode then return end

    isDead           = false
    emsAlreadyCalled = false
    deathMode        = "dead"
    ToggleDeathScreen(false)
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

--- Bouton "Appeler les EMS" depuis l'interface NUI.
RegisterNUICallback("amb_callEMS", function(data, cb)
    if not debugMode or not isDead or emsAlreadyCalled then
        cb("ok")
        return
    end

    local callEMSDelay = Config.Health.CallEMSTimer or 60
    local elapsed      = (GetGameTimer() - deathStartTime) / 1000

    if elapsed < callEMSDelay then
        local remaining = math.ceil(callEMSDelay - elapsed)
        Framework.Notify(_L("wait_before_calling", { seconds = remaining }), "error")
        cb("ok")
        return
    end

    emsAlreadyCalled = true

    if SendDeathDispatch then SendDeathDispatch() end

    Framework.Notify(_L("ems_notified"), "success")
    SendNUIMessage({ action = "amb_emsCalled" })
    cb("ok")
end)

--- Bouton "Aller à l'hôpital" depuis l'interface NUI.
RegisterNUICallback("amb_goHospital", function(data, cb)
    if not debugMode or not isDead then
        cb("ok")
        return
    end

    local elapsed   = (GetGameTimer() - deathStartTime) / 1000
    local remaining = math.ceil(math.max(0, transportDelay - elapsed))

    if remaining > 0 then
        SendNUIMessage({ action = "amb_transportState", available = false, remaining = remaining })
        Framework.Notify(_L("transport_available_in", { seconds = remaining }), "error")
        cb("ok")
        return
    end

    local bed = GetClosestHospitalBed()

    if not bed then
        Framework.Notify(_L("no_checkin_bed"), "error")
        cb("ok")
        return
    end

    local ped = PlayerPedId()
    SetEntityCoords(ped, bed.x, bed.y, bed.z, false, false, false, false)
    SetEntityHeading(ped, bed.h or 0.0)

    exports.plt_ambulance_job:RevivePlayer()
    isDead           = false
    emsAlreadyCalled = false
    deathMode        = "dead"

    ToggleDeathScreen(false)
    Framework.Notify(_L("transported_to_hospital"), "success")
    cb("ok")
end)

-- ============================================================
--  Thread principal : mise à jour de l'état du transport NUI
-- ============================================================

CreateThread(function()
    while true do
        Wait(1000)

        if debugMode and isDead then
            local elapsed   = (GetGameTimer() - deathStartTime) / 1000
            local remaining = math.ceil(math.max(0, transportDelay - elapsed))

            SendNUIMessage({
                action    = "amb_transportState",
                available = remaining <= 0,
                remaining = remaining,
            })
        end
    end
end)

-- ============================================================
--  Événement local : changement d'état downed (depuis d'autres scripts)
-- ============================================================

AddEventHandler("amb_client:SetDownedState", function(downed)
    if not debugMode then return end

    if downed then
        TriggerEvent("amb_client:onPlayerDeath")
    else
        TriggerEvent("amb_client:onPlayerRevive")
    end
end)
