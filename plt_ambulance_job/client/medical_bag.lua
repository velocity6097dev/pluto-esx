-- ============================================================
--  medical_bag.lua  –  Sac médical (porter, poser, inventaire)
-- ============================================================

-- ── État du sac ────────────────────────────────────────────
local isHoldingBag  = false          -- joueur porte actuellement le sac
local bagPropHandle = nil            -- handle de l'objet sac
local BAG_MODEL     = -1187210516    -- hash du modèle prop sac médical
local isEditingBag  = false          -- mode édition de position actif

-- ── Offsets par défaut (ajustables via /bagedit) ───────────
local bagOffset   = vector3(0.1,  0.0,  0.0)
local bagRotation = vector3(-90.0, 0.0, 0.0)

-- ============================================================
--  Fonctions internes
-- ============================================================

--- Pose le sac au sol devant le joueur et déclenche l'événement serveur.
function DropBag()
    local ped     = PlayerPedId()
    local coords  = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local forward = GetEntityForwardVector(ped)

    -- Position devant le joueur
    local dropPos = coords + forward * 0.5

    -- Ajuster au sol
    local found, gz = GetGroundZFor_3dCoord(dropPos.x, dropPos.y, dropPos.z, false)
    if not found then
        found, gz = GetGroundZFor_3dCoord(dropPos.x, dropPos.y, dropPos.z + 5.0, false)
    end
    if found then
        dropPos = vector3(dropPos.x, dropPos.y, gz)
    end

    DetachEntity(bagPropHandle, true, true)
    DeleteEntity(bagPropHandle)
    bagPropHandle = nil
    isHoldingBag  = false

    TriggerServerEvent("amb_server:dropMedicalBag", dropPos, heading)
end

-- ============================================================
--  Événements réseau
-- ============================================================

--- Fait porter le sac médical au joueur local.
RegisterNetEvent("amb_client:useMedicalBag", function()
    if isHoldingBag then
        Framework.Notify(_L("already_holding_bag"), "error")
        return
    end

    local ped = PlayerPedId()

    Framework.RequestModel(BAG_MODEL)

    local prop = CreateObject(BAG_MODEL, 0, 0, 0, true, true, true)
    bagPropHandle = prop

    AttachEntityToEntity(
        prop, ped, GetPedBoneIndex(ped, 57005),
        0.43, -0.065, -0.005,
        -90.0, -2.5, 78.0,
        true, true, false, true, 1, true
    )

    isHoldingBag = true
    Framework.Notify(_L("drop_bag_prompt"), "info")

    -- Écoute de la touche E pour poser le sac
    CreateThread(function()
        while isHoldingBag do
            Wait(0)
            if not isEditingBag then
                if IsControlJustPressed(0, 38) then  -- E
                    DropBag()
                end
            end
        end
    end)
end)

exports("plt_medical_bag", function(source, args)
    TriggerEvent("amb_client:useMedicalBag")
end)

-- ============================================================
--  Commande /bagedit – ajustement de la position du sac
-- ============================================================

RegisterCommand("bagedit", function()
    if not isHoldingBag then
        Framework.Notify(_L("must_hold_bag_edit"), "error")
        return
    end

    isEditingBag = true
    Framework.Notify(_L("bag_edit_mode"), "info")

    CreateThread(function()
        local ped = PlayerPedId()

        while isEditingBag do
            Wait(0)

            local step      = IsControlPressed(0, 21) and 0.05  or 0.005   -- Shift = grand pas
            local rotStep   = IsControlPressed(0, 21) and 5.0   or 0.5
            local changed   = false

            -- Offset : flèches directionnelles + Ctrl/Alt
            if IsControlPressed(0, 172) then bagOffset = bagOffset + vector3(step, 0, 0); changed = true end
            if IsControlPressed(0, 173) then bagOffset = bagOffset - vector3(step, 0, 0); changed = true end
            if IsControlPressed(0, 174) then bagOffset = bagOffset + vector3(0, step, 0); changed = true end
            if IsControlPressed(0, 175) then bagOffset = bagOffset - vector3(0, step, 0); changed = true end
            if IsControlPressed(0, 44)  then bagOffset = bagOffset + vector3(0, 0, step); changed = true end
            if IsControlPressed(0, 20)  then bagOffset = bagOffset - vector3(0, 0, step); changed = true end

            -- Rotation : numpad
            if IsControlPressed(0, 117) then bagRotation = bagRotation + vector3(rotStep, 0, 0); changed = true end
            if IsControlPressed(0, 118) then bagRotation = bagRotation - vector3(rotStep, 0, 0); changed = true end
            if IsControlPressed(0, 124) then bagRotation = bagRotation + vector3(0, rotStep, 0); changed = true end
            if IsControlPressed(0, 125) then bagRotation = bagRotation - vector3(0, rotStep, 0); changed = true end
            if IsControlPressed(0, 126) then bagRotation = bagRotation + vector3(0, 0, rotStep); changed = true end
            if IsControlPressed(0, 127) then bagRotation = bagRotation - vector3(0, 0, rotStep); changed = true end

            if changed then
                DetachEntity(bagPropHandle, true, true)
                AttachEntityToEntity(
                    bagPropHandle, ped, GetPedBoneIndex(ped, 57005),
                    bagOffset.x, bagOffset.y, bagOffset.z,
                    bagRotation.x, bagRotation.y, bagRotation.z,
                    true, true, false, true, 1, true
                )
            end

            -- Affichage HUD
            local info = string.format(
                "OFF: %.3f, %.3f, %.3f | ROT: %.1f, %.1f, %.1f",
                bagOffset.x, bagOffset.y, bagOffset.z,
                bagRotation.x, bagRotation.y, bagRotation.z
            )

            SetTextFont(0)
            SetTextProportional(1)
            SetTextScale(0.0, 0.35)
            SetTextColour(255, 255, 255, 255)
            SetTextDropshadow(0, 0, 0, 0, 255)
            SetTextEdge(1, 0, 0, 0, 255)
            SetTextDropShadow()
            SetTextOutline()
            SetTextEntry("STRING")
            AddTextComponentString(_L("bag_edit_instructions", { info = info }))
            DrawText(0.4, 0.8)

            -- Entrée = valider et afficher le code final
            if IsControlJustPressed(0, 18) then
                isEditingBag = false

                local code = string.format(
                    "AttachEntityToEntity(bagProp, ped, GetPedBoneIndex(ped, 57005), %.3f, %.3f, %.3f, %.1f, %.1f, %.1f, true, true, false, true, 1, true)",
                    bagOffset.x, bagOffset.y, bagOffset.z,
                    bagRotation.x, bagRotation.y, bagRotation.z
                )

                print("^2[BAG_EDIT] FINAL CODE:^7")
                print(code)

                TriggerEvent("chat:addMessage", {
                    color     = { 0, 255, 0 },
                    multiline = true,
                    args      = { "SYSTEM", _L("bag_position_saved") },
                })
            end
        end
    end)
end, false)

-- ============================================================
--  Événement : ouvrir l'UI de l'inventaire du sac
-- ============================================================

RegisterNetEvent("amb_client:openBagUI", function(data)
    print("^2[PLT_BAG] Opening UI. Received " .. #data.playerItems .. " player items.^7")

    SetNuiFocus(true, true)
    SendNUIMessage({
        action          = "amb_openBagUI",
        bagId           = data.bagId,
        netId           = data.netId,
        items           = data.items,
        weight          = data.weight,
        maxWeight       = data.maxWeight,
        maxSlots        = data.maxSlots,
        playerItems     = data.playerItems,
        playerWeight    = data.playerWeight,
        playerMaxWeight = data.playerMaxWeight,
        playerMaxSlots  = data.playerMaxSlots,
        imagePath       = Config.InventoryImages or "img/",
    })
end)

-- ── Callbacks NUI ──────────────────────────────────────────

RegisterNUICallback("amb_closeBag", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("amb_takeBagItem", function(data, cb)
    TriggerServerEvent("amb_server:takeBagItem", data)
    cb("ok")
end)

RegisterNUICallback("amb_storeInBag", function(data, cb)
    TriggerServerEvent("amb_server:storeInBag", data)
    cb("ok")
end)

-- ============================================================
--  Thread : cibles sur le prop sac médical
-- ============================================================

CreateThread(function()
    exports.ox_target:addModel(BAG_MODEL, {
        {
            name  = "open_medical_bag",
            icon  = "fas fa-briefcase-medical",
            label = _L("open_medical_bag"),
            onSelect = function(data)
                local netId = NetworkGetNetworkIdFromEntity(data.entity)
                if netId == 0 then
                    Framework.Notify(_L("bag_netid_missing"), "error")
                    return
                end
                TriggerServerEvent("amb_server:openBagInventory", netId)
            end,
        },
        {
            name  = "pickup_medical_bag",
            icon  = "fas fa-hand-holding",
            label = _L("pickup_medical_bag"),
            onSelect = function(data)
                local netId = NetworkGetNetworkIdFromEntity(data.entity)
                TriggerServerEvent("amb_server:pickupMedicalBag", netId)
            end,
        },
    })
end)
