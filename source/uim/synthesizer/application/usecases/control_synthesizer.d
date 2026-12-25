/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.application.usecases.control_synthesizer;

import core.sync.mutex : Mutex;
import std.exception : enforce;
import uim.synthesizer.domain.entities.recorder;
import uim.synthesizer.domain.entities.synthesizer;
import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.exceptions.invalid_parameter;
import uim.synthesizer.ports.gateways.audio_output;
import uim.synthesizer.ports.usecases.synth_control;

/// Use Case: verbindet Domäne und Ports, sorgt für Thread-Sicherheit zwischen Web und Audio.
final class ControlSynthesizer : SynthControlPort
{
    private enum sampleRate = 44_100;
    private enum maxRecordingSeconds = 5 * 60; // rund 26 MB
    private Synthesizer synth;
    private Recorder recorder;
    private Mutex lock;
    private AudioOutputPort audio;

    this(AudioOutputPort audio)
    {
        this.audio = audio;
        lock = new Mutex;
        synth = new Synthesizer(sampleRate);
        recorder = new Recorder(maxRecordingSeconds * sampleRate);
    }

    void start() { audio.start(sampleRate, &render); }
    void stop()  { audio.stop(); }

    void noteOn(int n)  { checkNote(n); locked({ synth.noteOn(n); }); }
    void noteOff(int n) { checkNote(n); locked({ synth.noteOff(n); }); }
    void setWaveform(Waveform w) { locked({ synth.setWaveform(w); }); }
    void setFilter(float c, float q) { locked({ synth.setFilter(c, q); }); }
    void setLfo(float r, float d, LfoTarget t) { locked({ synth.setLfo(r, d, t); }); }
    void setEnvelope(float a, float d, float s, float r) { locked({ synth.setEnvelope(a, d, s, r); }); }

    void record()
    {
        recorder.prepare(); // außerhalb der Sperre, damit der Ton nicht aussetzt
        locked({ recorder.record(); });
    }
    void play()          { locked({ recorder.play(); }); }
    void stopTransport() { locked({ recorder.stop(); }); }

    TransportStatus transport()
    {
        TransportStatus s;
        locked({
            s = TransportStatus(recorder.state, recorder.elapsed / double(sampleRate),
                                recorder.length / double(sampleRate));
        });
        return s;
    }

    private static void checkNote(int n)
    {
        enforce!InvalidParameterException(n >= 0 && n < 128, "MIDI note out of range");
    }

    private void locked(scope void delegate() nothrow @nogc action) nothrow @nogc
    {
        lock.lock_nothrow();
        action();
        lock.unlock_nothrow();
    }

    private void render(float[] buf) nothrow
    {
        locked({ synth.render(buf); recorder.process(buf); });
    }
}
