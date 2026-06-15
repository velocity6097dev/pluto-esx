-- ============================================================
--  client/poses.lua  –  Animations et poses
-- ============================================================

local activeProps    = {}   -- Props attachés au ped
local isAnimActive   = false
local currentAnimId  = nil
local keybinds       = {}   -- { [animId] = "1"-"9"|"0" }

-- ============================================================
--  Persistance des keybinds
-- ============================================================

local function LoadKeybinds()
    local raw = GetResourceKvpString("plt_poses_keybinds")
    if raw then
        keybinds = json.decode(raw) or {}
    else
        keybinds = {}
    end
end

local function SaveKeybinds()
    SetResourceKvp("plt_poses_keybinds", json.encode(keybinds))
end

-- ============================================================
--  Utilitaires internes
-- ============================================================

--- Supprime une entité si elle existe.
local function SafeDeleteEntity(entity)
    if entity and type(entity) == "number" and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

--- Arrête l'animation et supprime les props actifs.
local function StopCurrentAnimation()
    local ped = PlayerPedId()
    ClearPedTasks(ped)
    for _, prop in pairs(activeProps) do
        SafeDeleteEntity(prop)
    end
    activeProps   = {}
    isAnimActive  = false
    currentAnimId = nil
end

--- Joue une animation avec props optionnels.
--- @param animId string Clé dans Config.Animations ou Config.AnimPoses
local function PlayAnimation(animId)
    -- Chercher dans les deux tables
    local animData = (Config.Animations and Config.Animations[animId])
               or   (Config.AnimPoses   and Config.AnimPoses[animId])

    if not animData then return end

    -- Si la même animation est déjà active, l'arrêter
    if isAnimActive and currentAnimId == animId then
        StopCurrentAnimation()
        return
    end

    -- Arrêter l'animation précédente
    StopCurrentAnimation()

    local ped = PlayerPedId()

    -- Charger le dictionnaire d'animation
    RequestAnimDict(animData.dict)
    while not HasAnimDictLoaded(animData.dict) do Wait(0) end

    -- Attacher le prop principal
    if animData.prop then
        local propHash = GetHashKey(animData.prop)
        RequestModel(propHash)
        while not HasModelLoaded(propHash) do Wait(0) end

        local pos = GetEntityCoords(ped)
        local obj = CreateObject(propHash, pos.x, pos.y, pos.z, true, true, true)
        AttachEntityToEntity(
            obj, ped,
            GetPedBoneIndex(ped, animData.bone),
            animData.placement[1], animData.placement[2], animData.placement[3],
            animData.placement[4], animData.placement[5], animData.placement[6],
            true, true, false, true, 1, true
        )
        table.insert(activeProps, obj)
        SetModelAsNoLongerNeeded(propHash)
    end

    -- Attacher le second prop si présent
    if animData.secondProp then
        local propHash2 = GetHashKey(animData.secondProp)
        RequestModel(propHash2)
        while not HasModelLoaded(propHash2) do Wait(0) end

        local pos = GetEntityCoords(ped)
        local obj2 = CreateObject(propHash2, pos.x, pos.y, pos.z, true, true, true)
        AttachEntityToEntity(
            obj2, ped,
            GetPedBoneIndex(ped, animData.secondPropBone),
            animData.secondPropPlacement[1], animData.secondPropPlacement[2], animData.secondPropPlacement[3],
            animData.secondPropPlacement[4], animData.secondPropPlacement[5], animData.secondPropPlacement[6],
            true, true, false, true, 1, true
        )
        table.insert(activeProps, obj2)
        SetModelAsNoLongerNeeded(propHash2)
    end

    -- Jouer l'animation
    local flag = animData.flag or 49
    TaskPlayAnim(ped, animData.dict, animData.anim, 8.0, -8.0, -1, flag, 0, false, false, false)

    isAnimActive  = true
    currentAnimId = animId
end

-- ============================================================
--  Exports
-- ============================================================

exports("PlayPose",       PlayAnimation)
exports("StopAnimation",  StopCurrentAnimation)

-- ============================================================
--  Commande /animposes
-- ============================================================

RegisterCommand("animposes", function()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action     = "openPoses",
        animations = Config.AnimPoses,
        keybinds   = keybinds,
    })
end, false)

-- ============================================================
--  Callbacks NUI
-- ============================================================

RegisterNUICallback("closePoses", function(data, cb)
    SetNuiFocus(false, false)
    cb("ok")
end)

RegisterNUICallback("playPose", function(data, cb)
    PlayAnimation(data.id)
    cb("ok")
end)

RegisterNUICallback("stopPose", function(data, cb)
    StopCurrentAnimation()
    cb("ok")
end)

RegisterNUICallback("setKeybind", function(data, cb)
    local animId = data.id
    local key    = data.key

    -- Supprimer l'ancienne association pour cette touche
    for id, k in pairs(keybinds) do
        if k == key then
            keybinds[id] = nil
        end
    end

    -- Assigner la nouvelle
    if animId then
        keybinds[animId] = key
    end

    SaveKeybinds()
    cb("ok")
end)

-- ============================================================
--  Thread : keybinds numériques (1-9, 0)
-- ============================================================

-- Mapping touche → contrôle GTA
local KEY_CONTROLS = {
    ["1"] = 157, ["2"] = 158, ["3"] = 160,
    ["4"] = 164, ["5"] = 165, ["6"] = 159,
    ["7"] = 161, ["8"] = 162, ["9"] = 163,
    ["0"] = 37,
}

CreateThread(function()
    LoadKeybinds()

    while true do
        Wait(0)
        if not IsPauseMenuActive() then
            -- Vérifier les keybinds configurés
            for animId, key in pairs(keybinds) do
                local control = KEY_CONTROLS[key]
                if control and IsControlJustPressed(0, control) then
                    PlayAnimation(animId)
                end
            end

            -- X pour arrêter l'animation active
            if IsControlJustPressed(0, 73) and isAnimActive then
                StopCurrentAnimation()
            end
        end
    end
end)
