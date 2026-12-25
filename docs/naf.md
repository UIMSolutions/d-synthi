# NAF-v4-Beschreibung

| Sicht | Inhalt |
|---|---|
| C1 Fähigkeiten | Klänge spielen, formen, aufnehmen und abspielen; Bedienung in sechs Sprachen; Betrieb ohne Internet |
| C2 Ziel | Lokaler Synthesizer für eine Person an einem Rechner |
| S1 Dienste | Klangsteuerung (`/ws`), Oberfläche (`/`), Hilfe (`/help`), Info (`/about`) |
| S3 Schnittstellen | HTTP(S) und WebSocket mit JSON, nur 127.0.0.1; Kommandozeile |
| L1 Knoten | Browser oder webview, Anwendung, Audiogerät |
| L4 Aktivitäten | Eingabe, Prüfung, Domäne, Audio-Rendering (44,1 kHz, 512 Abtastwerte je Puffer) |
| L7 Informationen | Klangparameter, Noten, Übersetzungen, Konfiguration |
| P1 Ressourcen | D, vibe.d 0.10.7, tabler.io 1.0.0, htmx 2.0.4, SDL2, libwebview |
| P2 Aufbau | Ein Prozess; Server-Thread, Audio-Thread, Fenster im Haupt-Thread (Modus `desktop`) oder nur Server (Modus `server`) |
| A1 Metadaten | Version 1.1.0, Autor Ozan Nurettin Süel, © 2026, Lizenz Apache 2.0 |

## WebSocket-Nachrichten
| `t` | Felder |
|---|---|
| `noteOn`, `noteOff` | `note` (0–127) |
| `wave` | `value`: sine, square, saw, triangle |
| `filter` | `cutoff` (Hz), `resonance` |
| `lfo` | `rate` (Hz), `depth` (0–1), `target`: off, pitch, cutoff, amp |
| `env` | `attack`, `decay`, `release` (s), `sustain` (0–1) |
| `record`, `play`, `stop` | – |

Der Server meldet bei jeder Änderung `transport` mit `state` (stopped, recording, playing), `elapsed` und
`length` (ganze Sekunden) sowie `hasRecording`.

Werte außerhalb des Bereichs werden begrenzt, ungültige Nachrichten verworfen.
