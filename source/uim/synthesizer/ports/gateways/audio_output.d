/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.ports.gateways.audio_output;

/// Outbound-Port: so gibt die Anwendung Audio aus.
interface AudioOutputPort
{
    /// Startet die Ausgabe mit genau dieser Samplerate (mono); render füllt den Puffer.
    void start(int sampleRate, void delegate(float[]) nothrow render);
    void stop();
}
