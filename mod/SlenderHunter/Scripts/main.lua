-- SlenderHunter v0.3 - UE4SS Lua (UE 5.3)
-- F1 menu | Flechas navegar | Enter/Der cambiar | Izq atras
-- F5 pistola | Clic disparar | R recargar | Q/E subir/bajar al volar | F9 recon
local Menu = require("menu")
local VM   = require("viewmodel")

local function log(m) print("[SlenderHunter] " .. tostring(m) .. "\n") end
local function valid(o) return o ~= nil and o:IsValid() end
local MODDIR = "ue4ss/Mods/SlenderHunter/"

local CFG = {
  ammoMax = 6, coneDeg = 5.0, maxRange = 6000.0, stunSeconds = 8.0, fireCooldown = 0.45,
  patterns = { "slender", "slendy", "stalker", "faceless", "tallman", "enemy", "creature",
               "monster", "chaser", "hunter_ai", "proxy", "kate", "firebrand" },
  ignore   = { "projectxcharacter_survivor", "spectator", "playercontroller", "camera" },
}

local S = {
  armed = false, ammo = CFG.ammoMax, infinite = false, lastShot = 0,
  speedIdx = 1, jumpIdx = 1, gravIdx = 1, timeIdx = 3,
  god = false, noclip = false, freezeSlender = false,
  base = {}, stunned = {}, targets = {}, lastScan = -10, pawnName = nil,
}
local SPEEDS = { 1.0, 1.5, 2.0, 3.0 }
local JUMPS  = { 1.0, 1.8, 3.0 }
local GRAVS  = { 1.0, 0.5, 0.2 }
local TIMES  = { 0.25, 0.5, 1.0, 1.5, 2.0 }

-- ---------- helpers ----------
local function getPC()
  local pcs = FindAllOf("PlayerController")
  if not pcs then return nil end
  for _, pc in ipairs(pcs) do
    if valid(pc) and pc.Pawn and valid(pc.Pawn) then return pc end
  end
end
local function getPawn() local pc = getPC(); return pc and pc.Pawn or nil end
local function getMove(p)
  local ok, mv = pcall(function() return p.CharacterMovement end)
  return (ok and valid(mv)) and mv or nil
end
local function cname(o)
  local ok, n = pcall(function() return o:GetClass():GetFName():ToString() end)
  return ok and n or "?"
end
local function statics() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end

-- detecta cambio de nivel/pawn: resetea estado dependiente del pawn
local function checkPawnChanged(p)
  local n = p:GetFullName()
  if n ~= S.pawnName then
    S.pawnName = n; S.base = {}; VM.reset()
    if S.armed then VM.spawn(p); VM.show(true) end
  end
end

-- ---------- deteccion de Slender (escaneo amplio de actores, cacheado) ----------
local function isTarget(o)
  local n = cname(o):lower()
  for _, ig in ipairs(CFG.ignore) do if n:find(ig, 1, true) then return false end end
  for _, p in ipairs(CFG.patterns) do if n:find(p, 1, true) then return true end end
  return false
end
local function scanTargets(force)
  if not force and os.clock() - S.lastScan < 2.0 then return S.targets end
  S.lastScan = os.clock()
  local out = {}
  local list = FindAllOf("Actor")
  if list then
    for _, a in ipairs(list) do if valid(a) and isTarget(a) then out[#out + 1] = a end end
  end
  S.targets = out
  return out
end

-- ---------- arma ----------
local function fwd(r)
  local p, y = math.rad(r.Pitch), math.rad(r.Yaw)
  return { X = math.cos(p) * math.cos(y), Y = math.cos(p) * math.sin(y), Z = math.sin(p) }
end

local function stun(a)
  local key = a:GetFullName()
  if S.stunned[key] then return end
  S.stunned[key] = true
  pcall(function() a.CustomTimeDilation = 0.0 end)
  pcall(function() a:SetActorHiddenInGame(true) end)
  pcall(function() a:SetActorEnableCollision(false) end)
  Menu.notify("Impacto", 1.2)
  ExecuteWithDelay(math.floor(CFG.stunSeconds * 1000), function()
    ExecuteInGameThread(function()
      if valid(a) then
        pcall(function() a.CustomTimeDilation = S.freezeSlender and 0.0 or 1.0 end)
        pcall(function() a:SetActorHiddenInGame(false) end)
        pcall(function() a:SetActorEnableCollision(true) end)
      end
      S.stunned[key] = nil
      Menu.notify("Ha vuelto", 1.6)
    end)
  end)
end

local function shoot()
  if not S.armed or Menu.open then return end
  local t = os.clock()
  if t - S.lastShot < CFG.fireCooldown then return end
  if not S.infinite and S.ammo <= 0 then Menu.notify("Sin balas  -  R para recargar", 1.4); return end
  S.lastShot = t
  if not S.infinite then S.ammo = S.ammo - 1 end
  VM.recoil()
  local pc = getPC(); if not pc then return end
  local cam = pc.PlayerCameraManager; if not valid(cam) then return end
  local loc, f = cam:GetCameraLocation(), fwd(cam:GetCameraRotation())
  local cosC = math.cos(math.rad(CFG.coneDeg))
  local best, bd = nil, math.huge
  for _, a in ipairs(scanTargets(false)) do
    if valid(a) then
      local ok, p = pcall(function() return a:K2_GetActorLocation() end)
      if ok then
        local dx, dy, dz = p.X - loc.X, p.Y - loc.Y, p.Z + 60 - loc.Z
        local d = math.sqrt(dx * dx + dy * dy + dz * dz)
        if d > 1 and d <= CFG.maxRange and (f.X * dx + f.Y * dy + f.Z * dz) / d >= cosC and d < bd then
          best, bd = a, d
        end
      end
    end
  end
  if best then stun(best) end
end

local function setArmed(v)
  S.armed = v
  ExecuteInGameThread(function()
    local p = getPawn()
    if p and v then checkPawnChanged(p); VM.spawn(p) end
    VM.show(v)
  end)
end

-- ---------- jugador ----------
local function applyMove()
  local p = getPawn(); if not p then return end
  checkPawnChanged(p)
  local mv = getMove(p); if not mv then log("sin CharacterMovement"); return end
  S.base.walk = S.base.walk or mv.MaxWalkSpeed
  S.base.jump = S.base.jump or mv.JumpZVelocity
  S.base.grav = S.base.grav or mv.GravityScale
  S.base.fly  = S.base.fly or mv.MaxFlySpeed
  mv.MaxWalkSpeed  = S.base.walk * SPEEDS[S.speedIdx]
  mv.MaxFlySpeed   = math.max(S.base.fly, 600) * SPEEDS[S.speedIdx]
  mv.JumpZVelocity = S.base.jump * JUMPS[S.jumpIdx]
  mv.GravityScale  = S.base.grav * GRAVS[S.gravIdx]
end

local function applyGod()
  local p = getPawn(); if not p then return end
  pcall(function() p.bCanBeDamaged = not S.god end)
end

local function applyNoclip()
  local p = getPawn(); if not p then return end
  local mv = getMove(p); if not mv then return end
  if S.noclip then
    mv:SetMovementMode(5, 0) -- MOVE_Flying
    p:SetActorEnableCollision(false)
  else
    p:SetActorEnableCollision(true)
    mv:SetMovementMode(1, 0) -- MOVE_Walking
  end
  applyMove()
end

local function nudgeZ(dz)
  if not S.noclip then return end
  ExecuteInGameThread(function()
    local p = getPawn(); if not p then return end
    local l = p:K2_GetActorLocation()
    p:K2_SetActorLocation({ X = l.X, Y = l.Y, Z = l.Z + dz }, false, {}, true)
  end)
end

local function applyTime()
  local p = getPawn(); local gs = statics()
  if p and valid(gs) then gs:SetGlobalTimeDilation(p, TIMES[S.timeIdx]) end
end

-- congelar slender: mantenido por un loop ligero
LoopAsync(500, function()
  if S.freezeSlender then
    ExecuteInGameThread(function()
      for _, a in ipairs(scanTargets(false)) do
        if valid(a) then pcall(function() a.CustomTimeDilation = 0.0 end) end
      end
    end)
  end
  return false
end)

local function setFreeze(v)
  S.freezeSlender = v
  if not v then
    ExecuteInGameThread(function()
      for _, a in ipairs(scanTargets(true)) do
        if valid(a) and not S.stunned[a:GetFullName()] then pcall(function() a.CustomTimeDilation = 1.0 end) end
      end
    end)
  end
end

-- ---------- recon / dumps a archivo ----------
local function writeFile(name, lines)
  local f = io.open(MODDIR .. name, "w")
  if not f then log("no pude escribir " .. name); return false end
  f:write(table.concat(lines, "\n")); f:close(); return true
end

local function dumpPlayer()
  local p = getPawn(); if not p then return end
  local lines = { "PAWN " .. p:GetFullName(), "" }
  local cls = p:GetClass()
  while valid(cls) do
    lines[#lines + 1] = "== " .. cls:GetFullName()
    pcall(function()
      cls:ForEachProperty(function(prop)
        lines[#lines + 1] = ("  %-48s %s"):format(prop:GetFName():ToString(), prop:GetClass():GetFName():ToString())
      end)
    end)
    local ok, sup = pcall(function() return cls:GetSuperStruct() end)
    cls = ok and sup or nil
    if valid(cls) and cls:GetFName():ToString() == "Actor" then break end
  end
  writeFile("dump_player.txt", lines)
end

local function dumpActors()
  local counts, lines = {}, {}
  local list = FindAllOf("Actor")
  if list then
    for _, a in ipairs(list) do
      if valid(a) then local n = cname(a); counts[n] = (counts[n] or 0) + 1 end
    end
  end
  for n, c in pairs(counts) do lines[#lines + 1] = ("%4d  %s"):format(c, n) end
  table.sort(lines)
  writeFile("dump_actors.txt", lines)
  return #lines
end

local function recon()
  ExecuteInGameThread(function()
    dumpPlayer()
    local n = dumpActors()
    local t = scanTargets(true)
    log(("recon: %d clases, %d objetivos"):format(n, #t))
    for _, a in ipairs(t) do log("objetivo: " .. a:GetFullName()) end
  end)
end

-- ---------- items del menu ----------
local function choice(label, arr, getIdx, setIdx, fmt, apply)
  return { kind = "choice", label = label,
    get = function() return (fmt or "x%g"):format(arr[getIdx()]) end,
    cycle = function(d) setIdx((getIdx() - 1 + d) % #arr + 1); ExecuteInGameThread(apply) end }
end

Menu.setItems({
  { kind = "sep", label = "JUGADOR" },
  { kind = "toggle", label = "Inmortal", get = function() return S.god end,
    set = function(v) S.god = v; ExecuteInGameThread(applyGod) end },
  choice("Velocidad", SPEEDS, function() return S.speedIdx end, function(i) S.speedIdx = i end, nil, applyMove),
  choice("Salto", JUMPS, function() return S.jumpIdx end, function(i) S.jumpIdx = i end, nil, applyMove),
  { kind = "toggle", label = "Volar", get = function() return S.noclip end,
    set = function(v) S.noclip = v; ExecuteInGameThread(applyNoclip) end },

  { kind = "sep", label = "ARMA" },
  { kind = "toggle", label = "Pistola", get = function() return S.armed end, set = setArmed },
  { kind = "toggle", label = "Balas infinitas", get = function() return S.infinite end,
    set = function(v) S.infinite = v end },

  { kind = "sep", label = "MUNDO" },
  { kind = "toggle", label = "Congelar a Slender", get = function() return S.freezeSlender end, set = setFreeze },
  choice("Tiempo", TIMES, function() return S.timeIdx end, function(i) S.timeIdx = i end, nil, applyTime),
})

-- ---------- teclas ----------
RegisterKeyBind(Key.F1, function() Menu.toggle() end)
RegisterKeyBind(Key.UP_ARROW, function() if Menu.open then Menu.up() end end)
RegisterKeyBind(Key.DOWN_ARROW, function() if Menu.open then Menu.down() end end)
RegisterKeyBind(Key.RETURN, function() if Menu.open then Menu.activate(1) end end)
RegisterKeyBind(Key.RIGHT_ARROW, function() if Menu.open then Menu.activate(1) end end)
RegisterKeyBind(Key.LEFT_ARROW, function() if Menu.open then Menu.activate(-1) end end)
RegisterKeyBind(Key.BACKSPACE, function() if Menu.open then Menu.toggle() end end)
RegisterKeyBind(Key.F5, function() setArmed(not S.armed) end)
RegisterKeyBind(Key.R, function() if S.armed and not S.infinite then S.ammo = CFG.ammoMax end end)
RegisterKeyBind(Key.F9, recon) -- recon oculto (dump a archivo)
RegisterKeyBind(Key.LEFT_MOUSE_BUTTON, function() ExecuteInGameThread(shoot) end)
RegisterKeyBind(Key.Q, function() nudgeZ(120) end)
RegisterKeyBind(Key.E, function() nudgeZ(-120) end)

Menu.install(function()
  return { armed = S.armed, ammo = S.ammo, ammoMax = CFG.ammoMax, infinite = S.infinite }
end, log)

log("v0.3 cargado. F1 = menu")
