-- ============================================================
--  medical.lua  –  Actions médicales (brancard, soins, réanimation)
-- ============================================================

-- ── État du brancard ───────────────────────────────────────
local isDraggingBed  = false   -- en train de tirer un brancard
local draggedBed     = nil     -- handle de l'objet brancard tiré
local attachedBed    = nil     -- brancard sur lequel le joueur est allongé

-- ── Offsets par défaut (brancard fernocot) ─────────────────
local DEFAULT_DRAG_OFFSET    = vector3(0.0,  1.3, -0.35)
local DEFAULT_DRAG_ROTATION  = vector3(0.0,  0.0,  0.0)
local DEFAULT_LIE_OFFSET     = vector3(0.0,  0.0,  1.2)

-- ── Divers ─────────────────────────────────────────────────
local bedHeading     = 0.0
local diagnosisTarget = nil   -- ped cible du diagnostic en cours

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Crée un objet brancard (fernocot) aux coordonnées données.
--- @param coords vector3
--- @param heading number
--- @return number|nil  Handle de l'objet créé
local function SpawnStretcher(coords, heading)
    local modelName = Config.FernocotModel or "fernocot"
    local modelHash = GetHashKey(modelName)

    if not IsModelValid(modelHash) then return nil end

    RequestModel(modelHash)
    local attempts = 0
    while not HasModelLoaded(modelHash) and attempts < 200 do
        Wait(10)
        attempts = attempts + 1
    end

    if not HasModelLoaded(modelHash) then return nil end

    -- Ajuster le Z au sol
    local groundZ = coords.z
    local found, gz = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 5.0, false)
    if found then groundZ = gz end

    local obj = CreateObject(modelHash, coords.x, coords.y, groundZ, true, true, true)
    if not DoesEntityExist(obj) then return nil end

    SetEntityHeading(obj, heading)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetModelAsNoLongerNeeded(modelHash)

    return obj
end

--- Libère le brancard tiré (détache et repose).
function ReleaseBed()
    if not isDraggingBed or not draggedBed then return end

    local ped = PlayerPedId()
    DetachEntity(draggedBed, true, true)
    ClearPedTasks(ped)
    FreezeEntityPosition(draggedBed, true)

    isDraggingBed = false
    draggedBed    = nil

    Framework.Notify(_L("bed_released"), "success")
end

-- ============================================================
--  Thread principal : cibles sur le brancard et les véhicules
-- ============================================================

CreateThread(function()
    local modelName = Config.FernocotModel or "fernocot"

    -- ── Options de cible sur le brancard ───────────────────
    local bedOptions = {}

    -- S'allonger sur le brancard
    bedOptions[1] = {
        name  = "ems_lie_bed",
        icon  = "fas fa-bed",
        label = _L("bed_lie"),
        onSelect = function(data)
            local ped      = PlayerPedId()
            local stretcher = data.entity

            if attachedBed then return end

            local offset  = Config.FernocotLieOffset  or { x = 0.0, y = 0.0, z = 1.2 }
            local heading = Config.FernocotLieHeading or 0.0
            local anim    = Config.FernocotLieAnim    or {
                dict = "amb@world_human_sunbathe@male@back@base",
                name = "base",
            }

            Framework.RequestAnimDict(anim.dict)

            AttachEntityToEntity(
                ped, stretcher, 0,
                offset.x, offset.y, offset.z,
                0.0, 0.0, 180.0 + heading,
                false, false, false, false, 0, true
            )

            TaskPlayAnim(ped, anim.dict, anim.name, 8.0, -8.0, -1, 1, 0, false, false, false)
            attachedBed = stretcher

            -- Boucle de maintien de l'animation
            CreateThread(function()
                while attachedBed and DoesEntityExist(attachedBed) do
                    Wait(500)
                    if attachedBed and DoesEntityExist(attachedBed) then
                        if not IsEntityPlayingAnim(ped, anim.dict, anim.name, 3) then
                            TaskPlayAnim(ped, anim.dict, anim.name, 8.0, -8.0, -1, 1, 0, false, false, false)
                        end
                    end
                end

                -- Brancard supprimé → détacher
                if attachedBed and not DoesEntityExist(attachedBed) then
                    DetachEntity(ped, true, true)
                    ClearPedTasks(ped)
                    attachedBed = nil
                end
            end)
        end,
    }

    -- Se lever du brancard
    bedOptions[2] = {
        name  = "ems_get_off_bed",
        icon  = "fas fa-person-walking",
        label = _L("bed_get_off"),
        onSelect = function(data)
            local ped      = PlayerPedId()
            local stretcher = data.entity
            if attachedBed ~= stretcher then return end

            DetachEntity(ped, true, true)
            ClearPedTasks(ped)
            attachedBed = nil
            Framework.Notify(_L("got_off_bed"), "success")
        end,
        canInteract = function(entity) return attachedBed == entity end,
    }

    -- Tirer le brancard
    bedOptions[3] = {
        name  = "ems_drag_bed",
        icon  = "fas fa-hand-holding",
        label = _L("bed_drag"),
        onSelect = function(data)
            if isDraggingBed then return end

            local ped      = PlayerPedId()
            local stretcher = data.entity

            local dragOffset = Config.FernocotDragOffset   or { x = 0.0, y = 1.3, z = -0.35 }
            local dragRot    = Config.FernocotDragRotation or { x = 0.0, y = 0.0, z = 180.0 }

            FreezeEntityPosition(stretcher, false)
            AttachEntityToEntity(
                stretcher, ped, GetPedBoneIndex(ped, 0),
                dragOffset.x, dragOffset.y, dragOffset.z,
                dragRot.x, dragRot.y, dragRot.z,
                true, true, false, true, 2, true
            )

            Framework.RequestAnimDict("anim@heists@box_carry@")
            TaskPlayAnim(ped, "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 50, 0, false, false, false)

            isDraggingBed = true
            draggedBed    = stretcher
            Framework.Notify(_L("release_bed_prompt"), "info")

            -- Boucle de maintien + touche E pour lâcher
            CreateThread(function()
                while isDraggingBed and DoesEntityExist(draggedBed) do
                    Wait(0)
                    DisableControlAction(0, 37, true)  -- entrer véhicule
                    DisableControlAction(0, 22, true)  -- sauter
                    DisableControlAction(0, 44, true)  -- couverture
                    DisableControlAction(0, 24, true)  -- attaque
                    DisableControlAction(0, 25, true)  -- viser

                    if not IsEntityPlayingAnim(ped, "anim@heists@box_carry@", "idle", 3) then
                        TaskPlayAnim(ped, "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 50, 0, false, false, false)
                    end

                    if IsPedDeadOrDying(ped) or IsPedRagdoll(ped) then
                        ReleaseBed()
                        break
                    end

                    if IsControlJustPressed(0, 38) then  -- E
                        ReleaseBed()
                        break
                    end
                end
            end)
        end,
        canInteract = function() return not isDraggingBed end,
    }

    -- Supprimer le brancard
    bedOptions[4] = {
        name  = "ems_delete_bed",
        icon  = "fas fa-trash",
        label = _L("bed_remove"),
        onSelect = function(data)
            SetEntityAsMissionEntity(data.entity, true, true)
            DeleteEntity(data.entity)
            Framework.Notify(_L("bed_removed"), "success")
        end,
        canInteract = function()
            return exports.plt_ambulance_job:IsEMS() and not isDraggingBed
        end,
    }

    -- ── Enregistrement des cibles sur le modèle brancard ───
    exports.ox_target:addModel(modelName, bedOptions)

    -- ── Cible globale joueur : diagnostiquer ───────────────
    local playerOptions = {
        {
            name  = "ems_diagnose",
            icon  = "fas fa-stethoscope",
            label = _L("diagnose_injuries"),
            onSelect = function(data)
                StartDiagnosis(data.entity)
            end,
            canInteract = function()
                return exports.plt_ambulance_job:IsEMS()
            end,
        }
    }

    exports.ox_target:addGlobalPlayer(playerOptions)

    -- ── Modèles de véhicules ambulance ─────────────────────
    local vehModels = Config.FernocotVehicleModels or { "ambulance", "firetruk", "ambulance2" }
    local vehHashes = {}
    for _, name in ipairs(vehModels) do
        vehHashes[GetHashKey(name)] = true
    end

    --- Vérifie si une entité est un véhicule ambulance valide.
    local function IsAmbulanceVehicle(entity)
        if type(entity) ~= "number" or entity <= 0 then return false end
        if not DoesEntityExist(entity) then return false end
        if GetEntityType(entity) ~= 2 then return false end

        local ok, model = pcall(GetEntityModel, entity)
        if not (ok and model and model ~= 0) then return false end

        return vehHashes[model] == true
    end

    -- ── Options de cible sur les véhicules ─────────────────
    local vehOptions = {}

    -- Sortir le brancard du véhicule
    vehOptions[1] = {
        name     = "ems_take_bed",
        icon     = "fas fa-bed",
        label    = _L("bed_take_out"),
        distance = 4.0,
        onSelect = function(data)
            local vehicle = data.entity
            if not DoesEntityExist(vehicle) then return end

            SetEntityAsMissionEntity(vehicle, true, true)
            SetVehicleHasBeenOwnedByPlayer(vehicle, true)

            local spawnCoords  = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -4.0, 0.0)
            local spawnHeading = GetEntityHeading(vehicle)

            CreateThread(function()
                Wait(150)
                local stretcher = SpawnStretcher(spawnCoords, spawnHeading)
                if not stretcher then
                    Framework.Notify(_L("bed_takeout_failed"), "error")
                    return
                end

                local ped        = PlayerPedId()
                local dragOffset = Config.FernocotDragOffset   or { x = 0.0, y = 1.3, z = -0.35 }
                local dragRot    = Config.FernocotDragRotation or { x = 0.0, y = 0.0, z = 180.0 }

                FreezeEntityPosition(stretcher, false)
                AttachEntityToEntity(
                    stretcher, ped, GetPedBoneIndex(ped, 0),
                    dragOffset.x, dragOffset.y, dragOffset.z,
                    dragRot.x, dragRot.y, dragRot.z,
                    true, true, false, true, 2, true
                )

                Framework.RequestAnimDict("anim@heists@box_carry@")
                TaskPlayAnim(ped, "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 50, 0, false, false, false)

                isDraggingBed = true
                draggedBed    = stretcher
                Framework.Notify(_L("release_bed_prompt"), "success")

                CreateThread(function()
                    while isDraggingBed and DoesEntityExist(draggedBed) do
                        Wait(0)
                        DisableControlAction(0, 37, true)
                        DisableControlAction(0, 22, true)
                        DisableControlAction(0, 44, true)
                        DisableControlAction(0, 24, true)
                        DisableControlAction(0, 25, true)

                        if not IsEntityPlayingAnim(ped, "anim@heists@box_carry@", "idle", 3) then
                            TaskPlayAnim(ped, "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 50, 0, false, false, false)
                        end

                        if IsPedDeadOrDying(ped) or IsPedRagdoll(ped) then
                            ReleaseBed()
                            break
                        end

                        if IsControlJustPressed(0, 38) then
                            ReleaseBed()
                            break
                        end
                    end
                end)
            end)
        end,
        canInteract = function(entity)
            return IsAmbulanceVehicle(entity) and exports.plt_ambulance_job:IsEMS() and not isDraggingBed
        end,
    }

    -- Remettre le brancard dans le véhicule
    vehOptions[2] = {
        name     = "ems_put_bed",
        icon     = "fas fa-box",
        label    = _L("bed_put_back_in"),
        distance = 4.0,
        onSelect = function(data)
            local vehicle  = data.entity
            local ped      = PlayerPedId()
            local coords   = GetEntityCoords(ped)
            local modelHash = GetHashKey(Config.FernocotModel or "fernocot")
            local stretcher = nil

            if isDraggingBed and draggedBed then
                stretcher     = draggedBed
                isDraggingBed = false
                draggedBed    = nil
                DetachEntity(stretcher, true, true)
            else
                stretcher = GetClosestObjectOfType(coords.x, coords.y, coords.z, 4.0, modelHash, false, false, false)
            end

            if stretcher and DoesEntityExist(stretcher) then
                SetEntityAsMissionEntity(stretcher, true, true)
                DeleteEntity(stretcher)
                ClearPedTasksImmediately(ped)
                Framework.Notify(_L("bed_put_back"), "success")

                CreateThread(function()
                    Wait(100)
                    ClearPedTasksImmediately(PlayerPedId())
                end)
            else
                Framework.Notify(_L("no_bed_nearby"), "error")
            end
        end,
        canInteract = function(entity)
            if not IsAmbulanceVehicle(entity) then return false end
            if not exports.plt_ambulance_job:IsEMS() then return false end

            if isDraggingBed then return true end

            local coords    = GetEntityCoords(PlayerPedId())
            local modelHash = GetHashKey(Config.FernocotModel or "fernocot")
            local nearby    = GetClosestObjectOfType(coords.x, coords.y, coords.z, 4.0, modelHash, false, false, false)
            return nearby ~= 0
        end,
    }

    -- ── Enregistrement des cibles sur les véhicules ────────
    exports.ox_target:addGlobalVehicle(vehOptions)
end)

-- ============================================================
--  Actions médicales (diagnostiquer, réanimer, soigner)
-- ============================================================

--- Diagnostique un patient (vérification des vitaux).
--- @param targetPed number
function DiagnosePlayer(targetPed)
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    Framework.Notify(_L("checking_vitals"), "info")
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)
    Wait(3000)
    ClearPedTasks(PlayerPedId())
    Framework.Notify(_L("patient_vitals_result"), "warning")
end

--- Réanime un patient (CPR avec barre de progression).
--- @param targetPed number
function RevivePlayerAction(targetPed)
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    isPerformingAction = true
    Framework.Notify(_L("performing_cpr"), "info")
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)

    local success = Framework.ProgressBar(_L("progress_revive_player"), 10000)
    ClearPedTasks(PlayerPedId())

    if success then
        TriggerServerEvent("amb_server:RevivePlayer", serverId)
        Framework.Notify(_L("player_revived"), "success")
    end

    isPerformingAction = false
end

--- Soigne une blessure à la jambe gauche (action générique).
--- @param targetPed number
function OpenTreatmentMenu(targetPed)
    local serverId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetPed))

    isPerformingAction = true
    TaskStartScenarioInPlace(PlayerPedId(), "CODE_HUMAN_MEDIC_TEND_TO_KNOT", 0, true)

    local success = Framework.ProgressBar(_L("progress_apply_treatment"), 5000)
    ClearPedTasks(PlayerPedId())

    if success then
        TriggerServerEvent("amb_server:HealPlayer", serverId, "left_leg", 1)
    end

    isPerformingAction = false
end
