-- viewmodel.lua: pistola en 1a persona generada en runtime con ProceduralMeshComponent
-- (sin editor de UE5 ni .pak). Malla en pistol_mesh.lua.
local VM = { comp = nil, offset = { X = 32.0, Y = 13.0, Z = -13.0 }, kick = 0 }
local MESH = require("pistol_mesh")

local MATERIAL_CANDIDATES = {
  "/Engine/EngineDebugMaterials/VertexColorMaterial.VertexColorMaterial",
  "/Engine/EngineMaterials/VertexColorViewMode_ColorOnly.VertexColorViewMode_ColorOnly",
}

local function log(m) print("[SlenderHunter/VM] " .. tostring(m) .. "\n") end
local function valid(o) return o ~= nil and o:IsValid() end

local function buildArrays()
  local verts, norms, cols, uvs, tris, tans = {}, {}, {}, {}, {}, {}
  for i, p in ipairs(MESH.v) do
    verts[i] = { X = p[1], Y = p[2], Z = p[3] }
    local n = MESH.n[i]; norms[i] = { X = n[1], Y = n[2], Z = n[3] }
    local c = MESH.c[i]; cols[i] = { R = c[1], G = c[2], B = c[3], A = 1.0 }
    uvs[i] = { X = 0.0, Y = 0.0 }
  end
  for i, t in ipairs(MESH.t) do tris[i] = t end
  return verts, tris, norms, uvs, cols, tans
end

local function findCamera(pawn)
  local cls = StaticFindObject("/Script/Engine.CameraComponent")
  if not valid(cls) then return nil end
  local ok, cam = pcall(function() return pawn:GetComponentByClass(cls) end)
  return (ok and valid(cam)) and cam or nil
end

local function applyMaterial(comp)
  for _, path in ipairs(MATERIAL_CANDIDATES) do
    local m = StaticFindObject(path)
    if valid(m) then comp:SetMaterial(0, m); log("material: " .. path); return end
  end
  log("sin material de vertex color; queda el default (gris). Se ajusta en v0.2")
end

function VM.spawn(pawn)
  if valid(VM.comp) then return true end
  local cls = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
  if not valid(cls) then log("ProceduralMeshComponent no disponible"); return false end
  local cam = findCamera(pawn)
  if not cam then log("no encontre CameraComponent en el pawn (revisar recon)"); return false end

  local xf = { Translation = { X = 0, Y = 0, Z = 0 }, Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
               Scale3D = { X = 1, Y = 1, Z = 1 } }
  local comp = pawn:AddComponentByClass(cls, true, xf, false)
  if not valid(comp) then log("AddComponentByClass fallo"); return false end

  local v, t, n, uv, c, tg = buildArrays()
  comp:CreateMeshSection_LinearColor(0, v, t, n, uv, {}, {}, {}, c, tg, false, false)
  pcall(function() comp:SetCastShadow(false) end)
  pcall(function() comp:SetCollisionEnabled(0) end)
  applyMaterial(comp)

  -- 2 = EAttachmentRule::SnapToTarget
  comp:K2_AttachToComponent(cam, FName("None"), 2, 2, 2, false)
  VM.comp = comp
  VM.place()
  log(("pistola lista (%d verts)"):format(#MESH.v))
  return true
end

function VM.place()
  if not valid(VM.comp) then return end
  local o = VM.offset
  VM.comp:K2_SetRelativeLocationAndRotation(
    { X = o.X - VM.kick * 4.0, Y = o.Y, Z = o.Z + VM.kick * 0.8 },
    { Pitch = VM.kick * 9.0, Yaw = 0.0, Roll = 0.0 }, false, {}, false)
end

function VM.show(visible)
  if valid(VM.comp) then VM.comp:SetVisibility(visible, true) end
end

-- retroceso: sube de golpe y vuelve en ~200 ms
function VM.recoil()
  if not valid(VM.comp) then return end
  VM.kick = 1.0; VM.place()
  local steps = 0
  LoopAsync(16, function()
    steps = steps + 1
    ExecuteInGameThread(function()
      VM.kick = math.max(0, VM.kick - 0.08); VM.place()
    end)
    return VM.kick <= 0 or steps > 30
  end)
end

return VM
