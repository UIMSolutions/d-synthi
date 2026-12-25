# D-Synthi

Polyphoner Synthesizer in D mit Filter, LFO, Hüllkurve, Aufnahme und Wiedergabe. Die Oberfläche (tabler.io, htmx)
liefert vibe.d aus; sie erscheint in einem webview-Fenster oder im Browser. Der Ton läuft über SDL2.

Autor: Ozan Nurettin Süel · © 2026 Ozan Nurettin Süel · Lizenz: Apache 2.0 (siehe [LICENSE](LICENSE))

## Voraussetzungen
- dub und dmd oder ldc
- SDL2: `sudo apt install libsdl2-dev`
- nur für den Modus `desktop`: [libwebview](https://github.com/webview/webview) mit WebKitGTK

Zur Laufzeit ist kein Internet nötig: tabler.io und htmx sind in die Binärdatei eingebettet.

## Starten
    dub run                       # Modus desktop: eigenes Fenster (webview)
    dub run -- --mode=server      # Modus server: http://127.0.0.1:8765 im Browser öffnen
    dub run -c headless           # nur Modus server, baut ohne libwebview
    dub run -- --port=9000        # anderer Port
    dub run -- --lang=ja          # Sprache festlegen
    dub run -- --help             # Hilfe
    dub run -- --version          # Version, Autor, Copyright

## Flatpak
Bauen, installieren und weitergeben: [flatpak/README.md](flatpak/README.md).

## Sprachen
Deutsch, Englisch, Japanisch, Französisch, Spanisch, Türkisch. Reihenfolge der Auswahl:
Auswahl in der Oberfläche oder `--lang`, gespeicherte Auswahl (Cookie), Konfiguration,
Sprache des Browsers, Englisch.

Die Texte liegen in `data/i18n/<code>.json`. Sie werden eingebettet; liegt das Verzeichnis beim
Start im Arbeitsverzeichnis, gelten die Dateien von dort. Änderungen wirken so nach einem Neustart
ohne Kompilieren. Neue Sprache: Datei anlegen und `Language` in
`source/uim/synthesizer/domain/enumerations/language.d` ergänzen.

## Bedienung
Klaviatur per Maus, Touch oder Computertastatur. Belegt sind die Tasten an den Positionen
A W S E D F T G Y H U J K (QWERTY), auf anderen Layouts an derselben Stelle.
**Aufnahme:** „Aufnehmen“ schneidet den Klang mit, „Stopp“ beendet, „Abspielen“ gibt ihn wieder; dabei
kann man weiterspielen. Es gibt eine Aufnahme von höchstens 5 Minuten. Sie liegt nur im Arbeitsspeicher
und geht beim Beenden verloren.

Eine Erklärung aller Regler steht in der Oberfläche unter „Hilfe“.

## Konfiguration
`config/default.json`, überschrieben durch Umgebungsvariablen, diese durch die Kommandozeile.

| Schlüssel | Umgebungsvariable | Vorgabe |
|---|---|---|
| `port` | `SYNTHESIZER_PORT` | 8765 |
| `mode` | `SYNTHESIZER_MODE` | `auto` (`desktop`, wenn eingebaut, sonst `server`) |
| `language` | `SYNTHESIZER_LANGUAGE` | `auto` |
| `translationsDir` | `SYNTHESIZER_TRANSLATIONS_DIR` | `data/i18n` |
| `tlsCertificate` | `SYNTHESIZER_TLS_CERTIFICATE` | leer |
| `tlsKey` | `SYNTHESIZER_TLS_KEY` | leer |

Sind Zertifikat und Schlüssel (PEM) gesetzt, läuft der Server über HTTPS.

## Architektur
Hexagonal unter `source/uim/synthesizer/`; Abhängigkeiten zeigen nach innen.

| Schicht | Inhalt |
|---|---|
| `domain` | Synthesizer, Rekorder, Stimme, Hüllkurve, Filter, LFO, Oszillator, Wertebereiche, Sprachen |
| `ports` | Steuerung, Audioausgabe, Übersetzer, Übersetzungsquelle |
| `application` | Use Case `ControlSynthesizer`, `TranslationService`, `AppInfo` |
| `infrastructure` | Konfiguration, SDL-Audio |
| `persistence` | Übersetzungen eingebettet und aus Dateien |
| `presentation` | `cli`, `web` (vibe.d, Diet, WebSocket), `webview` |

`source/app.d` verdrahtet alles. Diagramme: [docs/uml.md](docs/uml.md), NAF: [docs/naf.md](docs/naf.md).

## Tests
    dub test -c headless
    dub build -c headless && tests/smoke.sh ./d-synthi

## Sicherheit
Der Server bindet nur an 127.0.0.1, prüft Host- und Origin-Header und setzt eine Content-Security-Policy.

## legacy/
Frühere Oberflächen (SDL, GTK), nicht Teil des Builds; sie beziehen sich auf die alten Module `synth.*`.
`original-2026-12-25.tar.gz` enthält den Stand vor dem Umbau.
