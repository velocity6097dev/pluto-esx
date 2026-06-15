-- ============================================================
--  server/armory.lua  –  Armurerie
-- ============================================================

local armoryLimits = {}  -- { [nodeId_itemName] = count }

--- Prendre un item de l'armurerie.
RegisterNetEvent("plt_departments:s4", function(data)
    local src    = source
    local player = Framework.GetPlayer(src)
    if not player then return end

    if not data or not data.name then return end

    -- Vérifier le département
    if not LocalPlayerJob or LocalPlayerJob.dept == "none" then
        Framework.Notify(src, T("must_be_in_dept_armory"), "error")
        return
    end

    -- Vérifier la limite si configurée
    local nodeId  = data.nodeId or "default"
    local limitKey = nodeId .. "_" .. data.name
    local limit   = tonumber(data.limit) or 0

    if limit > 0 then
        local current = armoryLimits[limitKey] or 0
        if current >= limit then
            Framework.Notify(src, T("armory_limit_reached"), "error")
            return
        end
        armoryLimits[limitKey] = current + 1
    end

    -- Donner l'item ou l'arme
    local isWeapon = data.name:upper():find("WEAPON_") ~= nil
        or data.name:lower():find("weapon_") ~= nil

    local success = false
    if isWeapon then
        -- Donner l'arme via l'inventaire
        success = Inventory.AddItem(src, data.name, 1, { ammo = 50 })
    else
        success = Inventory.AddItem(src, data.name, 1)
    end

    if success then
        Framework.Notify(src, T("took_item", { label = data.label or data.name }), "success")
    else
        Framework.Notify(src, T("could_not_give_item"), "error")
        -- Rembourser le compteur
        if limit > 0 then
            armoryLimits[limitKey] = math.max(0, (armoryLimits[limitKey] or 1) - 1)
        end
    end
end)
