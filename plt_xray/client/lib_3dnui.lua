-- ============================================================
--  plt_xray | client/lib_3dnui.lua
--  Bibliothèque de rendu 3D NUI (panels DUI dans le monde)
-- ============================================================

CR3D = {}

-- ============================================================
--  Configuration
-- ============================================================

CR3D.CONFIG = {
    renderDistance = 50.0,  -- Distance max de rendu des panels (mètres)
    activeWait     = 0,     -- Wait() quand des panels sont proches
    idleWait       = 100,   -- Wait() quand aucun panel n'est proche
}

-- ============================================================
--  Stockage
-- ============================================================

CR3D.PANELS      = {}  -- { [id] = panelData }
CR3D.ATTACHMENTS = {}  -- { [id] = attachmentData }
CR3D.NEXT_ID     = 1

-- ============================================================
--  Mathématiques vectorielles
-- ============================================================

function CR3D.vecAdd(a, b)
    return vector3(a.x + b.x, a.y + b.y, a.z + b.z)
end

function CR3D.vecSub(a, b)
    return vector3(a.x - b.x, a.y - b.y, a.z - b.z)
end

function CR3D.vecMul(a, s)
    return vector3(a.x * s, a.y * s, a.z * s)
end

function CR3D.vecDot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

function CR3D.vecCross(a, b)
    return vector3(
        a.y * b.z - a.z * b.y,
        a.z * b.x - a.x * b.z,
        a.x * b.y - a.y * b.x
    )
end

function CR3D.vecLen(a)
    return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
end

function CR3D.vecDistSq(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

function CR3D.vecNorm(a)
    local len = CR3D.vecLen(a)
    if len < 1e-4 then return vector3(0.0, 0.0, 0.0) end
    return vector3(a.x / len, a.y / len, a.z / len)
end

-- ============================================================
--  Calcul de la base orthonormée d'un panel
--
--  Paramètres :
--    pos     : vector3  — position centrale du panel
--    normal  : vector3  — vecteur normal (face avant)
--    width   : number   — largeur en mètres
--    height  : number   — hauteur en mètres
--    zOffset : number?  — décalage le long de la normale
--    _unused1, _unused2 : réservés
--    mode    : string?  — "screen" pour un offset plus grand
--    up      : vector3? — vecteur haut souhaité
--
--  Retourne une table { center, normal, right, up, halfW, halfH }
-- ============================================================

function CR3D.makePanelBasis(pos, normal, width, height, zOffset, _unused1, _unused2, mode, up)
    local n = CR3D.vecNorm(normal)

    -- Offset le long de la normale
    local offset = zOffset or (mode == "screen" and 0.004 or 0.002)
    local center = CR3D.vecAdd(pos, CR3D.vecMul(n, offset))

    -- Vecteur haut de référence
    local upRef = (up and CR3D.vecNorm(up)) or vector3(0.0, 0.0, 1.0)

    -- Vecteur droite = cross(normal, upRef)
    local right = CR3D.vecCross(n, upRef)

    -- Si normal et upRef sont colinéaires, on utilise (0,1,0) comme fallback
    if CR3D.vecLen(right) < 0.001 then
        upRef = vector3(0.0, 1.0, 0.0)
        right = CR3D.vecCross(n, upRef)
    end

    right = CR3D.vecNorm(right)

    -- Recalcul du vecteur haut réel = cross(right, normal)
    local upReal = CR3D.vecNorm(CR3D.vecCross(right, n))

    -- Correction de sens si le haut demandé est opposé
    if up then
        if CR3D.vecDot(upReal, CR3D.vecNorm(up)) < 0.0 then
            upReal = CR3D.vecMul(upReal, -1.0)
            right  = CR3D.vecMul(right,  -1.0)
        end
    end

    return {
        center = center,
        normal = n,
        right  = right,
        up     = upReal,
        halfW  = width  * 0.5,
        halfH  = height * 0.5,
    }
end

-- ============================================================
--  Création / destruction du DUI interne d'un panel
-- ============================================================

local function InitDUI(panel)
    if panel.dui then return end

    panel.dui = CreateDui(panel.url, panel.resW or 1024, panel.resH or 1024)

    local handle    = GetDuiHandle(panel.dui)
    panel.txdName   = string.format("xray_txd_%s", panel.id)
    panel.texName   = string.format("xray_tex_%s", panel.id)

    local txd = CreateRuntimeTxd(panel.txdName)
    CreateRuntimeTextureFromDuiHandle(txd, panel.texName, handle)
end

local function DestroyDUI(panel)
    if panel and panel.dui then
        DestroyDui(panel.dui)
        panel.dui = nil
    end
end

-- ============================================================
--  API publique — gestion des panels
-- ============================================================

--- Crée un panel 3D NUI.
--- @param opts table
---   opts.url    string   URL NUI (nui://...)
---   opts.pos    vector3  Position dans le monde
---   opts.normal vector3  Normale de la face avant
---   opts.up     vector3? Vecteur haut (optionnel)
---   opts.width  number   Largeur en mètres
---   opts.height number   Hauteur en mètres
---   opts.resW   number?  Résolution horizontale DUI (défaut 1024)
---   opts.resH   number?  Résolution verticale DUI (défaut 1024)
---   opts.alpha  number?  Opacité 0-255 (défaut 255)
---   opts.enabled bool?   Actif dès la création (défaut true)
---   opts.id     any?     ID personnalisé (auto si absent)
--- @return any id du panel créé
function CR3D.CreatePanel(opts)
    local id = opts.id or CR3D.NEXT_ID
    CR3D.NEXT_ID = CR3D.NEXT_ID + 1

    local panel = {
        id      = id,
        url     = opts.url,
        resW    = opts.resW    or 1024,
        resH    = opts.resH    or 1024,
        pos     = opts.pos     or vector3(0, 0, 0),
        normal  = opts.normal  or vector3(0, 0, 1),
        up      = opts.up,
        width   = opts.width   or 1.0,
        height  = opts.height  or 1.0,
        alpha   = opts.alpha   or 255,
        enabled = opts.enabled ~= false,
        zOffset            = opts.zOffset,
        depthCompensation  = opts.depthCompensation,
    }

    InitDUI(panel)

    CR3D.PANELS[tostring(id)] = panel
    return id
end

--- Détruit un panel et libère ses ressources.
--- @param id any
function CR3D.DestroyPanel(id)
    local key   = tostring(id)
    local panel = CR3D.PANELS[key]
    if panel then
        DestroyDUI(panel)
        CR3D.PANELS[key]      = nil
        CR3D.ATTACHMENTS[key] = nil
    end
end

--- Envoie un message JSON au DUI d'un panel.
--- @param id  any
--- @param msg table
function CR3D.SendMessage(id, msg)
    local panel = CR3D.PANELS[tostring(id)]
    if panel and panel.dui then
        SendDuiMessage(panel.dui, json.encode(msg))
    end
end

--- Envoie un mouvement de souris normalisé (u, v ∈ [0,1]).
--- @param id any
--- @param u  number
--- @param v  number
function CR3D.SendMouseMove(id, u, v)
    local panel = CR3D.PANELS[tostring(id)]
    if panel and panel.dui then
        local x = math.floor(u * (panel.resW or 1024))
        local y = math.floor(v * (panel.resH or 1024))
        SendDuiMouseMove(panel.dui, x, y)
    end
end

--- Envoie un clic souris vers le bas.
--- @param id     any
--- @param button string? "left" | "right" | "middle" (défaut "left")
function CR3D.SendMouseDown(id, button)
    local panel = CR3D.PANELS[tostring(id)]
    if panel and panel.dui then
        SendDuiMouseDown(panel.dui, button or "left")
    end
end

--- Envoie un relâchement de clic souris.
--- @param id     any
--- @param button string? "left" | "right" | "middle" (défaut "left")
function CR3D.SendMouseUp(id, button)
    local panel = CR3D.PANELS[tostring(id)]
    if panel and panel.dui then
        SendDuiMouseUp(panel.dui, button or "left")
    end
end

-- ============================================================
--  Boucle de rendu principale
--  Dessine chaque panel actif via DrawSpritePoly (2 triangles)
-- ============================================================

CreateThread(function()
    while true do
        local ped      = PlayerPedId()
        local playerPos = GetEntityCoords(ped)
        local renderDistSq = CR3D.CONFIG.renderDistance ^ 2
        local hasActive = false

        for key, panel in pairs(CR3D.PANELS) do
            if panel.enabled and panel.dui then

                -- Mise à jour de la position si le panel est attaché à une entité
                local attach = CR3D.ATTACHMENTS[key]
                if attach then
                    if DoesEntityExist(attach.entity) then
                        local rx, ry, rz, rw = GetEntityMatrix(attach.entity)

                        -- Calcul de la position selon l'os ou l'offset local
                        if attach.boneIndex and attach.boneIndex ~= -1 then
                            local bonePos = GetWorldPositionOfEntityBone(attach.entity, attach.boneIndex)
                            panel.pos = bonePos
                                + rx * attach.offset.x
                                + ry * attach.offset.y
                                + rz * attach.offset.z
                        else
                            panel.pos = rw
                                + rx * attach.offset.x
                                + ry * attach.offset.y
                                + rz * attach.offset.z
                        end

                        -- Rotation de la normale et du vecteur haut si demandé
                        if attach.rotateNormal then
                            panel.normal = rx * attach.localNormal.x
                                         + ry * attach.localNormal.y
                                         + rz * attach.localNormal.z

                            if attach.localUp then
                                panel.up = rx * attach.localUp.x
                                         + ry * attach.localUp.y
                                         + rz * attach.localUp.z
                            end
                        end
                    else
                        -- Entité disparue → détruire le panel
                        CR3D.DestroyPanel(key)
                        goto continue
                    end
                end

                -- Rendu uniquement dans la distance configurée
                if CR3D.vecDistSq(playerPos, panel.pos) < renderDistSq then
                    hasActive = true

                    local basis = CR3D.makePanelBasis(
                        panel.pos,
                        panel.normal,
                        panel.width,
                        panel.height,
                        panel.zOffset,
                        false, false,
                        panel.depthCompensation,
                        panel.up
                    )

                    -- Calcul des 4 coins du quad
                    local c  = basis.center
                    local r  = basis.right
                    local u  = basis.up
                    local hw = basis.halfW
                    local hh = basis.halfH

                    -- TL = center - right*hw + up*hh
                    -- TR = center + right*hw + up*hh
                    -- BL = center - right*hw - up*hh
                    -- BR = center + right*hw - up*hh
                    local TR = CR3D.vecAdd(c, CR3D.vecAdd(CR3D.vecMul(r,  hw), CR3D.vecMul(u,  hh)))
                    local TL = CR3D.vecAdd(c, CR3D.vecAdd(CR3D.vecMul(r, -hw), CR3D.vecMul(u,  hh)))
                    local BL = CR3D.vecAdd(c, CR3D.vecAdd(CR3D.vecMul(r, -hw), CR3D.vecMul(u, -hh)))
                    local BR = CR3D.vecAdd(c, CR3D.vecAdd(CR3D.vecMul(r,  hw), CR3D.vecMul(u, -hh)))

                    local a   = panel.alpha
                    local txd = panel.txdName
                    local tex = panel.texName

                    -- Triangle 1 : TR, TL, BL  (UV : 1,0 / 0,0 / 0,1)
                    DrawSpritePoly(
                        TR.x, TR.y, TR.z,
                        TL.x, TL.y, TL.z,
                        BL.x, BL.y, BL.z,
                        255, 255, 255, a,
                        txd, tex,
                        1.0, 0.0,
                        0.0, 0.0,
                        0.0, 1.0,
                        1.0, 1.0
                    )

                    -- Triangle 2 : TR, BL, BR  (UV : 1,0 / 0,1 / 1,1)
                    DrawSpritePoly(
                        TR.x, TR.y, TR.z,
                        BL.x, BL.y, BL.z,
                        BR.x, BR.y, BR.z,
                        255, 255, 255, a,
                        txd, tex,
                        1.0, 0.0,
                        0.0, 1.0,
                        1.0, 1.0,
                        1.0, 1.0
                    )
                end
            end

            ::continue::
        end

        Wait(hasActive and CR3D.CONFIG.activeWait or CR3D.CONFIG.idleWait)
    end
end)
