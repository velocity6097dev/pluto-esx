-- ============================================================
--  server/diagnosis.lua  –  Synchronisation du diagnostic
-- ============================================================

-- Sync en temps réel : quand les blessures d'un patient changent,
-- notifier tous les médecins qui le diagnostiquent.
local function SyncInjuriesToDoctors(patientSrc)
    if not diagnosisSync then return end
    local injuries = GetPlayerInjuries(patientSrc)
    for doctor, patient in pairs(diagnosisSync) do
        if patient == patientSrc then
            TriggerClientEvent("amb_client:receiveDiagnosisData", doctor, injuries)
        end
    end
end

-- Exposer la fonction globalement pour les autres fichiers serveur
SyncInjuriesToDoctors = SyncInjuriesToDoctors
