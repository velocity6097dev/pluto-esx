-- ============================================================
--  server/medical_bag.lua  –  Sac médical serveur
-- ============================================================

local medicalBags = {}   -- { [netId] = { items, weight, maxWeight, maxSlots, ownerId } }

local BAG_MAX_WEIGHT = 15000
local BAG_MAX_SLOTS  = 20

local function GetDefaultBagItems()
    return {
        { name = "plt_bandage",       label = "Bandage",        count = 5,  weight = 100 },
        { name = "plt_medkit",        label = "Medkit",         count = 3,  weight = 500 },
        { name = "plt_surgical_kit",  label = "Surgical Kit",   count = 2,  weight = 800 },
        { name = "plt_bp_monitor",    label = "BP Monitor",     count = 1,  weight = 600 },
        { name = "plt_surgical_scissors", label = "Scissors",   count = 2,  weight = 150 },
    }
end

local function GetBagWeight(items)
    local total = 0
    for _, item in ipairs(items) do
        total = total + ((item.weight or 0) * (item.count or 1))
    end
    return total
end

-- Poser le sac médical au sol
RegisterNetEvent("amb_server:dropMedicalBag", function(coords, heading)
    local src = source
    -- Retirer l'item du joueur
    Framework.RemoveItem(src, "medical_bag", 1)
    -- Notifier le client de créer le prop réseau
    TriggerClientEvent("amb_client:spawnMedicalBagProp", src, coords, heading)
end)

-- Ouvrir l'inventaire du sac
RegisterNetEvent("amb_server:openBagInventory", function(netId)
    local src = source
    local nid = tonumber(netId)
    if not nid then return end

    if not medicalBags[nid] then
        medicalBags[nid] = {
            items     = GetDefaultBagItems(),
            maxWeight = BAG_MAX_WEIGHT,
            maxSlots  = BAG_MAX_SLOTS,
            ownerId   = src,
        }
    end

    local bag = medicalBags[nid]
    local bagWeight = GetBagWeight(bag.items)

    -- Récupérer les items du joueur
    local playerItems = {}
    local playerWeight = 0
    local playerMaxWeight = 15000
    local playerMaxSlots  = 30

    TriggerClientEvent("amb_client:openBagUI", src, {
        bagId           = nid,
        netId           = nid,
        items           = bag.items,
        weight          = bagWeight,
        maxWeight       = bag.maxWeight,
        maxSlots        = bag.maxSlots,
        playerItems     = playerItems,
        playerWeight    = playerWeight,
        playerMaxWeight = playerMaxWeight,
        playerMaxSlots  = playerMaxSlots,
    })
end)

-- Prendre un item du sac
RegisterNetEvent("amb_server:takeBagItem", function(data)
    local src = source
    if not data or not data.bagId or not data.itemName then return end

    local nid = tonumber(data.bagId)
    local bag = medicalBags[nid]
    if not bag then return end

    local amount = tonumber(data.amount) or 1

    for i, item in ipairs(bag.items) do
        if item.name == data.itemName then
            if item.count >= amount then
                item.count = item.count - amount
                if item.count <= 0 then
                    table.remove(bag.items, i)
                end
                Framework.AddItem(src, data.itemName, amount)
                Framework.Notify(src, "Took " .. amount .. "x " .. (item.label or data.itemName), "success")
            else
                Framework.Notify(src, "Not enough in bag!", "error")
            end
            break
        end
    end
end)

-- Stocker un item dans le sac
RegisterNetEvent("amb_server:storeInBag", function(data)
    local src = source
    if not data or not data.bagId or not data.itemName then return end

    local nid = tonumber(data.bagId)
    local bag = medicalBags[nid]
    if not bag then return end

    local amount = tonumber(data.amount) or 1
    local count  = Framework.GetItemCount(src, data.itemName)

    if (count or 0) < amount then
        Framework.Notify(src, "Not enough items!", "error")
        return
    end

    Framework.RemoveItem(src, data.itemName, amount)

    -- Ajouter ou empiler dans le sac
    local found = false
    for _, item in ipairs(bag.items) do
        if item.name == data.itemName then
            item.count = item.count + amount
            found = true
            break
        end
    end

    if not found then
        table.insert(bag.items, {
            name   = data.itemName,
            label  = data.itemName,
            count  = amount,
            weight = 100,
        })
    end

    Framework.Notify(src, "Stored " .. amount .. "x " .. data.itemName, "success")
end)

-- Ramasser le sac
RegisterNetEvent("amb_server:pickupMedicalBag", function(netId)
    local src = source
    local nid = tonumber(netId)
    if not nid then return end

    Framework.AddItem(src, "medical_bag", 1)
    medicalBags[nid] = nil

    TriggerClientEvent("amb_client:deleteBagProp", src, nid)
    Framework.Notify(src, "Medical bag picked up.", "success")
end)

-- Item usable : enregistré dans onResourceStart pour garantir que Framework.Core est prêt
AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    if Framework.RegisterUsableItem then
        Framework.RegisterUsableItem("medical_bag", function(src)
            TriggerClientEvent("amb_client:useMedicalBag", src)
        end)
    end
end)
