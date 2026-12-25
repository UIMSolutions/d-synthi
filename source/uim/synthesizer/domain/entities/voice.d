/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.entities.voice;

import std.math : pow;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.services.oscillator;
import uim.synthesizer.domain.types.envelope;
import uim.synthesizer.domain.types.filter;

float midiToFreq(int note) pure nothrow @nogc @safe
{
    return 440.0f * pow(2.0f, (note - 69) / 12.0f);
}

/// Eine klingende Note.
struct Voice
{
    int note = -1;
    ulong startedAt; /// laufende Nummer des Anschlags, für das Voice-Stealing
    Envelope env;
    private float phase = 0, freq = 0;
    private Filter filter;

    bool active() const nothrow @nogc @safe { return env.active; }

    void start(int midiNote, ulong order) nothrow @nogc @safe
    {
        note = midiNote;
        startedAt = order;
        freq = midiToFreq(midiNote);
        filter.reset();
        env.trigger();
    }

    void stop(float sr) nothrow @nogc @safe { env.releaseNote(sr); }

    /// Addiert die Stimme auf den Puffer. pitchMul: Frequenzfaktor (LFO-Vibrato).
    void mixInto(float[] buffer, Waveform w, float sr, float pitchMul, in FilterCoefficients c) nothrow @nogc @safe
    {
        immutable dt = freq * pitchMul / sr;
        foreach (ref s; buffer)
        {
            if (!active) break;
            s += filter.lowpass(oscillate(w, phase, dt), c) * env.next(sr);
            phase += dt;
            if (phase >= 1.0f) phase -= 1.0f;
        }
        if (!active) note = -1;
    }
}
