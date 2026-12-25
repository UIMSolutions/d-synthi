/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.infrastructure.configuration.app_config;

import std.conv : to;
import std.exception : enforce;
import std.file : exists, readText;
import std.json : JSONValue, parseJSON;
import std.process : environment;

/// Konfiguration. Vorrang: eingebettete Vorgaben < config/default.json < Umgebungsvariablen
/// (< Kommandozeile, siehe presentation.cli).
struct AppConfig
{
    ushort port;
    string mode;            /// "desktop", "server" oder "auto" (desktop, wenn eingebaut)
    string language;        /// "auto" oder Sprachcode
    string translationsDir;
    string tlsCertificate;  /// PEM-Dateien; beide gesetzt = HTTPS
    string tlsKey;

    bool tls() const pure nothrow @nogc @safe { return tlsCertificate.length && tlsKey.length; }

    static AppConfig load(string file = "config/default.json")
    {
        AppConfig c;
        c.apply(parseJSON(import("default.json")));
        if (file.exists) c.apply(parseJSON(file.readText));
        c.applyEnvironment(environment.toAA);
        enforce(!c.tlsCertificate.length == !c.tlsKey.length, "tlsCertificate and tlsKey must be set together");
        return c;
    }

    void apply(JSONValue json)
    {
        foreach (i, ref field; this.tupleof)
        {
            enum key = __traits(identifier, AppConfig.tupleof[i]);
            if (auto v = key in json.object)
            {
                static if (is(typeof(field) == string)) field = v.str;
                else field = v.integer.to!(typeof(field));
            }
        }
    }

    void applyEnvironment(string[string] env)
    {
        if (auto v = "SYNTHESIZER_PORT" in env)             port = (*v).to!ushort;
        if (auto v = "SYNTHESIZER_MODE" in env)             mode = *v;
        if (auto v = "SYNTHESIZER_LANGUAGE" in env)         language = *v;
        if (auto v = "SYNTHESIZER_TRANSLATIONS_DIR" in env) translationsDir = *v;
        if (auto v = "SYNTHESIZER_TLS_CERTIFICATE" in env)  tlsCertificate = *v;
        if (auto v = "SYNTHESIZER_TLS_KEY" in env)          tlsKey = *v;
    }
}
