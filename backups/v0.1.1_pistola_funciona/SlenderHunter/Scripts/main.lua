-- SlenderHunter v0.1.1 (fase 1 + viewmodel runtime) - UE4SS Lua
-- Teclas:
--   F2  : mostrar/ocultar menu (en la consola de UE4SS)
--   F5  : arma ON/OFF       | Clic izq: disparar
--   F6  : velocidad x1/x1.6/x2.2
--   F7  : recargar municion
--   F9  : RECON -> vuelca actores candidatos al log (UE4SS.log)
local CFG = {
  ammoMax      = 6,
  coneDeg      = 5.0,    -- tolerancia de punteria (grados)
  maxRange     = 6000.0, -- unidades UE (cm) = 60 m
  stunSeconds  = 8.0,
  fireCooldown = 0.6,
  slenderPatterns = { "slender", "slendy", "stalker", "faceless", "tall" },
}

local S = { armed = false, ammo = CFG.ammoMax, lastShot = 0, speedIdx = 1,
            baseSpeed = nil, stunned = {} }
local SPEEDS = { 1.0, 1.6, 2.2 }
local VM = require("viewmodel")

local function log(msg) print("[SlenderHunter] " .. tostring(msg) .. "\n") end
local function now() return os.clock() end

local function valid(o) return o ~= nil and o:IsValid() end

local function className(o)
  local ok, n = pcall(function() return o:GetClass():GetFName():ToString() end)
  return ok and n or "?"
end

local function getPC()
  local pcs = FindAllOf("PlayerController")
  if not pcs then return nil end
  for _, pc in ipairs(pcs) do
    if valid(pc) and pc.Pawn and valid(pc.Pawn) then return pc end
  end
  return nil
end

local function matchesSlender(o)
  local n = className(o):lower()
  for _, p in ipairs(CFG.slenderPatterns) do
    if n:find(p, 1, true) then return true end
  end
  return false
end

local function findSlenders(myPawn)
  local out = {}
  for _, base in ipairs({ "Character", "Pawn" }) do
    local list = FindAllOf(base)
    if list then
      for _, a in ipairs(list) do
        if valid(a) and a ~= myPawn and matchesSlender(a) then out[#out + 1] = a end
      end
    end
    if #out > 0 then break end
  end
  return out
end

-- Vector helpers
local function forwardFromRot(r)
  local p, y = math.rad(r.Pitch), math.rad(r.Yaw)
  return { X = math.cos(p) * math.cos(y), Y = math.cos(p) * math.sin(y), Z = math.sin(p) }
end
local function sub(a, b) return { X = a.X - b.X, Y = a.Y - b.Y, Z = a.Z - b.Z } end
local function len(v) return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
local function dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end

local function stun(actor)
  local key = actor:GetFullName()
  if S.stunned[key] then return end
  S.stunned[key] = true
  pcall(function() actor.CustomTimeDilation = 0.0 end)
  pcall(function() actor:SetActorHiddenInGame(true) end)
  pcall(function() actor:SetActorEnableCollision(false) end)
  log(("Impacto: %s aturdido %.0fs"):format(className(actor), CFG.stunSeconds))
  ExecuteWithDelay(math.floor(CFG.stunSeconds * 1000), function()
    ExecuteInGameThread(function()
      if valid(actor) then
        pcall(function() actor.CustomTimeDilation = 1.0 end)
        pcall(function() actor:SetActorHiddenInGame(false) end)
        pcall(function() actor:SetActorEnableCollision(true) end)
      end
      S.stunned[key] = nil
      log("El aturdimiento se acabo. Corre.")
    end)
  end)
end

local function shoot()
  if not S.armed then return end
  local t = now()
  if t - S.lastShot < CFG.fireCooldown then return end
  if S.ammo <= 0 then log("*click* sin balas (F7 recarga)"); return end
  S.lastShot = t
  S.ammo = S.ammo - 1

  local pc = getPC(); if not pc then return end
  local cam = pc.PlayerCameraManager; if not valid(cam) then return end
  local loc = cam:GetCameraLocation()
  local fwd = forwardFromRot(cam:GetCameraRotation())
  local cosCone = math.cos(math.rad(CFG.coneDeg))

  local best, bestD = nil, math.huge
  for _, a in ipairs(findSlenders(pc.Pawn)) do
    local okL, aLoc = pcall(function() return a:K2_GetActorLocation() end)
    if okL then
      -- apuntar al torso/cabeza (~ +60cm del pivote)
      local to = sub({ X = aLoc.X, Y = aLoc.Y, Z = aLoc.Z + 60 }, loc)
      local d = len(to)
      if d > 1 and d <= CFG.maxRange then
        local c = dot(fwd, { X = to.X / d, Y = to.Y / d, Z = to.Z / d })
        if c >= cosCone and d < bestD then best, bestD = a, d end
      end
    end
  end
  VM.recoil()
  log(("BANG  [%d/%d]"):format(S.ammo, CFG.ammoMax))
  if best then stun(best) end
end

local function applySpeed()
  local pc = getPC(); if not pc then return end
  local ok, mv = pcall(function() return pc.Pawn.CharacterMovement end)
  if not ok or not valid(mv) then log("Pawn sin CharacterMovement"); return end
  if not S.baseSpeed then S.baseSpeed = mv.MaxWalkSpeed end
  mv.MaxWalkSpeed = S.baseSpeed * SPEEDS[S.speedIdx]
  log(("Velocidad x%.1f"):format(SPEEDS[S.speedIdx]))
end

local function menu()
  log("==================================")
  log("   S L E N D E R   H U N T E R")
  log("==================================")
  log(("  [F5] Arma ........ %s"):format(S.armed and "ON" or "OFF"))
  log(("  [ ]  Municion .... %d/%d  (F7)"):format(S.ammo, CFG.ammoMax))
  log(("  [F6] Velocidad ... x%.1f"):format(SPEEDS[S.speedIdx]))
  log("  [F9] Recon (volcado al log)")
  log("==================================")
end

local function recon()
  local pc = getPC()
  log("---- RECON ----")
  if pc then
    log("PC: " .. pc:GetFullName())
    log("Pawn: " .. pc.Pawn:GetFullName())
  end
  local seen = {}
  for _, base in ipairs({ "Character", "Pawn", "AIController" }) do
    local list = FindAllOf(base)
    if list then
      for _, a in ipairs(list) do
        if valid(a) then
          local n = a:GetFullName()
          if not seen[n] then seen[n] = true; log(base .. " | " .. n) end
        end
      end
    end
  end
  local hits = findSlenders(pc and pc.Pawn)
  log(("Candidatos Slender detectados: %d"):format(#hits))
  log("---- FIN RECON ----")
end

RegisterKeyBind(Key.F2, function() ExecuteInGameThread(menu) end)
RegisterKeyBind(Key.F5, function()
  S.armed = not S.armed
  ExecuteInGameThread(function()
    if S.armed then
      local pc = getPC()
      if pc then VM.spawn(pc.Pawn) end
    end
    VM.show(S.armed)
  end)
  log("Arma " .. (S.armed and "EQUIPADA" or "guardada"))
end)
RegisterKeyBind(Key.F6, function()
  S.speedIdx = S.speedIdx % #SPEEDS + 1; ExecuteInGameThread(applySpeed)
end)
RegisterKeyBind(Key.F7, function() S.ammo = CFG.ammoMax; log("Recargado") end)
RegisterKeyBind(Key.F9, function() ExecuteInGameThread(recon) end)
RegisterKeyBind(Key.LEFT_MOUSE_BUTTON, function() ExecuteInGameThread(shoot) end)

log("v0.1 cargado. F2 = menu, F9 = recon")
