-- ============================================================
--  server/megaphone.lua  –  Mégaphone côté serveur
-- ============================================================

--- Déclenché quand l'item mégaphone est utilisé.
Framework.RegisterUsableItem("megaphone", function(src)
    TriggerClientEvent("plt_departments:client:toggleMegaphone", src)
end)
