local widgets, handlers, commands, stored = {}, {}, {}, {}

function createWidget(config)
  local id = #widgets + 1
  widgets[id] = { config = config, lines = {} }
  return id
end

function textWidgetClear(id)
  widgets[id].lines = {}
end

function textWidgetAddLine(id, text)
  table.insert(widgets[id].lines, text)
end

function textWidgetSetSelectable(id, value)
  widgets[id].selectable = value
end

function setWidgetProperty(id, name, value)
  widgets[id].config[name] = value
end

function onGMCPUpdate(name, callback)
  handlers[name] = callback
end

function registerCommand(name, callback)
  commands[name] = callback
end

function getGMCPData(name)
  return stored[name]
end

local function contains(id, expected)
  for _, line in ipairs(widgets[id].lines) do
    if line:find(expected, 1, true) then return true end
  end
  return false
end

stored["Char.Vitals"] = { hp = "45", maxhp = "90", sp = 3, maxsp = 10 }
dofile("mudforge/efferdland.lua")
init()
assert(contains(1, "LP 45/90"))
assert(contains(1, "MP 3/10"))
assert(contains(1, "Gift ?/?"))
assert(widgets[2].selectable)

handlers["Char.Vitals"]({ Char = { Vitals = { hp = 8, poison = 2, maxpoison = 5 } } })
assert(contains(1, "LP 8/?"))
assert(contains(1, "Gift 2/5"))
handlers["EL.char.exp"]({ EL = { char = { exp = { ep = 80, bis = 100, stufe = 4 } } } })
assert(contains(1, "Stufe 4, EP 80, noch 20"))
handlers["EL.char.exp"]({ exp = { ep = 110, bis = 100, aufstieg = 5 } })
assert(contains(1, "Aufstieg bis Stufe 5 möglich"))
handlers["EL.char.exp"]({ max = 1 })
assert(contains(1, "höchste Stufe"))
handlers["EL.char.exp"]({ ep = 5, bis = 10 })
assert(not contains(1, "höchste Stufe"))

local chat = handlers["Comm.Channel.Text"]
chat({ channel = "allgemein", name = "Allgemein", talker = "Ada",
       text = "Original", message = "Hallo", zeit = 1 })
chat({ Comm = { Channel = { Text = { channel = "gilde", text = "Gildenmeldung" } } } })
assert(#widgets[2].lines == 2)
assert(contains(2, "[Allgemein:Ada]"))
assert(contains(2, "Hallo"))
commands.elebene({ "GILDE" })
assert(#widgets[2].lines == 1 and contains(2, "Gildenmeldung"))
chat({ channel = "allgemein", text = "Unsichtbar" })
assert(#widgets[2].lines == 1)
commands.elebene({ "alle" })
assert(#widgets[2].lines == 3 and contains(2, "Unsichtbar"))
chat({ channel = "gilde" })
assert(#widgets[2].lines == 3)

for i = 1, 301 do
  chat({ channel = "gilde", text = "Meldung " .. i })
end
assert(#widgets[2].lines == 300)
assert(not contains(2, "Unsichtbar"))
assert(contains(2, "Meldung 301"))

onDisconnect()
assert(contains(1, "LP ?/?"))
onConnect()
assert(#widgets[2].lines == 0)
assert(contains(1, "Stufe und EP ?"))
print("MudForge-Tests erfolgreich")
