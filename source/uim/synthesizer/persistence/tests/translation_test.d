module uim.synthesizer.persistence.tests.translation_test;

version (unittest):

import std.algorithm : canFind, sort;
import std.array : array, split;
import std.file : mkdirRecurse, rmdirRecurse, tempDir, write;
import std.path : buildPath;
import std.process : thisProcessID;
import std.conv : to;
import std.string : strip;
import std.traits : EnumMembers;
import uim.synthesizer.application.services.translation_service;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.persistence.repositories.embedded_translation_repository;
import uim.synthesizer.persistence.repositories.file_translation_repository;

unittest // alle Sprachen haben dieselben, nicht leeren Schlüssel
{
    auto repo = new EmbeddedTranslationRepository;
    auto expected = repo.load(Language.english).keys.sort.array;
    foreach (l; EnumMembers!Language)
    {
        auto catalog = repo.load(l);
        assert(catalog.keys.sort.array == expected, l);
        foreach (key, value; catalog) assert(value.strip.length, l ~ ": " ~ key);
        assert(catalog["keys.letters"].split(" ").length == 13, l);
    }
}

unittest // Aushandlung der Sprache und Rückfall
{
    auto t = new TranslationService(new EmbeddedTranslationRepository);
    assert(t.negotiate("it, tr;q=0.4, fr-CH;q=0.9", Language.english) == Language.french);
    assert(t.negotiate("es;q=0, ja;q=0.1", Language.english) == Language.japanese);
    assert(t.negotiate("de;q=x", Language.english) == Language.english);
    assert(t.negotiate("", Language.turkish) == Language.turkish);
    assert(t.text(Language.german, "help.title") == "Hilfe");
    assert(t.text(Language.german, "missing.key") == "missing.key");
}

unittest // Dateien überschreiben eingebettete Texte, fehlende Dateien stören nicht
{
    immutable dir = tempDir.buildPath("synthesizer-test-" ~ thisProcessID.to!string);
    dir.mkdirRecurse;
    scope (exit) dir.rmdirRecurse;
    dir.buildPath("fr.json").write(`{"help.title":"Mode d'emploi"}`);
    auto t = new TranslationService(new EmbeddedTranslationRepository, new FileTranslationRepository(dir));
    assert(t.text(Language.french, "help.title") == "Mode d'emploi");
    assert(t.text(Language.french, "about.author") == "Auteur");
    assert(t.text(Language.german, "help.title") == "Hilfe");
}
