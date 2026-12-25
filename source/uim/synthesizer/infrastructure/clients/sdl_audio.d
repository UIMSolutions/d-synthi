/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.infrastructure.clients.sdl_audio;

import bindbc.sdl;
import std.exception : enforce;
import std.string : fromStringz;
import uim.synthesizer.ports.gateways.audio_output;

/// Outbound-Adapter: Audioausgabe über SDL2 (mono, float).
final class SdlAudioOutput : AudioOutputPort
{
    private SDL_AudioDeviceID dev;
    private void delegate(float[]) nothrow renderCb;

    this()
    {
        enforce(loadSDL() == sdlSupport, "SDL2 could not be loaded (is libSDL2 installed?)");
        enforce(SDL_Init(SDL_INIT_AUDIO) == 0, "SDL_Init: " ~ SDL_GetError().fromStringz.idup);
    }

    private extern (C) static void callback(void* ud, ubyte* stream, int len) nothrow
    {
        auto self = cast(SdlAudioOutput) ud;
        self.renderCb((cast(float*) stream)[0 .. len / float.sizeof]);
    }

    void start(int sampleRate, void delegate(float[]) nothrow render)
    {
        renderCb = render;
        SDL_AudioSpec want, have;
        want.freq = sampleRate;
        want.format = AUDIO_F32SYS;
        want.channels = 1;
        want.samples = 512;
        want.callback = &callback;
        want.userdata = cast(void*) this;
        dev = SDL_OpenAudioDevice(null, 0, &want, &have, 0); // 0 = exakt wie angefordert
        enforce(dev != 0, "Audio: " ~ SDL_GetError().fromStringz.idup);
        SDL_PauseAudioDevice(dev, 0);
    }

    void stop()
    {
        if (dev) { SDL_CloseAudioDevice(dev); dev = 0; }
        SDL_Quit();
    }
}
