/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.types.filter;

import std.math : PI, tan;

/// Koeffizienten des Tiefpasses; einmal pro Block berechnet und von allen Stimmen geteilt.
struct FilterCoefficients
{
    float a1 = 0, a2 = 0, a3 = 0;

    /// cutoff in Hz, q = Resonanz (0.5 = neutral, höher = schärfer)
    static FilterCoefficients compute(float cutoff, float q, float sr) nothrow @nogc @safe
    {
        if (cutoff < 20.0f) cutoff = 20.0f;
        if (cutoff > 0.45f * sr) cutoff = 0.45f * sr;
        if (q < 0.5f) q = 0.5f;

        immutable float g = tan(cast(float) PI * cutoff / sr);
        FilterCoefficients c;
        c.a1 = 1.0f / (1.0f + g * (g + 1.0f / q));
        c.a2 = g * c.a1;
        c.a3 = g * c.a2;
        return c;
    }
}

/// Zustandsvariablen-Tiefpass (TPT/ZDF): stabil auch bei hohen Cutoff-Werten.
struct Filter
{
    private float ic1 = 0, ic2 = 0;

    void reset() nothrow @nogc @safe { ic1 = 0; ic2 = 0; }

    float lowpass(float input, in FilterCoefficients c) nothrow @nogc @safe
    {
        immutable v3 = input - ic2;
        immutable v1 = c.a1 * ic1 + c.a2 * v3;
        immutable v2 = ic2 + c.a2 * ic1 + c.a3 * v3;
        ic1 = 2.0f * v1 - ic1;
        ic2 = 2.0f * v2 - ic2;
        return v2;
    }
}
