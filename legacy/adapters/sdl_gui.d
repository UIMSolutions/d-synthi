module synth.adapters.sdl_gui;

import std.algorithm : max;
import bindbc.sdl;
import synth.adapters.pixel_font;
import synth.adapters.widgets;
import synth.application.ports;
import synth.domain.lfo;
import synth.domain.waveform;

/// Inbound-Adapter: grafische Oberfläche (Regler, Buttons, Klaviatur) mit SDL2.
/// Bedienung per Maus; Computertastatur (A..K) spielt weiterhin Noten.
final class SdlGui
{
    private SynthControlPort port;
    private SDL_Window* win;
    private SDL_Renderer* ren;

    private Slider cutoff, res, rate, depth;
    private Slider atk, dec, sus, rel;
    private Button[4] waveButtons, targetButtons;
    private immutable waveValues = [Waveform.sine, Waveform.square, Waveform.saw, Waveform.triangle];
    private immutable targetValues = [LfoTarget.off, LfoTarget.pitch, LfoTarget.cutoff, LfoTarget.amp];
    private Waveform wave = Waveform.saw;
    private LfoTarget target = LfoTarget.off;

    private enum pianoY = 330, whiteH = 100, blackH = 60, whiteW = 75, pianoX = 20;
    private immutable int[8] whiteNotes = [60, 62, 64, 65, 67, 69, 71, 72];
    private immutable int[5] blackNotes = [61, 63, 66, 68, 70];
    private immutable int[5] blackAfter = [0, 1, 3, 4, 5]; // nach welcher weißen Taste

    private bool[128] pressed;
    private Slider* dragging;
    private int mouseNote = -1;

    this(SynthControlPort port)
    {
        this.port = port;
        cutoff = Slider("CUTOFF", "%.0f HZ", SDL_Rect(140, 94, 360, 16), 40, 16000, true);  cutoff.setValue(8000);
        res    = Slider("RESONANCE", "%.2f", SDL_Rect(140, 130, 360, 16), 0.5f, 12, false); res.setValue(0.7f);
        rate   = Slider("RATE", "%.1f HZ", SDL_Rect(140, 238, 360, 16), 0.1f, 20, true);    rate.setValue(5);
        depth  = Slider("DEPTH", "%.2f", SDL_Rect(140, 274, 360, 16), 0, 1, false);         depth.setValue(0);

        atk = Slider("ATTACK",  "%.3f S", SDL_Rect(780, 94, 140, 16), 0.001f, 2, true);  atk.setValue(0.01f);
        dec = Slider("DECAY",   "%.2f S", SDL_Rect(780, 130, 140, 16), 0.01f, 2, true);  dec.setValue(0.1f);
        sus = Slider("SUSTAIN", "%.2f",   SDL_Rect(780, 166, 140, 16), 0, 1, false);     sus.setValue(0.7f);
        rel = Slider("RELEASE", "%.2f S", SDL_Rect(780, 202, 140, 16), 0.01f, 4, true);  rel.setValue(0.3f);

        string[4] wn = ["SINE", "SQUARE", "SAW", "TRIANGLE"];
        string[4] tn = ["OFF", "PITCH", "CUTOFF", "AMP"];
        foreach (i; 0 .. 4)
        {
            waveButtons[i] = Button(wn[i], SDL_Rect(20 + i * 150, 24, 140, 32));
            targetButtons[i] = Button(tn[i], SDL_Rect(20 + i * 150, 190, 140, 28));
        }
    }

    private static int noteFor(SDL_Keycode k)
    {
        switch (k)
        {
            case SDLK_a: return 60; case SDLK_w: return 61;
            case SDLK_s: return 62; case SDLK_e: return 63;
            case SDLK_d: return 64; case SDLK_f: return 65;
            case SDLK_t: return 66; case SDLK_g: return 67;
            case SDLK_y: return 68; case SDLK_h: return 69;
            case SDLK_u: return 70; case SDLK_j: return 71;
            case SDLK_k: return 72;
            default: return -1;
        }
    }

    private SDL_Rect blackRect(int i)
    {
        return SDL_Rect(pianoX + (blackAfter[i] + 1) * whiteW - 22, pianoY, 44, blackH);
    }

    private int noteAt(int x, int y)
    {
        foreach (i; 0 .. 5)
            if (blackRect(i).contains(x, y)) return blackNotes[i];
        foreach (i; 0 .. 8)
            if (SDL_Rect(pianoX + i * whiteW, pianoY, whiteW, whiteH).contains(x, y)) return whiteNotes[i];
        return -1;
    }

    private void press(int n)   { pressed[n] = true;  port.noteOn(n); }
    private void release(int n) { pressed[n] = false; port.noteOff(n); }

    private void pushParams()
    {
        port.setFilter(cutoff.value, res.value);
        port.setLfo(rate.value, depth.value, target);
        port.setEnvelope(atk.value, dec.value, sus.value, rel.value);
    }

    private void onPress(int x, int y)
    {
        foreach (s; [&cutoff, &res, &rate, &depth, &atk, &dec, &sus, &rel])
        {
            auto hit = SDL_Rect(s.r.x - 8, s.r.y - 6, s.r.w + 16, s.r.h + 12);
            if (hit.contains(x, y)) { dragging = s; s.setFromX(x); pushParams(); return; }
        }
        foreach (i; 0 .. 4)
        {
            if (waveButtons[i].r.contains(x, y)) { wave = waveValues[i]; port.setWaveform(wave); return; }
            if (targetButtons[i].r.contains(x, y)) { target = targetValues[i]; pushParams(); return; }
        }
        int n = noteAt(x, y);
        if (n >= 0) { mouseNote = n; press(n); }
    }

    private bool handle(ref SDL_Event e)
    {
        switch (e.type)
        {
            case SDL_QUIT: return false;
            case SDL_MOUSEBUTTONDOWN:
                if (e.button.button == SDL_BUTTON_LEFT) onPress(e.button.x, e.button.y);
                break;
            case SDL_MOUSEMOTION:
                if (dragging) { dragging.setFromX(e.motion.x); pushParams(); }
                break;
            case SDL_MOUSEBUTTONUP:
                dragging = null;
                if (mouseNote >= 0) { release(mouseNote); mouseNote = -1; }
                break;
            case SDL_KEYDOWN:
                if (e.key.repeat) break;
                if (e.key.keysym.sym == SDLK_ESCAPE) return false;
                int n = noteFor(e.key.keysym.sym);
                if (n >= 0) press(n);
                break;
            case SDL_KEYUP:
                int n = noteFor(e.key.keysym.sym);
                if (n >= 0) release(n);
                break;
            default: break;
        }
        return true;
    }

    /// Zeichnet die ADSR-Kurve im echten Zeitmaßstab (Sustain-Phase als feste Haltezeit).
    private void drawEnvelope()
    {
        drawText(ren, "PREVIEW", 660, 232, 2, 130, 180, 255);
        auto box = SDL_Rect(660, 250, 320, 150);
        fillRect(ren, box, 24, 26, 32);

        immutable a = atk.value, d = dec.value, s = sus.value, r = rel.value;
        immutable hold = max(0.1f, 0.25f * (a + d + r));
        immutable total = a + d + hold + r;
        immutable px = box.x + 8, pw = box.w - 16, py = box.y + 8, ph = box.h - 16;

        int X(float t) { return px + cast(int)(pw * t / total); }
        int Y(float v) { return py + cast(int)(ph * (1.0f - v)); }

        immutable float[5] ts = [0, a, a + d, a + d + hold, total];
        immutable float[5] vs = [0, 1, s, s, 0];

        SDL_SetRenderDrawColor(ren, 70, 74, 88, 255);   // Basislinie und Phasengrenzen
        SDL_RenderDrawLine(ren, px, Y(0), px + pw, Y(0));
        foreach (i; 1 .. 4) SDL_RenderDrawLine(ren, X(ts[i]), py, X(ts[i]), Y(0));

        SDL_SetRenderDrawColor(ren, 70, 150, 230, 255);
        foreach (i; 0 .. 4)
            SDL_RenderDrawLine(ren, X(ts[i]), Y(vs[i]), X(ts[i + 1]), Y(vs[i + 1]));
    }

    private void draw()
    {
        SDL_SetRenderDrawColor(ren, 30, 32, 38, 255);
        SDL_RenderClear(ren);

        drawText(ren, "WAVEFORM", 20, 8, 2, 130, 180, 255);
        foreach (i; 0 .. 4) waveButtons[i].draw(ren, wave == waveValues[i]);

        drawText(ren, "FILTER", 20, 72, 2, 130, 180, 255);
        cutoff.draw(ren);
        res.draw(ren);

        drawText(ren, "ENVELOPE", 660, 72, 2, 130, 180, 255);
        atk.draw(ren); dec.draw(ren); sus.draw(ren); rel.draw(ren);
        drawEnvelope();

        drawText(ren, "LFO", 20, 168, 2, 130, 180, 255);
        foreach (i; 0 .. 4) targetButtons[i].draw(ren, target == targetValues[i]);
        rate.draw(ren);
        depth.draw(ren);

        foreach (i; 0 .. 8)
        {
            auto r = SDL_Rect(pianoX + i * whiteW, pianoY, whiteW - 2, whiteH);
            if (pressed[whiteNotes[i]]) fillRect(ren, r, 120, 190, 255); else fillRect(ren, r, 238, 238, 242);
        }
        foreach (i; 0 .. 5)
        {
            auto r = blackRect(i);
            if (pressed[blackNotes[i]]) fillRect(ren, r, 70, 150, 230); else fillRect(ren, r, 20, 20, 24);
        }
        SDL_RenderPresent(ren);
    }

    void run()
    {
        win = SDL_CreateWindow("Synthesizer", SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
                               1000, 450, SDL_WINDOW_SHOWN);
        scope (exit) SDL_DestroyWindow(win);
        ren = SDL_CreateRenderer(win, -1, SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
        if (ren is null) ren = SDL_CreateRenderer(win, -1, SDL_RENDERER_SOFTWARE);
        scope (exit) SDL_DestroyRenderer(ren);

        pushParams();
        port.setWaveform(wave);
        draw();

        SDL_Event e;
        while (SDL_WaitEvent(&e))
        {
            if (!handle(e)) break;
            draw();
        }
    }
}
