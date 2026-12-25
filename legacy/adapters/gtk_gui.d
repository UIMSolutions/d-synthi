module synth.adapters.gtk_gui;

import std.format : format;
import std.math : log, pow;
import std.string : indexOf, toUpper;
import std.typecons : Scoped;

import cairo.Context;
import gdk.Event;
import gtk.Box;
import gtk.Button;
import gtk.ComboBox;
import gtk.ComboBoxText;
import gtk.DrawingArea;
import gtk.Grid;
import gtk.Label;
import gtk.Main;
import gtk.MainWindow;
import gtk.Range;
import gtk.Scale;
import gtk.Widget;
import gtkc.gtktypes : GtkAlign, GtkOrientation;

import synth.application.ports;
import synth.domain.lfo;
import synth.domain.waveform;

/// Inbound-Adapter: GTK-Oberfläche mit Reglern und Klaviatur (Maus + Computertastatur).
final class GtkSynthGui
{
    private immutable keyChars = "awsedftgyhujk";             // C4 .. C5
    private immutable noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B", "C"];

    private SynthControlPort port;
    private bool[int] held;

    // Reglerstand (entspricht den Startwerten der Domäne)
    private float cutoff = 8000.0f, resonance = 0.7f;
    private float lfoRate = 5.0f, lfoDepth = 0.0f;
    private LfoTarget lfoTarget = LfoTarget.off;

    private float envA = 0.01f, envD = 0.10f, envS = 0.7f, envR = 0.30f;

    private Label cutoffLabel, resLabel, rateLabel, depthLabel;

    private DrawingArea envArea;

    private void pushEnvelope()
    {
        port.setEnvelope(envA, envD, envS, envR);
        if (envArea !is null) envArea.queueDraw();
    }

    this(SynthControlPort port) { this.port = port; }

    // ---- Noten (idempotent, damit Tastatur-Repeat und Maus-Leave keine Doppel-Events erzeugen)
    private void press(int n)   { if (n in held) return; held[n] = true; port.noteOn(n); }
    private void release(int n) { if (n !in held) return; held.remove(n); port.noteOff(n); }

    private int noteFor(uint keyval)
    {
        if (keyval >= 'A' && keyval <= 'Z') keyval += 32;
        if (keyval >= 128) return -1;
        auto idx = keyChars.indexOf(cast(char) keyval);
        return idx < 0 ? -1 : 60 + cast(int) idx;
    }

    // ---- Bausteine
    private static float cutoffFromSlider(double v) { return 40.0f * pow(400.0f, cast(float) v); }

    private static Label header(string text)
    {
        auto l = new Label("");
        l.setMarkup("<b>" ~ text ~ "</b>");
        l.setHalign(GtkAlign.START);
        return l;
    }

    private Label addSlider(Grid g, int row, string name, double min, double max,
                            double step, double init, string initText,
                            void delegate(double, Label) onChange)
    {
        auto nameLabel = new Label(name);
        nameLabel.setHalign(GtkAlign.START);
        auto valueLabel = new Label(initText);
        valueLabel.setWidthChars(11);
        valueLabel.setHalign(GtkAlign.END);

        auto s = new Scale(GtkOrientation.HORIZONTAL, min, max, step);
        s.setDrawValue(false);
        s.setHexpand(true);
        s.setSizeRequest(320, -1);
        s.setValue(init);
        s.addOnValueChanged(delegate void(Range r) { onChange(r.getValue(), valueLabel); });

        g.attach(nameLabel, 0, row, 1, 1);
        g.attach(s, 1, row, 1, 1);
        g.attach(valueLabel, 2, row, 1, 1);
        return valueLabel;
    }

    private ComboBoxText addCombo(Grid g, int row, string name, string[] items,
                                  int active, void delegate(int) onChange)
    {
        auto nameLabel = new Label(name);
        nameLabel.setHalign(GtkAlign.START);
        auto c = new ComboBoxText(false);
        foreach (it; items) c.appendText(it);
        c.setActive(active);
        c.addOnChanged(delegate void(ComboBox cb) { onChange(cb.getActive()); });
        g.attach(nameLabel, 0, row, 1, 1);
        g.attach(c, 1, row, 2, 1);
        return c;
    }

    private void addKey(Box keys, int note, string text)
    {
        auto b = new Button(text);
        b.setCanFocus(false);                 // Fokus bleibt am Fenster -> Tastatur funktioniert immer
        b.setSizeRequest(46, 90);
        b.addOnPressed(delegate void(Button) { press(note); });
        b.addOnReleased(delegate void(Button) { release(note); });
        b.addOnLeave(delegate void(Button) { release(note); });
        keys.packStart(b, true, true, 0);
    }

    // ---- Aufbau
    void run(string[] args)
    {
        Main.init(args);
        auto win = new MainWindow("D-Synth");
        win.setBorderWidth(10);
        win.addOnHide(delegate void(Widget) { Main.quit(); });

        auto root = new Box(GtkOrientation.VERTICAL, 10);

        auto grid = new Grid();
        grid.setColumnSpacing(10);
        grid.setRowSpacing(8);

        int r = 0;
        grid.attach(header("Oszillator"), 0, r++, 3, 1);
        addCombo(grid, r++, "Wellenform", ["Sinus", "Rechteck", "Säge", "Dreieck"], 2,
            (int i) { port.setWaveform(cast(Waveform) i); });

        grid.attach(header("Filter"), 0, r++, 3, 1);
        addSlider(grid, r++, "Cutoff", 0, 1, 0.001, log(8000.0 / 40.0) / log(400.0),
            format("%.0f Hz", cutoff),
            (double v, Label l) {
                cutoff = cutoffFromSlider(v);
                l.setText(format("%.0f Hz", cutoff));
                port.setFilter(cutoff, resonance);
            });
        addSlider(grid, r++, "Resonanz", 0.5, 12, 0.1, resonance, format("%.1f", resonance),
            (double v, Label l) {
                resonance = cast(float) v;
                l.setText(format("%.1f", resonance));
                port.setFilter(cutoff, resonance);
            });

        grid.attach(header("LFO"), 0, r++, 3, 1);
        addCombo(grid, r++, "Ziel", ["Aus", "Pitch (Vibrato)", "Cutoff (Wah)", "Amp (Tremolo)"], 0,
            (int i) {
                lfoTarget = cast(LfoTarget) i;
                port.setLfo(lfoRate, lfoDepth, lfoTarget);
            });
        addSlider(grid, r++, "Rate", 0.1, 20, 0.1, lfoRate, format("%.1f Hz", lfoRate),
            (double v, Label l) {
                lfoRate = cast(float) v;
                l.setText(format("%.1f Hz", lfoRate));
                port.setLfo(lfoRate, lfoDepth, lfoTarget);
            });
        addSlider(grid, r++, "Tiefe", 0, 1, 0.01, lfoDepth, format("%.2f", lfoDepth),
            (double v, Label l) {
                lfoDepth = cast(float) v;
                l.setText(format("%.2f", lfoDepth));
                port.setLfo(lfoRate, lfoDepth, lfoTarget);
            });

        grid.attach(header("ADSR"), 0, r++, 3, 1);
        addSlider(grid, r++, "Attack", 0.001, 2, 0.001, envA, format("%.3f s", envA),
            (double v, Label l) { envA = cast(float) v; l.setText(format("%.3f s", envA)); pushEnvelope(); });
        addSlider(grid, r++, "Decay", 0.01, 2, 0.01, envD, format("%.2f s", envD),
            (double v, Label l) { envD = cast(float) v; l.setText(format("%.2f s", envD)); pushEnvelope(); });
        addSlider(grid, r++, "Sustain", 0, 1, 0.01, envS, format("%.2f", envS),
            (double v, Label l) { envS = cast(float) v; l.setText(format("%.2f", envS)); pushEnvelope(); });
        addSlider(grid, r++, "Release", 0.01, 4, 0.01, envR, format("%.2f s", envR),
            (double v, Label l) { envR = cast(float) v; l.setText(format("%.2f s", envR)); pushEnvelope(); });

        // Hüllkurven-Vorschau (echter Zeitmaßstab, Sustain als feste Haltezeit)
        envArea = new DrawingArea();
        envArea.setSizeRequest(-1, 120);
        envArea.setHexpand(true);
        envArea.addOnDraw(delegate bool(Scoped!Context cr, Widget w) {
            immutable W = w.getAllocatedWidth(), H = w.getAllocatedHeight();
            cr.setSourceRgb(0.09, 0.10, 0.12);
            cr.rectangle(0, 0, W, H);
            cr.fill();

            immutable sum = envA + envD + envR;
            immutable hold = 0.25f * sum > 0.1f ? 0.25f * sum : 0.1f;
            immutable total = envA + envD + hold + envR;
            immutable pad = 8.0;
            double X(float t) { return pad + (W - 2 * pad) * t / total; }
            double Y(float v) { return pad + (H - 2 * pad) * (1.0 - v); }
            immutable float[5] ts = [0, envA, envA + envD, envA + envD + hold, total];
            immutable float[5] vs = [0, 1, envS, envS, 0];

            cr.setLineWidth(1.0);
            cr.setSourceRgb(0.27, 0.29, 0.34);
            cr.moveTo(pad, Y(0)); cr.lineTo(W - pad, Y(0)); cr.stroke();
            foreach (i; 1 .. 4) { cr.moveTo(X(ts[i]), pad); cr.lineTo(X(ts[i]), Y(0)); cr.stroke(); }

            cr.setLineWidth(2.0);
            cr.setSourceRgb(0.27, 0.59, 0.90);
            cr.moveTo(X(ts[0]), Y(vs[0]));
            foreach (i; 1 .. 5) cr.lineTo(X(ts[i]), Y(vs[i]));
            cr.stroke();
            return true;
        });
        grid.attach(envArea, 0, r++, 3, 1);

        root.packStart(grid, false, false, 0);

        // Klaviatur
        root.packStart(header("Klaviatur (Maus oder Tasten A W S E D F T G Y H U J K)"), false, false, 0);
        auto keys = new Box(GtkOrientation.HORIZONTAL, 2);
        foreach (i; 0 .. 13)
            addKey(keys, 60 + i, noteNames[i] ~ "\n" ~ keyChars[i .. i + 1].toUpper);
        root.packStart(keys, false, false, 0);

        // Computertastatur
        win.addOnKeyPress(delegate bool(Event e, Widget) {
            uint kv; e.getKeyval(kv);
            int n = noteFor(kv);
            if (n < 0) return false;
            press(n);
            return true;
        });
        win.addOnKeyRelease(delegate bool(Event e, Widget) {
            uint kv; e.getKeyval(kv);
            int n = noteFor(kv);
            if (n < 0) return false;
            release(n);
            return true;
        });

        win.add(root);
        win.showAll();
        Main.run();
    }
}
