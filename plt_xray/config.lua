Config = {}

-- ============================================================
--  Framework
-- ============================================================

Config.Framework = "ESX"

-- ============================================================
--  Jobs ESX autorisés à utiliser le terminal X-Ray
-- ============================================================

Config.AuthorizedJobs = {
    "ambulance",
    "medic",
}

-- ============================================================
--  Terminal X-Ray (écran 3D NUI, aucun prop)
--  Utilisez /xrayedit en jeu pour repositionner l'écran
-- ============================================================

Config.Computer = {
    pos          = vector3(307.25, -595.14, 43.28),
    screenNormal = vector3(0.0, -1.0, 0.0),
    screenUp     = vector3(0.0, 0.0, 1.0),
    width        = 0.47,
    height       = 0.31,
}

-- ============================================================
--  Lit de scan — zone où le patient doit se trouver
-- ============================================================

Config.ScanBed = {
    pos    = vector3(305.25, -583.56, 30.63),
    radius = 2.0,
}

-- ============================================================
--  Mapping des os (doit correspondre à plt_ambulance_job)
-- ============================================================

Config.Bones = {
    { name = "head",      label = "Crâne / Tête",           bone = 31086 },
    { name = "chest",     label = "Thorax / Poitrine",       bone = 24818 },
    { name = "left_arm",  label = "Humérus / Radius gauche", bone = 18905 },
    { name = "right_arm", label = "Humérus / Radius droit",  bone = 57005 },
    { name = "left_leg",  label = "Fémur / Tibia gauche",    bone = 14201 },
    { name = "right_leg", label = "Fémur / Tibia droit",     bone = 52301 },
}

-- ============================================================
--  Durée de l'animation de scan (ms)
-- ============================================================

Config.ScanTime = 5000

-- ============================================================
--  Spawn automatique du terminal au démarrage de la ressource
--  Mettre false si vous le gérez via un autre script / export
-- ============================================================

Config.AutoSpawn = true

-- ============================================================
--  Commandes
-- ============================================================

Config.Commands = {
    interact = "xray_interact", -- Touche J : active/désactive la souris 3D
    ui       = "xray",          -- Ouvre l'interface plein écran
    place    = "xrayplace",     -- Place l'écran devant le joueur
    edit     = "xrayedit",      -- Déplace / tourne l'écran (admin)
    location = "xraylocation",  -- Définit la position du lit de scan (admin)
    test     = "xraytest",      -- Debug : force l'ouverture de l'UI
    debug    = "xraydebug",     -- Debug : affiche les coordonnées
}
