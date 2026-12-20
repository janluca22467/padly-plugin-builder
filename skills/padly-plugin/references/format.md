# Format der Padly-Plugins

Das Paket ist ein ZIP mit `manifest.json`, der Skriptdatei, optional `assets/` und `signature.json`. `files` und `signature.json` erzeugt das Bauskript.

## Beispiel

`manifest.json`:

```json
{
  "id": "de.example.zaehler",
  "name": "Zähler",
  "version": "1.0.0",
  "minAppVersion": "1.0",
  "main": "plugin.js",
  "permissions": [],
  "actions": [{ "id": "count", "title": "Zählen", "symbol": "plus" }],
  "settings": [{ "key": "step", "type": "number", "title": "Schrittweite", "default": 1, "min": 1, "max": 100 }]
}
```

`plugin.js`:

```js
let settings = padly.settings;
let total = 0;

padly.register({
  onStart: () => padly.setState("count", { title: String(total) }),
  onSettings(next) {
    settings = next;
  },
  actions: {
    count() {
      total += settings.step;
      padly.setState("count", { title: String(total) });
      return { ok: true };
    },
  },
});
```

## Manifest

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id` | ja | Reverse-DNS, klein, z. B. `de.jan-luca.uhr` |
| `name` | ja | bis 60 Zeichen |
| `version`, `minAppVersion` | ja | Form `1.2.3` |
| `description`, `author`, `origin` | nein | werden angezeigt, nicht geprüft |
| `main` | ja | Pfad der JavaScript-Datei, höchstens 300 KB |
| `permissions` | ja | `keyboard`, `media`, `apps`, `shell`, `network`, `notifications` |
| `networkHosts` | bei `network` | höchstens 10 Einträge: Servernamen, `.local`-Namen oder private IPv4-Adressen (nicht `127.0.0.1`) |
| `actions` | ja | 1 bis 30: `id`, `title`, `symbol` (Symbolname, siehe unten), `icon`, `permissions`, `parameters` |
| `settings` | nein | Felder der Einstellungen |
| `files` | ja | `{ "pfad": "sha256" }` für jede Datei außer `manifest.json` |

Felder: `key`, `type` (`text`, `number`, `choice`, `toggle`, `file`), `title`, `default`, `options` (`value`, `title`), `min`, `max`, `secret`. `secret` und `file` sind nur in `settings` erlaubt. Geheimnisse liegen im Schlüsselbund, alles andere in `Application Support/Padly/PluginData`. Einstellungen ändert man am Mac.

Grenzen des Pakets: 5 MB, entpackt 8 MB, 200 Dateien, keine Verknüpfungen, keine verschlüsselten Einträge.

## JavaScript-Schnittstelle

```js
padly.register({
  onStart(settings) {},
  onSettings(settings) {},
  actions: {
    name(parameter) { return { ok: true, message: "" }; }
  }
});
padly.settings;
padly.setState("name", { title: "12:00", symbol: "stop.fill" });
padly.every(500, () => {});
padly.cancel(id);
padly.log("Text");
```

Zustände gelten je Aktion und erscheinen sofort auf allen Tasten mit dieser Aktion. `every` hat ein Mindestintervall von 250 ms, höchstens 8 Zeitgeber. Es gibt weder `require` noch Dateizugriff, `fetch` oder Prozesse.

`padly.host` enthält nur die Funktionen der bestätigten Rechte. Alle liefern ein Promise.

| Funktion | Recht | Nur während eines Tastendrucks |
|---|---|---|
| `sendKey(keyCode, modifiers)` | `keyboard` | ja |
| `media(command)` (`playPause`, `nextTrack`, `previousTrack`, `volumeUp`, `volumeDown`, `mute`) | `media` | ja |
| `openApp(bundleIdentifier)` | `apps` | ja |
| `runScript(einstellungsSchlüssel)` startet die am Mac gewählte Datei, ohne Argumente | `shell` | ja |
| `fetch(url, { method, headers, body })` HTTPS oder HTTP (unverschlüsselt) zu `networkHosts`, Antwort bis 256 KB | `network` | nein |
| `notify(title, body)` | `notifications` | nein |

## Symbolnamen

- `playpause.fill` Play/Pause
- `play.fill` Play
- `stop.fill` Stopp
- `forward.fill` Vorwärts
- `backward.fill` Rückwärts
- `speaker.wave.3.fill` Lauter
- `speaker.wave.1.fill` Leiser
- `speaker.slash.fill` Stumm
- `mic.fill` Mikrofon
- `mic.slash.fill` Mikrofon aus
- `video.fill` Kamera an
- `video.slash.fill` Kamera aus
- `lock.fill` Schloss
- `moon.fill` Mond
- `display` Bildschirm
- `power` Ein/Aus
- `keyboard` Tastatur
- `terminal` Terminal
- `hammer.fill` Hammer
- `chevron.left.forwardslash.chevron.right` Code
- `ladybug.fill` Fehlersuche
- `arrow.clockwise` Neu laden
- `square.and.arrow.down` Sichern
- `magnifyingglass` Suchen
- `doc.on.doc` Kopieren
- `doc.on.clipboard` Einfügen
- `scissors` Ausschneiden
- `arrow.uturn.backward` Rückgängig
- `arrow.left` Pfeil links
- `arrow.right` Pfeil rechts
- `arrow.up` Pfeil hoch
- `arrow.down` Pfeil runter
- `house.fill` Haus
- `globe` Weltkugel
- `envelope.fill` Post
- `message.fill` Nachricht
- `calendar` Kalender
- `folder.fill` Ordner
- `music.note` Musik
- `photo` Bild
- `camera.fill` Foto
- `gearshape.fill` Einstellungen
- `star.fill` Stern
- `bolt.fill` Blitz
- `lightbulb.fill` Licht
- `timer` Uhr
- `xmark` Schließen
- `rectangle.fill` Fläche
- `plus` Plus
- `square.grid.2x2` Raster
