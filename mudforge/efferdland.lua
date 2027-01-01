plugin = {
  id = "efferdland",
  name = "Efferdland",
  version = "1.0.0",
  description = "Status und Ebenen fuer Efferdland",
}

local statusWidget, chatWidget
local vitals, experience = {}, {}
local messages = {}
local selectedChannel = nil
local maxMessages = 300

local function packageData(data, path)
  if type(data) ~= "table" then
    return nil
  end
  for start = 1, #path do
    local current = data
    for i = start, #path do
      local nextValue
      for key, value in pairs(current) do
        if type(key) == "string" and key:lower() == path[i]:lower() then
          nextValue = value
          break
        end
      end
      if type(nextValue) ~= "table" then break end
      current = nextValue
      if i == #path then return current end
    end
  end
  return data
end

local function number(value)
  local n = tonumber(value)
  return n and n == n and n ~= math.huge and n ~= -math.huge and n or nil
end

local function valuePair(current, maximum)
  local a, b = number(current), number(maximum)
  return (a and tostring(a) or "?") .. "/" .. (b and tostring(b) or "?")
end

local function statusUpdate()
  textWidgetClear(statusWidget)
  textWidgetAddLine(statusWidget, "LP " .. valuePair(vitals.hp, vitals.maxhp), "#ed7770")
  textWidgetAddLine(statusWidget, "MP " .. valuePair(vitals.sp, vitals.maxsp), "#78aaff")
  textWidgetAddLine(statusWidget, "Gift " .. valuePair(vitals.poison, vitals.maxpoison), "#8fda80")

  local ep, bis = number(experience.ep), number(experience.bis)
  local stufe, ziel = number(experience.stufe), number(experience.aufstieg)
  local parts = {}
  if stufe then parts[#parts + 1] = "Stufe " .. stufe end
  if ep then parts[#parts + 1] = "EP " .. ep end
  if number(experience.max) == 1 then
    parts[#parts + 1] = "höchste Stufe"
  elseif ep and bis and bis > ep then
    parts[#parts + 1] = "noch " .. (bis - ep)
  elseif ziel and ziel > 0 then
    parts[#parts + 1] = "Aufstieg bis Stufe " .. ziel .. " möglich"
  elseif ep and bis and bis <= ep then
    parts[#parts + 1] = "Punkte reichen"
  end
  textWidgetAddLine(statusWidget, #parts > 0 and table.concat(parts, ", ") or "Stufe und EP ?", "#e8d18c")
end

local function updateVitals(data)
  data = packageData(data, { "Char", "Vitals" })
  if data then
    vitals = data
    statusUpdate()
  end
end

local function updateExperience(data)
  data = packageData(data, { "EL", "char", "exp" })
  if data then
    experience = data
    statusUpdate()
  end
end

local function chatLine(entry)
  local name = entry.name
  if type(entry.message) == "string" then
    local when = os.date("%d.%m.%Y %H:%M", number(entry.zeit) or os.time())
    local talker = type(entry.talker) == "string" and entry.talker or ""
    if number(entry.emote) == 1 then
      return "[" .. name .. "] " .. when .. " " .. talker .. " " .. entry.message
    end
    return "[" .. name .. ":" .. talker .. "] " .. when .. " " .. entry.message
  end
  return entry.text
end

local function chatUpdate()
  textWidgetClear(chatWidget)
  for _, entry in ipairs(messages) do
    if not selectedChannel or entry.channel:lower() == selectedChannel:lower() then
      textWidgetAddLine(chatWidget, chatLine(entry), "#e0e0e0")
    end
  end
end

local function receiveChat(data)
  data = packageData(data, { "Comm", "Channel", "Text" })
  if not data or type(data.text) ~= "string" then
    return
  end
  local channel = type(data.channel) == "string" and data.channel or "?"
  local entry = {
    channel = channel,
    name = type(data.name) == "string" and data.name or channel,
    talker = data.talker,
    message = data.message,
    text = data.text,
    zeit = data.zeit,
    emote = data.emote,
  }
  messages[#messages + 1] = entry
  if #messages > maxMessages then
    table.remove(messages, 1)
    chatUpdate()
  elseif not selectedChannel or channel:lower() == selectedChannel:lower() then
    textWidgetAddLine(chatWidget, chatLine(entry), "#e0e0e0")
  end
end

function init()
  statusWidget = createWidget({
    type = "enhanced-text", title = "Efferdland: Status",
    x = 10, y = 10, width = 300, height = 150,
  })
  chatWidget = createWidget({
    type = "enhanced-text", title = "Efferdland: Ebenen",
    x = 320, y = 10, width = 420, height = 300,
  })
  textWidgetSetSelectable(chatWidget, true)
  statusUpdate()
  onGMCPUpdate("Char.Vitals", updateVitals)
  onGMCPUpdate("EL.char.exp", updateExperience)
  onGMCPUpdate("Comm.Channel.Text", receiveChat)
  registerCommand("elebene", function(args)
    local channel = args[1]
    selectedChannel = channel and channel ~= "" and channel:lower() ~= "alle" and channel or nil
    setWidgetProperty(chatWidget, "title", "Efferdland: " .. (selectedChannel or "Alle Ebenen"))
    chatUpdate()
  end, "Ebenen filtern: /elebene <Name> oder /elebene alle")
  updateVitals(getGMCPData("Char.Vitals"))
  updateExperience(getGMCPData("EL.char.exp"))
end

function onConnect()
  vitals, experience, messages = {}, {}, {}
  statusUpdate()
  chatUpdate()
end

function onDisconnect()
  vitals, experience = {}, {}
  statusUpdate()
end
