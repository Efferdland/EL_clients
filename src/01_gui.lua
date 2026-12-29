-- Oberflaeche: rechte Spalte mit einer Zeile Balken, einer Knopfzeile,
-- Karte und Ebenen-Fenster. Karte und Ebenen lassen sich tauschen und
-- einzeln in ein eigenes Fenster abkoppeln.

EL.gui = EL.gui or {}
local G = EL.gui

G.width = 0.32   -- Anteil der rechten Spalte am Fenster
G.narrowWidth = 150   -- Breite in Pixeln, wenn Karte und Ebenen abgekoppelt sind
-- Bei jeder Aenderung am Aufbau hochzaehlen: EL bleibt beim Paket-Update
-- erhalten, sonst wuerde nur die alte Oberflaeche wieder eingeblendet.
G.layout = 7

function G.resize()
  if G.right and not G.hidden then
    local w = getMainWindowSize()
    setBorderRight(G.narrow and G.narrowWidth or math.floor(w * G.width))
    if G.expUpdate then
      G.expUpdate()  -- Text haengt von der Breite ab
    end
  end
end

local function gauge(name, parent, r, g, b)
  local gg = Geyser.Gauge:new({ name = "EL." .. name }, parent)
  gg.front:setStyleSheet(string.format(
    "background-color: rgb(%d,%d,%d); border-radius: 3px; margin: 1px;", r, g, b))
  gg.back:setStyleSheet(string.format(
    "background-color: rgb(%d,%d,%d); border-radius: 3px; margin: 1px;",
    math.floor(r / 4), math.floor(g / 4), math.floor(b / 4)))
  gg.text:setStyleSheet("color: white; font-weight: bold;")
  return gg
end

-- Legende der Raumbuchstaben unter der Karte (Farben wie EL.map.symColors)
local function legendText()
  local items = {
    { "k", "Kneipe" }, { "l", "Laden" }, { "p", "Post" },
    { "g", "Gilde" }, { "h", "Haus" }, { "a", "Transporter" },
  }
  local parts = {}
  for _, it in ipairs(items) do
    local c = EL.map and EL.map.symColors and EL.map.symColors[it[1]]
    local bg = c and string.format("rgb(%d,%d,%d)", c[2], c[3], c[4]) or "grey"
    parts[#parts + 1] = string.format(
      "<span style='background-color:%s; color:black;'>&nbsp;%s&nbsp;</span> %s",
      bg, it[1], it[2])
  end
  return "<center>" .. table.concat(parts, "&nbsp; ")
         .. "&nbsp; Gross: Sehertor</center>"
end

-- Anordnung, liegt im Mudlet-Profil und uebersteht so auch Paket-Updates:
-- tausch = Ebenen oben, karte/ebenen = in eigenem Fenster,
-- schrift = Schriftgroesse der Ebenen, fenster = Platz der eigenen Fenster
local function stateFile()
  return getMudletHomeDir() .. "/efferdland_fenster.lua"
end

local function loadState()
  local t = {}
  if io.exists(stateFile()) then
    pcall(table.load, stateFile(), t)
  end
  G.state = {
    tausch = t.tausch == true,
    karte  = t.karte == true,
    ebenen = t.ebenen == true,
    schrift = tonumber(t.schrift),
    fenster = type(t.fenster) == "table" and t.fenster or {},
  }
end

function G.saveState()
  pcall(table.save, stateFile(), G.state)
end

-- Unter Balken und Knopfzeile bleiben 90% der Spalte fuer Karte und Ebenen.
local TOP, FULL = 10, 90
local PANES = {
  karte  = { box = "mapBox",  title = "Karte",  share = 55, x = 80,  y = 80 },
  ebenen = { box = "chatBox", title = "Ebenen", share = 35, x = 140, y = 140 },
}

local function place(pane, parent, y, height)
  local box = G[pane.box]
  if box.container ~= parent then
    box:changeContainer(parent)
  end
  box:move(0, y .. "%")
  box:resize("100%", type(height) == "number" and height .. "%" or height)
end

-- Platz und Groesse der offenen eigenen Fenster merken. Mudlet vergisst
-- sie beim Ausblenden. Auslesen geht erst ab Mudlet 5.0, davor gehen die
-- Fenster immer an der Startposition auf.
function G.rememberWindows()
  if not (getWindowGeometry and G.state) then
    return
  end
  G.state.fenster = G.state.fenster or {}
  for key, win in pairs(G.win or {}) do
    if G.state[key] and windowVisible(win.name) then
      local x, y, w, h = getWindowGeometry(win.name)
      if tonumber(x) and tonumber(y) and (tonumber(w) or 0) > 50
         and (tonumber(h) or 0) > 50 then
        G.state.fenster[key] = { x, y, w, h }
      end
    end
  end
  G.saveState()
end

-- Eingabezeile unten im abgekoppelten Kartenfenster, zum Laufen ohne
-- Fensterwechsel. Wirkt wie die Haupteingabe, auch mit Aliasen.
-- Liefert false, wenn dieses Mudlet keine eigenen Eingabezeilen kennt.
G.inputHeight = 28

function G.buildMapInput(win)
  if not Geyser.CommandLine then
    return false
  end
  if not G.mapInput then
    G.mapInput = Geyser.CommandLine:new({
      name = "EL.karte.eingabe", x = 0, y = "-" .. G.inputHeight .. "px",
      width = "100%", height = G.inputHeight .. "px",
    }, win)
    G.mapInput:setAction(function(text) G.mapSend(text) end)
  end
  if G.mapInput.setPlaceholder then
    pcall(G.mapInput.setPlaceholder, G.mapInput, "Befehl ans Spiel, z.B. n")
  end
  return true
end

function G.mapSend(text)
  text = text or ""
  G.mapInput:clear()
  if text == "" then
    send("", false)   -- nur Enter, z.B. zum Weiterblaettern
  else
    expandAlias(text)
  end
end

local function floatPane(key)
  local pane = PANES[key]
  G.win = G.win or {}
  if not G.win[key] then
    -- ohne restoreLayout: sonst dockt Mudlet das Fenster rechts an
    G.win[key] = Geyser.UserWindow:new({
      name = "EL.fenster." .. key, titleText = "Efferdland: " .. pane.title,
      x = pane.x, y = pane.y, width = 500, height = 450,
      dockPosition = "floating",
    })
  end
  local win = G.win[key]
  win:show()
  if G[pane.box].container ~= win then
    -- frisch abgekoppelt: frei schwebend an den gemerkten Platz, sonst an
    -- die Startposition
    local pos = G.state.fenster and G.state.fenster[key]
    win:setDockPosition("floating")
    win:move(pane.x, pane.y)
    win:resize(pos and pos[3] or 500, pos and pos[4] or 450)
    if pos then
      -- nicht ueber Geyser: dort hiessen Werte unter 0 "vom rechten Rand",
      -- bei mehreren Bildschirmen sind sie aber moeglich
      moveWindow(win.name, pos[1], pos[2])
    end
  end
  local height = 100
  if key == "ebenen" and EL.chat and EL.chat.buildInput
     and EL.chat.buildInput(win) then
    height = "-" .. EL.chat.inputHeight .. "px"   -- Platz fuer die Eingabezeile
  elseif key == "karte" and G.buildMapInput(win) then
    height = "-" .. G.inputHeight .. "px"
  end
  place(pane, win, 0, height)
end

local function updateButtons()
  G.btnNow:setStyleSheet(G.styleBtn)
  G.btnNow:echo("<center>Was nun?</center>")
  -- Tauschen geht nur, wenn beide in der Spalte sind. Sonst holt der Knopf
  -- die eigenen Fenster zurueck auf den Bildschirm.
  local both = not (G.state.karte or G.state.ebenen)
  G.btnSwap:setStyleSheet(G.styleBtn)
  G.btnSwap:echo("<center>" .. (both and "Tauschen" or "Fenster holen")
                 .. "</center>")
  for key, btn in pairs({ karte = G.btnMap, ebenen = G.btnChat }) do
    btn:setStyleSheet(G.styleBtn)
    btn:echo("<center>" .. PANES[key].title
             .. (G.state[key] and " zurück" or " abkoppeln") .. "</center>")
  end
end

-- Balken und Knoepfe: normal drei Balken nebeneinander, darunter die
-- Erfahrungspunkte ueber die volle Breite und dann vier Knoepfe.
-- Sind Karte und Ebenen beide abgekoppelt, wird die Spalte schmal, und
-- alles steht untereinander.
local function arrangeBars()
  G.narrow = G.state.karte and G.state.ebenen
  local bars = { G.hp, G.sp, G.gift, G.ep, G.btnNow, G.btnSwap, G.btnMap, G.btnChat }
  if G.narrow then
    G.right:move("-" .. G.narrowWidth .. "px", 0)
    G.right:resize(G.narrowWidth .. "px", "100%")
    for i, b in ipairs(bars) do
      b:move(0, (i - 1) * 30 .. "px")
      b:resize("100%", "28px")
    end
  else
    local pct = math.floor(G.width * 100) .. "%"
    G.right:move("-" .. pct, 0)
    G.right:resize(pct, "100%")
    for i, b in ipairs(bars) do
      if i <= 3 then
        b:move((i - 1) * 33 .. "%", "0%")
        b:resize(i == 3 and "34%" or "33%", "4%")
      elseif i == 4 then
        b:move("0%", "4%")
        b:resize("100%", "3%")
      else
        b:move((i - 5) * 25 .. "%", "7%")
        b:resize("25%", "3%")
      end
    end
  end
  G.resize()
end

-- Karte und Ebenen nach G.state anordnen
function G.arrange()
  local st = G.state
  for key in pairs(PANES) do
    if st[key] then
      local ok, err = pcall(floatPane, key)
      if not ok then
        st[key] = false
        cecho("\n<red>[Efferdland] Eigenes Fenster nicht moeglich: "
              .. tostring(err) .. "\n")
      end
    end
  end
  arrangeBars()
  local y = TOP
  for _, key in ipairs(st.tausch and { "ebenen", "karte" } or { "karte", "ebenen" }) do
    if not st[key] then
      local other = key == "karte" and "ebenen" or "karte"
      local height = st[other] and FULL or PANES[key].share
      place(PANES[key], G.right, y, height)
      y = y + height
      if G.win and G.win[key] then
        G.win[key]:hide()
      end
    end
  end
  -- nach dem Umhaengen nur den aktiven Reiter zeigen
  if EL.chat and EL.chat.tabs then
    EL.chat.switch(EL.chat.active)
  end
  updateButtons()
end

-- Eigene Fenster sichtbar neben die linke obere Ecke von Mudlet stellen.
-- Mudlet verraet weder seinen Platz auf dem Bildschirm noch die Groesse der
-- Bildschirme. Ein neues Hilfsfenster, das kurz links angedockt und dann
-- geloest wird, bleibt aber an seinem Platz stehen, und den kann man ab
-- Mudlet 5.0 auslesen. Aeltere Mudlets nehmen die Startposition.
function G.fetchWindows(keys)
  local function put(x, y)
    for i, key in ipairs(keys) do
      local win = G.win and G.win[key]
      if win and G.state[key] then
        win:show()
        win:setDockPosition("floating")
        win:resize(500, 450)
        -- nicht ueber Geyser, siehe floatPane()
        moveWindow(win.name, x and x + i * 60 or PANES[key].x,
                   y and y + i * 60 or PANES[key].y)
      end
    end
    G.rememberWindows()
  end
  if not getWindowGeometry then
    put()
    return
  end
  -- jedes Mal ein neuer Name: Nur beim ersten Loesen bleibt der Platz gleich
  G.probe = (G.probe or 0) + 1
  local probe = "EL.fenster.suche" .. G.probe
  openUserWindow(probe, false, true, "left")
  tempTimer(0.1, function()
    openUserWindow(probe, false, true, "floating")
    local x, y = getWindowGeometry(probe)
    closeUserWindow(probe)
    put(tonumber(x), tonumber(y))
  end)
end

-- Gemerkte Plaetze vergessen, z.B. wenn ein Bildschirm fehlt
function G.resetWindows()
  G.state.fenster = {}
  local keys = {}
  for _, key in ipairs({ "karte", "ebenen" }) do
    if G.state[key] then
      keys[#keys + 1] = key
    end
  end
  G.fetchWindows(keys)
end

function G.swap()
  if G.state.karte or G.state.ebenen then
    G.resetWindows()   -- der Knopf heisst dann "Fenster holen"
    return
  end
  G.state.tausch = not G.state.tausch
  G.arrange()
  G.saveState()
end

function G.toggleFloat(key)
  G.rememberWindows()
  G.state[key] = not G.state[key]
  G.arrange()
  if G.state[key] and not (G.state.fenster and G.state.fenster[key]) then
    G.fetchWindows({ key })   -- noch kein Platz gemerkt
  end
  G.saveState()
end

G.styleBtn    = "background-color: rgb(70,70,110); color: white; border: 1px solid grey; font-size: 8pt;"
G.styleBtnOff = "background-color: rgb(30,30,40); color: grey; border: 1px solid grey; font-size: 8pt;"

local function button(name, callback)
  local b = Geyser.Label:new({ name = "EL.knopf." .. name }, G.right)
  b:setClickCallback(callback)
  return b
end

-- Fragt das Spiel nach dem naechsten Schritt (Befehl "wasnun")
local function buildNow()
  G.btnNow = button("wasnun." .. G.layout, function() send("wasnun") end)
end

-- Erfahrungspunkte seit Beginn der Stufe
local function buildExp()
  G.ep = gauge("ep." .. G.layout, G.right, 150, 110, 20)
end

-- Balken und Knoepfe, die Plaetze vergibt arrangeBars()
local function buildBars()
  local sfx = "." .. G.layout
  buildNow()
  G.hp   = gauge("hp" .. sfx,   G.right, 190, 30, 30)
  G.sp   = gauge("sp" .. sfx,   G.right, 40, 80, 200)
  G.gift = gauge("gift" .. sfx, G.right, 40, 150, 40)
  buildExp()
  G.btnSwap = button("tausch" .. sfx, function() G.swap() end)
  G.btnMap  = button("karte" .. sfx, function() G.toggleFloat("karte") end)
  G.btnChat = button("ebenen" .. sfx, function() G.toggleFloat("ebenen") end)
end

function G.build()
  if G.right and G.builtLayout == G.layout then
    if G.legend then
      G.legend:echo(legendText())
    end
    G.right:show()
    G.hidden = false
    G.arrange()
    G.resize()
    return
  end
  if G.right and (G.builtLayout == 5 or G.builtLayout == 6) then
    -- Update von 34.4.1: der Knopf "Was nun?" kommt dazu,
    -- Update von 34.6.0: nur der Balken fuer die Erfahrungspunkte
    G.right:show()
    if G.builtLayout == 5 then
      buildNow()
    end
    G.builtLayout = G.layout
    G.hidden = false
    buildExp()
    G.arrange()
    G.expUpdate()
    return
  end
  if G.right and G.builtLayout == 4 then
    -- Update von 34.0.0: nur Balken und Knoepfe ersetzen. Karte und Ebenen
    -- bleiben, wo sie sind, auch in eigenen Fenstern.
    G.right:show()
    G.vitals:hide()
    G.buttons:hide()
    G.builtLayout = G.layout
    G.hidden = false
    buildBars()
    G.arrange()
    G.vitalsUpdate()
    G.expUpdate()
    return
  end
  if G.right then
    -- Oberflaeche aus einer aelteren Paketversion: ausblenden und neu bauen
    G.right:hide()
  end
  loadState()
  G.builtLayout = G.layout
  local pct = math.floor(G.width * 100) .. "%"
  local sfx = "." .. G.layout

  G.right = Geyser.Container:new({
    name = "EL.right" .. sfx, x = "-" .. pct, y = 0, width = pct, height = "100%",
  })
  buildBars()

  -- Karte und Legende stecken in einem Behaelter und wandern zusammen
  G.mapBox = Geyser.Container:new({
    name = "EL.mapbox" .. sfx, x = 0, y = "10%", width = "100%", height = "55%",
  }, G.right)
  G.mapper = Geyser.Mapper:new({
    name = "EL.mapper", x = 0, y = 0, width = "100%", height = "93%",
  }, G.mapBox)

  G.legend = Geyser.Label:new({
    name = "EL.legende" .. sfx, x = 0, y = "93%", width = "100%", height = "7%",
  }, G.mapBox)
  G.legend:setStyleSheet("background-color: rgb(20,20,20); color: white; font-size: 8pt;")
  G.legend:echo(legendText())

  G.chatBox = Geyser.Container:new({
    name = "EL.chatbox" .. sfx, x = 0, y = "65%", width = "100%", height = "35%",
  }, G.right)

  G.hidden = false
  G.resize()
  G.vitalsUpdate()
  G.expUpdate()
  if EL.chat and EL.chat.build then
    EL.chat.build(G.chatBox)
  end
  G.arrange()
end

function G.remove()
  G.rememberWindows()
  if G.right then
    G.right:hide()
  end
  for _, w in pairs(G.win or {}) do
    w:hide()
  end
  G.hidden = true
  setBorderRight(0)
end

local function setGauge(gg, label, cur, max)
  cur = tonumber(cur) or 0
  max = tonumber(max) or 0
  local shown = math.max(math.min(cur, max), 0)
  gg:setValue(shown, math.max(max, 1),
    string.format("<center>%s: %d / %d</center>", label, cur, max))
end

function G.vitalsUpdate()
  local v = gmcp.Char and gmcp.Char.Vitals
  if not (G.hp and v) then
    return
  end
  setGauge(G.hp,   "LP",   v.hp,     v.maxhp)
  setGauge(G.sp,   "MP",   v.sp,     v.maxsp)
  setGauge(G.gift, "Gift", v.poison, v.maxpoison)
end

-- Der Balken zeigt den Weg durch die aktuelle Stufe. Ein Server ohne
-- EL.char.exp schickt nichts, dann bleibt er leer. Ist der Balken zu schmal
-- fuer den ganzen Text, stehen dort nur Stufe und EP.
function G.expUpdate()
  if not G.ep then
    return
  end
  local e = gmcp.EL and gmcp.EL.char and gmcp.EL.char.exp
  local ep, von, bis = 0, 0, 0
  if type(e) == "table" then
    ep, von, bis = tonumber(e.ep) or 0, tonumber(e.von) or 0, tonumber(e.bis) or 0
  end
  local stufe = type(e) == "table" and tonumber(e.stufe) or 0
  local breite = G.narrow and G.narrowWidth or getMainWindowSize() * G.width
  local kurz = string.format("Stufe %d, EP %d", stufe, ep)
  local function zeile(rest)
    return "<center>" .. kurz .. (breite >= 360 and ", " .. rest or "") .. "</center>"
  end
  if type(e) == "table" and tonumber(e.max) == 1 then
    G.ep:setValue(1, 1, zeile("höchste Stufe"))
    return
  end
  if bis <= von then
    G.ep:setValue(0, 1, "<center>EP</center>")
    return
  end
  local rest = bis - ep
  -- aufstieg: hoechste jetzt erreichbare Stufe, rechnet das MUD aus
  local ziel = tonumber(e.aufstieg) or 0
  local text = "Punkte reichen für Stufe " .. (stufe + 1)
  if rest > 0 then
    text = string.format("noch %d bis Stufe %d", rest, stufe + 1)
  elseif ziel > stufe then
    text = string.format("Aufstieg bis Stufe %d möglich", ziel)
  end
  G.ep:setValue(math.max(math.min(ep, bis) - von, 0), bis - von, zeile(text))
end

EL.on("gmcp.Char.Vitals", G.vitalsUpdate)
EL.on("gmcp.EL.char.exp", G.expUpdate)
EL.on("sysWindowResizeEvent", G.resize)
EL.on("sysExitEvent", G.rememberWindows)
EL.on("sysDisconnectionEvent", G.rememberWindows)
