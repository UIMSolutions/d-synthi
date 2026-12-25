/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.presentation.cli.options;

import std.algorithm : among, map;
import std.array : join;
import std.format : format;
import std.getopt : getopt;
import std.process : environment;
import std.traits : EnumMembers;
import uim.synthesizer.application.dtos.app_info;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.infrastructure.configuration.app_config;
import uim.synthesizer.ports.services.translator;

struct CliOptions
{
    bool help, showVersion;
    bool languageGiven;     /// --lang wurde angegeben (geht vor gespeicherter Auswahl)
}

/// Überträgt die Kommandozeile auf die Konfiguration; wirft bei unbekannten Optionen.
CliOptions parseCommandLine(string[] args, ref AppConfig config)
{
    CliOptions o;
    string language;
    getopt(args, "mode|m", &config.mode, "port|p", &config.port, "lang|l", &language,
           "help|h", &o.help, "version|v", &o.showVersion);
    if (args.length > 1) throw new Exception("Unexpected argument: " ~ args[1]);
    if (language.length) { config.language = language; o.languageGiven = true; }
    if (!config.mode.among("auto", "desktop", "server"))
        throw new Exception("Unsupported mode: " ~ config.mode ~ " (desktop|server|auto)");
    Language parsed;
    if (config.language != "auto" && !tryParseLanguage(config.language, parsed))
        throw new Exception("Unsupported language: " ~ config.language ~ " (" ~ languageCodes ~ ")");
    return o;
}

/// Sprache für Konsolenausgaben: Konfiguration, sonst Systemsprache, sonst Englisch.
Language consoleLanguage(string configured)
{
    Language l;
    if (tryParseLanguage(configured, l)) return l;
    foreach (name; ["LC_ALL", "LC_MESSAGES", "LANG"])
    {
        immutable v = environment.get(name, "");
        if (v.length) return tryParseLanguage(v, l) ? l : Language.english;
    }
    return Language.english;
}

string helpText(const TranslatorPort t, Language l)
{
    return format("%s %s\n%s\n\n%s: d-synthi [--mode=desktop|server] [--port=8765] [--lang=%s]\n\n"
        ~ "  -m, --mode     %s\n  -p, --port     %s\n  -l, --lang     %s\n  -h, --help     %s\n  -v, --version  %s\n",
        AppInfo.name, AppInfo.appVersion, t.text(l, "about.description"),
        t.text(l, "cli.usage"), languageCodes,
        t.text(l, "cli.mode"), t.text(l, "cli.port"), t.text(l, "cli.lang"), t.text(l, "cli.help"), t.text(l, "cli.version"));
}

string versionText(const TranslatorPort t, Language l)
{
    return format("%s %s\n%s: %s\n%s: %s\n%s: %s",
        AppInfo.name, AppInfo.appVersion,
        t.text(l, "about.author"), AppInfo.author,
        t.text(l, "about.copyright"), AppInfo.copyright,
        t.text(l, "about.license"), AppInfo.license);
}

private string languageCodes() { return [EnumMembers!Language].map!(l => cast(string) l).join("|"); }
