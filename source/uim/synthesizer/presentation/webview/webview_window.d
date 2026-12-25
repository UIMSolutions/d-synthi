/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.presentation.webview.webview_window;

version (Headless) {}
else:

import std.string : toStringz;

/// Minimale Anbindung an die C-API von libwebview (https://github.com/webview/webview).
private alias webview_t = void*;

private extern (C) nothrow @nogc
{
    webview_t webview_create(int debug_, void* window);
    void webview_destroy(webview_t w);
    void webview_run(webview_t w);
    void webview_set_title(webview_t w, const(char)* title);
    void webview_set_size(webview_t w, int width, int height, int hints);
    void webview_navigate(webview_t w, const(char)* url);
}

/// Zeigt die Oberfläche in einem nativen Fenster. Muss im Haupt-Thread laufen.
void showWindow(string title, string url, int width, int height)
{
    auto w = webview_create(0, null);
    if (w is null) throw new Exception("webview could not be created (libwebview/WebKitGTK installed?)");
    scope (exit) webview_destroy(w);
    webview_set_title(w, title.toStringz);
    webview_set_size(w, width, height, 0);
    webview_navigate(w, url.toStringz);
    webview_run(w);
}
