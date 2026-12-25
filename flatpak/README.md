# D-Synthi als Flatpak

App-ID: `io.github.UIMSolutions.d_synthi` · Runtime: GNOME 51 · Compiler: ldc (SDK-Erweiterung 26.08)

| Datei | Zweck |
|---|---|
| `io.github.UIMSolutions.d_synthi.yml` | Flatpak-Manifest: baut libwebview und die Konfiguration `desktop` |
| `dub-sources.json` | dub-Abhängigkeiten als Offline-Quellen (generiert) |
| `generate-dub-sources.py` | erzeugt `dub-sources.json` aus `../dub.selections.json` |
| `*.desktop`, `*.metainfo.xml`, `*.svg` | Menüeintrag, AppStream-Metadaten, Icon |

Alle Befehle laufen im Projektverzeichnis.

## Einmalig: Laufzeit, SDK und Compiler
```bash
flatpak install --user flathub org.gnome.Sdk//51 org.gnome.Platform//51 \
    org.freedesktop.Sdk.Extension.ldc//26.08 org.freedesktop.Sdk.Extension.llvm22//26.08
```

## Bauen und installieren
```bash
flatpak-builder --user --install --force-clean build-dir flatpak/io.github.UIMSolutions.d_synthi.yml
flatpak run io.github.UIMSolutions.d_synthi
```

## Weitergeben als einzelne Datei
```bash
flatpak-builder --user --force-clean --repo=repo build-dir flatpak/io.github.UIMSolutions.d_synthi.yml
flatpak build-bundle repo D-Synthi.flatpak io.github.UIMSolutions.d_synthi \
    --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo

# auf dem Zielrechner
flatpak install --user D-Synthi.flatpak
```
Das Bundle gilt für die Architektur, auf der es gebaut wurde. Es aktualisiert sich nicht von selbst.

## Neue Version
1. `appVersion` in `source/uim/synthesizer/application/dtos/app_info.d` erhöhen.
2. In der `metainfo.xml` einen `<release>`-Eintrag ergänzen.
3. Bei geänderter `dub.selections.json`: `./flatpak/generate-dub-sources.py`.

## Sandbox
- Erlaubt sind Fenster, Grafik und Ton (PulseAudio/PipeWire), kein Zugriff auf Dateien oder Netzwerk.
- Der Server lauscht im eigenen Netzwerk-Namespace der Sandbox. Port 8765 kann daher nicht mit
  Programmen auf dem Host kollidieren, und `--mode=server` ist von außen nicht erreichbar.
- `GIO_USE_PROXY_RESOLVER=dummy` und `GIO_USE_NETWORK_MONITOR=base` sind nötig, weil WebKit die
  Seite ohne Netzwerkrecht sonst nicht lädt.
