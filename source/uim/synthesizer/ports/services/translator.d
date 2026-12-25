/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.ports.services.translator;

import uim.synthesizer.domain.enumerations.language;

/// Inbound-Port: Texte in der gewünschten Sprache.
interface TranslatorPort
{
    /// Text zum Schlüssel; Rückfall auf Englisch, dann auf den Schlüssel selbst.
    string text(Language language, string key) const @safe;

    /// Beste unterstützte Sprache zu einem Accept-Language-Header, sonst `fallback`.
    Language negotiate(string acceptLanguage, Language fallback) const @safe;
}
