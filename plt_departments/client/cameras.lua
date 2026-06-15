-- ============================================================
--  client/cameras.lua  –  Caméras de surveillance
-- ============================================================

local isCameraActive = false
local scriptCam      = nil
local currentCamera  = nil  -- Données de la caméra active

-- ============================================================
--  Fermeture de la caméra
-- ============================================================

local function ExitCamera()
    if not isCameraActive then return end
    isCameraActive = false

    -- Désactiver le rendu de la caméra scriptée
    RenderScriptCams(false, false, 0, true, true)

    if scriptCam then
        DestroyCam(scriptCam, false)
        scriptCam = nil
    end

    -- Restaurer le focus
    ClearFocus()
    SetFocusEntity(PlayerPedId())

    -- Restaurer le HUD
    DisplayHud(true)
    DisplayRadar(true)

    -- Masquer l'overlay NUI
    SendNUIMessage({ action = "hideCameraOverlay" })

    Framework.Notify("Exited surveillance feed.", "primary")
    currentCamera = nil
end

-- ============================================================
--  Ouverture d'une caméra
-- ============================================================

RegisterNetEvent("plt_departments:client:ViewCamera", function(cameraData)
    -- Fermer la caméra précédente si active
    if isCameraActive then ExitCamera() end

    currentCamera  = cameraData
    isCameraActive = true

    local coords  = cameraData.coords
    local heading = cameraData.heading or 0.0
    local label   = cameraData.label or "Unknown Camera"

    -- Masquer le HUD
    DisplayHud(false)
    DisplayRadar(false)

    -- Afficher l'overlay NUI
    SendNUIMessage({ action = "showCameraOverlay", label = label })

    -- Déplacer le focus vers la position de la caméra
    SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)

    -- Créer la caméra scriptée
    scriptCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(scriptCam, coords.x, coords.y, coords.z + 1.5)
    SetCamRot(scriptCam, -20.0, 0.0, heading, 2)
    SetCamFov(scriptCam, 60.0)
    RenderScriptCams(true, false, 0, true, true)

    -- Thread de contrôle de la caméra
    CreateThread(function()
        while isCameraActive do
            local rot = GetCamRot(scriptCam, 2)

            -- Rotation avec la souris
            local mouseX = GetDisabledControlNormal(0, 1) * -5.0
            local mouseY = GetDisabledControlNormal(0, 2) * -5.0

            if mouseX ~= 0.0 or mouseY ~= 0.0 then
                local newPitch = math.max(-70.0, math.min(20.0, rot.x + mouseY))
                local newYaw   = rot.z + mouseX
                SetCamRot(scriptCam, newPitch, 0.0, newYaw, 2)
            end

            -- Zoom (molette)
            local fov = GetCamFov(scriptCam)
            if IsControlPressed(0, 15) or IsDisabledControlPressed(0, 15) then
                SetCamFov(scriptCam, math.max(10.0, fov - 1.0))
            elseif IsControlPressed(0, 16) or IsDisabledControlPressed(0, 16) then
                SetCamFov(scriptCam, math.min(100.0, fov + 1.0))
            end

            -- Quitter (ESC ou Backspace)
            if IsControlJustPressed(0, 177) or IsControlJustPressed(0, 202) then
                ExitCamera()
                break
            end

            Wait(0)
        end
    end)

    -- Thread d'effet visuel (scanlines)
    CreateThread(function()
        while isCameraActive do
            SetTimecycleModifier("scanline_cam_cheap")
            SetTimecycleModifierStrength(1.5)
            SendNUIMessage({ action = "updateCameraTime" })
            Wait(1000)
        end
        ClearTimecycleModifier()
    end)
end)

-- ============================================================
--  Callback NUI
-- ============================================================

RegisterNUICallback("viewCamera", function(data, cb)
    TriggerEvent("plt_departments:client:ViewCamera", data)
    cb("ok")
end)
