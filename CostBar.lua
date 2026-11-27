-- CostBar: lo que vas a gastar, marcado en la barra de poder de EllesmereUI.
--   * Recuadro de coste al pulsar una habilidad, con cualquier recurso (maná,
--     ira, energía...): blanco lo que vas a gastar, rojo lo que te falta.
--   * Reserva mientras la habilidad espera: hechizos con tiempo de
--     lanzamiento hasta que terminan, Golpe heroico y Rajar hasta el golpe.
--   * Guerrero: la barra de ira con el color de la actitud
--       Batalla -> amarillo, Defensiva -> azul, Rabiosa -> rojo
--     y bajada de tono si las armas no son las de la actitud
--       Defensiva: una mano + escudo; Batalla / Rabiosa: dos manos o dos armas
-- Tiñe y marca el relleno de las barras de EllesmereUI (barra de recursos y
-- marco de jugador) y lo vuelve a aplicar cada vez que EllesmereUI las repinta.
-- Ajustes en CostBarDB, editables desde el panel de EllesmereUI o /costbar.
-- Antes se llamaba StancePower: sus ajustes se copian la primera vez.
local ADDON, ns = ...

local f = CreateFrame("Frame", "CostBarFrame")
ns.f = f
CostBar = f

local BATALLA, DEFENSIVA, RABIOSA = 2457, 71, 2458
ns.STANCES = { BATALLA, DEFENSIVA, RABIOSA }
ns.STANCE_KEY = { [BATALLA] = "battle", [DEFENSIVA] = "defensive", [RABIOSA] = "berserker" }

-------------------------------------------------------------------------------
--  Ajustes por defecto (se copian a CostBarDB la primera vez)
-------------------------------------------------------------------------------
ns.DEFAULTS = {
  enabled = true,
  stanceColor = true,   -- guerrero: barra de ira con el color de la actitud
  battle = { 1.00, 0.82, 0.00 },     -- amarillo
  defensive = { 0.20, 0.45, 1.00 },  -- azul
  berserker = { 0.90, 0.10, 0.10 },  -- rojo
  checkWeapons = true,
  -- Cuánto se baja el tono con armas que no tocan (0 = nada, 80 = casi gris)
  dim = 40,
  resourceBar = true,   -- barra de recursos de EllesmereUI (ERB_PrimaryBar)
  playerFrame = true,   -- barra de poder del marco de jugador de EllesmereUI
  -- Recuadro con el coste de la habilidad al intentar lanzarla
  costFlash = true,
  costColor = { 1, 1, 1 },
  costShort = true,      -- rojo claro si no llega la ira
  costShortColor = { 1, 0.35, 0.35 },
  costTime = 0.8,        -- segundos en total (se mantiene un poco y se desvanece)
  costEdge = 4,          -- píxeles de borde difuminado
  costFill = 25,         -- opacidad (%) del interior del recuadro
}

local isSecret = issecretvalue or function() return false end
local RAGE = (Enum and Enum.PowerType and Enum.PowerType.Rage) or 1

f.hookedTex = {}   -- textura -> true (enganchada)
f.hookedBar = {}   -- barra -> true (enganchada)
f.texOf = {}       -- textura -> barra a la que pertenece
f.painted = {}     -- barra -> true si le hemos puesto nuestro color

-------------------------------------------------------------------------------
--  Ajustes
-------------------------------------------------------------------------------
local function CopyValue(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = x end
  return t
end

function f:LoadDB()
  -- primera vez con el nombre nuevo: se traen los ajustes de StancePower
  if type(CostBarDB) ~= "table" and type(StancePowerDB) == "table" then
    CostBarDB = CopyValue(StancePowerDB)
    for k, v in pairs(CostBarDB) do CostBarDB[k] = CopyValue(v) end
  end
  CostBarDB = type(CostBarDB) == "table" and CostBarDB or {}
  local db = CostBarDB
  for k, v in pairs(ns.DEFAULTS) do
    if db[k] == nil or type(db[k]) ~= type(v) then db[k] = CopyValue(v) end
  end
  self.db = db
end

function f:ResetDB()
  wipe(CostBarDB)
  self:LoadDB()
  self:ApplySettings()
end

function f:ApplySettings()
  self:Refresh()
end

-------------------------------------------------------------------------------
--  Actitud y armas (la misma lógica que el WeakAura del blasón)
-------------------------------------------------------------------------------
-- Actitud actual: 2457 / 71 / 2458, 0 sin actitud. Si no se puede leer, la última conocida.
function f:ReadStance()
  local form = GetShapeshiftForm()
  if form == nil or isSecret(form) then return self.stance end
  if form == 0 then return 0 end
  local _, _, _, sid = GetShapeshiftFormInfo(form)
  if not isSecret(sid) and (sid == BATALLA or sid == DEFENSIVA or sid == RABIOSA) then
    return sid
  end
  return ns.STANCES[form] or 0
end

-- ¿Las armas son las de la actitud? Si no se puede leer, lo último conocido.
function f:ReadWeaponsOk(stance)
  local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not info then return true end
  local reliable = true
  local function slotType(slot)
    local id = GetInventoryItemID("player", slot)
    if id == nil then return nil end
    if isSecret(id) then reliable = false; return nil end
    local _, _, _, equip = info(id)
    if equip == nil or isSecret(equip) then reliable = false; return nil end
    return equip
  end
  local main, off = slotType(16), slotType(17)
  local oneHand = main == "INVTYPE_WEAPON" or main == "INVTYPE_WEAPONMAINHAND"
  local ok
  if stance == DEFENSIVA then
    ok = oneHand and off == "INVTYPE_SHIELD"                         -- una mano + escudo
  else
    ok = main == "INVTYPE_2HWEAPON"                                   -- dos manos
      or (oneHand and (off == "INVTYPE_WEAPON" or off == "INVTYPE_WEAPONOFFHAND"))  -- o dos armas
  end
  if not reliable then
    if self.weaponsOk == nil then return true end
    return self.weaponsOk
  end
  return ok and true or false
end

-- Color que toca ahora, o nil si no hay que tocar la barra
function f:WantedColor()
  local db = self.db
  if not db or not db.enabled or not db.stanceColor or not self.isWarrior then return nil end
  local key = ns.STANCE_KEY[self.stance or 0]
  if not key then return nil end
  local c = db[key]
  local r, g, b = c[1], c[2], c[3]
  if db.checkWeapons and self.weaponsOk == false then
    -- bajar de tono: quitar saturación y oscurecer un poco
    local k = math.min(math.max((db.dim or 40) / 100, 0), 0.9)
    local gray = 0.299 * r + 0.587 * g + 0.114 * b
    r = (r + (gray - r) * k) * (1 - k * 0.5)
    g = (g + (gray - g) * k) * (1 - k * 0.5)
    b = (b + (gray - b) * k) * (1 - k * 0.5)
  end
  return r, g, b
end

-------------------------------------------------------------------------------
--  Barras de EllesmereUI
-------------------------------------------------------------------------------
-- Barras que se tiñen ahora mismo (solo si muestran ira)
function f:Bars(out)
  wipe(out)
  local db = self.db
  if db.resourceBar then
    local erb = _G.ERB_PrimaryBar
    if type(erb) == "table" and erb.GetStatusBarTexture then out[#out + 1] = erb end
  end
  if db.playerFrame then
    local pf = _G.EllesmereUIUnitFrames_Player
    local power = type(pf) == "table" and pf.Power
    if type(power) == "table" and power.GetStatusBarTexture then out[#out + 1] = power end
  end
  return out
end

local function ShowsRage()
  local pType = UnitPowerType("player")
  if pType == nil or isSecret(pType) then return true end
  return pType == RAGE
end

-- Pinta una barra con nuestro color (relleno de la barra)
function f:Paint(bar)
  local tex = bar:GetStatusBarTexture()
  if not tex then return end
  local r, g, b = self.r, self.g, self.b
  local _, _, _, a = tex:GetVertexColor()
  if a == nil or isSecret(a) then a = 1 end
  self.painting = true
  tex:SetVertexColor(r, g, b, a)
  self.painting = false
  self.painted[bar] = true
end

-- Devuelve la barra al color de EllesmereUI
function f:Release(bar)
  self.painted[bar] = nil
  -- Marco de jugador (oUF): que el propio elemento se repinte
  if type(bar.ForceUpdate) == "function" then
    bar:ForceUpdate()
    return
  end
  -- Barra de recursos: el color de ira de EllesmereUI
  local r, g, b
  if EllesmereUI and EllesmereUI.ResolveUnitPowerColor then
    r, g, b = EllesmereUI.ResolveUnitPowerColor("player")
  end
  local tex = bar:GetStatusBarTexture()
  if tex and r then
    local _, _, _, a = tex:GetVertexColor()
    if a == nil or isSecret(a) then a = 1 end
    self.painting = true
    tex:SetVertexColor(r, g, b, a)
    self.painting = false
  end
end

-- Si EllesmereUI repinta el relleno (umbrales, degradado, cambio de valor...),
-- volvemos a poner el nuestro
local function OnRepaint(obj)
  if f.painting or not f.r then return end
  local bar = f.texOf[obj] or obj
  if f.painted[bar] then f:Paint(bar) end
end

function f:Hook(bar)
  if not self.hookedBar[bar] then
    self.hookedBar[bar] = true
    if type(bar.SetStatusBarColor) == "function" then
      hooksecurefunc(bar, "SetStatusBarColor", OnRepaint)
    end
  end
  local tex = bar:GetStatusBarTexture()
  if tex and not self.hookedTex[tex] then
    self.hookedTex[tex] = true
    self.texOf[tex] = bar
    hooksecurefunc(tex, "SetVertexColor", OnRepaint)
    if type(tex.SetGradient) == "function" then
      hooksecurefunc(tex, "SetGradient", OnRepaint)
    end
  end
end

local barsScratch, current = {}, {}
function f:Refresh()
  if not self.db then return end
  local r, g, b = self:WantedColor()
  if r and not ShowsRage() then r = nil end
  self.r, self.g, self.b = r, g, b
  wipe(current)
  for _, bar in ipairs(self:Bars(barsScratch)) do
    current[bar] = true
    self:Hook(bar)
    if r then self:Paint(bar) elseif self.painted[bar] then self:Release(bar) end
  end
  -- barras que ya no se tiñen (desactivadas en las opciones)
  for bar in pairs(self.painted) do
    if not current[bar] then self:Release(bar) end
  end
end

-- Relee actitud y armas y repinta
function f:Update()
  self.stance = self:ReadStance()
  self.weaponsOk = self:ReadWeaponsOk(self.stance)
  self:Refresh()
end

-- Los cambios de arma llegan por partes: se espera a que se estabilicen
function f:UpdateWeaponsSoon()
  if self.weaponTimer then return end
  self.weaponTimer = true
  C_Timer.After(0.3, function()
    f.weaponTimer = nil
    f:Update()
  end)
end

-------------------------------------------------------------------------------
--  Recuadro con el coste de la habilidad
-------------------------------------------------------------------------------
-- Al intentar lanzar una habilidad se marca al final del relleno de la barra
-- la ira que cuesta: un recuadro blanco translúcido con el borde difuminado
-- hacia dentro, que se mantiene un momento y se desvanece.
-- Si no llega la ira, el recuadro va desde el principio de la barra hasta el
-- coste: tu ira en blanco y lo que falta en el color de "no llega".
-- La posición se fija en el momento de pulsar: no acompaña al relleno cuando
-- la ira baja al gastarla (parecería que resta dos veces).
-- Ejecutar gasta toda la ira: el blanco cubre toda la ira que tengas.
-- Golpe heroico, Rajar y lo que tenga tiempo de lanzamiento quedan reservados
-- (sin desvanecerse) hasta que se ejecutan o se cancelan.
-- La pulsación se detecta en el propio botón (antes de que actúe), en
-- UseAction y en el aviso de lanzamiento (macros), contando una sola vez.
local WHITE = "Interface\\Buttons\\WHITE8X8"
f.costFx = {}   -- barra -> efecto

-- Coste de un hechizo en el recurso que gaste: coste, tipo de recurso.
-- 0 si no cuesta nada, nil si no se puede saber. Si el juego deja leer el
-- coste se guarda, para tenerlo también cuando lo oculte (combate).
f.costCache = {}
local function PowerCost(spellID)
  local getCost = (C_Spell and C_Spell.GetSpellPowerCost) or GetSpellPowerCost
  if not getCost or type(spellID) ~= "number" then return nil end
  local costs = getCost(spellID)
  if costs == nil or isSecret(costs) then
    local c = f.costCache[spellID]
    if c then return c[1], c[2] end
    return nil
  end
  -- primero el recurso que muestra la barra; si no, el primero que tenga
  local shown = UnitPowerType("player")
  if isSecret(shown) then shown = nil end
  local pick
  for _, c in ipairs(costs) do
    if not isSecret(c) and not isSecret(c.type) then
      if c.type == shown then pick = c; break end
      pick = pick or c
    end
  end
  if not pick then
    local c = f.costCache[spellID]
    if c then return c[1], c[2] end
    return nil
  end
  local v = pick.cost or pick.minCost
  if v == nil then return 0, pick.type end
  if isSecret(v) then
    local c = f.costCache[spellID]
    if c and c[2] == pick.type then return c[1], c[2] end
  else
    f.costCache[spellID] = { v, pick.type }
  end
  return v, pick.type
end

-- ID de un hechizo por su nombre ("Desgarrar"); nil si no se encuentra
local function SpellIDByName(name)
  if type(name) ~= "string" or name == "" or isSecret(name) then return nil end
  if C_Spell and C_Spell.GetSpellIDForSpellIdentifier then
    local id = C_Spell.GetSpellIDForSpellIdentifier(name)
    if type(id) == "number" and not isSecret(id) then return id end
  end
  if C_Spell and C_Spell.GetSpellInfo then
    local info = C_Spell.GetSpellInfo(name)
    if type(info) == "table" and type(info.spellID) == "number" and not isSecret(info.spellID) then
      return info.spellID
    end
  end
  if GetSpellInfo then
    local _, _, _, _, _, _, id = GetSpellInfo(name)
    if type(id) == "number" and not isSecret(id) then return id end
  end
  return nil
end

-- Hechizo de "#showtooltip Nombre" en el texto de una macro
local function MacroTooltipSpell(macroIndex)
  if not GetMacroInfo or type(macroIndex) ~= "number" then return nil end
  local _, _, body = GetMacroInfo(macroIndex)
  if type(body) ~= "string" or isSecret(body) then return nil end
  local name = body:match("^%s*#showtooltip[ \t]+([^\r\n]+)")
    or body:match("[\r\n]%s*#showtooltip[ \t]+([^\r\n]+)")
  if not name then return nil end
  name = name:gsub("%s+$", "")
  -- "#showtooltip [cond] Nombre; Otro": se queda con el primero sin condiciones
  name = name:gsub("%b[]", ""):match("^%s*([^;]+)")
  if name then name = name:gsub("^%s+", ""):gsub("%s+$", "") end
  return SpellIDByName(name)
end

-- Hechizo de una macro: el que lanzaría ahora (GetMacroSpell) o, si no se
-- puede saber, el de su #showtooltip
local function MacroSpell(macroIndex)
  if GetMacroSpell and type(macroIndex) == "number" then
    local sid = GetMacroSpell(macroIndex)
    if not isSecret(sid) then
      if type(sid) == "number" then return sid end
      if type(sid) == "string" then
        local id = SpellIDByName(sid)
        if id then return id end
      end
    end
  end
  return MacroTooltipSpell(macroIndex)
end

-- Hechizo de un hueco de barra (también el de una macro)
--   hechizo:  "spell", spellID
--   macro:    "macro", spellID, "spell"  (cliente moderno: ya trae el hechizo)
--             "macro", índice de macro    (formato antiguo)
local function SlotSpell(slot)
  if type(slot) ~= "number" then return nil end
  local kind, id, sub = GetActionInfo(slot)
  if kind == nil or isSecret(kind) or isSecret(id) then return nil end
  if kind == "spell" then return id end
  if kind == "macro" then
    if not isSecret(sub) and sub == "spell" and type(id) == "number" then return id end
    local sid = MacroSpell(id)
    if sid then return sid end
    -- texto del botón = nombre de la macro: por si GetActionInfo no da el índice
    if GetActionText and GetMacroIndexByName then
      local text = GetActionText(slot)
      if type(text) == "string" and not isSecret(text) then
        local index = GetMacroIndexByName(text)
        if type(index) == "number" and index > 0 then return MacroSpell(index) end
      end
    end
  end
  return nil
end

-- Borde con degradado de opacidad (el color va dentro del degradado)
local function GradientEdge(tex, orientation, r, g, b, fromA, toA)
  tex:SetTexture(WHITE)
  tex:SetBlendMode("ADD")
  if CreateColor and tex.SetGradient then
    tex:SetGradient(orientation, CreateColor(r, g, b, fromA), CreateColor(r, g, b, toA))
  elseif tex.SetGradientAlpha then
    tex:SetGradientAlpha(orientation, r, g, b, fromA, r, g, b, toA)
  end
end

-- El recuadro se monta sin comparar ni restar la ira ni el coste (en WoW
-- Forever pueden ser valores secretos, que solo se pueden pasar a una barra):
--   A (lo que vas a gastar): barra propia pegada al borde de tu ira, que se
--     llena hacia atrás con el coste. Lo que se pase del principio se recorta.
--   B (lo que te falta): barra propia desde el principio con el coste, pero
--     recortada para que solo se vea lo que queda por delante de tu ira.
-- Si llega la ira, B no se ve y A marca de (ira - coste) a ira. Si no llega,
-- A cubre tu ira y B sigue hasta el coste: juntas van de 0 al coste.
--
-- Hay dos recuadros por barra:
--   destello: al pulsar. Su borde se fija en ese momento (en píxeles, o con una
--     copia invisible de la barra si la ira es secreta), se mantiene un poco y
--     se desvanece. No se mueve al gastar la ira.
--   reserva: mientras la habilidad espera (Golpe heroico y Rajar hasta el
--     siguiente golpe, o una habilidad con tiempo de lanzamiento). Va pegado
--     al relleno real y se quita en cuanto deja de estar en espera.

-- Habilidades que gastan toda la ira (el blanco cubre toda tu ira)
f.allRage = { ["Ejecutar"] = true, ["Execute"] = true }
f.allRageIDs = { [5308] = true, [20658] = true, [20660] = true, [20661] = true,
  [20662] = true, [25234] = true, [25236] = true, [47470] = true, [47471] = true, [280735] = true }

local IsCurrent = (C_Spell and C_Spell.IsCurrentSpell) or IsCurrentSpell

local function UsesAllRage(id)
  if f.allRageIDs[id] then return true end
  local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id))
    or (GetSpellInfo and GetSpellInfo(id))
  return name ~= nil and not isSecret(name) and f.allRage[name] == true
end

-- true / false; nil si no se puede saber
local function SpellIsCurrent(id)
  if not IsCurrent then return nil end
  local v = IsCurrent(id)
  if isSecret(v) then return nil end
  return v and true or false
end

-- Lados de la barra según su sentido: dónde empieza y dónde acaba el relleno
local function Sides(host)
  local vertical = host.GetOrientation and host:GetOrientation() == "VERTICAL"
  local reverse = host.GetReverseFill and host:GetReverseFill() and true or false
  local first, last
  if vertical then
    first, last = reverse and "TOP" or "BOTTOM", reverse and "BOTTOM" or "TOP"
  else
    first, last = reverse and "RIGHT" or "LEFT", reverse and "LEFT" or "RIGHT"
  end
  return vertical, reverse, first, last
end

-- Las dos esquinas de un lado ("LEFT" -> TOPLEFT y BOTTOMLEFT)
local function Corners(vertical, side)
  if vertical then return side .. "LEFT", side .. "RIGHT" end
  return "TOP" .. side, "BOTTOM" .. side
end

-- Pega el lado `side` de `frame` al lado `toSide` de `rel`
local function Stick(frame, vertical, side, rel, toSide)
  local a1, a2 = Corners(vertical, side)
  local b1, b2 = Corners(vertical, toSide)
  frame:SetPoint(a1, rel, b1)
  frame:SetPoint(a2, rel, b2)
end

local function NewEdges(parent)
  local e = {}
  for _, side in ipairs({ "left", "right", "top", "bottom" }) do
    e[side] = parent:CreateTexture(nil, "OVERLAY")
  end
  return e
end

-- Bordes difuminados hacia dentro, sobre la región `target`
local function StyleEdges(e, target, w, r, g, b)
  for _, t in pairs(e) do t:ClearAllPoints() end
  e.left:SetPoint("TOPLEFT", target, "TOPLEFT")
  e.left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT")
  e.right:SetPoint("TOPRIGHT", target, "TOPRIGHT")
  e.right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT")
  e.top:SetPoint("TOPLEFT", target, "TOPLEFT")
  e.top:SetPoint("TOPRIGHT", target, "TOPRIGHT")
  e.bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT")
  e.bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT")
  e.left:SetWidth(w);  GradientEdge(e.left, "HORIZONTAL", r, g, b, 0.9, 0)
  e.right:SetWidth(w); GradientEdge(e.right, "HORIZONTAL", r, g, b, 0, 0.9)
  -- en vertical, el primer color es el de abajo
  e.top:SetHeight(w);  GradientEdge(e.top, "VERTICAL", r, g, b, 0, 0.9)
  e.bottom:SetHeight(w); GradientEdge(e.bottom, "VERTICAL", r, g, b, 0.9, 0)
end

local function NewSeg(parent)
  local s = CreateFrame("StatusBar", nil, parent)
  s:SetStatusBarTexture(WHITE)
  s:GetStatusBarTexture():SetBlendMode("ADD")
  return s
end

-- Un recuadro (A + B) dentro de `root`
local function NewGroup(root, host)
  local g = { root = root }
  g.segA = NewSeg(root)
  g.edgesA = NewEdges(root)
  g.clipB = CreateFrame("Frame", nil, root)
  g.clipB:SetClipsChildren(true)
  g.segB = NewSeg(g.clipB)
  g.segB:SetAllPoints(host)
  g.edgesB = NewEdges(g.segB)
  return g
end

function f:CostFx(bar)
  local fx = self.costFx[bar]
  if fx then return fx end
  local host = bar:GetStatusBarTexture():GetParent() or bar
  fx = { host = host }
  -- recorte a la barra, por delante de su relleno
  local clip = CreateFrame("Frame", nil, host)
  clip:SetAllPoints(host)
  clip:SetClipsChildren(true)
  clip:SetFrameLevel(host:GetFrameLevel() + 2)

  -- Reserva (no se desvanece)
  local rroot = CreateFrame("Frame", nil, clip)
  rroot:SetAllPoints(clip)
  rroot:Hide()
  fx.res = NewGroup(rroot, host)

  -- Destello (se desvanece)
  local root = CreateFrame("Frame", nil, clip)
  root:SetAllPoints(clip)
  root:Hide()
  -- borde de tu ira al pulsar: en píxeles (mark) o copia invisible (mirror)
  local mark = CreateFrame("Frame", nil, root)
  local mirror = CreateFrame("StatusBar", nil, root)
  mirror:SetAllPoints(host)
  mirror:SetStatusBarTexture(WHITE)
  mirror:SetStatusBarColor(0, 0, 0, 0)
  fx.flash = NewGroup(root, host)

  local ag = root:CreateAnimationGroup()
  local a = ag:CreateAnimation("Alpha")
  a:SetFromAlpha(1)
  a:SetToAlpha(0)
  ag:SetScript("OnFinished", function() root:Hide() end)
  ag:SetScript("OnStop", function() root:SetAlpha(1) end)

  fx.clip, fx.root, fx.mark, fx.mirror, fx.ag, fx.anim = clip, root, mark, mirror, ag, a
  self.costFx[bar] = fx
  return fx
end

-- Coloca un recuadro. `edge`/`edgeSide`: región y lado que marcan tu ira.
-- spendA = lo que se gasta (el coste, o toda la barra si gasta toda la ira),
-- cost = el coste (para lo que falta). Pueden ser secretos: solo van a barras.
local function LayoutGroup(g, host, edge, edgeSide, spendA, cost, mx)
  local vertical, reverse, first, last = Sides(host)
  local orient = vertical and "VERTICAL" or "HORIZONTAL"
  local length = vertical and host:GetHeight() or host:GetWidth()
  if not length or length <= 0 then return false end
  -- A: pegada al borde de tu ira, del largo de la barra, llenándose hacia atrás
  local A = g.segA
  A:ClearAllPoints()
  Stick(A, vertical, last, edge, edgeSide)
  if vertical then A:SetHeight(length) else A:SetWidth(length) end
  A:SetOrientation(orient)
  A:SetReverseFill(not reverse)
  A:SetMinMaxValues(0, mx)
  A:SetValue(spendA)
  -- B: recorte desde el borde de tu ira hasta el final de la barra
  local cb = g.clipB
  cb:ClearAllPoints()
  Stick(cb, vertical, first, edge, edgeSide)
  Stick(cb, vertical, last, host, last)
  local B = g.segB
  B:SetOrientation(orient)
  B:SetReverseFill(reverse)
  B:SetMinMaxValues(0, mx)
  B:SetValue(cost)
  return true
end

function f:StyleGroup(g)
  local db = self.db
  local fillA = (db.costFill or 25) / 100
  local w = db.costEdge or 4
  local c = db.costColor
  local s = db.costShort and db.costShortColor or db.costColor
  g.segA:SetStatusBarColor(c[1], c[2], c[3], fillA)
  g.segB:SetStatusBarColor(s[1], s[2], s[3], fillA)
  StyleEdges(g.edgesA, g.segA:GetStatusBarTexture(), w, c[1], c[2], c[3])
  StyleEdges(g.edgesB, g.segB:GetStatusBarTexture(), w, s[1], s[2], s[3])
end

-- Lectura del recurso `t`: cur, mx y si se pueden usar como números
local function ReadPower(t)
  local cur = UnitPower("player", t)
  local mx = UnitPowerMax("player", t)
  if mx == nil then mx = 100 end
  local ok = not isSecret(cur) and not isSecret(mx) and type(cur) == "number"
    and type(mx) == "number" and mx > 0
  return cur, mx, ok
end

-- Coste de un hechizo y lo que se gasta. Devuelve
--   coste, gasto, recurso, actual, máximo, ¿legible?   (nil si no gasta nada)
local function SpendOf(id)
  local cost, t = PowerCost(id)
  if cost == nil or t == nil then return nil end
  if not isSecret(cost) and cost <= 0 then return nil end
  local cur, mx, ok = ReadPower(t)
  -- Ejecutar gasta toda la ira
  local spend = (t == RAGE and UsesAllRage(id)) and mx or cost
  return cost, spend, t, cur, mx, ok
end

-- ¿La barra muestra este recurso? (si no se puede saber, sí)
local function BarShows(t)
  local shown = UnitPowerType("player")
  if shown == nil or isSecret(shown) then return true end
  return shown == t
end

-- Reserva (Golpe heroico, Rajar, lanzamientos): pegada al relleno real
function f:StartReserve(id)
  local cost, spend, t, cur, mx = SpendOf(id)
  if not cost or not BarShows(t) then return end
  self.reserve = { id = id, cost = cost, t = t, at = GetTime() }
  for _, bar in ipairs(self:Bars(barsScratch)) do
    if bar:IsVisible() and bar:GetStatusBarTexture() then
      local fx = self:CostFx(bar)
      local g = fx.res
      local _, _, _, last = Sides(fx.host)
      if LayoutGroup(g, fx.host, bar:GetStatusBarTexture(), last, spend, cost, mx) then
        self:StyleGroup(g)
        g.root:Show()
        -- el destello de esta misma pulsación sobra: la reserva lo sustituye
        if self.flashID == id then fx.ag:Stop(); fx.root:Hide() end
      end
    end
  end
  self.watch:Show()
end

function f:StopReserve()
  self.reserve = nil
  for _, fx in pairs(self.costFx) do fx.res.root:Hide() end
  self.watch:Hide()
end

-- Vigila la reserva: se quita en cuanto la habilidad deja de estar en espera
f.watch = CreateFrame("Frame")
f.watch:Hide()
f.watch.t = 0
f.watch:SetScript("OnUpdate", function(self, elapsed)
  self.t = self.t + elapsed
  if self.t < 0.05 then return end
  self.t = 0
  local r = f.reserve
  if not r then self:Hide(); return end
  local cur = SpellIsCurrent(r.id)
  -- si no se puede saber, como mucho 10 s
  if cur == false or (cur == nil and GetTime() - r.at > 10) then f:StopReserve() end
end)

-- Distancia en pantalla desde el principio de la barra hasta el principio de
-- `region` (0..length), o nil si el juego no deja leerla
function f:Distance(host, region, vertical, reverse, length)
  local a, b
  if vertical then
    if reverse then a, b = host:GetTop(), region:GetTop() else a, b = region:GetBottom(), host:GetBottom() end
  else
    if reverse then a, b = host:GetRight(), region:GetRight() else a, b = region:GetLeft(), host:GetLeft() end
  end
  if a == nil or b == nil or isSecret(a) or isSecret(b) then return nil end
  return math.min(math.max(a - b, 0), length)
end

-- Destello al pulsar
function f:ShowCost(id)
  local db = self.db
  if not (db and db.enabled and db.costFlash) then return end
  if type(id) ~= "number" or isSecret(id) then return end
  -- ya está reservada (pulsarla otra vez no la gasta dos veces)
  if self.reserve and self.reserve.id == id then return end
  local cost, spend, t, cur, mx, curOk = SpendOf(id)
  if self.debug then
    print(("|cff66ccffCostBar|r hechizo %s coste %s (recurso %s) actual %s / %s%s"):format(tostring(id),
      isSecret(cost) and "(secreto)" or tostring(cost), tostring(t),
      isSecret(cur) and "(secreto)" or tostring(cur), isSecret(mx) and "(secreto)" or tostring(mx),
      (t == RAGE and UsesAllRage(id)) and " (gasta toda la ira)" or ""))
  end
  if not cost then return end
  -- el recuadro va en la barra de ese recurso (p. ej. no en la de energía del druida felino)
  if not BarShows(t) then return end
  -- lo que ya está reservado del mismo recurso no está disponible
  if self.reserve and self.reserve.t ~= t then self:StopReserve() end
  self.flashID, self.lastCost, self.lastCostT = id, id, GetTime()
  -- lo que ya está reservado no está disponible
  local res = self.reserve
  local resCost = res and res.cost
  local total = db.costTime or 0.8
  for _, bar in ipairs(self:Bars(barsScratch)) do
    if bar:IsVisible() and bar:GetStatusBarTexture() then
      local fx = self:CostFx(bar)
      fx.ag:Stop()
      local host = fx.host
      local vertical, reverse, first, last = Sides(host)
      local length = vertical and host:GetHeight() or host:GetWidth()
      local edge, edgeSide
      local avail = cur
      if curOk and resCost and not isSecret(resCost) then avail = math.max(cur - resCost, 0) end
      if curOk and length and length > 0 and (not resCost or not isSecret(resCost)) then
        -- borde en píxeles, fijo desde ahora
        local px = math.min(math.max(avail, 0), mx) / mx * length
        local m = fx.mark
        m:ClearAllPoints()
        Stick(m, vertical, first, host, first)
        if vertical then m:SetHeight(math.max(px, 0.01)) else m:SetWidth(math.max(px, 0.01)) end
        m:Show()
        fx.mirror:Hide()
        edge, edgeSide = m, last
      elseif resCost and fx.res.root:IsShown() then
        -- coste o ira secretos con una reserva: el borde es el principio de la
        -- reserva. Se mide en pantalla para fijarlo; si no se puede, se pega a ella.
        local resTex = fx.res.segA:GetStatusBarTexture()
        local px = self:Distance(host, resTex, vertical, reverse, length)
        if px then
          local m = fx.mark
          m:ClearAllPoints()
          Stick(m, vertical, first, host, first)
          if vertical then m:SetHeight(math.max(px, 0.01)) else m:SetWidth(math.max(px, 0.01)) end
          m:Show()
          edge, edgeSide = m, last
        else
          edge, edgeSide = resTex, first
          fx.mark:Hide()
        end
        fx.mirror:Hide()
      else
        -- ira secreta: copia invisible de la barra congelada con la ira de ahora
        local mr = fx.mirror
        mr:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
        mr:SetReverseFill(reverse)
        mr:SetMinMaxValues(0, mx)
        mr:SetValue(cur)
        mr:Show()
        fx.mark:Hide()
        edge, edgeSide = mr:GetStatusBarTexture(), last
      end
      if LayoutGroup(fx.flash, host, edge, edgeSide, spend, cost, mx) then
        self:StyleGroup(fx.flash)
        fx.root:SetAlpha(1)
        fx.root:Show()
        -- un tercio quieto, el resto desvaneciéndose
        fx.anim:SetStartDelay(total * 0.35)
        fx.anim:SetDuration(total * 0.65)
        fx.ag:Play()
      end
    end
  end
  -- ¿se queda en espera (siguiente golpe, lanzamiento)? Entonces pasa a reserva
  local function check()
    -- los canalizados pagan al empezar: no se reservan
    local channeling = UnitChannelInfo and UnitChannelInfo("player")
    if channeling and not isSecret(channeling) then return end
    if f.flashID == id and not (f.reserve and f.reserve.id == id) and SpellIsCurrent(id) then
      f:StartReserve(id)
    end
  end
  C_Timer.After(0.1, check)
  C_Timer.After(0.3, check)
end

-- Una pulsación: el mismo hechizo dos veces seguidas (tecla abajo y arriba,
-- botón y evento de lanzamiento) cuenta como una
function f:Pressed(id)
  if type(id) ~= "number" or isSecret(id) then return end
  if self.lastCost == id and GetTime() - (self.lastCostT or 0) < 0.3 then return end
  self:ShowCost(id)
end

-- Pulsar un botón de barra (llegue o no la ira)
local function OnUseAction(slot)
  local sid = SlotSpell(slot)
  if sid then f:Pressed(sid) end
end

-- Hueco de un botón de EllesmereUI (atributo "action" o btn.action)
local function ButtonSlot(btn)
  local a = btn.GetAttribute and btn:GetAttribute("action")
  if a ~= nil and not isSecret(a) then a = tonumber(a) else a = nil end
  if not a then
    a = btn.action
    if type(a) ~= "number" or isSecret(a) then a = nil end
  end
  return a
end

-- Antes de que el botón haga su acción: la ira todavía no se ha gastado
local function OnButtonPreClick(btn)
  local slot = ButtonSlot(btn)
  local sid = SlotSpell(slot)
  if f.debug then
    local kind, id, sub = GetActionInfo(slot or 0)
    print(("|cff66ccffCostBar|r botón %s hueco %s: %s %s %s -> hechizo %s"):format(
      btn.GetName and btn:GetName() or "?", tostring(slot), tostring(kind), tostring(id),
      tostring(sub), tostring(sid)))
  end
  if sid then f:Pressed(sid) end
end

f.clickHooked = {}
f.buttonPrefixes = { "EABButton", "ActionButton", "MultiBarBottomLeftButton",
  "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton",
  "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }
function f:HookButtons()
  for _, prefix in ipairs(self.buttonPrefixes) do
    for i = 1, 180 do
      local btn = _G[prefix .. i]
      if type(btn) == "table" and btn.HookScript and not self.clickHooked[btn] then
        self.clickHooked[btn] = true
        btn:HookScript("PreClick", OnButtonPreClick)
      end
    end
  end
end

-- Lanzamientos que no pasan por un botón (macros, /cast...)
function f:OnSpellSent(spellID)
  self:Pressed(spellID)
end

-------------------------------------------------------------------------------
--  Arranque y eventos
-------------------------------------------------------------------------------
function f:Start()
  if self.started then return end
  self.started = true
  local _, class = UnitClass("player")
  self.isWarrior = class == "WARRIOR"
  -- el recuadro de coste vale para todas las clases; el color por actitud,
  -- solo para el guerrero (WantedColor)

  self:RegisterEvent("PLAYER_ENTERING_WORLD")
  self:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
  self:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
  self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
  self:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
  self:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
  if UseAction then hooksecurefunc("UseAction", OnUseAction) end
  self:HookButtons()

  -- Repaso ligero por si EllesmereUI crea o rehace sus barras más tarde
  self.ticks = 0
  self.ticker = C_Timer.NewTicker(1, function()
    f:Refresh()
    -- cada 5 s, botones nuevos (barras de EllesmereUI que se crean más tarde)
    f.ticks = f.ticks + 1
    if f.ticks >= 5 then f.ticks = 0; f:HookButtons() end
  end)
  self:Update()
end

f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")

f:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
  if event == "UNIT_SPELLCAST_SENT" then
    -- unit, target, castGUID, spellID
    self:OnSpellSent(arg4)
  elseif event == "ADDON_LOADED" then
    if arg1 == ADDON then
      self:LoadDB()
      self:UnregisterEvent("ADDON_LOADED")
    end
  elseif event == "PLAYER_LOGIN" then
    if not self.db then self:LoadDB() end
    self:Start()
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    if arg1 == 16 or arg1 == 17 or arg1 == nil then self:UpdateWeaponsSoon() end
  else
    -- cambio de actitud, pantalla de carga o tipo de poder
    self:Update()
    -- EllesmereUI repinta sus barras justo después: una segunda pasada
    C_Timer.After(0.1, function() f:Refresh() end)
  end
end)
