-- ============================================================
--  client/megaphone.lua  –  Mégaphone
-- ============================================================

local isMegaphoneActive = false
local megaphoneProp     = nil
local MEGAPHONE_MODEL   = -1585551192
local ANIM_DICT         = "amb@world_human_mobile_film_shocking@male@base"
local ANIM_NAME         = "base"

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Charge un dictionnaire d'animation.
local function LoadAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        RequestAnimDict(dict)
        Wait(10)
    end
end

--- Charge un modèle.
local function LoadModel(model)
    while not HasModelLoaded(model) do
        RequestModel(model)
        Wait(10)
    end
end

--- Supprime une entité si elle existe.
local function SafeDeleteEntity(entity)
    if entity and type(entity) == "number" and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

-- ============================================================
--  Activation / désactivation du mégaphone
-- ============================================================

--- Désactive le mégaphone.
local function DeactivateMegaphone()
    isMegaphoneActive = false
    local ped = PlayerPedId()
    ClearPedTasks(ped)

    if megaphoneProp then
        DetachEntity(megaphoneProp, true, false)
        SafeDeleteEntity(megaphoneProp)
        megaphoneProp = nil
    end

    -- Réinitialiser la portée vocale (pma-voice)
    if GetResourceState("pma-voice") == "started" then
        pcall(function()
            exports["pma-voice"]:clearProximityOverride()
        end)
    end

    Framework.Notify("Megaphone put away.", "primary")
end

--- Active le mégaphone.
local function ActivateMegaphone()
    isMegaphoneActive = true
    local ped = PlayerPedId()

    -- Charger les ressources
    LoadAnimDict(ANIM_DICT)
    LoadModel(MEGAPHONE_MODEL)

    -- Créer et attacher le prop
    local pos = GetEntityCoords(ped)
    megaphoneProp = CreateObject(MEGAPHONE_MODEL, pos.x, pos.y, pos.z, true, true, true)
    AttachEntityToEntity(
        megaphoneProp, ped,
        GetPedBoneIndex(ped, 57005),
        0.11, 0.03, 0.0,
        -100.0, 0.0, -10.0,
        true, true, false, true, 1, true
    )

    -- Jouer l'animation
    TaskPlayAnim(ped, ANIM_DICT, ANIM_NAME, 8.0, -8.0, -1, 49, 0, false, false, false)

    -- Augmenter la portée vocale (pma-voice)
    if GetResourceState("pma-voice") == "started" then
        pcall(function()
            exports["pma-voice"]:overrideProximityRange(50.0, true)
        end)
    end

    Framework.Notify("Using Megaphone (50m range). Press again to stop.", "success")

    -- Thread de maintien de l'animation
    CreateThread(function()
        while isMegaphoneActive do
            -- Relancer l'animation si elle s'est arrêtée
            if not IsEntityPlayingAnim(ped, ANIM_DICT, ANIM_NAME, 3) then
                TaskPlayAnim(ped, ANIM_DICT, ANIM_NAME, 8.0, -8.0, -1, 49, 0, false, false, false)
            end

            -- Arrêter si le ped est mort, en ragdoll ou menotté
            if IsPedRagdoll(ped) or IsEntityDead(ped) or LocalPlayer.state.isCuffed then
                DeactivateMegaphone()
                break
            end

            Wait(500)
        end
    end)
end

-- ============================================================
--  Événements réseau
-- ============================================================

RegisterNetEvent("plt_departments:client:toggleMegaphone", function()
    if isMegaphoneActive then
        DeactivateMegaphone()
    else
        ActivateMegaphone()
    end
end)

-- ============================================================
--  Nettoyage à l'arrêt de la ressource
-- ============================================================

AddEventHandler("onResourceStop", function(resourceName)
    if GetCurrentResourceName() == resourceName and isMegaphoneActive then
        DeactivateMegaphone()
    end
end)
