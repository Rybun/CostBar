-- CostBar: página de ajustes dentro del panel de EllesmereUI
local ADDON, ns = ...
local f = ns.f

local function DB() return f.db or ns.DEFAULTS end
local function Changed() f:ApplySettings() end

local function Get(key) return function() return DB()[key] end end
local function Set(key) return function(v) DB()[key] = v; Changed() end end

-- Colores guardados como { r, g, b }
local function GetColor(key)
  return function()
    local c = DB()[key]
    return c[1], c[2], c[3], 1
  end
end
local function SetColor(key)
  return function(r, g, b)
    DB()[key] = { r, g, b }
    Changed()
  end
end

local function BuildCost(parent, y)
  local W = EllesmereUI.Widgets
  local _, h
  _, h = W:SectionHeader(parent, "COSTBAR", y); y = y - h
  _, h = W:Toggle(parent, "Activar CostBar", y, Get("enabled"), Set("enabled")); y = y - h

  _, h = W:SectionHeader(parent, "COSTE DE HABILIDAD", y); y = y - h
  _, h = W:Toggle(parent, "Marcar el coste al lanzar una habilidad", y, Get("costFlash"), Set("costFlash"),
    "Al pulsar una habilidad, un recuadro marca en la barra de poder lo que cuesta (maná, ira, energía...). Mientras se lanza un hechizo, y con Golpe heroico o Rajar hasta el siguiente golpe, queda reservado."); y = y - h
  _, h = W:ColorPicker(parent, "Color del recuadro", y, GetColor("costColor"), SetColor("costColor")); y = y - h
  _, h = W:Toggle(parent, "Otro color para lo que falta", y, Get("costShort"), Set("costShort"),
    "Si no te llega, el trozo que falta hasta el coste sale en este color."); y = y - h
  _, h = W:ColorPicker(parent, "Color de lo que falta", y, GetColor("costShortColor"), SetColor("costShortColor")); y = y - h
  _, h = W:Slider(parent, "Duración (s)", y, 0.3, 2, 0.1, Get("costTime"), Set("costTime"),
    "Tiempo en pantalla de las habilidades instantáneas: se mantiene un momento y se desvanece."); y = y - h
  _, h = W:Slider(parent, "Borde difuminado (px)", y, 1, 12, 1, Get("costEdge"), Set("costEdge")); y = y - h
  _, h = W:Slider(parent, "Opacidad del interior (%)", y, 0, 80, 5, Get("costFill"), Set("costFill")); y = y - h

  _, h = W:SectionHeader(parent, "BARRAS", y); y = y - h
  _, h = W:Toggle(parent, "Barra de recursos", y, Get("resourceBar"), Set("resourceBar"),
    "La barra de poder del módulo Resource Bars de EllesmereUI."); y = y - h
  _, h = W:Toggle(parent, "Marco de jugador", y, Get("playerFrame"), Set("playerFrame"),
    "La barra de poder del marco de jugador de EllesmereUI."); y = y - h
  return math.abs(y)
end

local function BuildStance(parent, y)
  local W = EllesmereUI.Widgets
  local _, h
  _, h = W:SectionHeader(parent, "ACTITUD (GUERRERO)", y); y = y - h
  _, h = W:Toggle(parent, "Colorear la barra de ira según la actitud", y, Get("stanceColor"), Set("stanceColor"),
    "Solo con guerrero. Sin actitud se deja el color de EllesmereUI."); y = y - h

  _, h = W:SectionHeader(parent, "COLORES", y); y = y - h
  _, h = W:ColorPicker(parent, "Actitud de batalla", y, GetColor("battle"), SetColor("battle")); y = y - h
  _, h = W:ColorPicker(parent, "Actitud defensiva", y, GetColor("defensive"), SetColor("defensive")); y = y - h
  _, h = W:ColorPicker(parent, "Actitud rabiosa", y, GetColor("berserker"), SetColor("berserker")); y = y - h

  _, h = W:SectionHeader(parent, "ARMAS", y); y = y - h
  _, h = W:Toggle(parent, "Bajar el tono si las armas no tocan", y, Get("checkWeapons"), Set("checkWeapons"),
    "Defensiva: una mano y escudo. Batalla y rabiosa: dos manos o dos armas."); y = y - h
  _, h = W:Slider(parent, "Bajada de tono (%)", y, 0, 80, 5, Get("dim"), Set("dim"),
    "Cuánto se apaga el color con armas que no son las de la actitud."); y = y - h
  return math.abs(y)
end

if EllesmereUI and EllesmereUI.RegisterPlugin then
  EllesmereUI.RegisterPlugin(ADDON, {
    label = "CostBar",
    modules = {
      {
        key = "General",
        title = "CostBar",
        description = "Lo que vas a gastar, marcado en la barra de poder.",
        pages = { "Coste", "Actitud" },
        buildPage = function(pageName, parent, yOffset)
          if pageName == "Actitud" then return BuildStance(parent, yOffset) end
          return BuildCost(parent, yOffset)
        end,
        onReset = function()
          f:ResetDB()
          if EllesmereUI.RefreshPage then EllesmereUI:RefreshPage(true) end
        end,
      },
    },
  })
end

SLASH_COSTBAR1 = "/costbar"
SlashCmdList.COSTBAR = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")
  if msg == "debug" then
    f.debug = not f.debug
    print("|cff66ccffCostBar|r depuración " .. (f.debug and "activada: pulsa una habilidad" or "desactivada"))
  elseif msg == "on" or msg == "off" then
    DB().enabled = (msg == "on")
    Changed()
    print("|cff66ccffCostBar|r " .. (DB().enabled and "activado" or "desactivado"))
  elseif EllesmereUI and EllesmereUI.OpenPlugin and EllesmereUI.OpenPlugin(ADDON) then
    return
  else
    print("|cff66ccffCostBar|r /costbar on | off | debug  (el panel no se abre en combate)")
  end
end
