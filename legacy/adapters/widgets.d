module synth.adapters.widgets;

import std.algorithm : clamp;
import std.format : format;
import std.math : pow, log;
import bindbc.sdl;
import synth.adapters.pixel_font;

bool contains(const SDL_Rect r, int px, int py)
{
    return px >= r.x && px < r.x + r.w && py >= r.y && py < r.y + r.h;
}

void fillRect(SDL_Renderer* ren, SDL_Rect r, ubyte cr, ubyte cg, ubyte cb)
{
    SDL_SetRenderDrawColor(ren, cr, cg, cb, 255);
    SDL_RenderFillRect(ren, &r);
}

struct Slider
{
    string label, fmt;
    SDL_Rect r;
    float lo, hi;
    bool logScale;
    float t = 0; // 0..1

    float value() const { return logScale ? lo * pow(hi / lo, t) : lo + (hi - lo) * t; }

    void setValue(float v)
    {
        t = logScale ? log(v / lo) / log(hi / lo) : (v - lo) / (hi - lo);
    }

    void setFromX(int px) { t = clamp((px - r.x) / cast(float) r.w, 0.0f, 1.0f); }

    void draw(SDL_Renderer* ren)
    {
        drawText(ren, label, r.x - 120, r.y + 1, 2);
        fillRect(ren, r, 55, 58, 68);
        fillRect(ren, SDL_Rect(r.x, r.y, cast(int)(r.w * t), r.h), 70, 150, 230);
        fillRect(ren, SDL_Rect(r.x + cast(int)(r.w * t) - 4, r.y - 3, 8, r.h + 6), 235, 235, 240);
        drawText(ren, format(fmt, value), r.x + r.w + 16, r.y + 1, 2);
    }
}

struct Button
{
    string label;
    SDL_Rect r;

    void draw(SDL_Renderer* ren, bool active)
    {
        if (active) fillRect(ren, r, 70, 150, 230); else fillRect(ren, r, 55, 58, 68);
        int tw = textWidth(label, 2);
        drawText(ren, label, r.x + (r.w - tw) / 2, r.y + (r.h - 10) / 2, 2);
    }
}
