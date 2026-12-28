-- menu.lua v0.3: menu limpio dibujado con el HUD del juego
local Menu = { open = false, sel = 1, items = {}, toast = nil, toastUntil = 0, hooked = false }

local C = {
  panel = { R = 0.02, G = 0.02, B = 0.02, A = 0.86 },
  rule  = { R = 1.00, G = 1.00, B = 1.00, A = 0.10 },
  hi    = { R = 1.00, G = 1.00, B = 1.00, A = 0.07 },
  red   = { R = 0.78, G = 0.12, B = 0.10, A = 1.00 },
  text  = { R = 0.90, G = 0.88, B = 0.84, A = 1.00 },
  dim   = { R = 0.50, G = 0.49, B = 0.46, A = 1.00 },
}
local L = { x = 48, y = 72, w = 300, pad = 18, rowH = 24, secH = 30, headH = 46 }

function Menu.setItems(items) Menu.items = items end
function Menu.notify(msg, secs) Menu.toast = msg; Menu.toastUntil = os.clock() + (secs or 1.6) end

local function step(dir)
  local n = #Menu.items
  for _ = 1, n do
    Menu.sel = (Menu.sel - 1 + dir) % n + 1
    if Menu.items[Menu.sel].kind ~= "sep" then return end
  end
end
function Menu.up() step(-1) end
function Menu.down() step(1) end
function Menu.activate(dir)
  local it = Menu.items[Menu.sel]
  if not it or it.kind == "sep" then return end
  if it.kind == "toggle" then it.set(not it.get())
  elseif it.kind == "action" then it.run()
  elseif it.kind == "choice" then it.cycle(dir or 1) end
end
function Menu.toggle()
  Menu.open = not Menu.open
  if Menu.open and (Menu.items[Menu.sel] or {}).kind == "sep" then step(1) end
end

local function height()
  local h = L.headH
  for _, it in ipairs(Menu.items) do h = h + (it.kind == "sep" and L.secH or L.rowH) end
  return h + L.pad
end

local function draw(hud)
  local x, y, w, p = L.x, L.y, L.w, L.pad
  hud:DrawRect(C.panel, x, y, w, height())
  hud:DrawRect(C.red, x, y, w, 2)
  hud:DrawText("SLENDER HUNTER", C.text, x + p, y + 14, nil, 1.0, false)
  hud:DrawText("F1", C.dim, x + w - p - 18, y + 14, nil, 0.9, false)

  local ry = y + L.headH
  for i, it in ipairs(Menu.items) do
    if it.kind == "sep" then
      hud:DrawRect(C.rule, x + p, ry + 10, w - 2 * p, 1)
      hud:DrawText(it.label, C.dim, x + p, ry + 14, nil, 0.75, false)
      ry = ry + L.secH
    else
      local sel = (i == Menu.sel)
      if sel then
        hud:DrawRect(C.hi, x, ry, w, L.rowH)
        hud:DrawRect(C.red, x, ry, 3, L.rowH)
      end
      hud:DrawText(it.label, sel and C.text or C.dim, x + p, ry + 4, nil, 0.95, false)
      local v, col = nil, C.dim
      if it.kind == "toggle" then
        v = it.get() and "ON" or "OFF"; col = it.get() and C.red or C.dim
      elseif it.kind == "choice" then
        v = tostring(it.get()); col = sel and C.text or C.dim
      end
      if v then hud:DrawText(v, col, x + w - p - 40, ry + 4, nil, 0.95, false) end
      ry = ry + L.rowH
    end
  end
end

local function overlay(hud, st)
  if st.armed then
    local t = st.infinite and "--" or tostring(st.ammo)
    hud:DrawText(t, C.text, st.sx - 64, st.sy - 58, nil, 1.4, false)
  end
  if Menu.toast and os.clock() < Menu.toastUntil then
    hud:DrawText(Menu.toast, C.text, 48, st.sy - 58, nil, 0.95, false)
  end
end

function Menu.install(getState, log)
  if Menu.hooked then return true end
  local ok, err = pcall(function()
    RegisterHook("/Script/Engine.HUD:ReceiveDrawHUD", function(ctx, sx, sy)
      local hud, st = ctx:get(), getState()
      st.sx, st.sy = sx:get(), sy:get()
      pcall(overlay, hud, st)
      if Menu.open then
        local okD, e = pcall(draw, hud)
        if not okD then log("draw error: " .. tostring(e)) end
      end
    end)
  end)
  Menu.hooked = ok
  if not ok then log("no pude enganchar el HUD: " .. tostring(err)) end
  return ok
end

return Menu
