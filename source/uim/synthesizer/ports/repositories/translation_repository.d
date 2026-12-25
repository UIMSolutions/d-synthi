/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.ports.repositories.translation_repository;

import uim.synthesizer.domain.enumerations.language;

/// Outbound-Port: Quelle für Übersetzungen (Schlüssel -> Text).
interface TranslationRepository
{
    /// Leer, wenn die Quelle diese Sprache nicht enthält.
    string[string] load(Language language);
}
