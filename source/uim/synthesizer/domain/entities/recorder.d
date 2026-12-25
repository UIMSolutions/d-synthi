/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.entities.recorder;

import uim.synthesizer.domain.enumerations.transport_state;

/// Nimmt den Klang des Synthesizers auf (mono, 16 Bit) und spielt ihn wieder ab.
/// Der Speicher wird einmal in prepare() belegt; process() ist daher im Audio-Thread nutzbar.
final class Recorder
{
    private short[] samples;
    private immutable size_t capacity;
    private size_t recorded, position;
    private TransportState current;

    this(size_t capacity) { this.capacity = capacity; }

    /// Belegt den Speicher; vor der ersten Aufnahme und außerhalb des Audio-Threads aufrufen.
    void prepare() @safe { if (!samples.length) samples = new short[capacity]; }

    /// Beginnt eine neue Aufnahme; die vorige wird überschrieben.
    void record() nothrow @nogc @safe
    {
        if (!samples.length) return;
        recorded = 0;
        current = TransportState.recording;
    }

    /// Spielt die Aufnahme von Anfang an; ohne Aufnahme geschieht nichts.
    void play() nothrow @nogc @safe
    {
        if (!recorded) return;
        position = 0;
        current = TransportState.playing;
    }

    void stop() nothrow @nogc @safe { current = TransportState.stopped; }

    TransportState state() const nothrow @nogc @safe { return current; }

    /// Länge der Aufnahme in Abtastwerten.
    size_t length() const nothrow @nogc @safe { return recorded; }

    /// Aufnahme: aktuelle Länge; Wiedergabe: Abspielposition; sonst 0.
    size_t elapsed() const nothrow @nogc @safe
    {
        final switch (current)
        {
            case TransportState.stopped:   return 0;
            case TransportState.recording: return recorded;
            case TransportState.playing:   return position;
        }
    }

    /// Schneidet den Puffer mit oder mischt die Aufnahme hinzu; hält am Ende von selbst an.
    void process(float[] buffer) nothrow @nogc @safe
    {
        final switch (current)
        {
            case TransportState.stopped: break;
            case TransportState.recording:
                foreach (s; buffer)
                {
                    if (recorded == samples.length) { stop(); break; }
                    samples[recorded++] = toShort(s);
                }
                break;
            case TransportState.playing:
                foreach (ref s; buffer)
                {
                    if (position == recorded) { stop(); break; }
                    s += samples[position++] / 32_767.0f;
                }
                break;
        }
    }

    private static short toShort(float s) nothrow @nogc @safe
    {
        if (s > 1) s = 1;
        if (!(s >= -1)) s = -1;
        return cast(short)(s * 32_767.0f);
    }
}
