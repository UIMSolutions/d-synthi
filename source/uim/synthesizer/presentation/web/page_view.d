/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.presentation.web.page_view;

import std.algorithm : filter;
import std.array : array;
import std.traits : EnumMembers;
import uim.synthesizer.application.dtos.app_info;
import uim.synthesizer.domain.enumerations.language;
import uim.synthesizer.domain.enumerations.lfo_target;
import uim.synthesizer.domain.enumerations.waveform;
import uim.synthesizer.domain.types.parameter_range;
import uim.synthesizer.ports.services.translator;

struct Slider
{
    string id, group, labelKey, unit;
    int decimals;
    ParameterRange range;
}

/// Daten für die Diet-Vorlagen.
struct PageView
{
    alias Info = AppInfo;
    static immutable languages = [EnumMembers!Language];
    static immutable waveforms = [EnumMembers!Waveform];
    static immutable lfoTargets = [EnumMembers!LfoTarget];

    private static immutable Slider[] allSliders = [
        Slider("cutoff", "filter", "param.cutoff",    "Hz", 0, cutoffRange),
        Slider("res",    "filter", "param.resonance", "",   2, resonanceRange),
        Slider("rate",   "lfo",    "param.rate",      "Hz", 1, lfoRateRange),
        Slider("depth",  "lfo",    "param.depth",     "",   2, lfoDepthRange),
        Slider("atk",    "env",    "param.attack",    "s",  3, attackRange),
        Slider("dec",    "env",    "param.decay",     "s",  2, decayRange),
        Slider("sus",    "env",    "param.sustain",   "",   2, sustainRange),
        Slider("rel",    "env",    "param.release",   "s",  2, releaseRange),
    ];

    Language language;
    string assetVersion;
    private const TranslatorPort translator;

    this(Language language, string assetVersion, const TranslatorPort translator) @safe
    {
        this.language = language;
        this.assetVersion = assetVersion;
        this.translator = translator;
    }

    string t(string key) const @safe { return translator.text(language, key); }
    string code(Language l) const @safe { return l; }
    string name(Language l) const @safe { return l.nativeName; }
    string asset(string file) const @safe { return "/assets/" ~ file ~ "?v=" ~ assetVersion; }
    immutable(Slider)[] sliders(string group) const @safe
    {
        return allSliders.filter!(s => s.group == group).array;
    }
}
