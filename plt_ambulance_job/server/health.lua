-- ============================================================
--  server/health.lua  –  Gestion santé / blessures avancées
-- ============================================================

-- Déclenché quand un joueur prend des dégâts (hook natif)
AddEventHandler("gameEventTriggered", function(name, args)
    if name ~= "CEventNetworkEntityDamage" then return end

    local victim      = args[1]
    local attacker    = args[2]
    local isDead      = args[4]
    local weaponHash  = args[5]
    local boneIndex   = args[6]

    if not NetworkIsEntityAServer(victim) then return end

    local src = NetworkGetEntityOwner(victim)
    if not src or src == 0 then return end

    -- Ignorer si déjà à terre
    if playerDowned and playerDowned[src] then return end

    -- Déterminer la zone corporelle touchée
    local boneToZone = {
        [31086] = "head",    [39317] = "head",    [12844] = "head",
        [24816] = "chest",   [24817] = "chest",   [24818] = "chest",   [10706] = "chest",
        [64729] = "left_arm",[45509] = "left_arm",[61163] = "left_arm",[18905] = "left_arm",
        [40269] = "right_arm",[28252] = "right_arm",[57005] = "right_arm",[58271] = "right_arm",
        [63923] = "left_leg",[2108]  = "left_leg",[14201] = "left_leg",
        [52301] = "right_leg",[36864] = "right_leg",[20781] = "right_leg",[35502] = "right_leg",
    }

    local zone = boneToZone[boneIndex] or "chest"

    -- Vérifier si c'est une balle
    local bulletWeapons = {
        [0x1B06D571] = true, -- pistol
        [0x5EF9FEC4] = true, -- combatpistol
        [0x22D8FE39] = true, -- microsmg
        [0x2BE6766B] = true, -- smg
        [0x7846A318] = true, -- assaultrifle
        [0xBFEFFF6D] = true, -- carbinerifle
        [0x394F415C] = true, -- advancedrifle
        [0x1D073A89] = true, -- sniperrifle
        [0x05FC3C11] = true, -- heavysniper
        [0x9D61E50F] = true, -- pumpshotgun
        [0x3AABBBAA] = true, -- sawnoffshotgun
    }

    local isBullet = bulletWeapons[weaponHash] == true

    -- Mettre à jour les blessures
    if playerInjuries then
        local injuries = GetPlayerInjuries(src)
        if injuries[zone] then
            injuries[zone].level = math.min(10, (injuries[zone].level or 0) + 1)
            if isBullet then
                injuries[zone].bullet = true
            end
            -- Saignement si blessure grave
            if injuries[zone].level >= 3 then
                injuries.bleeding = math.min(5, (injuries.bleeding or 0) + 1)
            end
        end

        -- Notifier le client de la mise à jour
        TriggerClientEvent("amb_client:updateInjury", src, zone, injuries[zone])
    end

    -- Si mort → déclencher le système de mort
    if isDead and playerDowned and not playerDowned[src] then
        playerDowned[src] = true
        Framework.SetDeathStatus(src, true)

        local model = GetEntityModel(NetworkGetEntityFromNetworkId(NetworkGetNetworkIdFromEntity(victim)))
        local mode = "dead"

        TriggerClientEvent("amb_client:onPlayerDeath", src, mode)
        TriggerClientEvent("amb_client:setDowned", src, true, 1500)
    end
end)
