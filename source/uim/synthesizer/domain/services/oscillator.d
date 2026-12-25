/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.services.oscillator;

import std.math : abs, PI, sin;
import uim.synthesizer.domain.enumerations.waveform;

/// Schwingungswert zur Phase 0..1. Mit `dt` (Phasenschritt pro Abtastwert) werden die
/// Sprünge von Rechteck und Säge geglättet (PolyBLEP), das vermindert Aliasing.
float oscillate(Waveform w, float phase, float dt = 0) pure nothrow @nogc @safe
{
    final switch (w)
    {
        case Waveform.sine:
            return sin(cast(float)(2 * PI) * phase);
        case Waveform.square:
            immutable half = phase < 0.5f ? phase + 0.5f : phase - 0.5f;
            return (phase < 0.5f ? 1.0f : -1.0f) + polyBlep(phase, dt) - polyBlep(half, dt);
        case Waveform.saw:
            return 2.0f * phase - 1.0f - polyBlep(phase, dt);
        case Waveform.triangle:
            return 4.0f * abs(phase - 0.5f) - 1.0f;
    }
}

private float polyBlep(float t, float dt) pure nothrow @nogc @safe
{
    if (t < dt)
    {
        t /= dt;
        return t + t - t * t - 1.0f;
    }
    if (t > 1.0f - dt)
    {
        t = (t - 1.0f) / dt;
        return t * t + t + t + 1.0f;
    }
    return 0;
}
