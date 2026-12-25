/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.entities.synthesizer;

import std.math : pow;
import uim.synthesizer.domain.entities.voice;
import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.types.envelope;
import uim.synthesizer.domain.types.filter;
import uim.synthesizer.domain.types.lfo;
import uim.synthesizer.domain.types.parameter_range;

/// Reine Domänenlogik: keine Abhängigkeit zu Audio-Bibliothek, Threads oder Oberfläche.
final class Synthesizer
{
    enum maxVoices = 8;
    private enum controlBlock = 16; // LFO und Filterkoeffizienten alle 16 Abtastwerte (~0,4 ms)

    private Voice[maxVoices] voices;
    private Waveform waveform = Waveform.saw;
    private float cutoff = cutoffRange.initial;
    private float resonance = resonanceRange.initial;
    private Lfo lfo;
    private Envelope settings;
    private ulong strikes;
    private immutable float sampleRate;

    this(float sampleRate) { this.sampleRate = sampleRate; }

    void noteOn(int note) nothrow @nogc @safe
    {
        immutable i = pickVoice(note);
        voices[i].env.configure(settings.attack, settings.decay, settings.sustain, settings.release);
        voices[i].start(note, ++strikes);
    }

    void noteOff(int note) nothrow @nogc @safe
    {
        foreach (ref v; voices)
            if (v.note == note) v.stop(sampleRate);
    }

    /// Zeiten in Sekunden, sustain 0..1; gilt sofort auch für klingende Stimmen.
    void setEnvelope(float attack, float decay, float sustain, float release) nothrow @nogc @safe
    {
        settings.configure(attackRange.clamp(attack), decayRange.clamp(decay),
                           sustainRange.clamp(sustain), releaseRange.clamp(release));
        foreach (ref v; voices)
            v.env.configure(settings.attack, settings.decay, settings.sustain, settings.release);
    }

    void setWaveform(Waveform w) nothrow @nogc @safe { waveform = w; }

    void setFilter(float cutoffHz, float q) nothrow @nogc @safe
    {
        cutoff = cutoffRange.clamp(cutoffHz);
        resonance = resonanceRange.clamp(q);
    }

    void setLfo(float rate, float depth, LfoTarget target) nothrow @nogc @safe
    {
        lfo.rate = lfoRateRange.clamp(rate);
        lfo.depth = lfoDepthRange.clamp(depth);
        lfo.target = target;
    }

    size_t activeVoices() const nothrow @nogc @safe
    {
        size_t n;
        foreach (ref v; voices) n += v.active;
        return n;
    }

    void render(float[] buffer) nothrow @nogc @safe
    {
        while (buffer.length)
        {
            immutable n = buffer.length < controlBlock ? buffer.length : controlBlock;
            renderBlock(buffer[0 .. n]);
            buffer = buffer[n .. $];
        }
    }

    private void renderBlock(float[] block) nothrow @nogc @safe
    {
        immutable l = lfo.advance(block.length, sampleRate);
        float pitchMul = 1.0f, cut = cutoff, amp = 1.0f;
        final switch (lfo.target)
        {
            case LfoTarget.off: break;
            case LfoTarget.pitch:  pitchMul = pow(2.0f, l * lfo.depth * 2.0f / 12.0f); break; // bis ±2 Halbtöne
            case LfoTarget.cutoff: cut = cutoff * pow(2.0f, l * lfo.depth * 2.0f); break;     // bis ±2 Oktaven
            case LfoTarget.amp:    amp = 1.0f - lfo.depth * (0.5f + 0.5f * l); break;         // Tremolo
        }

        block[] = 0;
        immutable c = FilterCoefficients.compute(cut, resonance, sampleRate);
        foreach (ref v; voices)
            if (v.active) v.mixInto(block, waveform, sampleRate, pitchMul, c);
        block[] *= 0.25f * amp;
    }

    /// Reihenfolge: gleiche Note, freie Stimme, älteste ausklingende, älteste gehaltene Stimme.
    private size_t pickVoice(int note) const nothrow @nogc @safe
    {
        foreach (i, ref v; voices) if (v.note == note) return i;
        foreach (i, ref v; voices) if (!v.active) return i;
        size_t best;
        foreach (i, ref v; voices)
        {
            immutable releasing = v.env.stage == Stage.release;
            immutable bestReleasing = voices[best].env.stage == Stage.release;
            if (releasing != bestReleasing ? releasing : v.startedAt < voices[best].startedAt) best = i;
        }
        return best;
    }
}
