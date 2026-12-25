module synth.adapters.pixel_font;

import std.ascii : toUpper;
import std.string : indexOf;
import bindbc.sdl;

/// Minimale 3x5-Pixelschrift (Großbuchstaben, Ziffern, Punkt) – keine SDL_ttf-Abhängigkeit.
private enum chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.";

private immutable string[] glyphs = [
    "010101111101101", "110101110101110", "011100100100011", "110101101101110",
    "111100110100111", "111100110100100", "011100101101011", "101101111101101",
    "111010010010111", "001001001101010", "101101110101101", "100100100100111",
    "101111111101101", "110101101101101", "010101101101010", "110101110100100",
    "010101101111011", "110101110101101", "011100010001110", "111010010010010",
    "101101101101111", "101101101101010", "101101111111101", "101101010101101",
    "101101010010010", "111001010100111",
    "111101101101111", "010110010010111", "110001010100111", "110001010001110",
    "101101111001001", "111100110001110", "011100111101111", "111001010010010",
    "111101111101111", "111101111001110",
    "000000000000010",
];

int textWidth(string text, int scale) { return cast(int) text.length * 4 * scale - scale; }

void drawText(SDL_Renderer* ren, string text, int x, int y, int scale,
              ubyte r = 220, ubyte g = 220, ubyte b = 225)
{
    SDL_SetRenderDrawColor(ren, r, g, b, 255);
    foreach (ch; text)
    {
        auto i = chars.indexOf(toUpper(ch));
        if (i >= 0)
        {
            auto gl = glyphs[i];
            foreach (row; 0 .. 5)
                foreach (col; 0 .. 3)
                    if (gl[row * 3 + col] == '1')
                    {
                        auto q = SDL_Rect(x + col * scale, y + row * scale, scale, scale);
                        SDL_RenderFillRect(ren, &q);
                    }
        }
        x += 4 * scale;
    }
}
