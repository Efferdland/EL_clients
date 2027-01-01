# Efferdland für MudForge

Das Plugin ergänzt MudForge um zwei verschiebbare Fenster:

- **Status:** Lebenspunkte, Magiepunkte, Gift, Stufe und Erfahrungspunkte.
- **Ebenen:** die letzten 300 Ebenenmeldungen aus `Comm.Channel.Text`.

Die Daten kommen per GMCP vom Spiel. Das Plugin verändert weder die
Spielausgabe noch sendet es selbst Befehle. Es enthält noch keine Karte und
ersetzt nicht das vollständige Mudlet-Paket.

## Installation

**Noch nicht freigeschaltet:** EL_mudlib muss das Paket beim Login anbieten.
MudForge fragt dann, ob es installiert werden soll. Eine Installation ohne
Zustimmung ist nicht vorgesehen.

Verbindung: `efferdland.de`, Port `31415`; für TLS Port `31416` verwenden.
GMCP muss für die Verbindung aktiviert sein. Die Fenster lassen sich in
MudForge verschieben und in der Größe ändern.

## Ebenen

Standardmäßig zeigt das Fenster alle Ebenen. Mit `/elebene allgemein` wird
beispielsweise nur die Ebene `allgemein` angezeigt; `/elebene alle` hebt den
Filter auf. Der Filter verwendet den Ebenennamen aus GMCP. Zum Schreiben
weiterhin die normale Eingabezeile des Spiels verwenden, etwa
`-allgemein Hallo`.

Die Meldungen bleiben nur während der aktuellen Verbindung im Speicher.
Bei einer neuen Verbindung wird das Protokoll geleert; eine Speicherung oder
eigene Reiter und Eingabezeile wie in Mudlet gibt es noch nicht.

MudForge-API: [GMCP](https://docs.mudvault.org/api-reference/protocol-functions/)
und [Widgets](https://docs.mudvault.org/api-reference/widget-functions/).

## Paket veröffentlichen

Die folgenden Befehle als normaler Benutzer im Repository ausführen:

1. `mudforge/VERSION` und die Version in `efferdland.lua` gleichsetzen.
2. `python3 mudforge/build.py` erzeugt `Efferdland.mfp` und `offer.json`.
3. Beide Dateien mit den Quellen veröffentlichen und denselben Stand als
   Branch `paket-mudforge-v<Version>` pushen, bevor die Paket-URL aufgerufen
   wird. Die Version nicht nachträglich überschreiben.
4. In EL_mudlib das Angebot aus `offer.json` bei MudForge-Verbindungen als
   GMCP `Client.Package` senden. `sha256` muss zum veröffentlichten Paket
   passen; `Client.GUI` und das Mudlet-Paket bleiben Mudlet vorbehalten.
   Die Serveranpassung ist in diesem Repository nicht enthalten.

Das Paketformat und das Angebot orientieren sich am
[MudForge-Paket von StickMUD](https://github.com/StickMUD/StickMUDMudForgeGUI).
