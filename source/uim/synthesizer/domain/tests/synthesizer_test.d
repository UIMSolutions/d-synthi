module uim.synthesizer.domain.tests.synthesizer_test;

version (unittest):

import std.algorithm : all, map, maxElement;
import std.math : abs, isClose, isFinite;
import std.traits : EnumMembers;
import uim.synthesizer.domain.entities.synthesizer;
import uim.synthesizer.domain.entities.voice;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.types.parameter_range;

private float peak(Synthesizer s, size_t samples = 4410)
{
    auto buf = new float[samples];
    s.render(buf);
    assert(buf.all!(x => x.isFinite));
    return buf.map!(x => abs(x)).maxElement;
}

unittest // Stille, Ton, Ausklingen – für jede Wellenform
{
    foreach (w; EnumMembers!Waveform)
    {
        auto s = new Synthesizer(44_100);
        s.setWaveform(w);
        assert(s.peak == 0);
        s.noteOn(69);
        assert(s.peak > 0.05);
        s.noteOff(69);
        s.peak(44_100);
        assert(s.activeVoices == 0 && s.peak == 0);
    }
}

unittest // LFO-Ziele und Grenzwerte bleiben endlich
{
    foreach (t; EnumMembers!LfoTarget)
    {
        auto s = new Synthesizer(44_100);
        s.setFilter(float.max, float.max);
        s.setLfo(float.max, 1, t);
        s.setEnvelope(float.nan, 0, 2, -1);
        s.noteOn(127);
        s.noteOn(0);
        s.peak(1001); // kein Vielfaches des Steuerblocks
    }
}

unittest // Voice-Stealing nimmt zuerst die ausklingende, dann die älteste Stimme
{
    auto s = new Synthesizer(44_100);
    foreach (n; 60 .. 68) s.noteOn(n);
    s.peak(64);
    s.noteOff(64);
    s.noteOn(80);           // ersetzt 64
    s.noteOff(60);
    s.peak(44_100);
    assert(s.activeVoices == 7); // nur 60 ist verklungen
    s.noteOn(81);
    s.noteOn(82);           // ersetzt 61 (älteste)
    s.noteOff(61);
    s.peak(44_100);
    assert(s.activeVoices == 8);
}

unittest // Sustain-Regler wirkt auf gehaltene Noten
{
    auto s = new Synthesizer(44_100);
    s.noteOn(69);
    immutable before = s.peak(44_100);
    s.setEnvelope(0.01, 0.1, 0, 0.3);
    s.peak(44_100);
    assert(s.peak < before * 0.01);
}

unittest
{
    assert(midiToFreq(69).isClose(440));
    assert(cutoffRange.clamp(double.nan) == 40 && cutoffRange.clamp(1e99) == 16_000 && cutoffRange.clamp(500) == 500);
    Language l;
    assert(tryParseLanguage("de_DE.UTF-8", l) && l == Language.german);
    assert(tryParseLanguage(" JA-jp", l) && l == Language.japanese);
    assert(!tryParseLanguage("", l) && !tryParseLanguage("it", l) && !tryParseLanguage("den", l));
}
