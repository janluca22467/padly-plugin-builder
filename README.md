<div align="center">

<img src="docs/icon.png" width="96" alt="App-Symbol von Padly">

# Padly Plugin Builder

**Beschreib eine Taste, bekomm die fertige `.padplug`-Datei.**

![Claude Code Plugin](https://img.shields.io/badge/Claude_Code-Plugin-35383D)
![macOS](https://img.shields.io/badge/macOS-14%2B-C4356F)

<img src="docs/bauen.svg" alt="Terminal: Das Bauskript meldet das fertige Paket dist/wuerfel.padplug">

</div>

Ein Plugin für Claude Code, das Plugins für [Padly](https://github.com/janluca22467/padly-releases), das Tastenfeld für den Mac im Browser, schreibt, prüft, signiert und packt. Fertige Beispiele stehen in der [Plugin-Bibliothek](https://github.com/janluca22467/padly-plugins).

## Installieren

In Claude Code:

```
/plugin marketplace add janluca22467/padly-plugin-builder
```

```
/plugin install padly-plugin-builder@padly-plugin-builder
```

## Benutzen

```
Bau mir ein Padly-Plugin: eine Taste, die würfelt und die Zahl anzeigt.
```

Heraus kommt `dist/<name>.padplug`. In Padly unter „Plugins“ → „Plugin importieren…“ öffnen.

## Bauen ohne Claude

```bash
swift skills/padly-plugin/scripts/padplug.swift examples/wuerfel dist/wuerfel.padplug
```

## Was geprüft wird

- Der Code läuft in JavaScriptCore gegen eine nachgebildete Padly-Schnittstelle. Jede Aktion aus dem Manifest muss vorhanden sein.
- Ein installiertes Padly prüft das Paket zusätzlich mit denselben Regeln wie beim Import.

## Signatur

Beim ersten Bauen entsteht ein Signierschlüssel im Schlüsselbund deines Macs. Er verlässt ihn nicht. Padly zeigt bei Paketen mit fremdem Schlüssel beim Import einen Hinweis; lokal gebaute Pakete lassen sich trotzdem installieren.

## Inhalt

| Pfad | Zweck |
|---|---|
| `skills/padly-plugin/SKILL.md` | Ablauf und Regeln |
| `skills/padly-plugin/references/format.md` | Manifest, Rechte, Schnittstelle, Symbole |
| `skills/padly-plugin/scripts/padplug.swift` | Prüfen, signieren, packen |
| `examples/wuerfel` | Kleinstes Beispiel |
