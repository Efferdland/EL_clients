-- Raeume, die es im MUD nicht mehr gibt (Umbau, neue Pfade). Der Mapper
-- erkennt Raeume an der Nummer aus dem Pfad, die alten blieben sonst neben
-- den neuen auf der Karte liegen. Nummer: die ersten 7 Hexziffern des MD5
-- des Objektnamens (wie num() in tools/karte_mittwelt.py).
-- Neue Eintraege erst ausliefern, wenn der Umbau im MUD laeuft.
EL.map.alteRaeume = {
  -- Karmor bis 27.12.2026 (/d/inseln/...)
  1996512, -- karmor/hoehle_1/room/hoehle0
  252818729, -- karmor/hoehle_1/room/hoehle00
  101286203, -- karmor/hoehle_1/room/hoehle01
  19822230, -- karmor/hoehle_1/room/hoehle0110
  49119187, -- karmor/hoehle_1/room/hoehle0111
  83716336, -- karmor/hoehle_1/room/hoehle0112
  74131006, -- karmor/hoehle_1/room/hoehle0113
  180849219, -- karmor/hoehle_1/room/hoehle0114
  102043258, -- karmor/hoehle_1/room/hoehle0115
  232306141, -- karmor/hoehle_1/room/hoehle0116
  131178175, -- karmor/hoehle_1/room/hoehle02
  124237893, -- karmor/hoehle_1/room/hoehle0207
  193352816, -- karmor/hoehle_1/room/hoehle0208
  151663155, -- karmor/hoehle_1/room/hoehle0209
  231333424, -- karmor/hoehle_1/room/hoehle03
  102037274, -- karmor/hoehle_1/room/hoehle0305
  188370308, -- karmor/hoehle_1/room/hoehle0306
  204180124, -- karmor/hoehle_1/room/hoehle04
  121526869, -- karmor/hoehle_1/room/hoehle0403
  254608533, -- karmor/hoehle_1/room/hoehle0404
  49723931, -- karmor/hoehle_1/room/hoehle0405
  235223321, -- karmor/hoehle_1/room/hoehle05
  244205487, -- karmor/hoehle_1/room/hoehle06
  16892881, -- karmor/hoehle_1/room/hoehle07
  60673615, -- karmor/hoehle_1/room/hoehle1
  166733811, -- karmor/hoehle_1/room/hoehle10
  14297087, -- karmor/room/dorf/fischladen
  116575584, -- karmor/room/dorf/hexendorf11-4-1
  64891442, -- karmor/room/dorf/hexendorf11-5-1
  44511672, -- karmor/room/dorf/hexendorf11-6-1
  218356704, -- karmor/room/dorf/hexendorf11-7-1
  129547168, -- karmor/room/dorf/hexendorf12-1-1
  221062353, -- karmor/room/dorf/hexendorf12-2-1
  8934099, -- karmor/room/dorf/hexendorf12-3-1
  197248347, -- karmor/room/dorf/hexendorf12-7-1
  179621473, -- karmor/room/dorf/hexendorf13-7-1
  155128031, -- karmor/room/dorf/hexendorf14-7-1
  156181280, -- karmor/room/dorf/hexendorfin
  220080026, -- karmor/room/dorf/laden
  193231402, -- karmor/room/marcel/hoehle_1/hoehle0
  119431811, -- karmor/room/marcel/hoehle_1/hoehle00
  261713746, -- karmor/room/marcel/hoehle_1/hoehle01
  186088547, -- karmor/room/marcel/hoehle_1/hoehle02
  18910893, -- karmor/room/marcel/hoehle_1/hoehle03
  86261335, -- karmor/room/marcel/hoehle_1/hoehle04
  128079999, -- karmor/room/marcel/hoehle_1/hoehle05
  92575711, -- karmor/room/marcel/hoehle_1/hoehle06
  202388402, -- karmor/room/marcel/hoehle_1/hoehle07
  238898234, -- karmor/room/marcel/hoehle_1/hoehle1
  229835908, -- karmor/room/marcel/hoehle_1/hoehle10
  106876809, -- karmor/room/strand_1/hexenstrand1-1
  95134811, -- karmor/room/strand_1/hexenstrand1-2
  111895165, -- karmor/room/strand_1/hexenstrand1-3
  233195910, -- karmor/room/strand_1/hexenstrand1-4
  166523245, -- karmor/room/strand_1/hexenstrand1-5
  196083819, -- karmor/room/strand_1/hexenstrand1-6
  188452737, -- karmor/room/strand_1/hexenstrand1-7
  256508903, -- karmor/room/strand_1/hexenstrand1-8
  174703013, -- karmor/room/strand_1/hexenstrand1-9
  24939915, -- karmor/room/strand_1/hexenstrand1-10
  24079056, -- karmor/room/strand_1/hexenstrand1-11
  10357724, -- karmor/room/strand_1/hexenstrand1-12
  -- Weizenfeld am 02.01.2027, kurz in entenweiler/ (/d/mittwelt/...)
  12784696, -- entenweiler/room/[+05-03+00:O]
  20122575, -- entenweiler/room/[+04-04+00:O]
  68513246, -- entenweiler/room/[+05-04+00:O]
  56934121, -- entenweiler/room/[+06-04+00:O]
  111777396, -- entenweiler/room/[+03-05+00:O]
  160783493, -- entenweiler/room/[+04-05+00:O]
  138864308, -- entenweiler/room/[+06-05+00:O]
  93495203, -- entenweiler/room/[+07-05+00:O]
  144484994, -- entenweiler/room/[+05-06+00:O]
  50548900, -- entenweiler/room/[+05-07+00:O]
  75374073, -- entenweiler/room/[+04-07+00:I]
}

-- Diese Raeume von der Karte loeschen. Laeuft bei jedem Laden des Pakets
-- (ohne Merker) und tut nichts, wenn keiner davon auf der Karte ist. Alle
-- anderen Raeume bleiben, wo sie sind.
function EL.map.removeOld()
  local M = EL.map
  local dead, found = {}, false
  for _, num in ipairs(M.alteRaeume) do
    local id = getRoomIDbyHash(tostring(num))
    if id ~= -1 and roomExists(id) then
      dead[id] = true
      found = true
    end
  end
  if not found then
    return
  end

  -- Mudlet vergibt die IDs geloeschter Raeume neu. Alles, was sich eine
  -- davon gemerkt hat, muss deshalb mit weg: wartende Ausgaenge ...
  M.loadPending()
  for key, waiting in pairs(M.pending) do
    local keep = {}
    for _, w in ipairs(waiting) do
      if not dead[tonumber(w.from)] then
        keep[#keep + 1] = w
      end
    end
    M.pending[key] = #keep > 0 and keep or nil
  end
  M.savePending()

  -- ... Bezugsraeume von Inseln ...
  local anchors = {}
  for sid, sto in pairs(M.loadAnchors()) do
    if not dead[tonumber(sid)] and not dead[tonumber(sto)] then
      anchors[sid] = sto
    end
  end
  setMapUserData("el_anchors",
                 next(anchors) and yajl.to_string(anchors) or "{}")

  -- ... und die Merker "liegt schon daneben" (M.attach)
  for rid in pairs(getRooms()) do
    if not dead[rid] then
      for id in pairs(dead) do
        if (getRoomUserData(rid, "el_near_" .. id) or "") ~= "" then
          clearRoomUserDataItem(rid, "el_near_" .. id)
        end
      end
    end
  end

  if M.roomId and dead[M.roomId] then
    M.roomId, M.info = nil, nil
  end
  for id in pairs(dead) do
    deleteRoom(id)
  end
  updateMap()
end
