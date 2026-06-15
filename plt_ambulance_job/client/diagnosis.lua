-- ============================================================
--  diagnosis.lua  –  Système de diagnostic des blessures
-- ============================================================

-- ── État du diagnostic ─────────────────────────────────────
local isDiagnosisOpen    = false   -- UI de diagnostic ouverte
local diagnosisCamera    = nil     -- handle de la caméra scriptée
local targetPed          = nil     -- ped du patient examiné
local targetServerId     = nil     -- server-id du patient
local injuryData         = {}      -- données de blessures reçues du serveur
local pendingPartRefresh = nil     -- zone à rafraîchir automatiquement

-- ── Vêtements du patient (retirés pour soins) ──────────────
local clothingState = {
    top    = true,   -- true = haut encore présent
    bottom = true,   -- true = bas encore présent
}

-- ── Zones corporelles valides ──────────────────────────────
local validBodyParts = {
    head      = true,
    chest     = true,
    left_arm  = true,
    right_arm = true,
    left_leg  = true,
    right_leg = true,
}

-- ── Points d'attache des marqueurs sur le corps ────────────
local bodyPartMarkers = {
    { name = "head",      label = _L("body_head"),      bone = 31086, ox = 0.0, oy = 0.0, oz = 0.03 },
    { name = "chest",     label = _L("body_chest"),     bone = 24817, ox = 0.0, oy = 0.0, oz = 0.0  },
    { name = "left_arm",  label = _L("body_left_arm"),  bone = 18905, ox = 0.0, oy = 0.0, oz = 0.0  },
    { name = "right_arm", label = _L("body_right_arm"), bone = 57005, ox = 0.0, oy = 0.0, oz = 0.0  },
    { name = "left_leg",  label = _L("body_left_leg"),  bone = 14201, ox = 0.0, oy = 0.0, oz = 0.02 },
    { name = "right_leg", label = _L("body_right_leg"), bone = 52301, ox = 0.0, oy = 0.0, oz = 0.02 },
}

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Normalise un nom de zone corporelle (espaces → underscores, minuscules).
--- @param part any
--- @return string  Zone valide ou "chest" par défaut
local function NormalizeBodyPart(part)
    if type(part) ~= "string" then return "chest" end

    local normalized = part:lower():gsub("%s+", "_")
    if validBodyParts[normalized] then return normalized end
    return "chest"
end

--- Rafraîchit l'affichage d'une zone dans l'UI après un délai de 500 ms.
--- @param part string  Nom de la zone
local function SchedulePartRefresh(part)
    pendingPartRefresh = part

    Citizen.SetTimeout(500, function()
        if not isDiagnosisOpen or not targetPed then return end

        -- Redemander les données au serveur
        TriggerServerEvent("amb_server:requestInjuries", targetServerId)

        -- Jouer l'animation si nécessaire
        local ped = PlayerPedId()
        Framework.RequestAnimDict("amb@medic@standing@kneel@base")

        if not IsEntityPlayingAnim(ped, "amb@medic@standing@kneel@base", "base", 3) then
            TaskPlayAnim(ped, "amb@medic@standing@kneel@base", "base",
                8.0, -8.0, -1, 1, 1.0, false, false, false)
        end

        SetNuiFocus(true, true)
        SendNUIMessage({ action = "amb_showDiagnosis" })
    end)
end

--- Vérifie si le patient est considéré à terre (mort, ragdoll, inconscient, en véhicule).
--- @return boolean
local function IsPatientDowned()
    if not targetPed then return false end

    local dead = IsPedDeadOrDying(targetPed, true)
    if dead then return true end

    if IsPedRagdoll(targetPed) then return true end

    local hp = GetEntityHealth(targetPed)
    if hp <= 120 then return true end

    if IsEntityPlayingAnim(targetPed, "dead", "dead_a", 3) then return true end
    if IsEntityPlayingAnim(targetPed, "veh@low@front_ps@idle_duck", "sit", 3) then return true end

    return false
end

--- Vérifie si toutes les zones sont saines (aucune blessure active).
--- @param data table  Table de blessures
--- @return boolean
local function IsPatientHealthy(data)
    if not data then return false end

    local zoneCount = 0

    for zone, zoneData in pairs(data) do
        if type(zoneData) == "table" and zone ~= "bleeding" then
            zoneCount = zoneCount + 1

            if (zoneData.level and zoneData.level > 0)
            or zoneData.bullet
            or zoneData.isFractured
            or zoneData.hunger
            or zoneData.needsFludro then
                return false
            end
        end
    end

    return zoneCount > 0
end

-- ============================================================
--  Ouverture du diagnostic
-- ============================================================

--- Lance le diagnostic sur un ped (appelé depuis l'UI ou un export).
--- @param ped number  Handle du ped cible
function StartDiagnosis(ped)
    if isDiagnosisOpen then return end

    targetPed = ped

    -- Récupérer le server-id du patient
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))
    targetServerId = serverId

    if targetServerId == 0 then
        Framework.Notify(_L("diagnosis_no_patient_id"), "error")
        return
    end

    local myPed = PlayerPedId()

    -- Bloquer le ragdoll du médecin pendant le diagnostic
    SetPedConfigFlag(myPed, 184, true)

    -- Animation d'agenouillage
    Framework.RequestAnimDict("amb@medic@standing@kneel@base")
    TaskPlayAnim(myPed, "amb@medic@standing@kneel@base", "base",
        8.0, -8.0, -1, 1, 1.0, false, false, false)

    -- Détecter si le patient porte encore ses vêtements
    local topDrawable    = GetPedDrawableVariation(targetPed, 11)
    local bottomDrawable = GetPedDrawableVariation(targetPed, 4)
    clothingState.top    = (topDrawable ~= 15)
    clothingState.bottom = (bottomDrawable ~= 21)

    -- Demander les données de blessures au serveur
    TriggerServerEvent("amb_server:requestInjuries", targetServerId)
    Framework.Notify(_L("diagnosis_preparing"), "info")

    -- ── Caméra scriptée ────────────────────────────────────
    local patientCoords = GetEntityCoords(targetPed)
    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    diagnosisCamera = cam

    if IsPatientDowned() then
        -- Patient allongé : caméra au-dessus
        SetCamCoord(cam, patientCoords.x, patientCoords.y, patientCoords.z + 0.85)
        SetCamRot(cam, -90.0, 0.0, GetEntityHeading(targetPed) + 120.0)
    else
        -- Patient debout : caméra de face
        local offset = GetOffsetFromEntityInWorldCoords(targetPed, 0.0, 1.5, 0.4)
        SetCamCoord(cam, offset.x, offset.y, offset.z)
        PointCamAtEntity(cam, targetPed, 0.0, 0.0, 0.2, true)
    end

    SetCamActive(cam, true)
    RenderScriptCams(true, true, 1000, true, true)

    isDiagnosisOpen = true
    SetNuiFocus(true, true)
    Wait(1000)

    -- Réessayer si aucune donnée reçue
    if not next(injuryData) then
        print("^3[EMS DEBUG] No injury data received yet. Retrying request...^7")
        TriggerServerEvent("amb_server:requestInjuries", targetServerId)
    end

    -- ── Thread de mise à jour des marqueurs NUI ────────────
    CreateThread(function()
        while isDiagnosisOpen do
            local dots = {}

            for _, marker in ipairs(bodyPartMarkers) do
                local boneCoords = GetPedBoneCoords(
                    targetPed, marker.bone,
                    marker.ox or 0.0,
                    marker.oy or 0.0,
                    marker.oz or 0.0
                )

                local onScreen, sx, sy = GetScreenCoordFromWorldCoord(
                    boneCoords.x, boneCoords.y, boneCoords.z
                )

                if onScreen then
                    -- Normaliser les coordonnées écran dans la safe zone
                    local safeZone = GetSafeZoneSize()
                    local marginX  = (1.0 - safeZone) * 0.5
                    local marginY  = (1.0 - safeZone) * 0.5

                    sx = math.max(0.0, math.min(1.0, (sx - marginX) / safeZone))
                    sy = math.max(0.0, math.min(1.0, (sy - marginY) / safeZone))

                    local zoneData = injuryData[marker.name] or {
                        level = 0, bullet = false, isFractured = false
                    }

                    table.insert(dots, {
                        name        = marker.name,
                        label       = marker.label,
                        x           = sx * 100,
                        y           = sy * 100,
                        hasHits     = zoneData.level > 0,
                        hasBullet   = (true == zoneData.bullet),
                        isFractured = (true == zoneData.isFractured),
                    })
                end
            end

            SendNUIMessage({
                action = "amb_updateDiagnosisDots",
                dots   = dots,
            })

            Wait(33)
        end
    end)
end

-- ============================================================
--  Événements réseau entrants
-- ============================================================

--- Reçoit les données de blessures depuis le serveur.
RegisterNetEvent("amb_client:receiveDiagnosisData", function(data)
    if not isDiagnosisOpen then return end

    print("^2[EMS DEBUG] Received Injury Data Sync for target^7")

    if data and data.head then
        print("^2[EMS DEBUG] Head level: " .. tostring(data.head.level) ..
              " Bullet: " .. tostring(data.head.bullet) .. "^7")
    end

    injuryData = data

    SendNUIMessage({
        action    = "amb_openDiagnosisUI",
        injuries  = data,
        isEMS     = exports.plt_ambulance_job:IsEMS(),
        isDowned  = IsPatientDowned(),
    })

    -- Rafraîchir une zone spécifique si demandé
    if pendingPartRefresh then
        print("^3[DEBUG] Auto-refreshing part: " .. tostring(pendingPartRefresh) .. "^7")
        SendNUIMessage({
            action = "amb_refreshDiagnosisPart",
            part   = pendingPartRefresh,
        })
        pendingPartRefresh = nil
    end
end)

-- ============================================================
--  Callbacks NUI
-- ============================================================

--- Fermer le diagnostic.
RegisterNUICallback("closeDiagnosis", function(data, cb)
    isDiagnosisOpen = false

    TriggerServerEvent("amb_server:stopDiagnosisSync")
    SetNuiFocus(false, false)

    RenderScriptCams(false, true, 1000, true, true)

    if diagnosisCamera then
        DestroyCam(diagnosisCamera, false)
        diagnosisCamera = nil
    end

    -- Réinitialiser l'état
    targetPed      = nil
    targetServerId = nil
    injuryData     = {}
    pendingPartRefresh = nil

    local myPed = PlayerPedId()
    FreezeEntityPosition(myPed, false)
    SetPedConfigFlag(myPed, 184, false)
    ClearPedTasks(myPed)

    cb("ok")
end)

--- Récupérer le détail d'une zone corporelle.
RegisterNUICallback("getPartDetail", function(data, cb)
    local part    = data.part
    local zoneData = injuryData[part] or {
        level        = 0,
        bullet       = false,
        bandaged     = false,
        hunger       = false,
        needsFludro  = false,
        isFractured  = false,
        fractureTime = 0,
    }

    -- Message d'info principal
    local infoText = _L("diagnosis_no_significant")

    -- Vêtements à retirer ?
    local needsClothingRemoval = false
    local clothingType         = ""

    if part == "chest" or part == "left_arm" or part == "right_arm" then
        if clothingState.top then
            needsClothingRemoval = true
            clothingType         = _L("clothing_top")
        end
    elseif part == "left_leg" or part == "right_leg" then
        if clothingState.bottom then
            needsClothingRemoval = true
            clothingType         = _L("clothing_bottom")
        end
    end

    -- Déterminer le message d'info selon la blessure
    if zoneData.isFractured then
        local mins = math.floor(zoneData.fractureTime / 60)
        local secs = zoneData.fractureTime % 60
        infoText = _L("diagnosis_info_fracture", {
            mins = string.format("%02d", mins),
            secs = string.format("%02d", secs),
        })
    elseif zoneData.bullet then
        infoText = _L("diagnosis_info_bullet")
    elseif zoneData.needsFludro then
        infoText = _L("diagnosis_info_fludro")
    elseif zoneData.hunger then
        infoText = _L("diagnosis_info_hunger")
    elseif zoneData.level >= 5 then
        infoText = _L("diagnosis_info_level5")
    elseif zoneData.level >= 3 then
        infoText = _L("diagnosis_info_level3")
    elseif zoneData.level >= 1 then
        infoText = _L("diagnosis_info_level1")
    end

    if zoneData.bandaged then
        infoText = infoText .. " " .. _L("diagnosis_part_bandaged")
    end

    -- Label de la zone (ex: "left_arm" → "LEFT ARM")
    local label = part:gsub("_", " "):upper()

    cb({
        label                = label,
        level                = zoneData.level or 0,
        info                 = infoText,
        needsClothingRemoval = needsClothingRemoval,
        clothingType         = clothingType,
        hasBullet            = (true == zoneData.bullet),
        isBandaged           = (true == zoneData.bandaged),
        isPatientBandaged    = (true == injuryData.isPatientBandaged),
        isHunger             = (true == zoneData.hunger),
        needsFludro          = (true == zoneData.needsFludro),
        isBleeding           = ((injuryData.bleeding or 0) > 0),
        isFractured          = (true == zoneData.isFractured),
        canRevive            = IsPatientHealthy(injuryData),
    })
end)

--- Démarrer un traitement sur une zone.
RegisterNUICallback("startTreatment", function(data, cb)
    local part       = data.part
    local treatType  = data.type
    local serverId   = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    -- Vérifier si les vêtements doivent être retirés
    if treatType == "bullet" or treatType == "heal" then
        local needsRemoval = false
        local clothingLabel = ""

        if part == "chest" or part == "left_arm" or part == "right_arm" then
            if clothingState.top then
                needsRemoval  = true
                clothingLabel = "TOP"
            end
        elseif part == "left_leg" or part == "right_leg" then
            if clothingState.bottom then
                needsRemoval  = true
                clothingLabel = "BOTTOM"
            end
        end

        if needsRemoval then
            local actionLabel = (treatType == "bullet")
                and _L("diagnosis_action_surgery")
                or  _L("diagnosis_action_treatment")

            Framework.Notify(_L("diagnosis_remove_clothing", {
                clothingType = clothingLabel,
                action       = actionLabel,
            }), "error")

            cb("ok")
            return
        end
    end

    -- Déterminer l'item requis
    local requiredItem = "plt_medkit"
    if treatType == "bullet" or treatType == "clamp" then
        requiredItem = "plt_surgical_kit"
    elseif treatType == "bp" then
        requiredItem = "plt_bp_monitor"
    end

    -- Vérifier l'inventaire
    Framework.TriggerCallback("amb_server:hasRequiredItem", function(hasItem)
        if not hasItem then
            local itemLabel = _L("diagnosis_item_supplies")
            if requiredItem == "plt_medkit"       then itemLabel = _L("item_medkit")       end
            if requiredItem == "plt_surgical_kit" then itemLabel = _L("item_surgical_kit") end
            if requiredItem == "plt_bp_monitor"   then itemLabel = _L("item_bp_monitor")   end

            Framework.Notify(_L("diagnosis_need_item", { item = itemLabel }), "error")
            return
        end

        SetNuiFocus(false, false)
        SendNUIMessage({ action = "amb_hideDiagnosis" })

        -- Lancer le mini-jeu approprié
        if treatType == "bp" then
            TriggerEvent("amb_client:startBPMinigame",     serverId, part)
        elseif treatType == "clamp" then
            TriggerEvent("amb_client:startClampMinigame",  serverId, part)
        elseif treatType == "bullet" then
            TriggerEvent("amb_client:startBulletMinigame", serverId, part)
        elseif treatType == "fludro" then
            TriggerEvent("amb_client:giveFludroTreatment", serverId, part)
        else
            TriggerEvent("amb_client:startSutureMinigame", serverId, part)
        end
    end, requiredItem)

    cb("ok")
end)

--- Appliquer un bandage.
RegisterNUICallback("applyBandage", function(data, cb)
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    Framework.TriggerCallback("amb_server:hasRequiredItem", function(hasItem)
        if not hasItem then
            Framework.Notify(_L("diagnosis_need_bandage"), "error")
            return
        end

        SetNuiFocus(false, false)
        SendNUIMessage({ action = "amb_hideDiagnosis" })
        TriggerEvent("amb_client:startBandageMinigame", serverId, data.part)
    end, "plt_bandage")

    cb("ok")
end)

--- Retirer les vêtements du patient.
RegisterNUICallback("removePatientClothes", function(data, cb)
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    Framework.TriggerCallback("amb_server:hasRequiredItem", function(hasItem)
        if not hasItem then
            Framework.Notify(_L("diagnosis_need_scissors"), "error")
            return
        end

        if data.type == "TOP" then
            clothingState.top = false
            TriggerServerEvent("amb_server:removeClothes", serverId, "top")
        else
            clothingState.bottom = false
            TriggerServerEvent("amb_server:removeClothes", serverId, "bottom")
        end

        SchedulePartRefresh(data.part)
    end, "plt_surgical_scissors")

    cb("ok")
end)

--- Effectuer un CPR.
RegisterNUICallback("performCPR", function(data, cb)
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    SetNuiFocus(false, false)
    SendNUIMessage({ action = "amb_hideDiagnosis" })

    local myPed = PlayerPedId()
    FreezeEntityPosition(myPed, false)

    -- Positionner le médecin à côté du patient
    local patientHeading = GetEntityHeading(targetPed)
    local cprOffset      = GetOffsetFromEntityInWorldCoords(targetPed, -0.7196, -0.2604, 0.0003)

    local found, groundZ = GetGroundZFor_3dCoord(cprOffset.x, cprOffset.y, cprOffset.z + 1.0, false)
    if found then
        cprOffset = vector3(cprOffset.x, cprOffset.y, groundZ)
    end

    SetEntityCoords(myPed, cprOffset.x, cprOffset.y, cprOffset.z, false, false, false, true)
    SetEntityHeading(myPed, patientHeading - 90.0)

    TriggerServerEvent("amb_server:startCombinedCPR", serverId)

    SetPedConfigFlag(myPed, 184, true)
    FreezeEntityPosition(myPed, true)

    local success = Framework.ProgressBar("Performing CPR", 20000)

    if success then
        TriggerServerEvent("amb_server:finishCPR", serverId)
        Framework.Notify(_L("diagnosis_cpr_success"), "success")

        isDiagnosisOpen = false
        SetPedConfigFlag(myPed, 184, false)

        -- Fermer la caméra après 7.5 s (laisse le temps à l'animation de fin)
        Citizen.SetTimeout(7500, function()
            if not isDiagnosisOpen then
                RenderScriptCams(false, true, 1000, true, true)

                if diagnosisCamera then
                    DestroyCam(diagnosisCamera, false)
                    diagnosisCamera = nil
                end

                FreezeEntityPosition(myPed, false)
                targetPed      = nil
                targetServerId = nil
            end
        end)
    else
        TriggerServerEvent("amb_server:stopCombinedCPR", serverId)
        ClearPedTasks(myPed)
        SchedulePartRefresh(nil)
    end

    cb("ok")
end)

-- ============================================================
--  Mini-jeux (déclenchés par événements réseau)
-- ============================================================

--- Suture.
RegisterNetEvent("amb_client:startSutureMinigame", function(serverId, part)
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)
    SendNUIMessage({ action = "amb_startSutureMinigame", targetSrc = serverId, part = part })
    SetNuiFocus(true, true)
end)

RegisterNUICallback("sutureMinigameResult", function(data, cb)
    SetNuiFocus(false, false)
    ClearPedTasks(PlayerPedId())

    if data.success then
        TriggerServerEvent("amb_server:HealPlayer", data.targetSrc, data.part, 1)
        Framework.Notify(_L("diagnosis_wound_treated"), "success")
    end

    SchedulePartRefresh(data.part)
    cb("ok")
end)

--- Fludrocortisone.
RegisterNetEvent("amb_client:giveFludroTreatment", function(serverId, part)
    local myPed = PlayerPedId()
    TaskStartScenarioInPlace(myPed, "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)

    local success = Framework.ProgressBar(_L("diagnosis_progress_fludro"), 5000)
    ClearPedTasks(myPed)

    if success then
        TriggerServerEvent("amb_server:giveFludro", serverId)
    end

    SchedulePartRefresh(part)
end)

--- Tensiomètre (BP).
RegisterNetEvent("amb_client:startBPMinigame", function(serverId, part)
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)
    SendNUIMessage({ action = "amb_startBPMinigame", targetSrc = serverId, part = part })
    SetNuiFocus(true, true)
end)

RegisterNUICallback("bpMinigameResult", function(data, cb)
    SetNuiFocus(false, false)
    ClearPedTasks(PlayerPedId())

    if data.success then
        Framework.Notify(_L("diagnosis_bp_stable"), "success")

        -- Réinitialiser le bras droit (faim)
        if injuryData.right_arm then
            injuryData.right_arm.level  = 0
            injuryData.right_arm.hunger = false
        end

        -- Marquer la tête comme nécessitant du fludro
        injuryData.head = injuryData.head or { level = 0, bullet = false, bandaged = false }
        injuryData.head.level      = 1
        injuryData.head.needsFludro = true

        TriggerServerEvent("amb_server:updateHungerWorkflow", data.targetSrc)
    end

    SchedulePartRefresh(data.part)
    cb("ok")
end)

--- Clamp (hémorragie).
RegisterNetEvent("amb_client:startClampMinigame", function(serverId, part)
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)
    SendNUIMessage({ action = "amb_startClampMinigame", targetSrc = serverId, part = part })
    SetNuiFocus(true, true)
end)

RegisterNUICallback("clampMinigameResult", function(data, cb)
    SetNuiFocus(false, false)
    ClearPedTasks(PlayerPedId())

    if data.success then
        TriggerServerEvent("amb_server:ClampBleeding", data.targetSrc)
        Framework.Notify(_L("diagnosis_bleeding_clamped"), "success")
    end

    SchedulePartRefresh(data.part)
    cb("ok")
end)

--- Bandage.
RegisterNetEvent("amb_client:startBandageMinigame", function(serverId, part)
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)
    SendNUIMessage({ action = "amb_startBandageMinigame", targetSrc = serverId, part = part })
    SetNuiFocus(true, true)
end)

RegisterNUICallback("bandageMinigameResult", function(data, cb)
    SetNuiFocus(false, false)
    ClearPedTasks(PlayerPedId())

    -- Utiliser le server-id fourni ou celui du patient courant
    local sid = tonumber(data and data.targetSrc) or targetServerId
    local part = NormalizeBodyPart(data and data.part)

    if data and data.success and sid then
        TriggerServerEvent("amb_server:applyBandage", sid, part)
        Framework.Notify(_L("diagnosis_bandage_applied"), "success")
    end

    SchedulePartRefresh(part)
    cb("ok")
end)

--- Commande de test : /bandageminigame [zone] [serverId]
RegisterCommand("bandageminigame", function(source, args)
    local part     = NormalizeBodyPart(args[1])
    local serverId = tonumber(args[2]) or GetPlayerServerId(PlayerId())

    TriggerEvent("amb_client:startBandageMinigame", serverId, part)
    Framework.Notify(string.format("Bandage minigame started (%s).", part), "info")
end, false)

--- Extraction de balle.
RegisterNetEvent("amb_client:startBulletMinigame", function(serverId, part)
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)
    SendNUIMessage({ action = "amb_startBulletMinigame", targetSrc = serverId, part = part })
    SetNuiFocus(true, true)
end)

RegisterNUICallback("bulletMinigameResult", function(data, cb)
    SetNuiFocus(false, false)
    ClearPedTasks(PlayerPedId())

    if data.success then
        TriggerServerEvent("amb_server:HealPlayer", data.targetSrc, data.part, 2)
        Framework.Notify(_L("diagnosis_bullet_extracted"), "success")
    end

    SchedulePartRefresh(data.part)
    cb("ok")
end)

-- ============================================================
--  Export
-- ============================================================

--- Retourne le server-id du patient actuellement diagnostiqué.
exports("GetDiagnosisTarget", function()
    return targetServerId
end)
