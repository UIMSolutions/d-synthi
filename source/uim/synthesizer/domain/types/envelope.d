/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.types.envelope;

enum Stage { idle, attack, decay, sustain, release }

/// ADSR-Hüllkurve; Zeiten in Sekunden, sustain 0..1.
struct Envelope
{
    float attack = 0.01f, decay = 0.10f, sustain = 0.7f, release = 0.30f;
    Stage stage = Stage.idle;
    float level = 0;
    private float relStep = 0;

    void configure(float a, float d, float s, float r) nothrow @nogc @safe
    {
        attack = a; decay = d; sustain = s; release = r;
    }

    void trigger() nothrow @nogc @safe { stage = Stage.attack; }

    void releaseNote(float sampleRate) nothrow @nogc @safe
    {
        if (stage == Stage.idle || stage == Stage.release) return;
        relStep = level / (release * sampleRate);
        stage = Stage.release;
    }

    bool active() const nothrow @nogc @safe { return stage != Stage.idle; }

    float next(float sr) nothrow @nogc @safe
    {
        final switch (stage)
        {
            case Stage.idle: return 0;
            case Stage.attack:
                level += 1.0f / (attack * sr);
                if (level >= 1.0f) { level = 1.0f; stage = Stage.decay; }
                break;
            case Stage.decay:
                level -= (1.0f - sustain) / (decay * sr);
                if (level <= sustain) { level = sustain; stage = Stage.sustain; }
                break;
            case Stage.sustain:
                level += (sustain - level) * 0.002f; // Reglerbewegung knackfrei nachführen
                break;
            case Stage.release:
                level -= relStep;
                if (level <= 0) { level = 0; stage = Stage.idle; }
                break;
        }
        return level;
    }
}
