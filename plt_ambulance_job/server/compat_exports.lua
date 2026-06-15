-- ============================================================
--  server/compat_exports.lua  –  Exports de compatibilité serveur
-- ============================================================

-- Vérifier si un joueur est à terre
Framework.CreateCallback("amb_server:isPlayerDowned", function(src, cb, targetSrc)
    local tid = tonumber(targetSrc)
    cb(playerDowned and playerDowned[tid] == true or false)
end)

-- Exports publics serveur
exports("IsPlayerDowned", function(src)
    return playerDowned and playerDowned[tonumber(src)] == true or false
end)

exports("GetOnDutyEMSCount", function()
    return GetOnDutyEMSCount and GetOnDutyEMSCount() or 0
end)
