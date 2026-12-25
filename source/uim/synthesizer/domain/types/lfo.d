/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.types.lfo;

import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.services.oscillator;

/// Niederfrequenz-Oszillator; liefert Werte von -1 bis 1.
struct Lfo
{
    float rate = 5.0f;   // Hz
    float depth = 0.0f;  // 0..1
    LfoTarget target = LfoTarget.off;
    private float phase = 0;

    /// Aktueller Wert; schaltet danach um `samples` Abtastwerte weiter.
    float advance(size_t samples, float sr) nothrow @nogc @safe
    {
        immutable v = oscillate(Waveform.sine, phase);
        phase += rate * samples / sr;
        if (phase >= 1.0f) phase -= 1.0f;
        return v;
    }
}
