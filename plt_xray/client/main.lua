local L0_1, L1_1, L2_1, L3_1, L4_1, L5_1, L6_1, L7_1, L8_1, L9_1, L10_1, L11_1, L12_1, L13_1, L14_1, L15_1, L16_1, L17_1, L18_1, L19_1, L20_1, L21_1, L22_1, L23_1, L24_1, L25_1, L26_1, L27_1, L28_1, L29_1, L30_1, L31_1
L0_1 = print
L1_1 = "^2[plt_xray] Client en cours de chargement...^7"
L0_1(L1_1)
L0_1 = nil
L1_1 = false
L2_1 = CreateThread
function L3_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2
  L0_2 = 0
  while true do
    L1_2 = L1_1
    if not (not L1_2 and L0_2 < 10) then
      break
    end
    L0_2 = L0_2 + 1
    L1_2 = GetResourceState
    L2_2 = "qb-core"
    L1_2 = L1_2(L2_2)
    if "started" == L1_2 then
      L1_2 = exports
      L1_2 = L1_2["qb-core"]
      L2_2 = L1_2
      L1_2 = L1_2.GetCoreObject
      L1_2 = L1_2(L2_2)
      L0_1 = L1_2
      L1_2 = true
      L1_1 = L1_2
      L1_2 = print
      L2_2 = "^2[plt_xray] QBCore détecté et chargé.^7"
      L1_2(L2_2)
    else
      L1_2 = GetResourceState
      L2_2 = "qbx-core"
      L1_2 = L1_2(L2_2)
      if "started" == L1_2 then
        L1_2 = {}
        L2_2 = {}
        function L3_2()
          local L0_3, L1_3
          L0_3 = exports
          L0_3 = L0_3.qbx_core
          L1_3 = L0_3
          L0_3 = L0_3.GetPlayerData
          return L0_3(L1_3)
        end
        L2_2.GetPlayerData = L3_2
        function L3_2(A0_3, A1_3)
          local L2_3, L3_3, L4_3, L5_3
          L2_3 = exports
          L2_3 = L2_3.qbx_core
          L3_3 = L2_3
          L2_3 = L2_3.Notify
          L4_3 = A0_3
          L5_3 = A1_3
          L2_3(L3_3, L4_3, L5_3)
        end
        L2_2.Notify = L3_2
        L1_2.Functions = L2_2
        L0_1 = L1_2
        L1_2 = true
        L1_1 = L1_2
        L1_2 = print
        L2_2 = "^2[plt_xray] QBox-core détecté et chargé.^7"
        L1_2(L2_2)
      else
        L1_2 = Wait
        L2_2 = 1000
        L1_2(L2_2)
        L1_2 = print
        L2_2 = "^3[plt_xray] En attente du Core (Tentative "
        L3_2 = L0_2
        L4_2 = "/10)...^7"
        L2_2 = L2_2 .. L3_2 .. L4_2
        L1_2(L2_2)
      end
    end
  end
  L1_2 = L1_1
  if not L1_2 then
    L1_2 = print
    L2_2 = "^1[plt_xray] AVERTISSEMENT : Aucun QBCore/QBox-core trouvé après 10 secondes. Le script continuera en mode autonome.^7"
    L1_2(L2_2)
    L1_2 = true
    L1_1 = L1_2
  end
end
L2_1(L3_1)
L2_1 = nil
L3_1 = false
L4_1 = false
L5_1 = 0.5
L6_1 = 0.5
L7_1 = 0.04
L8_1 = nil
L9_1 = false
L10_1 = nil
L11_1 = false
L12_1 = vector3
L13_1 = 0
L14_1 = 0
L15_1 = 0
L12_1 = L12_1(L13_1, L14_1, L15_1)
L13_1 = 0.0
L14_1 = 0.0
function L15_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2, L5_2, L6_2, L7_2
  L2_2 = L0_1
  if L2_2 then
    L2_2 = L0_1.Functions
    if L2_2 then
      L2_2 = L0_1.Functions
      L2_2 = L2_2.Notify
      if L2_2 then
        L2_2 = L0_1.Functions
        L2_2 = L2_2.Notify
        L3_2 = A0_2
        L4_2 = A1_2 or L4_2
        if not A1_2 then
          L4_2 = "primary"
        end
        L2_2(L3_2, L4_2)
    end
  end
  else
    L2_2 = TriggerEvent
    L3_2 = "chat:addMessage"
    L4_2 = {}
    L5_2 = {}
    L6_2 = "X-RAY"
    L7_2 = A0_2
    L5_2[1] = L6_2
    L5_2[2] = L7_2
    L4_2.args = L5_2
    L2_2(L3_2, L4_2)
  end
end
function L16_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2, L12_2, L13_2, L14_2
  if A0_2 then
    L2_2 = DoesEntityExist
    L3_2 = A0_2
    L2_2 = L2_2(L3_2)
    if L2_2 then
      goto lbl_15
    end
  end
  L2_2 = {}
  L2_2.pulse = 0
  L2_2.bp = "0/0"
  L2_2.o2 = 0
  L2_2.stress = 0
  do return L2_2 end
  ::lbl_15::
  L2_2 = GetEntityHealth
  L3_2 = A0_2
  L2_2 = L2_2(L3_2)
  if not A1_2 then
    L3_2 = 195
    if L2_2 > L3_2 then
      L3_2 = {}
      L3_2.pulse = 0
      L3_2.bp = "0/0"
      L3_2.o2 = 0
      L3_2.stress = 0
      return L3_2
    end
  end
  L3_2 = L2_2 - 100
  L4_2 = GetEntityMaxHealth
  L5_2 = A0_2
  L4_2 = L4_2(L5_2)
  L4_2 = L4_2 - 100
  L5_2 = math
  L5_2 = L5_2.floor
  L6_2 = L4_2 - L3_2
  L6_2 = L6_2 * 0.4
  L5_2 = L5_2(L6_2)
  L5_2 = 60 + L5_2
  if L3_2 < 10 then
    L5_2 = 0
  end
  L6_2 = math
  L6_2 = L6_2.random
  L7_2 = 0
  L8_2 = 20
  L6_2 = L6_2(L7_2, L8_2)
  L6_2 = 110 + L6_2
  L7_2 = math
  L7_2 = L7_2.random
  L8_2 = 0
  L9_2 = 15
  L7_2 = L7_2(L8_2, L9_2)
  L7_2 = 70 + L7_2
  if L3_2 < 50 then
    L8_2 = 50
    L8_2 = L8_2 - L3_2
    L6_2 = L6_2 - L8_2
    L8_2 = 50
    L8_2 = L8_2 - L3_2
    L8_2 = L8_2 * 0.5
    L7_2 = L7_2 - L8_2
  end
  L8_2 = math
  L8_2 = L8_2.random
  L9_2 = 0
  L10_2 = 4
  L8_2 = L8_2(L9_2, L10_2)
  L8_2 = 95 + L8_2
  if L3_2 < 40 then
    L9_2 = math
    L9_2 = L9_2.random
    L10_2 = 0
    L11_2 = 10
    L9_2 = L9_2(L10_2, L11_2)
    L8_2 = 80 + L9_2
  end
  L9_2 = math
  L9_2 = L9_2.random
  L10_2 = 10
  L11_2 = 30
  L9_2 = L9_2(L10_2, L11_2)
  L10_2 = {}
  L10_2.pulse = L5_2
  L11_2 = string
  L11_2 = L11_2.format
  L12_2 = "%d/%d"
  L13_2 = L6_2
  L14_2 = L7_2
  L11_2 = L11_2(L12_2, L13_2, L14_2)
  L10_2.bp = L11_2
  L10_2.o2 = L8_2
  L10_2.stress = L9_2
  return L10_2
end
function L17_1(A0_2)
  local L1_2, L2_2, L3_2, L4_2, L5_2
  L1_2 = math
  L1_2 = L1_2.rad
  L2_2 = A0_2
  L1_2 = L1_2(L2_2)
  L2_2 = vector3
  L3_2 = math
  L3_2 = L3_2.sin
  L4_2 = L1_2
  L3_2 = L3_2(L4_2)
  L3_2 = -L3_2
  L4_2 = math
  L4_2 = L4_2.cos
  L5_2 = L1_2
  L4_2 = L4_2(L5_2)
  L5_2 = 0.0
  return L2_2(L3_2, L4_2, L5_2)
end
function L18_1(A0_2)
  local L1_2, L2_2, L3_2, L4_2, L5_2
  L1_2 = math
  L1_2 = L1_2.sqrt
  L2_2 = A0_2.x
  L3_2 = A0_2.x
  L2_2 = L2_2 * L3_2
  L3_2 = A0_2.y
  L4_2 = A0_2.y
  L3_2 = L3_2 * L4_2
  L2_2 = L2_2 + L3_2
  L3_2 = A0_2.z
  L4_2 = A0_2.z
  L3_2 = L3_2 * L4_2
  L2_2 = L2_2 + L3_2
  L1_2 = L1_2(L2_2)
  L2_2 = 1.0E-4
  if L1_2 <= L2_2 then
    L2_2 = vector3
    L3_2 = 0.0
    L4_2 = 0.0
    L5_2 = 0.0
    return L2_2(L3_2, L4_2, L5_2)
  end
  L2_2 = vector3
  L3_2 = A0_2.x
  L3_2 = L3_2 / L1_2
  L4_2 = A0_2.y
  L4_2 = L4_2 / L1_2
  L5_2 = A0_2.z
  L5_2 = L5_2 / L1_2
  return L2_2(L3_2, L4_2, L5_2)
end
function L19_1(A0_2, A1_2, A2_2)
  local L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2
  L3_2 = math
  L3_2 = L3_2.rad
  L4_2 = A2_2
  L3_2 = L3_2(L4_2)
  L4_2 = math
  L4_2 = L4_2.cos
  L5_2 = L3_2
  L4_2 = L4_2(L5_2)
  L5_2 = math
  L5_2 = L5_2.sin
  L6_2 = L3_2
  L5_2 = L5_2(L6_2)
  L6_2 = vector3
  L7_2 = A1_2.y
  L8_2 = A0_2.z
  L7_2 = L7_2 * L8_2
  L8_2 = A1_2.z
  L9_2 = A0_2.y
  L8_2 = L8_2 * L9_2
  L7_2 = L7_2 - L8_2
  L8_2 = A1_2.z
  L9_2 = A0_2.x
  L8_2 = L8_2 * L9_2
  L9_2 = A1_2.x
  L10_2 = A0_2.z
  L9_2 = L9_2 * L10_2
  L8_2 = L8_2 - L9_2
  L9_2 = A1_2.x
  L10_2 = A0_2.y
  L9_2 = L9_2 * L10_2
  L10_2 = A1_2.y
  L11_2 = A0_2.x
  L10_2 = L10_2 * L11_2
  L9_2 = L9_2 - L10_2
  L6_2 = L6_2(L7_2, L8_2, L9_2)
  L7_2 = A1_2.x
  L8_2 = A0_2.x
  L7_2 = L7_2 * L8_2
  L8_2 = A1_2.y
  L9_2 = A0_2.y
  L8_2 = L8_2 * L9_2
  L7_2 = L7_2 + L8_2
  L8_2 = A1_2.z
  L9_2 = A0_2.z
  L8_2 = L8_2 * L9_2
  L7_2 = L7_2 + L8_2
  L8_2 = A0_2 * L4_2
  L9_2 = L6_2 * L5_2
  L8_2 = L8_2 + L9_2
  L9_2 = A1_2 * L7_2
  L10_2 = 1
  L10_2 = L10_2 - L4_2
  L9_2 = L9_2 * L10_2
  L8_2 = L8_2 + L9_2
  return L8_2
end
function L20_1()
  local L0_2, L1_2
  L0_2 = L2_1
  if L0_2 then
    L0_2 = CR3D
    L0_2 = L0_2.DestroyPanel
    L1_2 = L2_1
    L0_2(L1_2)
    L0_2 = nil
    L2_1 = L0_2
  end
  L0_2 = L10_1
  if L0_2 then
    L0_2 = CR3D
    L0_2 = L0_2.DestroyPanel
    L1_2 = L10_1
    L0_2(L1_2)
    L0_2 = nil
    L10_1 = L0_2
  end
end
L21_1 = false
function L22_1()
  local L0_2, L1_2
  L0_2 = L21_1
  if L0_2 then
    return
  end
  L0_2 = true
  L21_1 = L0_2
  L0_2 = CreateThread
  function L1_2()
    local L0_3, L1_3, L2_3, L3_3, L4_3, L5_3, L6_3, L7_3, L8_3, L9_3
    L0_3 = print
    L1_3 = "^3[plt_xray] Attempting to create X-Ray Terminal...^7"
    L0_3(L1_3)
    L0_3 = Config
    if L0_3 then
      L0_3 = Config
      L0_3 = L0_3.Computer
      if L0_3 then
        L0_3 = Config
        L0_3 = L0_3.Computer
        L0_3 = L0_3.pos
        if L0_3 then
          L0_3 = Config
          L0_3 = L0_3.Computer
          L0_3 = L0_3.pos
          L0_3 = L0_3.x
          if 0 ~= L0_3 then
            goto lbl_42
          end
        end
      end
    end
    L0_3 = print
    L1_3 = "^1[plt_xray] Create X-Ray Cancelled: Invalid Coords (Pos: "
    L2_3 = tostring
    L3_3 = Config
    if L3_3 then
      L3_3 = Config
      L3_3 = L3_3.Computer
      if L3_3 then
        L3_3 = Config
        L3_3 = L3_3.Computer
        L3_3 = L3_3.pos
      end
    end
    L2_3 = L2_3(L3_3)
    L3_3 = ")^7"
    L1_3 = L1_3 .. L2_3 .. L3_3
    L0_3(L1_3)
    L0_3 = false
    L21_1 = L0_3
    do return end
    ::lbl_42::
    L0_3 = L20_1
    L0_3()
    L0_3 = Config
    L0_3 = L0_3.Computer
    L1_3 = print
    L2_3 = "^3[plt_xray] Creating 3D NUI at: "
    L3_3 = tostring
    L4_3 = L0_3.pos
    L3_3 = L3_3(L4_3)
    L4_3 = " Heading: "
    L5_3 = tostring
    L6_3 = L0_3.heading
    if not L6_3 then
      L6_3 = 0.0
    end
    L5_3 = L5_3(L6_3)
    L6_3 = "^7"
    L2_3 = L2_3 .. L3_3 .. L4_3 .. L5_3 .. L6_3
    L1_3(L2_3)
    L1_3 = "nui://plt_xray/ui/index.html?dui=true"
    L2_3 = L0_3.screenNormal
    if not L2_3 then
      L2_3 = L17_1
      L3_3 = L0_3.heading
      if not L3_3 then
        L3_3 = 0.0
      end
      L2_3 = L2_3(L3_3)
    end
    L3_3 = L0_3.pos
    L4_3 = L2_3 * 0.02
    L3_3 = L3_3 + L4_3
    L4_3 = vector3
    L5_3 = 0.0
    L6_3 = 0.0
    L7_3 = 0.25
    L4_3 = L4_3(L5_3, L6_3, L7_3)
    L3_3 = L3_3 + L4_3
    L4_3 = CR3D
    L4_3 = L4_3.CreatePanel
    L5_3 = {}
    L5_3.url = L1_3
    L5_3.resW = 900
    L5_3.resH = 530
    L5_3.pos = L3_3
    L5_3.normal = L2_3
    L6_3 = L0_3.screenUp
    if not L6_3 then
      L6_3 = vector3
      L7_3 = 0.0
      L8_3 = 0.0
      L9_3 = 1.0
      L6_3 = L6_3(L7_3, L8_3, L9_3)
    end
    L5_3.up = L6_3
    L6_3 = L0_3.width
    if not L6_3 then
      L6_3 = 0.47
    end
    L5_3.width = L6_3
    L6_3 = L0_3.height
    if not L6_3 then
      L6_3 = 0.31
    end
    L5_3.height = L6_3
    L5_3.alpha = 255
    L5_3.enabled = true
    L4_3 = L4_3(L5_3)
    L2_1 = L4_3
    L4_3 = L2_1
    if L4_3 then
      L4_3 = print
      L5_3 = "^2[plt_xray] 3D NUI Screen Created Successfully (PanelID: "
      L6_3 = tostring
      L7_3 = L2_1
      L6_3 = L6_3(L7_3)
      L7_3 = ")^7"
      L5_3 = L5_3 .. L6_3 .. L7_3
      L4_3(L5_3)
    else
      L4_3 = print
      L5_3 = "^1[plt_xray] ERROR: Failed to create 3D NUI Panel!^7"
      L4_3(L5_3)
    end
    L4_3 = false
    L21_1 = L4_3
  end
  L0_2(L1_2)
end
L23_1 = CreateThread
function L24_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2, L12_2, L13_2, L14_2, L15_2, L16_2, L17_2
  while true do
    L0_2 = 1000
    L1_2 = GetEntityCoords
    L2_2 = PlayerPedId
    L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2, L12_2, L13_2, L14_2, L15_2, L16_2, L17_2 = L2_2()
    L1_2 = L1_2(L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2, L12_2, L13_2, L14_2, L15_2, L16_2, L17_2)
    L2_2 = Config
    L2_2 = L2_2.Computer
    if L2_2 then
      L2_2 = Config
      L2_2 = L2_2.Computer
      L2_2 = L2_2.pos
      if L2_2 then
        L2_2 = Config
        L2_2 = L2_2.Computer
        L2_2 = L2_2.pos
        L2_2 = L2_2.x
        if 0 ~= L2_2 then
          L2_2 = Config
          L2_2 = L2_2.Computer
          L2_2 = L2_2.pos
          L2_2 = L1_2 - L2_2
          L2_2 = #L2_2
          if L2_2 < 10.0 then
            L0_2 = 0
            L3_2 = Config
            L3_2 = L3_2.ScanBed
            L3_2 = L3_2.pos
            L4_2 = L2_1
            if L4_2 and L3_2 then
              L4_2 = L3_2.x
              if 0 ~= L4_2 then
                L4_2 = GetActivePlayers
                L4_2 = L4_2()
                L5_2 = false
                L6_2 = ipairs
                L7_2 = L4_2
                L6_2, L7_2, L8_2, L9_2 = L6_2(L7_2)
                for L10_2, L11_2 in L6_2, L7_2, L8_2, L9_2 do
                  L12_2 = GetPlayerPed
                  L13_2 = L11_2
                  L12_2 = L12_2(L13_2)
                  L13_2 = GetEntityCoords
                  L14_2 = L12_2
                  L13_2 = L13_2(L14_2)
                  L14_2 = L13_2 - L3_2
                  L14_2 = #L14_2
                  L15_2 = Config
                  L15_2 = L15_2.ScanBed
                  L15_2 = L15_2.radius
                  if L14_2 < L15_2 then
                    L14_2 = GetPlayerServerId
                    L15_2 = L11_2
                    L14_2 = L14_2(L15_2)
                    L15_2 = L8_1
                    if L14_2 ~= L15_2 then
                      L8_1 = L14_2
                      L15_2 = TriggerServerEvent
                      L16_2 = "plt_xray:server:requestPatientData"
                      L17_2 = L14_2
                      L15_2(L16_2, L17_2)
                    end
                    L5_2 = true
                    break
                  end
                end
                if not L5_2 then
                  L6_2 = L8_1
                  if L6_2 then
                    L6_2 = nil
                    L8_1 = L6_2
                    L6_2 = CR3D
                    L6_2 = L6_2.SendMessage
                    L7_2 = L2_1
                    L8_2 = {}
                    L8_2.type = "setPatient"
                    L8_2.patient = nil
                    L6_2(L7_2, L8_2)
                    L6_2 = SendNUIMessage
                    L7_2 = {}
                    L7_2.type = "setPatient"
                    L7_2.patient = nil
                    L6_2(L7_2)
                  end
                end
              end
            end
          end
        end
      end
    end
    L2_2 = Wait
    L3_2 = L0_2
    L2_2(L3_2)
  end
end
L23_1(L24_1)
L23_1 = RegisterNetEvent
L24_1 = "plt_xray:client:receivePatientData"
function L25_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2, L5_2, L6_2
  L2_2 = L8_1
  if A0_2 == L2_2 then
    L2_2 = type
    L3_2 = A1_2
    L2_2 = L2_2(L3_2)
    L2_2 = A1_2 or L2_2
    if "string" ~= L2_2 or "" == A1_2 or not A1_2 then
      L2_2 = "Patient Inconnu"
    end
    L3_2 = {}
    L3_2.id = A0_2
    L3_2.name = L2_2
    L4_2 = L2_1
    if L4_2 then
      L4_2 = CR3D
      L4_2 = L4_2.SendMessage
      L5_2 = L2_1
      L6_2 = {}
      L6_2.type = "setPatient"
      L6_2.patient = L3_2
      L4_2(L5_2, L6_2)
    end
    L4_2 = SendNUIMessage
    L5_2 = {}
    L5_2.type = "setPatient"
    L5_2.patient = L3_2
    L4_2(L5_2)
  end
end
L23_1(L24_1, L25_1)
L23_1 = RegisterNetEvent
L24_1 = "plt_xray:client:showPlacementPreview"
function L25_1(A0_2, A1_2, A2_2)
  local L3_2, L4_2
  L3_2 = L11_1
  if not L3_2 then
    L3_2 = print
    L4_2 = "^3[plt_xray] Received FIRST Preview Update^7"
    L3_2(L4_2)
  end
  L3_2 = true
  L11_1 = L3_2
  L12_1 = A0_2
  L13_1 = A1_2
  L3_2 = tonumber
  L4_2 = A2_2
  L3_2 = L3_2(L4_2)
  if not L3_2 then
    L3_2 = 0.0
  end
  L14_1 = L3_2
end
L23_1(L24_1, L25_1)
L23_1 = RegisterNetEvent
L24_1 = "plt_xray:client:hidePlacementPreview"
function L25_1()
  local L0_2, L1_2
  L0_2 = print
  L1_2 = "^3[plt_xray] Hiding Placement Preview^7"
  L0_2(L1_2)
  L0_2 = false
  L11_1 = L0_2
  L0_2 = L10_1
  if L0_2 then
    L0_2 = CR3D
    L0_2 = L0_2.DestroyPanel
    L1_2 = L10_1
    L0_2(L1_2)
    L0_2 = nil
    L10_1 = L0_2
  end
end
L23_1(L24_1, L25_1)
L23_1 = CreateThread
function L24_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2, L12_2, L13_2
  while true do
    L0_2 = 500
    L1_2 = L11_1
    if L1_2 then
      L0_2 = 0
      L1_2 = L12_1
      L2_2 = L13_1
      L3_2 = math
      L3_2 = L3_2.rad
      L4_2 = L2_2
      L3_2 = L3_2(L4_2)
      L4_2 = vector3
      L5_2 = math
      L5_2 = L5_2.sin
      L6_2 = L3_2
      L5_2 = L5_2(L6_2)
      L5_2 = -L5_2
      L6_2 = math
      L6_2 = L6_2.cos
      L7_2 = L3_2
      L6_2 = L6_2(L7_2)
      L7_2 = 0.0
      L4_2 = L4_2(L5_2, L6_2, L7_2)
      L5_2 = L18_1
      L6_2 = L4_2
      L5_2 = L5_2(L6_2)
      L6_2 = vector3
      L7_2 = 0.0
      L8_2 = 0.0
      L9_2 = 1.0
      L6_2 = L6_2(L7_2, L8_2, L9_2)
      L7_2 = math
      L7_2 = L7_2.abs
      L8_2 = L14_1
      L7_2 = L7_2(L8_2)
      L8_2 = 0.001
      if L7_2 > L8_2 then
        L7_2 = L18_1
        L8_2 = vector3
        L9_2 = L5_2.y
        L10_2 = L6_2.z
        L9_2 = L9_2 * L10_2
        L10_2 = L5_2.z
        L11_2 = L6_2.y
        L10_2 = L10_2 * L11_2
        L9_2 = L9_2 - L10_2
        L10_2 = L5_2.z
        L11_2 = L6_2.x
        L10_2 = L10_2 * L11_2
        L11_2 = L5_2.x
        L12_2 = L6_2.z
        L11_2 = L11_2 * L12_2
        L10_2 = L10_2 - L11_2
        L11_2 = L5_2.x
        L12_2 = L6_2.y
        L11_2 = L11_2 * L12_2
        L12_2 = L5_2.y
        L13_2 = L6_2.x
        L12_2 = L12_2 * L13_2
        L11_2 = L11_2 - L12_2
        L8_2, L9_2, L10_2, L11_2, L12_2, L13_2 = L8_2(L9_2, L10_2, L11_2)
        L7_2 = L7_2(L8_2, L9_2, L10_2, L11_2, L12_2, L13_2)
        L8_2 = L18_1
        L9_2 = L19_1
        L10_2 = L5_2
        L11_2 = L7_2
        L12_2 = L14_1
        L9_2, L10_2, L11_2, L12_2, L13_2 = L9_2(L10_2, L11_2, L12_2)
        L8_2 = L8_2(L9_2, L10_2, L11_2, L12_2, L13_2)
        L5_2 = L8_2
        L8_2 = L18_1
        L9_2 = L19_1
        L10_2 = L6_2
        L11_2 = L7_2
        L12_2 = L14_1
        L9_2, L10_2, L11_2, L12_2, L13_2 = L9_2(L10_2, L11_2, L12_2)
        L8_2 = L8_2(L9_2, L10_2, L11_2, L12_2, L13_2)
        L6_2 = L8_2
      end
      L7_2 = L5_2 * 0.01
      L7_2 = L1_2 + L7_2
      L8_2 = vector3
      L9_2 = 0.0
      L10_2 = 0.0
      L11_2 = 0.25
      L8_2 = L8_2(L9_2, L10_2, L11_2)
      L7_2 = L7_2 + L8_2
      L8_2 = L10_1
      if not L8_2 then
        L8_2 = "nui://plt_xray/ui/index.html?dui=true"
        L9_2 = CR3D
        L9_2 = L9_2.CreatePanel
        L10_2 = {}
        L10_2.url = L8_2
        L10_2.resW = 900
        L10_2.resH = 530
        L10_2.pos = L7_2
        L10_2.normal = L5_2
        L10_2.up = L6_2
        L10_2.width = 0.47
        L10_2.height = 0.31
        L10_2.alpha = 255
        L10_2.enabled = true
        L9_2 = L9_2(L10_2)
        L10_1 = L9_2
      else
        L8_2 = CR3D
        L8_2 = L8_2.PANELS
        L9_2 = tostring
        L10_2 = L10_1
        L9_2 = L9_2(L10_2)
        L8_2 = L8_2[L9_2]
        if L8_2 then
          L8_2.pos = L7_2
          L8_2.normal = L5_2
          L8_2.up = L6_2
        end
      end
    end
    L1_2 = Wait
    L2_2 = L0_2
    L1_2(L2_2)
  end
end
L23_1(L24_1)
L23_1 = RegisterNetEvent
L24_1 = "amb_client:receiveDiagnosisData"
function L25_1(A0_2)
  local L1_2, L2_2
  L1_2 = L9_1
  if L1_2 then
    L1_2 = print
    L2_2 = "^3[plt_xray] Data received! Initializing 5-second scan sequence...^7"
    L1_2(L2_2)
    L1_2 = CreateThread
    function L2_2()
      local L0_3, L1_3, L2_3, L3_3, L4_3, L5_3, L6_3, L7_3, L8_3, L9_3, L10_3
      L0_3 = Wait
      L1_3 = 5000
      L0_3(L1_3)
      L0_3 = L9_1
      if not L0_3 then
        return
      end
      L0_3 = false
      L9_1 = L0_3
      L0_3 = print
      L1_3 = "^2[plt_xray] Scan sequence complete. Sending results to UI.^7"
      L0_3(L1_3)
      L0_3 = {}
      L1_3 = pairs
      L2_3 = A0_2
      L1_3, L2_3, L3_3, L4_3 = L1_3(L2_3)
      for L5_3, L6_3 in L1_3, L2_3, L3_3, L4_3 do
        L7_3 = type
        L8_3 = L6_3
        L7_3 = L7_3(L8_3)
        if "table" == L7_3 then
          L7_3 = L6_3.isFractured
          if L7_3 then
            L7_3 = table
            L7_3 = L7_3.insert
            L8_3 = L0_3
            L9_3 = {}
            L9_3.part = L5_3
            L9_3.type = "fracture"
            L7_3(L8_3, L9_3)
            L7_3 = print
            L8_3 = "^1[plt_xray] -> DETECTED BROKEN BONE: "
            L9_3 = tostring
            L10_3 = L5_3
            L9_3 = L9_3(L10_3)
            L10_3 = "^7"
            L8_3 = L8_3 .. L9_3 .. L10_3
            L7_3(L8_3)
          end
          L7_3 = L6_3.bullet
          if L7_3 then
            L7_3 = table
            L7_3 = L7_3.insert
            L8_3 = L0_3
            L9_3 = {}
            L9_3.part = L5_3
            L9_3.type = "bullet"
            L7_3(L8_3, L9_3)
            L7_3 = print
            L8_3 = "^1[plt_xray] -> DETECTED FOREIGN OBJECT: "
            L9_3 = tostring
            L10_3 = L5_3
            L9_3 = L9_3(L10_3)
            L10_3 = "^7"
            L8_3 = L8_3 .. L9_3 .. L10_3
            L7_3(L8_3)
          end
        end
      end
      L1_3 = L2_1
      if L1_3 then
        L1_3 = CR3D
        L1_3 = L1_3.SendMessage
        L2_3 = L2_1
        L3_3 = {}
        L3_3.type = "scanResults"
        L3_3.injuries = L0_3
        L1_3(L2_3, L3_3)
      end
      L1_3 = SendNUIMessage
      L2_3 = {}
      L2_3.type = "scanResults"
      L2_3.injuries = L0_3
      L1_3(L2_3)
      L1_3 = L8_1
      if L1_3 then
        L1_3 = #L0_3
        if L1_3 > 0 then
          L1_3 = TriggerServerEvent
          L2_3 = "plt_xray:server:saveScanToDMR"
          L3_3 = L8_1
          L4_3 = L0_3
          L1_3(L2_3, L3_3, L4_3)
        end
      end
    end
    L1_2(L2_2)
  end
end
L23_1(L24_1, L25_1)
L23_1 = RegisterNUICallback
L24_1 = "closeUI"
function L25_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2
  L2_2 = false
  L4_1 = L2_2
  L2_2 = SetNuiFocus
  L3_2 = false
  L4_2 = false
  L2_2(L3_2, L4_2)
  L2_2 = SendNUIMessage
  L3_2 = {}
  L3_2.type = "show"
  L3_2.state = false
  L2_2(L3_2)
  L2_2 = L2_1
  if L2_2 then
    L2_2 = CR3D
    L2_2 = L2_2.SendMessage
    L3_2 = L2_1
    L4_2 = {}
    L4_2.type = "dui_cursor"
    L4_2.show = false
    L2_2(L3_2, L4_2)
  end
  L2_2 = A1_2
  L3_2 = "ok"
  L2_2(L3_2)
end
L23_1(L24_1, L25_1)
L23_1 = RegisterNUICallback
L24_1 = "syncInteraction"
function L25_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2, L5_2
  L2_2 = A0_2.type
  if "startScan" == L2_2 then
    L2_2 = L8_1
    if L2_2 then
      L2_2 = true
      L9_1 = L2_2
      L2_2 = print
      L3_2 = "^3[plt_xray] Starting X-Ray Scan for SID: "
      L4_2 = L8_1
      L5_2 = "^7"
      L3_2 = L3_2 .. L4_2 .. L5_2
      L2_2(L3_2)
      L2_2 = TriggerServerEvent
      L3_2 = "amb_server:requestInjuries"
      L4_2 = L8_1
      L2_2(L3_2, L4_2)
      L2_2 = SetTimeout
      L3_2 = 10000
      function L4_2()
        local L0_3, L1_3, L2_3, L3_3
        L0_3 = L9_1
        if L0_3 then
          L0_3 = false
          L9_1 = L0_3
          L0_3 = L2_1
          if L0_3 then
            L0_3 = CR3D
            L0_3 = L0_3.SendMessage
            L1_3 = L2_1
            L2_3 = {}
            L2_3.type = "scanResults"
            L3_3 = {}
            L2_3.injuries = L3_3
            L0_3(L1_3, L2_3)
          end
          L0_3 = SendNUIMessage
          L1_3 = {}
          L1_3.type = "scanResults"
          L2_3 = {}
          L1_3.injuries = L2_3
          L0_3(L1_3)
          L0_3 = print
          L1_3 = "^1[plt_xray] Délai dépassé : Aucune donnée reçue du patient.^7"
          L0_3(L1_3)
        end
      end
      L2_2(L3_2, L4_2)
    else
      L2_2 = false
      L9_1 = L2_2
      L2_2 = L2_1
      if L2_2 then
        L2_2 = CR3D
        L2_2 = L2_2.SendMessage
        L3_2 = L2_1
        L4_2 = {}
        L4_2.type = "scanResults"
        L5_2 = {}
        L4_2.injuries = L5_2
        L2_2(L3_2, L4_2)
      end
      L2_2 = SendNUIMessage
      L3_2 = {}
      L3_2.type = "scanResults"
      L4_2 = {}
      L3_2.injuries = L4_2
      L2_2(L3_2)
      L2_2 = print
      L3_2 = "^1[plt_xray] Erreur de scan : Aucun patient détecté sur le lit.^7"
      L2_2(L3_2)
    end
  end
  L2_2 = A1_2
  L3_2 = "ok"
  L2_2(L3_2)
end
L23_1(L24_1, L25_1)
L23_1 = RegisterCommand
L24_1 = Config
L24_1 = L24_1.Commands
L24_1 = L24_1.interact
function L25_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2
  L0_2 = GetEntityCoords
  L1_2 = PlayerPedId
  L1_2, L2_2, L3_2, L4_2 = L1_2()
  L0_2 = L0_2(L1_2, L2_2, L3_2, L4_2)
  L1_2 = Config
  L1_2 = L1_2.Computer
  L1_2 = L1_2.pos
  L1_2 = L0_2 - L1_2
  L1_2 = #L1_2
  if L1_2 > 3.0 then
    L2_2 = L15_1
    L3_2 = "Trop loin du terminal X-Ray"
    L4_2 = "error"
    L2_2(L3_2, L4_2)
    return
  end
  L2_2 = L4_1
  L2_2 = not L2_2
  L4_1 = L2_2
  L2_2 = L4_1
  if L2_2 then
    L2_2 = 0.5
    L3_2 = 0.5
    L6_1 = L3_2
    L5_1 = L2_2
  else
    L2_2 = L2_1
    if L2_2 then
      L2_2 = CR3D
      L2_2 = L2_2.SendMessage
      L3_2 = L2_1
      L4_2 = {}
      L4_2.type = "dui_cursor"
      L4_2.show = false
      L2_2(L3_2, L4_2)
    end
  end
end
L26_1 = false
L23_1(L24_1, L25_1, L26_1)
L23_1 = RegisterKeyMapping
L24_1 = Config
L24_1 = L24_1.Commands
L24_1 = L24_1.interact
L25_1 = "Contrôle Souris Moniteur X-Ray"
L26_1 = "keyboard"
L27_1 = "J"
L23_1(L24_1, L25_1, L26_1, L27_1)
L23_1 = RegisterCommand
L24_1 = Config
L24_1 = L24_1.Commands
L24_1 = L24_1.ui
function L25_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2
  L0_2 = GetEntityCoords
  L1_2 = PlayerPedId
  L1_2, L2_2, L3_2, L4_2 = L1_2()
  L0_2 = L0_2(L1_2, L2_2, L3_2, L4_2)
  L1_2 = Config
  L1_2 = L1_2.Computer
  L1_2 = L1_2.pos
  L1_2 = L0_2 - L1_2
  L1_2 = #L1_2
  if L1_2 > 3.0 then
    L2_2 = L15_1
    L3_2 = "Trop loin du terminal X-Ray pour ouvrir l'interface"
    L4_2 = "error"
    L2_2(L3_2, L4_2)
    return
  end
  L2_2 = SetNuiFocus
  L3_2 = true
  L4_2 = true
  L2_2(L3_2, L4_2)
  L2_2 = SendNUIMessage
  L3_2 = {}
  L3_2.type = "show"
  L3_2.state = true
  L2_2(L3_2)
end
L26_1 = false
L23_1(L24_1, L25_1, L26_1)
L23_1 = CreateThread
function L24_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2
  while true do
    L0_2 = L4_1
    if L0_2 then
      L0_2 = L2_1
      if L0_2 then
        L0_2 = DisableControlAction
        L1_2 = 0
        L2_2 = 1
        L3_2 = true
        L0_2(L1_2, L2_2, L3_2)
        L0_2 = DisableControlAction
        L1_2 = 0
        L2_2 = 2
        L3_2 = true
        L0_2(L1_2, L2_2, L3_2)
        L0_2 = DisableControlAction
        L1_2 = 0
        L2_2 = 24
        L3_2 = true
        L0_2(L1_2, L2_2, L3_2)
        L0_2 = DisableControlAction
        L1_2 = 0
        L2_2 = 25
        L3_2 = true
        L0_2(L1_2, L2_2, L3_2)
        L0_2 = GetDisabledControlNormal
        L1_2 = 0
        L2_2 = 1
        L0_2 = L0_2(L1_2, L2_2)
        L1_2 = GetDisabledControlNormal
        L2_2 = 0
        L3_2 = 2
        L1_2 = L1_2(L2_2, L3_2)
        L2_2 = math
        L2_2 = L2_2.max
        L3_2 = 0.0
        L4_2 = math
        L4_2 = L4_2.min
        L5_2 = 1.0
        L6_2 = L5_1
        L7_2 = L7_1
        L7_2 = L0_2 * L7_2
        L6_2 = L6_2 + L7_2
        L4_2, L5_2, L6_2, L7_2 = L4_2(L5_2, L6_2)
        L2_2 = L2_2(L3_2, L4_2, L5_2, L6_2, L7_2)
        L5_1 = L2_2
        L2_2 = math
        L2_2 = L2_2.max
        L3_2 = 0.0
        L4_2 = math
        L4_2 = L4_2.min
        L5_2 = 1.0
        L6_2 = L6_1
        L7_2 = L7_1
        L7_2 = L1_2 * L7_2
        L6_2 = L6_2 + L7_2
        L4_2, L5_2, L6_2, L7_2 = L4_2(L5_2, L6_2)
        L2_2 = L2_2(L3_2, L4_2, L5_2, L6_2, L7_2)
        L6_1 = L2_2
        L2_2 = CR3D
        L2_2 = L2_2.SendMouseMove
        L3_2 = L2_1
        L4_2 = L5_1
        L5_2 = L6_1
        L2_2(L3_2, L4_2, L5_2)
        L2_2 = CR3D
        L2_2 = L2_2.SendMessage
        L3_2 = L2_1
        L4_2 = {}
        L4_2.type = "dui_cursor"
        L4_2.show = true
        L5_2 = L5_1
        L4_2.u = L5_2
        L5_2 = L6_1
        L4_2.v = L5_2
        L2_2(L3_2, L4_2)
        L2_2 = IsDisabledControlJustPressed
        L3_2 = 0
        L4_2 = 24
        L2_2 = L2_2(L3_2, L4_2)
        if L2_2 then
          L2_2 = CR3D
          L2_2 = L2_2.SendMouseDown
          L3_2 = L2_1
          L4_2 = "left"
          L2_2(L3_2, L4_2)
        else
          L2_2 = IsDisabledControlJustReleased
          L3_2 = 0
          L4_2 = 24
          L2_2 = L2_2(L3_2, L4_2)
          if L2_2 then
            L2_2 = CR3D
            L2_2 = L2_2.SendMouseUp
            L3_2 = L2_1
            L4_2 = "left"
            L2_2(L3_2, L4_2)
          end
        end
        L2_2 = IsDisabledControlJustPressed
        L3_2 = 0
        L4_2 = 322
        L2_2 = L2_2(L3_2, L4_2)
        if not L2_2 then
          L2_2 = IsDisabledControlJustPressed
          L3_2 = 0
          L4_2 = 177
          L2_2 = L2_2(L3_2, L4_2)
          if not L2_2 then
            goto lbl_141
          end
        end
        L2_2 = false
        L4_1 = L2_2
        L2_2 = SetNuiFocus
        L3_2 = false
        L4_2 = false
        L2_2(L3_2, L4_2)
        L2_2 = SendNUIMessage
        L3_2 = {}
        L3_2.type = "show"
        L3_2.state = false
        L2_2(L3_2)
        L2_2 = L2_1
        if L2_2 then
          L2_2 = CR3D
          L2_2 = L2_2.SendMessage
          L3_2 = L2_1
          L4_2 = {}
          L4_2.type = "dui_cursor"
          L4_2.show = false
          L2_2(L3_2, L4_2)
        end
        ::lbl_141::
        L2_2 = Wait
        L3_2 = 0
        L2_2(L3_2)
    end
    else
      L0_2 = Wait
      L1_2 = 250
      L0_2(L1_2)
    end
  end
end
L23_1(L24_1)
function L23_1(A0_2, A1_2, A2_2)
  local L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2
  L3_2 = math
  L3_2 = L3_2.rad
  L4_2 = A2_2
  L3_2 = L3_2(L4_2)
  L4_2 = math
  L4_2 = L4_2.cos
  L5_2 = L3_2
  L4_2 = L4_2(L5_2)
  L5_2 = math
  L5_2 = L5_2.sin
  L6_2 = L3_2
  L5_2 = L5_2(L6_2)
  L6_2 = vector3
  L7_2 = A1_2.y
  L8_2 = A0_2.z
  L7_2 = L7_2 * L8_2
  L8_2 = A1_2.z
  L9_2 = A0_2.y
  L8_2 = L8_2 * L9_2
  L7_2 = L7_2 - L8_2
  L8_2 = A1_2.z
  L9_2 = A0_2.x
  L8_2 = L8_2 * L9_2
  L9_2 = A1_2.x
  L10_2 = A0_2.z
  L9_2 = L9_2 * L10_2
  L8_2 = L8_2 - L9_2
  L9_2 = A1_2.x
  L10_2 = A0_2.y
  L9_2 = L9_2 * L10_2
  L10_2 = A1_2.y
  L11_2 = A0_2.x
  L10_2 = L10_2 * L11_2
  L9_2 = L9_2 - L10_2
  L6_2 = L6_2(L7_2, L8_2, L9_2)
  L7_2 = A1_2.x
  L8_2 = A0_2.x
  L7_2 = L7_2 * L8_2
  L8_2 = A1_2.y
  L9_2 = A0_2.y
  L8_2 = L8_2 * L9_2
  L7_2 = L7_2 + L8_2
  L8_2 = A1_2.z
  L9_2 = A0_2.z
  L8_2 = L8_2 * L9_2
  L7_2 = L7_2 + L8_2
  L8_2 = A0_2 * L4_2
  L9_2 = L6_2 * L5_2
  L8_2 = L8_2 + L9_2
  L9_2 = A1_2 * L7_2
  L10_2 = 1
  L10_2 = L10_2 - L4_2
  L9_2 = L9_2 * L10_2
  L8_2 = L8_2 + L9_2
  return L8_2
end
L24_1 = RegisterCommand
L25_1 = Config
L25_1 = L25_1.Commands
L25_1 = L25_1.edit
function L26_1()
  local L0_2, L1_2, L2_2
  L0_2 = L3_1
  L0_2 = not L0_2
  L3_1 = L0_2
  L0_2 = L3_1
  if L0_2 then
    L0_2 = L15_1
    L1_2 = "X-Ray Screen Edit: Arrows=Move, Q/E=Spin Wheel, PGUP/DN=Height. [ENTER]=Save."
    L2_2 = "success"
    L0_2(L1_2, L2_2)
  else
    L0_2 = L15_1
    L1_2 = "Mode édition arrêté."
    L0_2(L1_2)
  end
end
L27_1 = false
L24_1(L25_1, L26_1, L27_1)
L24_1 = RegisterCommand
L25_1 = Config
L25_1 = L25_1.Commands
L25_1 = L25_1.place
function L26_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2
  L0_2 = PlayerPedId
  L0_2 = L0_2()
  L1_2 = GetEntityCoords
  L2_2 = L0_2
  L1_2 = L1_2(L2_2)
  L2_2 = GetEntityForwardVector
  L3_2 = L0_2
  L2_2 = L2_2(L3_2)
  L3_2 = Config
  L3_2 = L3_2.Computer
  L4_2 = L2_2 * 1.0
  L4_2 = L1_2 + L4_2
  L3_2.pos = L4_2
  L3_2 = Config
  L3_2 = L3_2.Computer
  L3_2.screenNormal = L2_2
  L3_2 = Config
  L3_2 = L3_2.Computer
  L4_2 = vector3
  L5_2 = 0.0
  L6_2 = 0.0
  L7_2 = -1.0
  L4_2 = L4_2(L5_2, L6_2, L7_2)
  L3_2.screenUp = L4_2
  L3_2 = L22_1
  L3_2()
  L3_2 = L15_1
  L4_2 = "X-Ray Screen placed! Use Left Arrow in /"
  L5_2 = Config
  L5_2 = L5_2.Commands
  L5_2 = L5_2.edit
  L6_2 = " to flip it 180\194\176."
  L4_2 = L4_2 .. L5_2 .. L6_2
  L3_2(L4_2)
end
L27_1 = false
L24_1(L25_1, L26_1, L27_1)
L24_1 = CreateThread
function L25_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2
  while true do
    L0_2 = 500
    L1_2 = L3_1
    if L1_2 then
      L1_2 = L2_1
      if L1_2 then
        L0_2 = 0
        L1_2 = false
        L2_2 = IsControlPressed
        L3_2 = 0
        L4_2 = 21
        L2_2 = L2_2(L3_2, L4_2)
        if L2_2 then
          L2_2 = 0.05
          if L2_2 then
            goto lbl_20
          end
        end
        L2_2 = 0.005
        ::lbl_20::
        L3_2 = IsControlPressed
        L4_2 = 0
        L5_2 = 21
        L3_2 = L3_2(L4_2, L5_2)
        if L3_2 then
          L3_2 = 5.0
          if L3_2 then
            goto lbl_30
          end
        end
        L3_2 = 1.0
        ::lbl_30::
        L4_2 = IsControlPressed
        L5_2 = 0
        L6_2 = 172
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = Config
          L5_2 = L5_2.Computer
          L5_2 = L5_2.pos
          L6_2 = vector3
          L7_2 = 0
          L8_2 = L2_2
          L9_2 = 0
          L6_2 = L6_2(L7_2, L8_2, L9_2)
          L5_2 = L5_2 + L6_2
          L4_2.pos = L5_2
          L1_2 = true
        end
        L4_2 = IsControlPressed
        L5_2 = 0
        L6_2 = 173
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = Config
          L5_2 = L5_2.Computer
          L5_2 = L5_2.pos
          L6_2 = vector3
          L7_2 = 0
          L8_2 = -L2_2
          L9_2 = 0
          L6_2 = L6_2(L7_2, L8_2, L9_2)
          L5_2 = L5_2 + L6_2
          L4_2.pos = L5_2
          L1_2 = true
        end
        L4_2 = IsControlPressed
        L5_2 = 0
        L6_2 = 10
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = Config
          L5_2 = L5_2.Computer
          L5_2 = L5_2.pos
          L6_2 = vector3
          L7_2 = 0
          L8_2 = 0
          L9_2 = L2_2
          L6_2 = L6_2(L7_2, L8_2, L9_2)
          L5_2 = L5_2 + L6_2
          L4_2.pos = L5_2
          L1_2 = true
        end
        L4_2 = IsControlPressed
        L5_2 = 0
        L6_2 = 11
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = Config
          L5_2 = L5_2.Computer
          L5_2 = L5_2.pos
          L6_2 = vector3
          L7_2 = 0
          L8_2 = 0
          L9_2 = -L2_2
          L6_2 = L6_2(L7_2, L8_2, L9_2)
          L5_2 = L5_2 + L6_2
          L4_2.pos = L5_2
          L1_2 = true
        end
        L4_2 = IsControlJustPressed
        L5_2 = 0
        L6_2 = 174
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = Config
          L5_2 = L5_2.Computer
          L5_2 = L5_2.screenNormal
          L5_2 = L5_2 * -1.0
          L4_2.screenNormal = L5_2
          L1_2 = true
          L4_2 = L15_1
          L5_2 = "Écran retourné à 180\194\176"
          L6_2 = "success"
          L4_2(L5_2, L6_2)
        end
        L4_2 = IsControlPressed
        L5_2 = 0
        L6_2 = 175
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = L23_1
          L6_2 = Config
          L6_2 = L6_2.Computer
          L6_2 = L6_2.screenNormal
          L7_2 = Config
          L7_2 = L7_2.Computer
          L7_2 = L7_2.screenUp
          L8_2 = L3_2
          L5_2 = L5_2(L6_2, L7_2, L8_2)
          L4_2.screenNormal = L5_2
          L1_2 = true
        end
        L4_2 = IsControlPressed
        L5_2 = 0
        L6_2 = 44
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = Config
          L4_2 = L4_2.Computer
          L5_2 = L23_1
          L6_2 = Config
          L6_2 = L6_2.Computer
          L6_2 = L6_2.screenUp
          L7_2 = Config
          L7_2 = L7_2.Computer
          L7_2 = L7_2.screenNormal
          L8_2 = -L3_2
          L5_2 = L5_2(L6_2, L7_2, L8_2)
          L4_2.screenUp = L5_2
          L1_2 = true
        else
          L4_2 = IsControlPressed
          L5_2 = 0
          L6_2 = 38
          L4_2 = L4_2(L5_2, L6_2)
          if L4_2 then
            L4_2 = Config
            L4_2 = L4_2.Computer
            L5_2 = L23_1
            L6_2 = Config
            L6_2 = L6_2.Computer
            L6_2 = L6_2.screenUp
            L7_2 = Config
            L7_2 = L7_2.Computer
            L7_2 = L7_2.screenNormal
            L8_2 = L3_2
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2.screenUp = L5_2
            L1_2 = true
          end
        end
        if L1_2 then
          L4_2 = CR3D
          L4_2 = L4_2.PANELS
          L5_2 = tostring
          L6_2 = L2_1
          L5_2 = L5_2(L6_2)
          L4_2 = L4_2[L5_2]
          if L4_2 then
            L5_2 = Config
            L5_2 = L5_2.Computer
            L5_2 = L5_2.pos
            L4_2.pos = L5_2
            L5_2 = Config
            L5_2 = L5_2.Computer
            L5_2 = L5_2.screenNormal
            L4_2.normal = L5_2
            L5_2 = Config
            L5_2 = L5_2.Computer
            L5_2 = L5_2.screenUp
            L4_2.up = L5_2
          end
        end
        L4_2 = IsControlJustPressed
        L5_2 = 0
        L6_2 = 18
        L4_2 = L4_2(L5_2, L6_2)
        if L4_2 then
          L4_2 = print
          L5_2 = "^2--- X-RAY SCREEN SAVED CONFIG ---^7"
          L4_2(L5_2)
          L4_2 = print
          L5_2 = string
          L5_2 = L5_2.format
          L6_2 = "Config.Computer.pos = vector3(%.2f, %.2f, %.2f)"
          L7_2 = Config
          L7_2 = L7_2.Computer
          L7_2 = L7_2.pos
          L7_2 = L7_2.x
          L8_2 = Config
          L8_2 = L8_2.Computer
          L8_2 = L8_2.pos
          L8_2 = L8_2.y
          L9_2 = Config
          L9_2 = L9_2.Computer
          L9_2 = L9_2.pos
          L9_2 = L9_2.z
          L5_2, L6_2, L7_2, L8_2, L9_2 = L5_2(L6_2, L7_2, L8_2, L9_2)
          L4_2(L5_2, L6_2, L7_2, L8_2, L9_2)
          L4_2 = print
          L5_2 = string
          L5_2 = L5_2.format
          L6_2 = "Config.Computer.screenNormal = vector3(%.2f, %.2f, %.2f)"
          L7_2 = Config
          L7_2 = L7_2.Computer
          L7_2 = L7_2.screenNormal
          L7_2 = L7_2.x
          L8_2 = Config
          L8_2 = L8_2.Computer
          L8_2 = L8_2.screenNormal
          L8_2 = L8_2.y
          L9_2 = Config
          L9_2 = L9_2.Computer
          L9_2 = L9_2.screenNormal
          L9_2 = L9_2.z
          L5_2, L6_2, L7_2, L8_2, L9_2 = L5_2(L6_2, L7_2, L8_2, L9_2)
          L4_2(L5_2, L6_2, L7_2, L8_2, L9_2)
          L4_2 = print
          L5_2 = string
          L5_2 = L5_2.format
          L6_2 = "Config.Computer.screenUp = vector3(%.2f, %.2f, %.2f)"
          L7_2 = Config
          L7_2 = L7_2.Computer
          L7_2 = L7_2.screenUp
          L7_2 = L7_2.x
          L8_2 = Config
          L8_2 = L8_2.Computer
          L8_2 = L8_2.screenUp
          L8_2 = L8_2.y
          L9_2 = Config
          L9_2 = L9_2.Computer
          L9_2 = L9_2.screenUp
          L9_2 = L9_2.z
          L5_2, L6_2, L7_2, L8_2, L9_2 = L5_2(L6_2, L7_2, L8_2, L9_2)
          L4_2(L5_2, L6_2, L7_2, L8_2, L9_2)
          L4_2 = print
          L5_2 = "^2--- PERSISTING TO JSON ---^7"
          L4_2(L5_2)
          L4_2 = TriggerServerEvent
          L5_2 = "plt_xray:server:saveConfig"
          L6_2 = {}
          L7_2 = Config
          L7_2 = L7_2.Computer
          L6_2.Computer = L7_2
          L7_2 = Config
          L7_2 = L7_2.ScanBed
          L6_2.ScanBed = L7_2
          L4_2(L5_2, L6_2)
          L4_2 = L15_1
          L5_2 = "Position de l'écran sauvegardée dans le fichier JSON !"
          L6_2 = "success"
          L4_2(L5_2, L6_2)
          L4_2 = false
          L3_1 = L4_2
        end
      end
    end
    L1_2 = Wait
    L2_2 = L0_2
    L1_2(L2_2)
  end
end
L24_1(L25_1)
L24_1 = RegisterCommand
L25_1 = Config
L25_1 = L25_1.Commands
L25_1 = L25_1.location
function L26_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2
  L2_2 = tonumber
  L3_2 = A1_2[1]
  L2_2 = L2_2(L3_2)
  if not L2_2 then
    L2_2 = 2.0
  end
  L3_2 = PlayerPedId
  L3_2 = L3_2()
  L4_2 = GetEntityCoords
  L5_2 = L3_2
  L4_2 = L4_2(L5_2)
  L5_2 = Config
  L5_2 = L5_2.ScanBed
  L5_2.pos = L4_2
  L5_2 = Config
  L5_2 = L5_2.ScanBed
  L5_2.radius = L2_2
  L5_2 = TriggerServerEvent
  L6_2 = "plt_xray:server:saveConfig"
  L7_2 = {}
  L8_2 = Config
  L8_2 = L8_2.Computer
  L7_2.Computer = L8_2
  L8_2 = Config
  L8_2 = L8_2.ScanBed
  L7_2.ScanBed = L8_2
  L5_2(L6_2, L7_2)
  L5_2 = L15_1
  L6_2 = string
  L6_2 = L6_2.format
  L7_2 = "Position du lit de scan définie à vos pieds (Rayon : %.1fm) !"
  L8_2 = L2_2
  L6_2 = L6_2(L7_2, L8_2)
  L7_2 = "success"
  L5_2(L6_2, L7_2)
  L5_2 = print
  L6_2 = string
  L6_2 = L6_2.format
  L7_2 = "^2[plt_xray] New Scan Location: %s (Radius: %.1f)^7"
  L8_2 = tostring
  L9_2 = L4_2
  L8_2 = L8_2(L9_2)
  L9_2 = L2_2
  L6_2, L7_2, L8_2, L9_2 = L6_2(L7_2, L8_2, L9_2)
  L5_2(L6_2, L7_2, L8_2, L9_2)
end
L27_1 = false
L24_1(L25_1, L26_1, L27_1)
L24_1 = CreateThread
function L25_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2
  L0_2 = print
  L1_2 = "^3[plt_xray] Starting initialization sequence...^7"
  L0_2(L1_2)
  L0_2 = Wait
  L1_2 = 1000
  L0_2(L1_2)
  L0_2 = 0
  while true do
    L1_2 = L2_1
    if not (not L1_2 and L0_2 < 5) then
      break
    end
    L0_2 = L0_2 + 1
    L1_2 = print
    L2_2 = "^3[plt_xray] Syncing with Ambulance Job (Attempt "
    L3_2 = L0_2
    L4_2 = "/5)...^7"
    L2_2 = L2_2 .. L3_2 .. L4_2
    L1_2(L2_2)
    L1_2 = TriggerEvent
    L2_2 = "plt_xray:requestSync"
    L1_2(L2_2)
    L1_2 = TriggerServerEvent
    L2_2 = "plt_xray:server:requestConfig"
    L1_2(L2_2)
    L1_2 = Wait
    L2_2 = 2000
    L1_2(L2_2)
    L1_2 = L2_1
    if L1_2 then
      L1_2 = print
      L2_2 = "^2[plt_xray] Sync successful! X-Ray Terminal is ready.^7"
      L1_2(L2_2)
      break
    end
  end
  L1_2 = L2_1
  if not L1_2 then
    L1_2 = Config
    L1_2 = L1_2.AutoSpawn
    if L1_2 then
      L1_2 = print
      L2_2 = "^3[plt_xray] No saved node found after retries. Spawning default location from config.lua^7"
      L1_2(L2_2)
      L1_2 = L22_1
      L1_2()
    end
  end
end
L24_1(L25_1)
L24_1 = RegisterNetEvent
L25_1 = "plt_xray:client:openFromNode"
function L26_1()
  local L0_2, L1_2
  L0_2 = ExecuteCommand
  L1_2 = Config
  L1_2 = L1_2.Commands
  L1_2 = L1_2.ui
  L0_2(L1_2)
end
L24_1(L25_1, L26_1)
L24_1 = RegisterNetEvent
L25_1 = "plt_xray:client:updateConfigFromNode"
function L26_1(A0_2)
  local L1_2, L2_2, L3_2
  if A0_2 then
    L1_2 = A0_2.Computer
    if L1_2 then
      L1_2 = Config
      L1_2 = L1_2.Computer
      L1_2 = L1_2.pos
      L2_2 = Config
      L2_2 = L2_2.Computer
      L3_2 = A0_2.Computer
      L3_2 = L3_2.pos
      L2_2.pos = L3_2
      L2_2 = Config
      L2_2 = L2_2.Computer
      L3_2 = A0_2.Computer
      L3_2 = L3_2.screenNormal
      L2_2.screenNormal = L3_2
      L2_2 = Config
      L2_2 = L2_2.Computer
      L3_2 = A0_2.Computer
      L3_2 = L3_2.screenUp
      L2_2.screenUp = L3_2
      L2_2 = Config
      L2_2 = L2_2.Computer
      L3_2 = A0_2.Computer
      L3_2 = L3_2.heading
      L2_2.heading = L3_2
      L2_2 = Config
      L2_2 = L2_2.Computer
      L2_2.isNode = true
      L2_2 = Config
      L2_2 = L2_2.Computer
      L2_2 = L2_2.pos
      L2_2 = L1_2 - L2_2
      L2_2 = #L2_2
      L3_2 = L2_1
      if L3_2 then
        L3_2 = 0.1
        if not (L2_2 > L3_2) then
          goto lbl_46
        end
      end
      L3_2 = L22_1
      L3_2()
    end
  end
  ::lbl_46::
  if A0_2 then
    L1_2 = A0_2.ScanBed
    if L1_2 then
      L1_2 = Config
      L1_2 = L1_2.ScanBed
      L2_2 = A0_2.ScanBed
      L2_2 = L2_2.pos
      L1_2.pos = L2_2
      L1_2 = Config
      L1_2 = L1_2.ScanBed
      L2_2 = A0_2.ScanBed
      L2_2 = L2_2.radius
      if not L2_2 then
        L2_2 = 2.0
      end
      L1_2.radius = L2_2
    end
  end
end
L24_1(L25_1, L26_1)
L24_1 = RegisterNetEvent
L25_1 = "plt_xray:client:updateConfig"
function L26_1(A0_2)
  local L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2
  L1_2 = Config
  L1_2 = L1_2.Computer
  L1_2 = L1_2.isNode
  if L1_2 then
    L1_2 = print
    L2_2 = "^3[plt_xray] Ignoring server JSON config (using Node System data instead).^7"
    L1_2(L2_2)
    return
  end
  L1_2 = print
  L2_2 = "^3[plt_xray] Received Config Update from Server...^7"
  L1_2(L2_2)
  if A0_2 then
    L1_2 = A0_2.Computer
    if not L1_2 then
      L1_2 = A0_2.pos
      if L1_2 then
        L1_2 = A0_2
      end
    end
    L2_2 = A0_2.ScanBed
    if L1_2 then
      L3_2 = L1_2.pos
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.Computer
        L4_2 = vector3
        L5_2 = L1_2.pos
        L5_2 = L5_2.x
        L5_2 = L5_2 + 0.0
        L6_2 = L1_2.pos
        L6_2 = L6_2.y
        L6_2 = L6_2 + 0.0
        L7_2 = L1_2.pos
        L7_2 = L7_2.z
        L7_2 = L7_2 + 0.0
        L4_2 = L4_2(L5_2, L6_2, L7_2)
        L3_2.pos = L4_2
      end
      L3_2 = L1_2.screenNormal
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.Computer
        L4_2 = vector3
        L5_2 = L1_2.screenNormal
        L5_2 = L5_2.x
        L5_2 = L5_2 + 0.0
        L6_2 = L1_2.screenNormal
        L6_2 = L6_2.y
        L6_2 = L6_2 + 0.0
        L7_2 = L1_2.screenNormal
        L7_2 = L7_2.z
        L7_2 = L7_2 + 0.0
        L4_2 = L4_2(L5_2, L6_2, L7_2)
        L3_2.screenNormal = L4_2
      end
      L3_2 = L1_2.screenUp
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.Computer
        L4_2 = vector3
        L5_2 = L1_2.screenUp
        L5_2 = L5_2.x
        L5_2 = L5_2 + 0.0
        L6_2 = L1_2.screenUp
        L6_2 = L6_2.y
        L6_2 = L6_2 + 0.0
        L7_2 = L1_2.screenUp
        L7_2 = L7_2.z
        L7_2 = L7_2 + 0.0
        L4_2 = L4_2(L5_2, L6_2, L7_2)
        L3_2.screenUp = L4_2
      end
      L3_2 = L1_2.heading
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.Computer
        L4_2 = L1_2.heading
        L3_2.heading = L4_2
      end
      L3_2 = L1_2.width
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.Computer
        L4_2 = L1_2.width
        L3_2.width = L4_2
      end
      L3_2 = L1_2.height
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.Computer
        L4_2 = L1_2.height
        L3_2.height = L4_2
      end
    end
    if L2_2 then
      L3_2 = L2_2.pos
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.ScanBed
        L4_2 = vector3
        L5_2 = L2_2.pos
        L5_2 = L5_2.x
        L5_2 = L5_2 + 0.0
        L6_2 = L2_2.pos
        L6_2 = L6_2.y
        L6_2 = L6_2 + 0.0
        L7_2 = L2_2.pos
        L7_2 = L7_2.z
        L7_2 = L7_2 + 0.0
        L4_2 = L4_2(L5_2, L6_2, L7_2)
        L3_2.pos = L4_2
      end
      L3_2 = L2_2.radius
      if L3_2 then
        L3_2 = Config
        L3_2 = L3_2.ScanBed
        L4_2 = L2_2.radius
        L3_2.radius = L4_2
      end
    end
    L3_2 = print
    L4_2 = string
    L4_2 = L4_2.format
    L5_2 = "^2[plt_xray] Config Applied: Computer Pos(%s), ScanBed Pos(%s)^7"
    L6_2 = tostring
    L7_2 = Config
    L7_2 = L7_2.Computer
    L7_2 = L7_2.pos
    L6_2 = L6_2(L7_2)
    L7_2 = tostring
    L8_2 = Config
    L8_2 = L8_2.ScanBed
    L8_2 = L8_2.pos
    L7_2, L8_2 = L7_2(L8_2)
    L4_2, L5_2, L6_2, L7_2, L8_2 = L4_2(L5_2, L6_2, L7_2, L8_2)
    L3_2(L4_2, L5_2, L6_2, L7_2, L8_2)
    L3_2 = L22_1
    L3_2()
  end
end
L24_1(L25_1, L26_1)
L24_1 = RegisterNetEvent
L25_1 = "plt_xray:client:destroyPanel"
function L26_1(A0_2)
  local L1_2, L2_2
  L1_2 = CR3D
  L1_2 = L1_2.DestroyPanel
  L2_2 = A0_2
  L1_2(L2_2)
end
L24_1(L25_1, L26_1)
L24_1 = {}
L25_1 = {}
L26_1 = RegisterNetEvent
L27_1 = "plt_xray:client:setMonitorPower"
function L28_1(A0_2, A1_2)
  local L2_2, L3_2, L4_2, L5_2
  L2_2 = L25_1
  L3_2 = L25_1
  L3_2 = L3_2[A0_2]
  if not L3_2 then
    L3_2 = {}
  end
  L2_2[A0_2] = L3_2
  L2_2 = L25_1
  L2_2 = L2_2[A0_2]
  L2_2.power = A1_2
  L2_2 = L24_1
  L2_2 = L2_2[A0_2]
  if L2_2 then
    L3_2 = CR3D
    L3_2 = L3_2.SendMessage
    L4_2 = L2_2
    L5_2 = {}
    L5_2.type = "show"
    L5_2.state = A1_2
    L3_2(L4_2, L5_2)
    if A1_2 then
      L3_2 = L25_1
      L3_2 = L3_2[A0_2]
      L3_2.currentTarget = nil
    end
  end
end
L26_1(L27_1, L28_1)
L26_1 = RegisterNetEvent
L27_1 = "plt_xray:client:createMonitorPanel"
function L28_1(A0_2, A1_2, A2_2)
  local L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2, L11_2
  L3_2 = "nui://plt_xray/ui/index.html?dui=true&monitor=true"
  L4_2 = CR3D
  L4_2 = L4_2.CreatePanel
  L5_2 = {}
  L5_2.url = L3_2
  L5_2.resW = 800
  L5_2.resH = 600
  L5_2.width = 0.42
  L5_2.height = 0.756
  L5_2.alpha = 255
  L5_2.enabled = true
  L5_2.depthCompensation = "screen"
  L4_2 = L4_2(L5_2)
  if L4_2 then
    L5_2 = L24_1
    L5_2[A1_2] = L4_2
    L5_2 = L25_1
    L6_2 = {}
    L6_2.power = false
    L6_2.currentTarget = nil
    L5_2[A1_2] = L6_2
    L5_2 = print
    L6_2 = "^2[plt_xray] MONITOR SYSTEM: Panel "
    L7_2 = tostring
    L8_2 = L4_2
    L7_2 = L7_2(L8_2)
    L8_2 = " created for node "
    L9_2 = tostring
    L10_2 = A1_2
    L9_2 = L9_2(L10_2)
    L10_2 = " (default OFF)^7"
    L6_2 = L6_2 .. L7_2 .. L8_2 .. L9_2 .. L10_2
    L5_2(L6_2)
    L5_2 = CR3D
    L5_2 = L5_2.SendMessage
    L6_2 = L4_2
    L7_2 = {}
    L7_2.type = "show"
    L7_2.state = false
    L5_2(L6_2, L7_2)
    L5_2 = CR3D
    L5_2 = L5_2.ATTACHMENTS
    L6_2 = tostring
    L7_2 = L4_2
    L6_2 = L6_2(L7_2)
    L7_2 = {}
    L7_2.entity = A0_2
    L8_2 = vector3
    L9_2 = 0.016
    L10_2 = -0.006
    L11_2 = -1.244
    L8_2 = L8_2(L9_2, L10_2, L11_2)
    L7_2.offset = L8_2
    L8_2 = vector3
    L9_2 = 0.972
    L10_2 = -0.003
    L11_2 = 0.234
    L8_2 = L8_2(L9_2, L10_2, L11_2)
    L7_2.localNormal = L8_2
    L8_2 = vector3
    L9_2 = 0.0
    L10_2 = 0.0
    L11_2 = 1.0
    L8_2 = L8_2(L9_2, L10_2, L11_2)
    L7_2.localUp = L8_2
    L7_2.rotateNormal = true
    L5_2[L6_2] = L7_2
    L5_2 = CreateThread
    function L6_2()
      local L0_3, L1_3, L2_3, L3_3, L4_3, L5_3, L6_3, L7_3, L8_3, L9_3, L10_3, L11_3, L12_3, L13_3, L14_3, L15_3, L16_3, L17_3, L18_3, L19_3
      L0_3 = tostring
      L1_3 = L4_2
      L0_3 = L0_3(L1_3)
      while true do
        L1_3 = CR3D
        L1_3 = L1_3.PANELS
        L1_3 = L1_3[L0_3]
        if not L1_3 then
          break
        end
        L1_3 = 1000
        L3_3 = A1_2
        L2_3 = L25_1
        L2_3 = L2_3[L3_3]
        if L2_3 then
          L3_3 = A1_2
          L2_3 = L25_1
          L2_3 = L2_3[L3_3]
          L2_3 = L2_3.power
          if L2_3 then
            L2_3 = A2_2
            if L2_3 then
              L2_3 = A2_2.x
              if L2_3 then
                L2_3 = vector3
                L3_3 = tonumber
                L4_3 = A2_2.x
                L3_3 = L3_3(L4_3)
                L4_3 = tonumber
                L5_3 = A2_2.y
                L4_3 = L4_3(L5_3)
                L5_3 = tonumber
                L6_3 = A2_2.z
                L5_3, L6_3, L7_3, L8_3, L9_3, L10_3, L11_3, L12_3, L13_3, L14_3, L15_3, L16_3, L17_3, L18_3, L19_3 = L5_3(L6_3)
                L2_3 = L2_3(L3_3, L4_3, L5_3, L6_3, L7_3, L8_3, L9_3, L10_3, L11_3, L12_3, L13_3, L14_3, L15_3, L16_3, L17_3, L18_3, L19_3)
                L3_3 = GetActivePlayers
                L3_3 = L3_3()
                L4_3 = false
                L5_3 = ipairs
                L6_3 = L3_3
                L5_3, L6_3, L7_3, L8_3 = L5_3(L6_3)
                for L9_3, L10_3 in L5_3, L6_3, L7_3, L8_3 do
                  L11_3 = GetPlayerPed
                  L12_3 = L10_3
                  L11_3 = L11_3(L12_3)
                  L12_3 = DoesEntityExist
                  L13_3 = L11_3
                  L12_3 = L12_3(L13_3)
                  if L12_3 then
                    L12_3 = GetEntityCoords
                    L13_3 = L11_3
                    L12_3 = L12_3(L13_3)
                    L13_3 = L12_3 - L2_3
                    L13_3 = #L13_3
                    L14_3 = 1.5
                    if L13_3 < L14_3 then
                      L13_3 = GetPlayerServerId
                      L14_3 = L10_3
                      L13_3 = L13_3(L14_3)
                      L14_3 = Player
                      L15_3 = L13_3
                      L14_3 = L14_3(L15_3)
                      L14_3 = L14_3.state
                      L14_3 = L14_3.isLyingOnBed
                      L14_3 = true == L14_3
                      if L14_3 then
                        L16_3 = A1_2
                        L15_3 = L25_1
                        L15_3 = L15_3[L16_3]
                        L15_3 = L15_3.currentTarget
                        if L13_3 ~= L15_3 then
                          L16_3 = A1_2
                          L15_3 = L25_1
                          L15_3 = L15_3[L16_3]
                          L15_3.currentTarget = L13_3
                          L15_3 = TriggerServerEvent
                          L16_3 = "plt_xray:server:requestPatientData"
                          L17_3 = L13_3
                          L15_3(L16_3, L17_3)
                        end
                        L15_3 = L16_1
                        L16_3 = L11_3
                        L17_3 = L14_3
                        L15_3 = L15_3(L16_3, L17_3)
                        L16_3 = CR3D
                        L16_3 = L16_3.SendMessage
                        L17_3 = L4_2
                        L18_3 = {}
                        L18_3.type = "updateVitals"
                        L19_3 = L15_3.pulse
                        L18_3.pulse = L19_3
                        L19_3 = L15_3.bp
                        L18_3.bp = L19_3
                        L19_3 = L15_3.o2
                        L18_3.o2 = L19_3
                        L19_3 = L15_3.stress
                        L18_3.stress = L19_3
                        L16_3(L17_3, L18_3)
                        L4_3 = true
                        break
                      end
                    end
                  end
                end
                if not L4_3 then
                  L6_3 = A1_2
                  L5_3 = L25_1
                  L5_3 = L5_3[L6_3]
                  L5_3 = L5_3.currentTarget
                  if L5_3 then
                    L6_3 = A1_2
                    L5_3 = L25_1
                    L5_3 = L5_3[L6_3]
                    L5_3.currentTarget = nil
                    L5_3 = CR3D
                    L5_3 = L5_3.SendMessage
                    L6_3 = L4_2
                    L7_3 = {}
                    L7_3.type = "setPatient"
                    L7_3.patient = nil
                    L5_3(L6_3, L7_3)
                  end
                end
              end
            end
          end
        end
        L2_3 = Wait
        L3_3 = L1_3
        L2_3(L3_3)
      end
    end
    L5_2(L6_2)
  end
end
L26_1(L27_1, L28_1)
L26_1 = RegisterNetEvent
L27_1 = "plt_xray:client:updateFromMonitor"
function L28_1(A0_2, A1_2)
end
L26_1(L27_1, L28_1)
L26_1 = AddEventHandler
L27_1 = "onResourceStop"
function L28_1(A0_2)
  local L1_2
  L1_2 = GetCurrentResourceName
  L1_2 = L1_2()
  if A0_2 == L1_2 then
    L1_2 = L20_1
    L1_2()
  end
end
L26_1(L27_1, L28_1)
L26_1 = RegisterCommand
L27_1 = Config
L27_1 = L27_1.Commands
L27_1 = L27_1.test
function L28_1()
  local L0_2, L1_2, L2_2
  L0_2 = print
  L1_2 = "X-Ray DEBUG: Force opening UI..."
  L0_2(L1_2)
  L0_2 = true
  L4_1 = L0_2
  L0_2 = SetNuiFocus
  L1_2 = true
  L2_2 = true
  L0_2(L1_2, L2_2)
  L0_2 = SendNUIMessage
  L1_2 = {}
  L1_2.type = "show"
  L1_2.state = true
  L0_2(L1_2)
  L0_2 = L15_1
  L1_2 = "Interface de test ouverte"
  L0_2(L1_2)
end
L29_1 = false
L26_1(L27_1, L28_1, L29_1)
L26_1 = false
L27_1 = {}
L28_1 = vector3
L29_1 = 0.0
L30_1 = 0.4
L31_1 = -1.2
L28_1 = L28_1(L29_1, L30_1, L31_1)
L27_1.offset = L28_1
L28_1 = vector3
L29_1 = 0.0
L30_1 = 1.0
L31_1 = 0.0
L28_1 = L28_1(L29_1, L30_1, L31_1)
L27_1.normal = L28_1
L28_1 = vector3
L29_1 = 0.0
L30_1 = 0.0
L31_1 = 1.0
L28_1 = L28_1(L29_1, L30_1, L31_1)
L27_1.up = L28_1
L27_1.panelId = nil
L27_1.targetProp = nil
L28_1 = RegisterCommand
L29_1 = "defibrilatoredit"
function L30_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2
  L0_2 = L26_1
  if L0_2 then
    L0_2 = false
    L26_1 = L0_2
    L0_2 = L27_1.panelId
    if L0_2 then
      L0_2 = CR3D
      L0_2 = L0_2.DestroyPanel
      L1_2 = L27_1.panelId
      L0_2(L1_2)
      L27_1.panelId = nil
    end
    L0_2 = L15_1
    L1_2 = "Édition moniteur arrêtée."
    L0_2(L1_2)
    return
  end
  L0_2 = PlayerPedId
  L0_2 = L0_2()
  L1_2 = GetEntityCoords
  L2_2 = L0_2
  L1_2 = L1_2(L2_2)
  L2_2 = GetClosestObjectOfType
  L3_2 = L1_2.x
  L4_2 = L1_2.y
  L5_2 = L1_2.z
  L6_2 = 5.0
  L7_2 = 389765485
  L8_2 = false
  L9_2 = false
  L10_2 = false
  L2_2 = L2_2(L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2, L10_2)
  L3_2 = DoesEntityExist
  L4_2 = L2_2
  L3_2 = L3_2(L4_2)
  if not L3_2 then
    L3_2 = L15_1
    L4_2 = "Aucun prop de moniteur plafond trouvé à proximité !"
    L5_2 = "error"
    L3_2(L4_2, L5_2)
    return
  end
  L27_1.targetProp = L2_2
  L3_2 = true
  L26_1 = L3_2
  L3_2 = "nui://plt_xray/ui/index.html?dui=true&monitor=true"
  L4_2 = CR3D
  L4_2 = L4_2.CreatePanel
  L5_2 = {}
  L5_2.url = L3_2
  L5_2.resW = 800
  L5_2.resH = 600
  L5_2.width = 0.42
  L5_2.height = 0.756
  L5_2.alpha = 255
  L5_2.enabled = true
  L5_2.depthCompensation = "screen"
  L4_2 = L4_2(L5_2)
  L27_1.panelId = L4_2
  L4_2 = CR3D
  L4_2 = L4_2.SendMessage
  L5_2 = L27_1.panelId
  L6_2 = {}
  L6_2.type = "show"
  L6_2.state = true
  L4_2(L5_2, L6_2)
  L4_2 = L15_1
  L5_2 = "Édition moniteur : Flèches=Déplacer, PGUP/DN=Profondeur, Q/E=Rotation, SHIFT+Flèches=Incliner. [ENTRÉE]=Sauvegarder & Afficher."
  L6_2 = "success"
  L4_2(L5_2, L6_2)
end
L31_1 = false
L28_1(L29_1, L30_1, L31_1)
L28_1 = CreateThread
function L29_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2, L5_2, L6_2, L7_2, L8_2, L9_2
  while true do
    L0_2 = 500
    L1_2 = L26_1
    if L1_2 then
      L1_2 = L27_1.panelId
      if L1_2 then
        L1_2 = DoesEntityExist
        L2_2 = L27_1.targetProp
        L1_2 = L1_2(L2_2)
        if L1_2 then
          L0_2 = 0
          L1_2 = false
          L2_2 = IsControlPressed
          L3_2 = 0
          L4_2 = 21
          L2_2 = L2_2(L3_2, L4_2)
          if L2_2 then
            L2_2 = 0.02
            if L2_2 then
              goto lbl_25
            end
          end
          L2_2 = 0.002
          ::lbl_25::
          L3_2 = IsControlPressed
          L4_2 = 0
          L5_2 = 21
          L3_2 = L3_2(L4_2, L5_2)
          if L3_2 then
            L3_2 = 2.0
            if L3_2 then
              goto lbl_35
            end
          end
          L3_2 = 0.5
          ::lbl_35::
          L4_2 = IsControlPressed
          L5_2 = 0
          L6_2 = 21
          L4_2 = L4_2(L5_2, L6_2)
          if not L4_2 then
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 172
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              L4_2 = IsControlPressed
              L5_2 = 0
              L6_2 = 117
              L4_2 = L4_2(L5_2, L6_2)
              if not L4_2 then
                goto lbl_63
              end
            end
            L4_2 = L27_1.offset
            L5_2 = vector3
            L6_2 = 0
            L7_2 = 0
            L8_2 = L2_2
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2 = L4_2 + L5_2
            L27_1.offset = L4_2
            L1_2 = true
            ::lbl_63::
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 173
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              L4_2 = IsControlPressed
              L5_2 = 0
              L6_2 = 118
              L4_2 = L4_2(L5_2, L6_2)
              if not L4_2 then
                goto lbl_85
              end
            end
            L4_2 = L27_1.offset
            L5_2 = vector3
            L6_2 = 0
            L7_2 = 0
            L8_2 = -L2_2
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2 = L4_2 + L5_2
            L27_1.offset = L4_2
            L1_2 = true
            ::lbl_85::
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 174
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              L4_2 = IsControlPressed
              L5_2 = 0
              L6_2 = 124
              L4_2 = L4_2(L5_2, L6_2)
              if not L4_2 then
                goto lbl_107
              end
            end
            L4_2 = L27_1.offset
            L5_2 = vector3
            L6_2 = -L2_2
            L7_2 = 0
            L8_2 = 0
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2 = L4_2 + L5_2
            L27_1.offset = L4_2
            L1_2 = true
            ::lbl_107::
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 175
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              L4_2 = IsControlPressed
              L5_2 = 0
              L6_2 = 126
              L4_2 = L4_2(L5_2, L6_2)
              if not L4_2 then
                goto lbl_129
              end
            end
            L4_2 = L27_1.offset
            L5_2 = vector3
            L6_2 = L2_2
            L7_2 = 0
            L8_2 = 0
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2 = L4_2 + L5_2
            L27_1.offset = L4_2
            L1_2 = true
            ::lbl_129::
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 10
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              L4_2 = IsControlPressed
              L5_2 = 0
              L6_2 = 111
              L4_2 = L4_2(L5_2, L6_2)
              if not L4_2 then
                goto lbl_151
              end
            end
            L4_2 = L27_1.offset
            L5_2 = vector3
            L6_2 = 0
            L7_2 = L2_2
            L8_2 = 0
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2 = L4_2 + L5_2
            L27_1.offset = L4_2
            L1_2 = true
            ::lbl_151::
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 11
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              L4_2 = IsControlPressed
              L5_2 = 0
              L6_2 = 112
              L4_2 = L4_2(L5_2, L6_2)
              if not L4_2 then
                goto lbl_173
              end
            end
            L4_2 = L27_1.offset
            L5_2 = vector3
            L6_2 = 0
            L7_2 = -L2_2
            L8_2 = 0
            L5_2 = L5_2(L6_2, L7_2, L8_2)
            L4_2 = L4_2 + L5_2
            L27_1.offset = L4_2
            L1_2 = true
          end
          ::lbl_173::
          L4_2 = IsControlPressed
          L5_2 = 0
          L6_2 = 21
          L4_2 = L4_2(L5_2, L6_2)
          if L4_2 then
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 172
            L4_2 = L4_2(L5_2, L6_2)
            if L4_2 then
              L4_2 = L23_1
              L5_2 = L27_1.normal
              L6_2 = vector3
              L7_2 = 1
              L8_2 = 0
              L9_2 = 0
              L6_2 = L6_2(L7_2, L8_2, L9_2)
              L7_2 = L3_2
              L4_2 = L4_2(L5_2, L6_2, L7_2)
              L27_1.normal = L4_2
              L1_2 = true
            end
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 173
            L4_2 = L4_2(L5_2, L6_2)
            if L4_2 then
              L4_2 = L23_1
              L5_2 = L27_1.normal
              L6_2 = vector3
              L7_2 = 1
              L8_2 = 0
              L9_2 = 0
              L6_2 = L6_2(L7_2, L8_2, L9_2)
              L7_2 = -L3_2
              L4_2 = L4_2(L5_2, L6_2, L7_2)
              L27_1.normal = L4_2
              L1_2 = true
            end
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 174
            L4_2 = L4_2(L5_2, L6_2)
            if L4_2 then
              L4_2 = L23_1
              L5_2 = L27_1.normal
              L6_2 = vector3
              L7_2 = 0
              L8_2 = 0
              L9_2 = 1
              L6_2 = L6_2(L7_2, L8_2, L9_2)
              L7_2 = L3_2
              L4_2 = L4_2(L5_2, L6_2, L7_2)
              L27_1.normal = L4_2
              L1_2 = true
            end
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 175
            L4_2 = L4_2(L5_2, L6_2)
            if L4_2 then
              L4_2 = L23_1
              L5_2 = L27_1.normal
              L6_2 = vector3
              L7_2 = 0
              L8_2 = 0
              L9_2 = 1
              L6_2 = L6_2(L7_2, L8_2, L9_2)
              L7_2 = -L3_2
              L4_2 = L4_2(L5_2, L6_2, L7_2)
              L27_1.normal = L4_2
              L1_2 = true
            end
          end
          L4_2 = IsControlPressed
          L5_2 = 0
          L6_2 = 44
          L4_2 = L4_2(L5_2, L6_2)
          if not L4_2 then
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 121
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              goto lbl_266
            end
          end
          L4_2 = L23_1
          L5_2 = L27_1.up
          L6_2 = L27_1.normal
          L7_2 = -L3_2
          L4_2 = L4_2(L5_2, L6_2, L7_2)
          L27_1.up = L4_2
          L1_2 = true
          ::lbl_266::
          L4_2 = IsControlPressed
          L5_2 = 0
          L6_2 = 38
          L4_2 = L4_2(L5_2, L6_2)
          if not L4_2 then
            L4_2 = IsControlPressed
            L5_2 = 0
            L6_2 = 122
            L4_2 = L4_2(L5_2, L6_2)
            if not L4_2 then
              goto lbl_285
            end
          end
          L4_2 = L23_1
          L5_2 = L27_1.up
          L6_2 = L27_1.normal
          L7_2 = L3_2
          L4_2 = L4_2(L5_2, L6_2, L7_2)
          L27_1.up = L4_2
          L1_2 = true
          ::lbl_285::
          if L1_2 then
            L4_2 = CR3D
            L4_2 = L4_2.ATTACHMENTS
            L5_2 = tostring
            L6_2 = L27_1.panelId
            L5_2 = L5_2(L6_2)
            L6_2 = {}
            L7_2 = L27_1.targetProp
            L6_2.entity = L7_2
            L7_2 = L27_1.offset
            L6_2.offset = L7_2
            L7_2 = L27_1.normal
            L6_2.localNormal = L7_2
            L7_2 = L27_1.up
            L6_2.localUp = L7_2
            L6_2.rotateNormal = true
            L4_2[L5_2] = L6_2
          end
          L4_2 = IsControlJustPressed
          L5_2 = 0
          L6_2 = 18
          L4_2 = L4_2(L5_2, L6_2)
          if L4_2 then
            L4_2 = print
            L5_2 = "^2--- MONITOR ATTACHMENT CONFIG ---^7"
            L4_2(L5_2)
            L4_2 = print
            L5_2 = string
            L5_2 = L5_2.format
            L6_2 = "offset = vector3(%.3f, %.3f, %.3f),"
            L7_2 = L27_1.offset
            L7_2 = L7_2.x
            L8_2 = L27_1.offset
            L8_2 = L8_2.y
            L9_2 = L27_1.offset
            L9_2 = L9_2.z
            L5_2, L6_2, L7_2, L8_2, L9_2 = L5_2(L6_2, L7_2, L8_2, L9_2)
            L4_2(L5_2, L6_2, L7_2, L8_2, L9_2)
            L4_2 = print
            L5_2 = string
            L5_2 = L5_2.format
            L6_2 = "localNormal = vector3(%.3f, %.3f, %.3f),"
            L7_2 = L27_1.normal
            L7_2 = L7_2.x
            L8_2 = L27_1.normal
            L8_2 = L8_2.y
            L9_2 = L27_1.normal
            L9_2 = L9_2.z
            L5_2, L6_2, L7_2, L8_2, L9_2 = L5_2(L6_2, L7_2, L8_2, L9_2)
            L4_2(L5_2, L6_2, L7_2, L8_2, L9_2)
            L4_2 = print
            L5_2 = string
            L5_2 = L5_2.format
            L6_2 = "localUp = vector3(%.3f, %.3f, %.3f),"
            L7_2 = L27_1.up
            L7_2 = L7_2.x
            L8_2 = L27_1.up
            L8_2 = L8_2.y
            L9_2 = L27_1.up
            L9_2 = L9_2.z
            L5_2, L6_2, L7_2, L8_2, L9_2 = L5_2(L6_2, L7_2, L8_2, L9_2)
            L4_2(L5_2, L6_2, L7_2, L8_2, L9_2)
            L4_2 = print
            L5_2 = "^2--- COPY THESE TO YOUR ATTACHMENT TABLE ---^7"
            L4_2(L5_2)
            L4_2 = L15_1
            L5_2 = "Valeurs d'attachement affichées dans la console F8 !"
            L6_2 = "success"
            L4_2(L5_2, L6_2)
            L4_2 = false
            L26_1 = L4_2
            L4_2 = CR3D
            L4_2 = L4_2.DestroyPanel
            L5_2 = L27_1.panelId
            L4_2(L5_2)
            L27_1.panelId = nil
          end
        end
      end
    end
    L1_2 = Wait
    L2_2 = L0_2
    L1_2(L2_2)
  end
end
L28_1(L29_1)
L28_1 = RegisterCommand
L29_1 = Config
L29_1 = L29_1.Commands
L29_1 = L29_1.debug
function L30_1()
  local L0_2, L1_2, L2_2, L3_2, L4_2
  L0_2 = print
  L1_2 = "--- X-RAY DEBUG INFO ---"
  L0_2(L1_2)
  L0_2 = print
  L1_2 = "PANEL_ID: "
  L2_2 = tostring
  L3_2 = L2_1
  L2_2 = L2_2(L3_2)
  L1_2 = L1_2 .. L2_2
  L0_2(L1_2)
  L0_2 = print
  L1_2 = "CURRENT_PATIENT_SRC: "
  L2_2 = tostring
  L3_2 = L8_1
  L2_2 = L2_2(L3_2)
  L1_2 = L1_2 .. L2_2
  L0_2(L1_2)
  L0_2 = print
  L1_2 = "SCANNING: "
  L2_2 = tostring
  L3_2 = L9_1
  L2_2 = L2_2(L3_2)
  L1_2 = L1_2 .. L2_2
  L0_2(L1_2)
  L0_2 = print
  L1_2 = "CURSOR_ACTIVE: "
  L2_2 = tostring
  L3_2 = L4_1
  L2_2 = L2_2(L3_2)
  L1_2 = L1_2 .. L2_2
  L0_2(L1_2)
  L0_2 = GetEntityCoords
  L1_2 = PlayerPedId
  L1_2, L2_2, L3_2, L4_2 = L1_2()
  L0_2 = L0_2(L1_2, L2_2, L3_2, L4_2)
  L1_2 = print
  L2_2 = "Position joueur : "
  L3_2 = tostring
  L4_2 = L0_2
  L3_2 = L3_2(L4_2)
  L2_2 = L2_2 .. L3_2
  L1_2(L2_2)
  L1_2 = print
  L2_2 = "Position config : "
  L3_2 = tostring
  L4_2 = Config
  L4_2 = L4_2.Computer
  L4_2 = L4_2.pos
  L3_2 = L3_2(L4_2)
  L2_2 = L2_2 .. L3_2
  L1_2(L2_2)
  L1_2 = print
  L2_2 = "Distance: "
  L3_2 = tostring
  L4_2 = Config
  L4_2 = L4_2.Computer
  L4_2 = L4_2.pos
  L4_2 = L0_2 - L4_2
  L4_2 = #L4_2
  L3_2 = L3_2(L4_2)
  L2_2 = L2_2 .. L3_2
  L1_2(L2_2)
  L1_2 = print
  L2_2 = "------------------------"
  L1_2(L2_2)
end
L28_1(L29_1, L30_1)
