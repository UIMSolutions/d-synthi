/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.ports.usecases.synth_control;

import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.transport_state;
import uim.synthesizer.domain.enumerations.waveform;

/// Zustand von Aufnahme und Wiedergabe; Zeiten in Sekunden.
struct TransportStatus
{
    TransportState state;
    double elapsed = 0, length = 0;
}

/// Inbound-Port: so steuern Eingabe-Adapter den Synthesizer.
interface SynthControlPort
{
    void noteOn(int midiNote);
    void noteOff(int midiNote);
    void setWaveform(Waveform w);
    void setFilter(float cutoffHz, float resonance);
    void setLfo(float rateHz, float depth, LfoTarget target);
    void setEnvelope(float attack, float decay, float sustain, float release);

    void record();  /// neue Aufnahme, ersetzt die vorige
    void play();    /// Aufnahme von Anfang an
    void stopTransport();
    TransportStatus transport();
}
