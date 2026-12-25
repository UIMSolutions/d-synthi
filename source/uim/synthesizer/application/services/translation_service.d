/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.application.services.translation_service;

import std.algorithm : sort, SwapStrategy;
import std.conv : to;
import std.string : indexOf, split, strip;
import std.traits : EnumMembers;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.ports.repositories.translation_repository;
import uim.synthesizer.ports.services.translator;

/// Hält alle Texte im Speicher. Spätere Quellen überschreiben frühere.
/// Nach dem Konstruktor unveränderlich, daher ohne Sperre aus mehreren Threads lesbar.
final class TranslationService : TranslatorPort
{
    private string[string][Language] catalogs;

    this(TranslationRepository[] sources...)
    {
        foreach (language; EnumMembers!Language)
        {
            string[string] merged;
            foreach (source; sources)
                foreach (key, value; source.load(language)) merged[key] = value;
            catalogs[language] = merged;
        }
    }

    string text(Language language, string key) const @safe
    {
        if (auto hit = key in catalogs[language]) return *hit;
        if (auto hit = key in catalogs[Language.english]) return *hit;
        return key;
    }

    Language negotiate(string acceptLanguage, Language fallback) const @safe
    {
        static struct Choice { Language language; double quality; }
        Choice[] choices;
        foreach (entry; acceptLanguage.split(','))
        {
            immutable semi = entry.indexOf(';');
            Choice c = { quality: 1 };
            if (!tryParseLanguage(semi < 0 ? entry : entry[0 .. semi], c.language)) continue;
            immutable q = semi < 0 ? -1 : entry.indexOf("q=", semi);
            if (q >= 0)
            {
                try c.quality = entry[q + 2 .. $].strip.to!double;
                catch (Exception) continue;
            }
            if (c.quality > 0) choices ~= c;
        }
        if (!choices.length) return fallback;
        choices.sort!((a, b) => a.quality > b.quality, SwapStrategy.stable);
        return choices[0].language;
    }
}
