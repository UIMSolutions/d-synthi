/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.application.dtos.app_info;

/// Angaben zu Autor, Copyright und Version; einzige Quelle für Oberfläche und Kommandozeile.
struct AppInfo
{
    enum name       = "D-Synthi";
    enum appVersion = "1.1.0";
    enum author     = "Ozan Nurettin Süel";
    enum copyright  = "© 2026 Ozan Nurettin Süel";
    enum license    = "Apache-2.0";
    enum thirdParty = "vibe.d (MIT) · Tabler 1.0.0 (MIT) · htmx 2.0.4 (0BSD) · SDL 2 (zlib) · webview (MIT)";
}
