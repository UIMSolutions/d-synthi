/**
 * Author:    Ozan Nurettin Süel
 * Copyright: © 2026 Ozan Nurettin Süel
 * License:   Apache-2.0
 */
module uim.synthesizer.domain.exceptions.invalid_parameter;

import std.exception : basicExceptionCtors;

/// Eine Eingabe verletzt eine fachliche Regel (z. B. Note außerhalb 0..127).
class InvalidParameterException : Exception
{
    mixin basicExceptionCtors;
}
