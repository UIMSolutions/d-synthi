/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.persistence.repositories.embedded_translation_repository;

import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.persistence.mappers.translation_mapper;
import uim.synthesizer.ports.repositories.translation_repository;

/// Übersetzungen aus data/i18n, beim Kompilieren in die Binärdatei eingebettet.
final class EmbeddedTranslationRepository : TranslationRepository
{
    string[string] load(Language language)
    {
        final switch (language)
        {
            static foreach (member; __traits(allMembers, Language))
            {
                case __traits(getMember, Language, member):
                    return toCatalog(import("i18n/" ~ __traits(getMember, Language, member) ~ ".json"));
            }
        }
    }
}
