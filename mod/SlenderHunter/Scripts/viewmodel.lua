-- viewmodel.lua v0.2: pistola 1a persona en runtime (ProceduralMeshComponent)
local VM = {
  comp = nil,
  offset = { X = 42.0, Y = 15.0, Z = -15.0 },
  rot    = { Pitch = 0.0, Yaw = -3.0, Roll = 0.0 },
  scale  = 0.85,
  kick = 0.0,
  materials = {}, matIdx = 0, matName = "default",
  loopStarted = false,
}
local MESH = require("pistol_mesh")
local function log(m) print("[SlenderHunter/VM] " .. tostring(m) .. "\n") end
local function valid(o) return o ~= nil and o:IsValid() end

local function buildArrays()
  local verts, norms, cols, uvs, tris = {}, {}, {}, {}, {}
  for i, p in ipairs(MESH.v) do
    verts[i] = { X = p[1], Y = p[2], Z = p[3] }
    local n = MESH.n[i]; norms[i] = { X = n[1], Y = n[2], Z = n[3] }
    local c = MESH.c[i]; cols[i] = { R = c[1], G = c[2], B = c[3], A = 1.0 }
    uvs[i] = { X = 0.0, Y = 0.0 }
  end
  for i, t in ipairs(MESH.t) do tris[i] = t end
  return verts, tris, norms, uvs, cols
end

local function findCamera(pawn)
  local cls = StaticFindObject("/Script/Engine.CameraComponent")
  if not valid(cls) then return nil end
  local ok, cam = pcall(function() return pawn:GetComponentByClass(cls) end)
  return (ok and valid(cam)) and cam or nil
end

-- Junta materiales ya cargados del juego con nombres "oscuros" para ciclar en el menu.
function VM.scanMaterials()
  local pats = { "black", "dark", "metal", "gun", "rubber", "plastic", "iron", "steel", "tire", "asphalt", "rock" }
  local out, seen = {}, {}
  for _, cname in ipairs({ "MaterialInstanceConstant", "Material" }) do
    local list = FindAllOf(cname)
    if list then
      for _, m in ipairs(list) do
        if valid(m) then
          local n = m:GetFName():ToString()
          local ln = n:lower()
          for _, p in ipairs(pats) do
            if ln:find(p, 1, true) and not seen[n] then
              seen[n] = true; out[#out + 1] = { name = n, obj = m }; break
            end
          end
        end
      end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  VM.materials = out
  log(("materiales candidatos: %d"):format(#out))
  return #out
end

function VM.cycleMaterial(dir)
  if #VM.materials == 0 then VM.scanMaterials() end
  if #VM.materials == 0 or not valid(VM.comp) then return "sin materiales" end
  VM.matIdx = (VM.matIdx + (dir or 1) - 1) % #VM.materials + 1
  local m = VM.materials[VM.matIdx]
  if valid(m.obj) then VM.comp:SetMaterial(0, m.obj); VM.matName = m.name end
  log("material -> " .. VM.matName)
  return VM.matName
end

function VM.place()
  if not valid(VM.comp) then return end
  local o, r, k = VM.offset, VM.rot, VM.kick
  VM.comp:K2_SetRelativeLocationAndRotation(
    { X = o.X - k * 3.5, Y = o.Y, Z = o.Z + k * 0.7 },
    { Pitch = r.Pitch + k * 8.0, Yaw = r.Yaw, Roll = r.Roll }, false, {}, false)
end

-- Un solo loop persistente para animaciones (evita crear callbacks por disparo).
local function startLoop()
  if VM.loopStarted then return end
  VM.loopStarted = true
  LoopAsync(16, function()
    if VM.kick > 0 then
      ExecuteInGameThread(function()
        VM.kick = math.max(0.0, VM.kick - 0.09)
        VM.place()
      end)
    end
    return false -- nunca termina
  end)
end

function VM.spawn(pawn)
  if valid(VM.comp) then return true end
  local cls = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
  if not valid(cls) then log("ProceduralMeshComponent no disponible"); return false end
  local cam = findCamera(pawn)
  if not cam then log("no encontre CameraComponent"); return false end
  local xf = { Translation = { X = 0, Y = 0, Z = 0 }, Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
               Scale3D = { X = 1, Y = 1, Z = 1 } }
  local comp = pawn:AddComponentByClass(cls, true, xf, false)
  if not valid(comp) then log("AddComponentByClass fallo"); return false end
  local v, t, n, uv, c = buildArrays()
  comp:CreateMeshSection_LinearColor(0, v, t, n, uv, {}, {}, {}, c, {}, false, false)
  pcall(function() comp:SetCastShadow(false) end)
  pcall(function() comp:SetCollisionEnabled(0) end)
  comp:K2_AttachToComponent(cam, FName("None"), 2, 2, 2, false)
  comp:SetRelativeScale3D({ X = VM.scale, Y = VM.scale, Z = VM.scale })
  VM.comp = comp
  VM.place()
  startLoop()
  if VM.scanMaterials() > 0 then VM.cycleMaterial(1) end
  log(("pistola lista (%d verts)"):format(#MESH.v))
  return true
end

function VM.show(visible) if valid(VM.comp) then VM.comp:SetVisibility(visible, true) end end
function VM.recoil() VM.kick = 1.0; VM.place() end
function VM.reset() VM.comp = nil end -- tras cambio de nivel el componente muere con el pawn

return VM
