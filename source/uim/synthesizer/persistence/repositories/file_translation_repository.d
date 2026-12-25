/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.persistence.repositories.file_translation_repository;

import std.file : exists, readText;
import std.path : buildPath;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.persistence.mappers.translation_mapper;
import uim.synthesizer.ports.repositories.translation_repository;

/// Übersetzungen aus einem Verzeichnis: Texte anpassen, ohne neu zu kompilieren.
final class FileTranslationRepository : TranslationRepository
{
    private string directory;

    this(string directory) { this.directory = directory; }

    string[string] load(Language language)
    {
        immutable path = directory.buildPath(cast(string) language ~ ".json");
        return directory.length && path.exists ? toCatalog(path.readText) : null;
    }
}
