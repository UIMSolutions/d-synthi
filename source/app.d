/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module app;

import std.stdio : stderr, stdout, writeln;
import uim.synthesizer.application.dtos.app_info;
import uim.synthesizer.application.services.translation_service;
import uim.synthesizer.application.usecases.control_synthesizer;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.infrastructure.clients.sdl_audio;
import uim.synthesizer.infrastructure.configuration.app_config;
import uim.synthesizer.persistence.repositories.embedded_translation_repository;
import uim.synthesizer.persistence.repositories.file_translation_repository;
import uim.synthesizer.ports.services.translator;
import uim.synthesizer.presentation.cli.options;
import uim.synthesizer.presentation.web.web_server;
import uim.synthesizer.presentation.webview.webview_window;

/// Composition Root: einzige Stelle, die konkrete Adapter kennt.
int main(string[] args)
{
    try return run(args);
    catch (Exception e)
    {
        stderr.writeln("d-synthi: ", e.msg);
        return 1;
    }
}

private int run(string[] args)
{
    auto config = AppConfig.load();
    immutable options = parseCommandLine(args, config);
    auto translator = new TranslationService(new EmbeddedTranslationRepository,
                                             new FileTranslationRepository(config.translationsDir));
    immutable language = consoleLanguage(config.language);

    if (options.help)        { writeln(helpText(translator, language)); return 0; }
    if (options.showVersion) { writeln(versionText(translator, language)); return 0; }

    if (config.mode == "desktop" && !desktopAvailable)
    {
        stderr.writeln("d-synthi: ", translator.text(language, "cli.noDesktop"));
        return 1;
    }

    auto synth = new ControlSynthesizer(new SdlAudioOutput);
    synth.start();
    scope (exit) synth.stop();

    auto server = new WebServer(synth, translator, config);
    immutable url = server.url ~ (options.languageGiven ? "?lang=" ~ language : "");

    if (config.mode == "server" || (config.mode == "auto" && !desktopAvailable))
    {
        server.run({
            writeln(translator.text(language, "cli.running"), " ", url);
            stdout.flush();
        });
        return 0;
    }
    return runDesktop(server, url, translator, language);
}

version (Headless)
{
    private enum desktopAvailable = false;
    private int runDesktop(WebServer, string, const TranslatorPort, Language) { assert(0); }
}
else
{
    private enum desktopAvailable = true;

    /// Modus "desktop": Server im Hintergrund-Thread, webview-Fenster im Haupt-Thread.
    private int runDesktop(WebServer server, string url, const TranslatorPort translator, Language language)
    {
        import core.stdc.signal : SIG_DFL, SIGINT, signal, SIGTERM;
        import core.thread : Thread;
        import core.time : seconds;

        auto thread = new Thread({
            try server.run();
            catch (Exception) {} // Meldung kommt über waitUntilStarted
        });
        thread.isDaemon = true;
        thread.start();

        if (immutable error = server.waitUntilStarted(10.seconds))
        {
            stderr.writeln(translator.text(language, "cli.serverFailed"), " ", error);
            return 1;
        }
        // vibe.d fängt SIGINT/SIGTERM ab, beendet aber nur seine Event-Loop, nicht das Fenster.
        signal(SIGINT, SIG_DFL);
        signal(SIGTERM, SIG_DFL);
        showWindow(AppInfo.name, url, 1000, 900);
        return 0;
    }
}
