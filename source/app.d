/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   MIT
 */
module app;

import std.stdio : stderr, writeln;
import uim.synthesizer.application.dtos.app_info;
import uim.synthesizer.application.services.translation_service;
import uim.synthesizer.application.usecases.control_synthesizer;
import uim.synthesizer.infrastructure.clients.sdl_audio;
import uim.synthesizer.infrastructure.configuration.app_config;
import uim.synthesizer.persistence.repositories.embedded_translation_repository;
import uim.synthesizer.persistence.repositories.file_translation_repository;
import uim.synthesizer.presentation.cli.options;
import uim.synthesizer.presentation.web.web_server;
import uim.synthesizer.presentation.webview.webview_window;

/// Composition Root: einzige Stelle, die konkrete Adapter kennt.
int main(string[] args)
{
    try return run(args);
    catch (Exception e)
    {
        stderr.writeln("synthesizer: ", e.msg);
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

    auto synth = new ControlSynthesizer(new SdlAudioOutput);
    synth.start();
    scope (exit) synth.stop();

    auto server = new WebServer(synth, translator, config);
    immutable url = server.url ~ (options.languageGiven ? "?lang=" ~ language : "");

    version (Headless)
    {
        import std.stdio : stdout;

        server.run({
            writeln(translator.text(language, "cli.running"), " ", url);
            stdout.flush();
        });
    }
    else
    {
        import core.stdc.signal : SIG_DFL, SIGINT, signal, SIGTERM;
        import core.thread : Thread;
        import core.time : seconds;

        // Server im Hintergrund-Thread, Fenster im Haupt-Thread.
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
        showWindow(AppInfo.name, url, 1000, 820);
    }
    return 0;
}
