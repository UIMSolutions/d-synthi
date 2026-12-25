module uim.synthesizer.domain.tests.recorder_test;

version (unittest):

import std.algorithm : all;
import std.math : isClose;
import uim.synthesizer.domain.entities.recorder;
import uim.synthesizer.domain.enumerations.transport_state;

unittest // Aufnahme, Wiedergabe und Ende der Wiedergabe
{
    auto r = new Recorder(100);
    r.play();
    assert(r.state == TransportState.stopped); // nichts aufgenommen
    r.prepare();
    r.record();
    float[] input = [0.5f, -0.25f, 2.0f];
    r.process(input);
    assert(input == [0.5f, -0.25f, 2.0f]); // Mithören bleibt unverändert
    assert(r.state == TransportState.recording && r.elapsed == 3);
    r.stop();
    assert(r.length == 3 && r.elapsed == 0);

    r.play();
    auto output = new float[5];
    output[] = 0.1f;
    r.process(output);
    assert(output[0].isClose(0.6f, 1e-3) && output[1].isClose(-0.15f, 1e-3));
    assert(output[2].isClose(1.1f, 1e-3)); // Übersteuerung wurde bei der Aufnahme begrenzt
    assert(output[3 .. 5].all!(s => s == 0.1f));
    assert(r.state == TransportState.stopped && r.length == 3);
}

unittest // voller Speicher beendet die Aufnahme, eine neue ersetzt die alte
{
    auto r = new Recorder(4);
    r.prepare();
    r.record();
    r.process(new float[10]);
    assert(r.state == TransportState.stopped && r.length == 4);
    r.record();
    assert(r.length == 0);
    float[] one = [0.5f];
    r.process(one);
    r.stop();
    assert(r.length == 1);
}
