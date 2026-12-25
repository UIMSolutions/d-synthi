module uim.synthesizer.infrastructure.tests.config_test;

version (unittest):

import std.exception : assertThrown;
import std.json : parseJSON;
import uim.synthesizer.infrastructure.configuration.app_config;
import uim.synthesizer.presentation.cli.options;

unittest // Vorrang: Datei < Umgebung < Kommandozeile
{
    AppConfig c;
    c.apply(parseJSON(`{"port": 1000, "mode": "auto", "language": "de"}`));
    assert(c.port == 1000 && c.language == "de");
    c.applyEnvironment(["SYNTHESIZER_PORT": "2000"]);
    assert(c.port == 2000 && c.language == "de");
    immutable o = parseCommandLine(["app", "--port=3000", "--lang=tr", "--mode=server"], c);
    assert(c.port == 3000 && c.language == "tr" && c.mode == "server" && o.languageGiven);
}

unittest // ungültige Eingaben werden abgewiesen
{
    AppConfig c = { language: "auto", mode: "auto" };
    assertThrown(parseCommandLine(["app", "--mode=xx"], c));
    c.mode = "auto";
    assertThrown(parseCommandLine(["app", "--lang=xx"], c));
    c.language = "auto";
    assertThrown(parseCommandLine(["app", "--unknown"], c));
    assertThrown(parseCommandLine(["app", "--port=99999"], c));
    assertThrown(c.applyEnvironment(["SYNTHESIZER_PORT": "abc"]));
}
