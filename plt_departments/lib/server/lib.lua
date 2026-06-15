-- ============================================================
--  lib/server/lib.lua  –  Bibliothèque serveur PLT Departments
-- ============================================================

PLTLibServer = PLTLibServer or {}

-- ============================================================
--  Système de challenge/authentification
-- ============================================================

local playerAuth = {}  -- { [src] = { verified, nonce } }

local Events = {
    challengeClient = "plt_departments:c:k",
    challengeReply  = "plt_departments:s:k",
    keepAlive       = "plt_departments:s:p",
    verified        = "plt_departments:c:verified",
}

--- Génère un nonce aléatoire.
local function GenerateNonce()
    return math.random(100000, 999999) .. "_" .. math.random(100000, 999999)
end

--- Envoie un challenge au client.
local function ChallengePlayer(src)
    local nonce = GenerateNonce()
    playerAuth[src] = { verified = false, nonce = nonce }
    TriggerClientEvent(Events.challengeClient, src, nonce)
end

--- Vérifie la réponse au challenge.
RegisterNetEvent(Events.challengeReply, function(nonce)
    local src = source
    if playerAuth[src] and playerAuth[src].nonce == nonce then
        playerAuth[src].verified = true
        TriggerClientEvent(Events.verified, src)
    end
end)

--- Vérifie si un joueur est authentifié.
function PLTLibServer.IsVerified(src)
    return playerAuth[src] and playerAuth[src].verified
end

-- ============================================================
--  Gestion des joueurs
-- ============================================================

AddEventHandler("playerConnecting", function(name, setKickReason, deferrals)
    local src = source
    -- Initialiser l'auth
    playerAuth[src] = { verified = false, nonce = nil }
end)

AddEventHandler("playerDropped", function(reason)
    local src = source
    playerAuth[src] = nil
end)

-- Envoyer le challenge quand le joueur est chargé
AddEventHandler("playerSpawned", function()
    local src = source
    Wait(1000)
    ChallengePlayer(src)
end)

-- ============================================================
--  Localisation côté serveur
-- ============================================================

--- Traduit une clé avec variables optionnelles.
--- @param key string
--- @param vars table?
--- @return string
function T(key, vars)
    local locale = Config.Locale or "en"
    local translations = Config.Translations and Config.Translations[locale]
        or (Config.Translations and Config.Translations["en"])
        or {}

    local str = translations[key] or key
    if vars and type(vars) == "table" then
        for k, v in pairs(vars) do
            str = str:gsub("{" .. k .. "}", tostring(v))
        end
    end
    return str
end

-- ============================================================
--  Usable items – enregistrement automatique
-- ============================================================

AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    -- Éthylotest
    Framework.RegisterUsableItem("breathalyzer", function(src)
        TriggerClientEvent("plt_departments:client:useBreathalyzer", src)
    end)

    -- Traceur GPS
    Framework.RegisterUsableItem("gps_tracker", function(src)
        TriggerClientEvent("plt_departments:client:useGPSTracker", src)
    end)

    -- Mégaphone
    Framework.RegisterUsableItem("megaphone", function(src)
        TriggerClientEvent("plt_departments:client:toggleMegaphone", src)
    end)
end)
