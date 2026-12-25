/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.persistence.mappers.translation_mapper;

import std.json : parseJSON;

/// Wandelt ein flaches JSON-Objekt in eine Tabelle Schlüssel -> Text.
string[string] toCatalog(string json)
{
    string[string] result;
    foreach (key, value; parseJSON(json).object) result[key] = value.str;
    return result;
}
