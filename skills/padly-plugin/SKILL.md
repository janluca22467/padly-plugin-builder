---
name: padly-plugin
description: Baut ein Plugin für Padly (das Tastenfeld für den Mac im Browser) und gibt am Ende die fertige .padplug-Datei heraus. Verwende den Skill, wenn der Nutzer ein Padly-Plugin, eine neue Padly-Taste mit eigener Logik oder eine .padplug-Datei erstellen, ändern, prüfen oder packen möchte.
---

# Padly-Plugin bauen

Ergebnis ist immer eine fertige `.padplug`-Datei, nicht nur Quelltext.

## Ablauf

1. **Verstehen.** Was soll die Taste tun, was soll auf ihr stehen? Frage nur, wenn davon abhängt, welche Rechte nötig sind.
2. **Format lesen.** [references/format.md](references/format.md) nennt Manifest, Rechte, JavaScript-Schnittstelle und Symbolnamen. Nichts erfinden, was dort nicht steht.
3. **Schreiben.** Ordner `padly-plugins/<name>/` im Arbeitsverzeichnis mit `manifest.json` (ohne `files`) und `plugin.js`, optional `assets/*.png`.
4. **Bauen.** Im Arbeitsverzeichnis:

   ```bash
   swift "<Skill-Ordner>/scripts/padplug.swift" padly-plugins/<name> dist/<name>.padplug
   ```

   Das Skript prüft den Code in JavaScriptCore mit nachgebildeter Padly-Schnittstelle, trägt die Prüfsummen ein, signiert, packt und lässt ein gefundenes Padly das Paket gegenprüfen.
5. **Nachbessern.** Fehler beheben und neu bauen, bis das Skript mit Erfolg endet. Warnungen lesen: Entweder beheben oder dem Nutzer erklären.
6. **Datei herausgeben.** Gib die `.padplug`-Datei aus (mit einem Werkzeug zum Senden von Dateien, sonst mit vollem Pfad). Nenne in wenigen Sätzen die verlangten Rechte und wie man importiert: in Padly unter „Plugins“, „Plugin importieren…“, oder per Doppelklick.

## Regeln

- Nur die Rechte verlangen, die der Code wirklich nutzt. `keyboard` und `shell` kurz begründen.
- Keine Passwörter oder Schlüssel in Code oder Manifest. Dafür gibt es Einstellungsfelder mit `"secret": true`.
- Der Signierschlüssel liegt im Schlüsselbund des Macs. Er wird nie ausgegeben, kopiert oder committet. macOS kann beim ersten Zugriff nachfragen.
- Ist das Paket mit einem eigenen Schlüssel signiert, zeigt Padly beim Import einen Hinweis. Das ist erwartet.
- Nichts veröffentlichen. Das Paket in eine Bibliothek zu laden ist ein eigener, ausdrücklicher Auftrag.
