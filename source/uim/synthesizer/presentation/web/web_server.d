/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.presentation.web.web_server;

import core.sync.semaphore : Semaphore;
import core.time : days, Duration, msecs;
import std.conv : to;
import std.digest.crc : crc32Of;
import std.digest : toHexString;
import vibe.core.core : runEventLoop;
import vibe.core.log : logDebug;
import vibe.data.json;
import vibe.http.router;
import vibe.http.server;
import vibe.http.websockets;
import vibe.stream.tls : createTLSContext, TLSContextKind;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.exceptions.invalid_parameter;
import uim.synthesizer.infrastructure.configuration.app_config;
import uim.synthesizer.ports.services.translator;
import uim.synthesizer.ports.usecases.synth_control;
import uim.synthesizer.presentation.web.page_view;

private struct Asset { string name, contentType, content; }

/// Alle statischen Dateien sind eingebettet; kein CDN, die Anwendung läuft offline.
private immutable Asset[] assets = [
    Asset("tabler.min.css", "text/css; charset=utf-8", import("assets/tabler.min.css")),
    Asset("app.css", "text/css; charset=utf-8", import("assets/app.css")),
    Asset("htmx.min.js", "text/javascript; charset=utf-8", import("assets/htmx.min.js")),
    Asset("app.js", "text/javascript; charset=utf-8", import("assets/app.js")),
];

/// Inbound-Adapter: vibe.d-Webserver mit WebSocket; steuert den Synthesizer über den Port.
final class WebServer
{
    private enum cookieName = "synthesizer_lang";
    private SynthControlPort synth;
    private TranslatorPort translator;
    private AppConfig config;
    private string assetVersion;
    private string[2] hosts;
    private Semaphore started;
    private string startError;

    this(SynthControlPort synth, TranslatorPort translator, AppConfig config)
    {
        this.synth = synth;
        this.translator = translator;
        this.config = config;
        started = new Semaphore;
        immutable port = ":" ~ config.port.to!string;
        hosts = ["127.0.0.1" ~ port, "localhost" ~ port];
        string all;
        foreach (a; assets) all ~= a.content;
        assetVersion = crc32Of(all).toHexString.idup;
    }

    string url() const { return scheme ~ hosts[0] ~ "/"; }

    /// Startet den Server und blockiert in der Event-Loop des aufrufenden Threads.
    /// onStarted läuft, sobald der Port wirklich belegt ist.
    void run(scope void delegate() onStarted = null)
    {
        HTTPListener listener;
        try listener = listen();
        catch (Exception e)
        {
            startError = e.msg;
            started.notify();
            throw e;
        }
        scope (exit) listener.stopListening();
        started.notify();
        if (onStarted) onStarted();
        runEventLoop();
    }

    /// Wartet auf den Start von run() in einem anderen Thread; Ergebnis ist die Fehlermeldung oder null.
    string waitUntilStarted(Duration timeout)
    {
        return started.wait(timeout) ? startError : "timeout";
    }

    private string scheme() const @safe { return config.tls ? "https://" : "http://"; }

    private HTTPListener listen()
    {
        auto router = new URLRouter;
        router.any("*", &guard);
        router.get("/", &index);
        router.get("/help", &help);
        router.get("/about", &about);
        router.get("/ws", handleWebSockets(&onSocket));
        foreach (a; assets) router.get("/assets/" ~ a.name, serve(a));

        auto settings = new HTTPServerSettings;
        settings.port = config.port;
        settings.bindAddresses = ["127.0.0.1"];
        if (config.tls)
        {
            settings.tlsContext = createTLSContext(TLSContextKind.server);
            settings.tlsContext.useCertificateChainFile(config.tlsCertificate);
            settings.tlsContext.usePrivateKeyFile(config.tlsKey);
        }
        return listenHTTP(settings, router);
    }

    /// Nur Anfragen an die eigene Loopback-Adresse (Schutz vor fremden Webseiten / DNS-Rebinding).
    private void guard(HTTPServerRequest req, HTTPServerResponse res) @safe
    {
        immutable host = req.headers.get("Host", "");
        immutable origin = req.headers.get("Origin", "");
        if ((host != hosts[0] && host != hosts[1]) || (origin.length && origin != scheme ~ host))
        {
            res.statusCode = HTTPStatus.forbidden;
            res.writeBody("forbidden", "text/plain");
            return;
        }
        res.headers["Content-Security-Policy"] =
            "default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self' data:; font-src 'self'; "
            ~ "connect-src 'self' " ~ (config.tls ? "wss://" : "ws://") ~ host
            ~ "; form-action 'self'; base-uri 'none'; frame-ancestors 'none'";
        res.headers["X-Content-Type-Options"] = "nosniff";
        res.headers["Referrer-Policy"] = "no-referrer";
    }

    private static HTTPServerRequestDelegate serve(immutable Asset asset)
    {
        return (HTTPServerRequest req, HTTPServerResponse res) @safe {
            res.headers["Cache-Control"] = "public, max-age=31536000, immutable"; // Version steht in der URL
            res.writeBody(asset.content, asset.contentType);
        };
    }

    private void index(HTTPServerRequest req, HTTPServerResponse res) @safe
    {
        auto view = pageView(req, res);
        res.render!("index.dt", view);
    }

    private void help(HTTPServerRequest req, HTTPServerResponse res) @safe
    {
        auto view = pageView(req, res);
        if (isFragment(req)) res.render!("_help.dt", view);
        else res.render!("help.dt", view);
    }

    private void about(HTTPServerRequest req, HTTPServerResponse res) @safe
    {
        auto view = pageView(req, res);
        if (isFragment(req)) res.render!("_about.dt", view);
        else res.render!("about.dt", view);
    }

    /// htmx lädt nur das Fragment für den Dialog, ein direkter Aufruf die ganze Seite.
    private static bool isFragment(HTTPServerRequest req) @safe
    {
        return req.headers.get("HX-Request", "") == "true";
    }

    /// Vorrang: ?lang= (wird gemerkt), Cookie, Konfiguration, Accept-Language, Englisch.
    private PageView pageView(HTTPServerRequest req, HTTPServerResponse res) @safe
    {
        res.headers["Cache-Control"] = "no-store";
        Language language;
        if (tryParseLanguage(req.query.get("lang", ""), language))
        {
            auto cookie = new Cookie;
            cookie.value = language;
            cookie.path = "/";
            cookie.maxAge = 365.days;
            cookie.httpOnly = true;
            cookie.secure = config.tls;
            cookie.sameSite = Cookie.SameSite.strict;
            res.cookies[cookieName] = cookie;
        }
        else if (!tryParseLanguage(req.cookies.get(cookieName, ""), language)
              && !tryParseLanguage(config.language, language))
            language = translator.negotiate(req.headers.get("Accept-Language", ""), Language.english);
        return PageView(language, assetVersion, translator);
    }

    private void onSocket(scope WebSocket sock) @safe nothrow
    {
        bool[128] held; // vom Client gehaltene Noten, werden beim Trennen losgelassen
        try
        {
            string sent;
            while (sock.connected)
            {
                // Neuen Stand melden, auch wenn Aufnahme oder Wiedergabe von selbst endet.
                immutable status = transportMessage();
                if (status != sent) { sock.send(status); sent = status; }
                if (!sock.waitForData(100.msecs)) continue;
                immutable text = sock.receiveText();
                try dispatch(text, held);
                catch (Exception e) logDebug("Ignored message: %s", e.msg);
            }
        }
        catch (Exception e) logDebug("WebSocket closed: %s", e.msg);

        () @trusted {
            foreach (n, h; held)
                if (h)
                    try synth.noteOff(cast(int) n);
                    catch (Exception e) logDebug("noteOff failed: %s", e.msg);
        }();
    }

    /// Ganze Sekunden genügen der Anzeige und halten die Zahl der Nachrichten klein.
    private string transportMessage() @trusted
    {
        immutable s = synth.transport();
        auto j = Json.emptyObject;
        j["t"] = "transport";
        j["state"] = s.state.to!string;
        j["elapsed"] = cast(int) s.elapsed;
        j["length"] = cast(int) s.length;
        j["hasRecording"] = s.length > 0;
        return j.toString();
    }

    private void dispatch(string text, ref bool[128] held) @trusted
    {
        auto j = parseJsonString(text);
        float num(string key) { return j[key].to!double; }

        switch (j["t"].get!string)
        {
            case "noteOn":
                immutable on = j["note"].get!int;
                synth.noteOn(on);
                held[on] = true;
                break;
            case "noteOff":
                immutable off = j["note"].get!int;
                synth.noteOff(off);
                held[off] = false;
                break;
            case "wave":   synth.setWaveform(j["value"].get!string.to!Waveform); break;
            case "filter": synth.setFilter(num("cutoff"), num("resonance")); break;
            case "lfo":    synth.setLfo(num("rate"), num("depth"), j["target"].get!string.to!LfoTarget); break;
            case "env":    synth.setEnvelope(num("attack"), num("decay"), num("sustain"), num("release")); break;
            case "record": synth.record(); break;
            case "play":   synth.play(); break;
            case "stop":   synth.stopTransport(); break;
            default: throw new InvalidParameterException("Unknown message type");
        }
    }
}
