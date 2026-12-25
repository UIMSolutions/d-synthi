/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.types.parameter_range;

/// Wertebereich eines Reglers. Einzige Quelle für Grenzen und Startwerte (Domäne und Oberfläche).
struct ParameterRange
{
    float min, max, initial;
    bool logarithmic;

    /// Begrenzt auf den Bereich; NaN wird zum Minimum.
    float clamp(double v) const pure nothrow @nogc @safe
    {
        if (!(v >= min)) return min;
        return v > max ? max : cast(float) v;
    }
}

enum ParameterRange cutoffRange    = { 40,     16_000, 8_000, true };
enum ParameterRange resonanceRange = { 0.5f,   12,     0.7f,  false };
enum ParameterRange lfoRateRange   = { 0.1f,   20,     5,     true };
enum ParameterRange lfoDepthRange  = { 0,      1,      0,     false };
enum ParameterRange attackRange    = { 0.001f, 2,      0.01f, true };
enum ParameterRange decayRange     = { 0.01f,  2,      0.1f,  true };
enum ParameterRange sustainRange   = { 0,      1,      0.7f,  false };
enum ParameterRange releaseRange   = { 0.01f,  4,      0.3f,  true };
