/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   MIT
 */
module uim.synthesizer.ports.usecases.synth_control;

import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;

/// Inbound-Port: so steuern Eingabe-Adapter den Synthesizer.
interface SynthControlPort
{
    void noteOn(int midiNote);
    void noteOff(int midiNote);
    void setWaveform(Waveform w);
    void setFilter(float cutoffHz, float resonance);
    void setLfo(float rateHz, float depth, LfoTarget target);
    void setEnvelope(float attack, float decay, float sustain, float release);
}
