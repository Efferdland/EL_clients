-- Oberflaeche: Statuszeile (LP, MP, Gift, EP) ueber dem Text, Knopfleiste mit
-- Spielbefehlen zwischen Text und Eingabezeile, rechte Spalte
-- mit einer Knopfzeile, Karte und Ebenen-Fenster. Karte und Ebenen lassen
-- sich tauschen und einzeln in ein eigenes Fenster abkoppeln.

EL.gui = EL.gui or {}
local G = EL.gui

G.width = 0.32   -- Anteil der rechten Spalte am Fenster
G.narrowWidth = 150   -- Breite in Pixeln, wenn Karte und Ebenen abgekoppelt sind
-- Bei jeder Aenderung am Aufbau hochzaehlen: EL bleibt beim Paket-Update
-- erhalten, sonst wuerde nur die alte Oberflaeche wieder eingeblendet.
G.layout = 12

G.statusHeight = 34   -- Hoehe der Statuszeile in Pixeln, mit Trennlinie
G.statusLine = 3      -- davon die goldene Trennlinie zum Text
G.barHeight = 34      -- Hoehe einer Reihe der Knopfleiste, mit Trennlinie

function G.resize()
  if G.right and not G.hidden then
    local w = getMainWindowSize()
    local right = G.narrow and G.narrowWidth or math.floor(w * G.width)
    setBorderRight(right)
    if G.status then
      setBorderTop(G.statusHeight)
      G.arrangeStatus(w - right)
    end
    if G.bar then
      G.arrangeBar(w - right)
    end
  end
end

local function gauge(name, parent, front, back)
  local gg = Geyser.Gauge:new({ name = "EL." .. name }, parent)
  local css = "background-color: %s; border-radius: 3px;"
  gg.front:setStyleSheet(string.format(css, front))
  gg.back:setStyleSheet(string.format(css, back))
  gg.text:setStyleSheet("color: white; font-weight: bold;")
  gg:setFontSize(10)   -- Schriftgroesse im Stylesheet ueberschreibt Geyser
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

-- Unter der Knopfzeile bleiben 97% der Spalte fuer Karte und Ebenen.
local TOP, FULL = 3, 97
local PANES = {
  karte  = { box = "mapBox",  title = "Karte",  share = 60, x = 80,  y = 80 },
  ebenen = { box = "chatBox", title = "Ebenen", share = 37, x = 140, y = 140 },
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

-- Drei Knoepfe nebeneinander ueber Karte und Ebenen. Sind beide
-- abgekoppelt, wird die Spalte schmal, und sie stehen untereinander.
local function arrangeButtons()
  G.narrow = G.state.karte and G.state.ebenen
  local buttons = { G.btnSwap, G.btnMap, G.btnChat }
  if G.narrow then
    G.right:move("-" .. G.narrowWidth .. "px", 0)
    G.right:resize(G.narrowWidth .. "px", "100%")
    for i, b in ipairs(buttons) do
      b:move(0, (i - 1) * 30 .. "px")
      b:resize("100%", "28px")
    end
  else
    local pct = math.floor(G.width * 100) .. "%"
    G.right:move("-" .. pct, 0)
    G.right:resize(pct, "100%")
    for i, b in ipairs(buttons) do
      b:move((i - 1) * 33.33 .. "%", "0%")
      b:resize("33.33%", TOP .. "%")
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
  arrangeButtons()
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

-- Die Knoepfe, die Plaetze vergibt arrangeButtons()
local function buildButtons()
  local sfx = "." .. G.layout
  G.btnSwap = button("tausch" .. sfx, function() G.swap() end)
  G.btnMap  = button("karte" .. sfx, function() G.toggleFloat("karte") end)
  G.btnChat = button("ebenen" .. sfx, function() G.toggleFloat("ebenen") end)
end

-- Knopfleiste: Beschriftung, kurze Beschriftung und Befehl. "nn" kennt das
-- Spiel nur, wenn man die Zeitung bei sich hat. "Weiter" ist die Entertaste,
-- "Abbrechen" beendet das Blaettern (More).
local BAR = {
  { "Info",         "Info",     "info" },
  { "Schau",        "Schau",    "schau" },
  { "Ausgänge",     "Ausg.",    "ausgaenge" },
  { "Inventar",     "Inv.",     "inv" },
  { "Wer ist da?",  "Wer?",     "kwer" },
  { "Neue Artikel", "Artikel",  "nn" },
  { "Was nun?",     "Was nun?", "wasnun" },
  { "Hilfe",        "Hilfe",    "hilfe" },
  { "Weiter",       "Weiter",   "" },
  { "Abbrechen",    "Abbruch",  "q" },
}

-- Beim Blaettern und im Editor wuerden die Spielbefehle ins Leere oder in
-- den Text gehen. Dann stehen nur die passenden Knoepfe in der Leiste. Der
-- dritte Wert ist eine Eingabe oder eine Funktion.
local function abort()
  local e = G.eingabe
  send(type(e) == "table" and e.abbruch or "q")
end
BAR[#BAR][3] = abort

local BARS = {
  normal = BAR,
  more = {
    { "Weiter",    "Weiter",  "" },
    { "Abbrechen", "Abbruch", abort },
  },
  editor = {
    { "Text abschicken", "Abschicken", function() send(G.eingabe.fertig or "**") end },
    { "Text verwerfen",  "Verwerfen",  function() G.setBar("verwerfen") end },
  },
  -- Rueckfrage, denn der Text ist danach weg
  verwerfen = {
    { "Wirklich verwerfen", "Verwerfen!",  abort },
    { "Weiterschreiben",    "Weiter",      function() G.setBar("editor") end },
  },
}

local function barClick(i)
  local def = BARS[G.barMode or "normal"][i]
  if not def then
    return
  end
  if type(def[3]) == "function" then
    def[3]()
  else
    send(def[3], def[3] ~= "")
  end
end

local BAR_STYLE = [[
  QLabel { background-color: rgb(84,90,146); color: #f2ecdc; font-weight: bold;
           border: 1px solid #d8b365; border-radius: 4px; }
  QLabel::hover { background-color: rgb(122,130,196); }
]]

local function buildBar()
  local sfx = "." .. G.layout
  G.bar = Geyser.Container:new({
    name = "EL.leiste" .. sfx, x = 0, y = "-" .. G.barHeight .. "px",
    width = "68%", height = G.barHeight .. "px",
  })
  G.barBack = Geyser.Label:new({
    name = "EL.leiste.grund" .. sfx, x = 0, y = 0, width = "100%", height = "100%",
  }, G.bar)
  G.barBack:setStyleSheet(string.format(
    "background-color: rgb(52,56,92); border: 0px; border-top: %dpx solid #d8b365;",
    G.statusLine))
  G.barButtons = {}
  for i in ipairs(BAR) do
    local b = Geyser.Label:new({
      name = "EL.leiste.knopf" .. i .. sfx, x = 0, y = 0, width = 10, height = 10,
    }, G.bar)
    b:setStyleSheet(BAR_STYLE)
    b:setClickCallback(function() barClick(i) end)
    G.barButtons[i] = b
  end
end

-- width = Breite des Textfensters. Unter 1100 Pixeln stehen die kurzen
-- Beschriftungen, unter 600 liegen die Knoepfe in zwei Reihen.
function G.arrangeBar(width)
  width = math.max(width, 50)
  G.barWidth = width
  local bar = BARS[G.barMode or "normal"]
  local rows = width < 600 and 2 or 1
  local cols = math.ceil(#bar / rows)
  local total = G.barHeight * rows
  setBorderBottom(total)
  G.bar:move(0, "-" .. total .. "px")
  G.bar:resize(width .. "px", total .. "px")
  G.barBack:move(0, 0)
  G.barBack:resize("100%", "100%")
  local gap = 4
  local bw = math.floor((width - gap) / cols)
  if bar ~= BAR then
    bw = math.min(bw, 260)   -- wenige Knoepfe nicht ueber die ganze Breite
  end
  local bh = math.floor((total - G.statusLine - gap) / rows)
  for i, b in ipairs(G.barButtons) do
    if bar[i] then
      local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
      b:move((gap + col * bw) .. "px", (G.statusLine + gap + row * bh) .. "px")
      b:resize((bw - gap) .. "px", (bh - gap) .. "px")
      b:setFontSize(width < 850 and 8 or 10)
      b:echo("<center>" .. bar[i][width < (bar == BAR and 1100 or 360) and 2 or 1] .. "</center>")
      b:show()
    else
      b:hide()
    end
  end
end

function G.setBar(mode)
  if mode ~= G.barMode then
    G.barMode = mode
    if G.bar and not G.hidden and G.barWidth then
      G.arrangeBar(G.barWidth)
    end
  end
end

-- Antwort des Spiels, worauf es gerade wartet. Ohne Antwort (aeltere
-- Mudlib) bleibt die normale Leiste stehen.
function G.eingabeUpdate()
  G.eingabe = gmcp.EL and gmcp.EL.eingabe
  local art = type(G.eingabe) == "table" and G.eingabe.art
  if art == "editor" and G.barMode == "verwerfen" then
    return   -- Rueckfrage stehen lassen
  end
  G.setBar((art == "more" or art == "editor") and art or "normal")
end

-- Nach jeder Eingabe nachfragen: einmal bald und einmal spaeter, falls die
-- Verbindung oder der Befehl langsam war.
function G.eingabeFragen()
  for _, id in ipairs(G.eingabeTimer or {}) do
    killTimer(id)
  end
  G.eingabeTimer = {}
  for i, sek in ipairs({ 0.3, 1.5 }) do
    G.eingabeTimer[i] = tempTimer(sek, function() sendGMCP("EL.eingabe") end)
  end
end

function G.eingabeWeg()
  for _, id in ipairs(G.eingabeTimer or {}) do
    killTimer(id)
  end
  G.eingabeTimer = {}
  G.eingabe = nil
  G.setBar("normal")
end

-- Statuszeile ueber dem Text, Farben, Texte und Reihenfolge wie im
-- Webclient (TinTin++, el.tin). Die Plaetze vergibt G.arrangeStatus().
-- Eigener Hintergrund und Trennlinie, damit sie sich vom Text abhebt.
local TEXT, GOLD, GREY = "#f2ecdc", "#f0c468", "#a3abba"

local function buildStatus()
  local sfx = "." .. G.layout
  G.status = Geyser.Container:new({
    name = "EL.status" .. sfx, x = 0, y = 0, width = "68%",
    height = G.statusHeight .. "px",
  })
  local function label(name)
    local l = Geyser.Label:new({
      name = "EL.status." .. name .. sfx, x = 0, y = 0, width = 10, height = "100%",
    }, G.status)
    l:setStyleSheet("background-color: transparent; color: " .. TEXT
                    .. "; font-weight: bold;")
    l:setFontSize(10)
    return l
  end
  G.statusBack = label("grund")   -- zuerst, liegt also unter allem anderen
  G.statusBack:setStyleSheet(string.format(
    "background-color: rgb(52,56,92); border: 0px; border-bottom: %dpx solid #d8b365;",
    G.statusLine))
  G.lpText, G.mpText, G.giftText = label("lp"), label("mp"), label("gift")
  G.epText = label("ep")
  G.hp   = gauge("hp" .. sfx,   G.status, "#a63a32", "#3a1f1f")
  G.sp   = gauge("sp" .. sfx,   G.status, "#3560a8", "#1b2742")
  G.gift = gauge("gift" .. sfx, G.status, "#4d8a3a", "#1f2e1d")
  G.lpLow = false
end

-- Breiten in Pixeln: Beschriftung und Balken fuer LP, MP, Gift
local STATUS_WIDE = { 32, 130, 44, 130, 52, 80 }
local STATUS_MID  = { 32, 90, 44, 90, 52, 56 }

-- width = Breite des Textfensters. Unter 680 Pixeln steht alles als Text in
-- einem Feld, unter 930 sind Balken und EP-Text kuerzer.
function G.arrangeStatus(width)
  width = math.max(width, 50)
  G.statusMode = width >= 930 and "breit" or width >= 680 and "mittel"
                 or width >= 480 and "schmal" or "winzig"
  G.status:move(0, 0)
  G.status:resize(width .. "px", G.statusHeight .. "px")
  G.statusBack:move(0, 0)
  G.statusBack:resize("100%", "100%")
  local inner = G.statusHeight - G.statusLine
  local parts = { G.lpText, G.hp, G.mpText, G.sp, G.giftText, G.gift }
  local sizes = G.statusMode == "breit" and STATUS_WIDE
                or G.statusMode == "mittel" and STATUS_MID
  local x = 0
  for i, part in ipairs(parts) do
    if sizes then
      part:show()
      -- ungerade: Beschriftung in voller Hoehe, gerade: Balken mit Rand
      local rand = i % 2 == 0 and 5 or 0
      part:move(x .. "px", rand .. "px")
      part:resize(sizes[i] .. "px", (inner - 2 * rand) .. "px")
      x = x + sizes[i]
    else
      part:hide()
    end
  end
  x = x + (sizes and 14 or 6)
  G.epText:move(x .. "px", 0)
  G.epText:resize((width - x) .. "px", inner .. "px")
  G.statusUpdate()
end

function G.build()
  if G.right and G.builtLayout == G.layout then
    if G.legend then
      G.legend:echo(legendText())
    end
    G.right:show()
    G.status:show()
    G.bar:show()
    G.hidden = false
    G.arrange()   -- blendet auch ueberzaehlige Knoepfe wieder aus
    return
  end
  if G.right and G.builtLayout and G.builtLayout >= 4 and G.builtLayout < G.layout then
    -- Update ab 34.0.0: Statuszeile, Knopfleiste und Knoepfe werden ersetzt, alte
    -- Balken aus der Spalte verschwinden. Karte und Ebenen bleiben, wo sie sind, auch in eigenen
    -- Fenstern.
    G.right:show()
    for _, key in ipairs({ "vitals", "buttons", "hp", "sp", "gift", "ep",
                           "status", "bar", "btnNow", "btnSwap", "btnMap", "btnChat" }) do
      if G[key] then
        G[key]:hide()
        G[key] = nil
      end
    end
    G.builtLayout = G.layout
    G.hidden = false
    buildStatus()
    buildBar()
    buildButtons()
    G.arrange()
    return
  end
  if G.right then
    -- Oberflaeche aus einer aelteren Paketversion: ausblenden und neu bauen
    G.right:hide()
    if G.status then
      G.status:hide()
    end
    if G.bar then
      G.bar:hide()
    end
  end
  loadState()
  G.builtLayout = G.layout
  local pct = math.floor(G.width * 100) .. "%"
  local sfx = "." .. G.layout

  G.right = Geyser.Container:new({
    name = "EL.right" .. sfx, x = "-" .. pct, y = 0, width = pct, height = "100%",
  })
  buildStatus()
  buildBar()
  buildButtons()

  -- Karte und Legende stecken in einem Behaelter und wandern zusammen
  G.mapBox = Geyser.Container:new({
    name = "EL.mapbox" .. sfx, x = 0, y = "3%", width = "100%", height = "60%",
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
    name = "EL.chatbox" .. sfx, x = 0, y = "63%", width = "100%", height = "37%",
  }, G.right)

  G.hidden = false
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
  if G.status then
    G.status:hide()
    setBorderTop(0)
  end
  if G.bar then
    G.bar:hide()
    setBorderBottom(0)
  end
  G.hidden = true
  setBorderRight(0)
end

local function colored(color, text)
  return "<span style='color:" .. color .. "'>" .. text .. "</span>"
end

local function setGauge(gg, cur, max)
  if not cur then
    gg:setValue(0, 1, "")   -- noch keine Werte: leerer Balken
    return
  end
  gg:setValue(math.max(math.min(cur, max), 0), math.max(max, 1),
    string.format("<center>%d/%d</center>", cur, max))
end

-- Text zu den Erfahrungspunkten: lang, kurz und nur die Stufe. Ohne
-- EL.char.exp vom Server nil.
local function expTexts()
  local e = gmcp.EL and gmcp.EL.char and gmcp.EL.char.exp
  if type(e) ~= "table" then
    return nil
  end
  local ep, bis = tonumber(e.ep) or 0, tonumber(e.bis) or 0
  local stufe = tonumber(e.stufe)
  if not stufe then
    -- aeltere Mudlib ohne Stufe
    local text = string.format("EP %d", ep)
    if bis > ep then
      text = text .. string.format(", noch %d", bis - ep)
    end
    return text, text, ""
  end
  local head = colored(GOLD, string.format("Stufe %d", stufe))
  local base = head .. string.format(", EP %d", ep)
  if tonumber(e.max) == 1 then
    return base .. ", höchste Stufe", base, head
  end
  if bis > ep then
    local short = base .. string.format(", noch %d", bis - ep)
    return short .. string.format(" bis Stufe %d", stufe + 1), short, head
  end
  -- aufstieg: hoechste jetzt erreichbare Stufe, rechnet das MUD aus
  local ziel = tonumber(e.aufstieg) or 0
  if ziel > 0 then
    return base .. string.format(", Aufstieg bis Stufe %d möglich", ziel),
           base .. string.format(", bis Stufe %d", ziel), head
  end
  return base .. ", Punkte reichen", base, head
end

-- Statuszeile neu beschriften. Vor dem Einloggen stehen dort graue
-- Beschriftungen und leere Balken.
function G.statusUpdate()
  if not (G.status and G.statusMode) then
    return
  end
  local v = gmcp.Char and gmcp.Char.Vitals
  local long, short, level = expTexts()
  if type(v) ~= "table" then
    v = nil
  end
  local function num(key)
    return v and (tonumber(v[key]) or 0)
  end
  local hp, maxhp = num("hp"), num("maxhp")
  local sp, maxsp = num("sp"), num("maxsp")
  local gift, maxgift = num("poison"), num("maxpoison")

  if G.statusMode == "schmal" or G.statusMode == "winzig" then
    local text
    if not v then
      text = colored(GREY, "LP, MP, Gift, EP")
    elseif G.statusMode == "schmal" then
      text = string.format("LP %d MP %d Gift %d ", hp, sp, gift) .. (short or "")
    else
      text = string.format("LP %d/%d MP %d/%d Gift %d ", hp, maxhp, sp, maxsp, gift)
             .. (level or "")
    end
    G.epText:echo(text)
    return
  end

  local color = v and TEXT or GREY
  G.lpText:echo(colored(color, "&nbsp;LP"))
  G.mpText:echo(colored(color, "&nbsp;&nbsp;MP"))
  G.giftText:echo(colored((gift or 0) > 0 and "#7fd060" or color, "&nbsp;&nbsp;Gift"))
  -- unter einem Drittel der LP leuchtet der Balken heller
  local low = v and hp * 3 < maxhp or false
  if low ~= G.lpLow then
    G.lpLow = low
    G.hp.front:setStyleSheet(string.format(
      "background-color: %s; border-radius: 3px;",
      low and "#e0402f" or "#a63a32"))
  end
  setGauge(G.hp, hp, maxhp)
  setGauge(G.sp, sp, maxsp)
  setGauge(G.gift, gift, maxgift)
  G.epText:echo(long and (G.statusMode == "breit" and long or short)
                or v and "" or colored(GREY, "Stufe und EP"))
end

-- Verbindung weg: keine alten Werte stehen lassen
function G.statusClear()
  if gmcp.Char then
    gmcp.Char.Vitals = nil
  end
  if gmcp.EL and gmcp.EL.char then
    gmcp.EL.char.exp = nil
  end
  G.statusUpdate()
end

EL.on("gmcp.Char.Vitals", G.statusUpdate)
EL.on("gmcp.EL.char.exp", G.statusUpdate)
EL.on("sysDisconnectionEvent", G.statusClear)
EL.on("gmcp.EL.eingabe", G.eingabeUpdate)
EL.on("sysDataSendRequest", G.eingabeFragen)
EL.on("sysDisconnectionEvent", G.eingabeWeg)
EL.on("sysWindowResizeEvent", G.resize)
EL.on("sysExitEvent", G.rememberWindows)
EL.on("sysDisconnectionEvent", G.rememberWindows)
