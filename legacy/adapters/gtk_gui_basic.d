module synth.adapters.gtk_gui;

import std.format : format;
import std.math : log, pow;
import std.string : indexOf, toUpper;

import gdk.Event;
import gtk.Box;
import gtk.Button;
import gtk.ComboBox;
import gtk.ComboBoxText;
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

    private Label cutoffLabel, resLabel, rateLabel, depthLabel;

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
        c.addOnChanged(delegate void(ComboBoxText cb) { onChange(cb.getActive()); });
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
