// Box Office War — boxoffice_glow.frag
// Market chart hero: twelve glowing weekend columns rising from a reflective
// floor, grid lines, a trend curve traced in gold, drifting embers, a scanning
// ticker band and a deep warm vignette. The bars breathe with time.
//
// Uniform contract:
//   0 uSize    vec2
//   1 uTime    float
//   2 uWarmth  float  0 cool teal, 1 ember, 2 gold rush
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uWarmth;

out vec4 fragColor;

const float PI = 3.14159265359;
const float COLUMNS = 12.0;

// ---------------------------------------------------------------------------
// Hashes and noise
// ---------------------------------------------------------------------------

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm4(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
    for (int i = 0; i < 4; i++) {
        v += a * noise2(p);
        p = rot * p * 2.04 + vec2(7.7, 3.3);
        a *= 0.5;
    }
    return v;
}

// ---------------------------------------------------------------------------
// Palette
// ---------------------------------------------------------------------------

vec3 deepInk(float warm) {
    vec3 cool = vec3(0.030, 0.055, 0.080);
    vec3 ember = vec3(0.060, 0.038, 0.032);
    vec3 hot = vec3(0.085, 0.035, 0.022);
    vec3 a = mix(cool, ember, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 barBase(float warm) {
    vec3 cool = vec3(0.10, 0.40, 0.52);
    vec3 ember = vec3(0.62, 0.14, 0.08);
    vec3 hot = vec3(0.82, 0.24, 0.06);
    vec3 a = mix(cool, ember, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 barGlow(float warm) {
    vec3 cool = vec3(0.45, 0.86, 0.92);
    vec3 ember = vec3(1.00, 0.56, 0.24);
    vec3 hot = vec3(1.00, 0.78, 0.34);
    vec3 a = mix(cool, ember, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 gridColor(float warm) {
    vec3 cool = vec3(0.14, 0.34, 0.40);
    vec3 ember = vec3(0.45, 0.26, 0.16);
    vec3 hot = vec3(0.58, 0.34, 0.14);
    vec3 a = mix(cool, ember, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

// ---------------------------------------------------------------------------
// Bar layout
// ---------------------------------------------------------------------------

// Returns 0..1 height for column index i, with gentle time animation.
float columnHeight(float idx, float t, float warm) {
    float h = hash11(idx * 3.17 + 0.7);
    float h2 = hash11(idx * 7.71 + 2.3);
    // Story shape: a rising opening weekend, dip, then a late hit.
    float arc = 0.34 + 0.34 * sin(idx * 0.46 + 0.4) + 0.18 * sin(idx * 0.19 + 1.6);
    float base = 0.30 + 0.44 * h + 0.20 * arc;
    float breathe = 0.035 * sin(t * (0.42 + h * 0.5) + idx * 1.3);
    float pop = 0.030 * sin(t * 0.21 + idx * 2.1 + h2 * 6.0);
    return clamp(base + breathe + pop + 0.03 * (warm - 1.0), 0.10, 0.92);
}

float columnIndex(float x) {
    // x is in [-1, 1].
    return floor((x + 0.92) / 1.84 * COLUMNS);
}

float columnCenter(float idx) {
    return -0.92 + (idx + 0.5) * (1.84 / COLUMNS);
}

float barHalfWidth() {
    return (1.84 / COLUMNS) * 0.31;
}

// ---------------------------------------------------------------------------
// Grid floor and backdrop rays
// ---------------------------------------------------------------------------

float gridLines(vec2 p, float lineW) {
    float vx = abs(fract((p.x + 0.92) / (1.84 / COLUMNS)) - 0.5);
    float v = smoothstep(0.5 - lineW, 0.5, vx);
    float hy = abs(fract(p.y * 5.0) - 0.5);
    float h = smoothstep(0.5 - lineW * 2.6, 0.5, hy);
    return v * 0.55 + h * 0.45;
}

float tickerScan(float y, float t) {
    float pos = fract(t * 0.055);
    float d = abs(y - pos);
    d = min(d, 1.0 - d);
    float band = smoothstep(0.045, 0.0, d);
    float stripes = 0.60 + 0.40 * step(0.5, fract(y * 90.0));
    return band * stripes;
}

// ---------------------------------------------------------------------------
// Embers rising from the chart
// ---------------------------------------------------------------------------

vec3 embers(vec2 p, float t, float warm) {
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float scale = 8.0 + fi * 5.0;
        vec2 q = vec2(p.x * scale, p.y * scale * 1.4 - t * (0.45 + fi * 0.25));
        vec2 id = floor(q);
        vec2 f = fract(q) - 0.5;
        float h = hash21(id + fi * 19.0);
        vec2 off = vec2(hash21(id + 4.0) - 0.5, hash21(id + 9.0) - 0.5) * 0.5;
        float d = length(f - off);
        float ember = smoothstep(0.055 + 0.035 * h, 0.0, d);
        float tw = 0.45 + 0.55 * sin(t * (2.0 + h * 2.5) + h * 30.0);
        float gate = smoothstep(0.58, 0.92, h) * smoothstep(0.03, 0.22, p.y + 0.5);
        acc += mix(barBase(warm) * 1.5, barGlow(warm), h) * ember * tw * gate;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Trend curve across the bar tops
// ---------------------------------------------------------------------------

float trendCurve(vec2 p, float t) {
    float best = 1.0;
    for (int i = 0; i < 12; i++) {
        float fi = float(i);
        float cx = columnCenter(fi);
        float cy = columnHeight(fi, t, 1.0) + 0.045 + 0.012 * sin(t * 0.5 + fi * 0.9);
        vec2 d = p - vec2(cx, cy);
        best = min(best, length(d));
    }
    // A glowing polyline sampled between column tops.
    float cov = 0.0;
    for (int j = 0; j < 11; j++) {
        float fj = float(j);
        vec2 a = vec2(columnCenter(fj), columnHeight(fj, t, 1.0) + 0.045 + 0.012 * sin(t * 0.5 + fj * 0.9));
        vec2 b = vec2(columnCenter(fj + 1.0), columnHeight(fj + 1.0, t, 1.0) + 0.045 + 0.012 * sin(t * 0.5 + (fj + 1.0) * 0.9));
        vec2 ab = b - a;
        float h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
        float dist = length(p - (a + ab * h));
        cov = max(cov, smoothstep(0.006, 0.001, dist));
        cov = max(cov, smoothstep(0.018, 0.0, dist) * 0.28);
    }
    return cov;
}

float trendNodes(vec2 p, float t) {
    float cov = 0.0;
    for (int i = 0; i < 12; i++) {
        float fi = float(i);
        vec2 c = vec2(columnCenter(fi), columnHeight(fi, t, 1.0) + 0.045 + 0.012 * sin(t * 0.5 + fi * 0.9));
        float d = length(p - c);
        float pulse = 0.7 + 0.3 * sin(t * 1.8 + fi * 1.1);
        cov = max(cov, smoothstep(0.013 * pulse, 0.006 * pulse, d));
    }
    return cov;
}

// ---------------------------------------------------------------------------
// Reflected bars under the floor line
// ---------------------------------------------------------------------------

float reflectionMask(vec2 p, float idx, float t) {
    float cx = columnCenter(idx);
    float hw = barHalfWidth();
    float h = columnHeight(idx, t, 1.0);
    float qy = abs(p.y);
    float ax = abs(p.x - cx);
    float body = smoothstep(hw + 0.004, hw - 0.004, ax) * smoothstep(h, 0.0, qy);
    float fade = exp(-qy * 3.6);
    float ripple = 0.62 + 0.38 * sin(qy * 115.0 - t * 2.2 + idx * 1.7);
    return body * fade * ripple;
}

// ---------------------------------------------------------------------------
// Perspective floor tiles below the chart baseline
// ---------------------------------------------------------------------------

float floorGrid(vec2 uv, float t) {
    // Horizon sits a little below the chart baseline; lines converge on it.
    float horizon = 0.56;
    float below = smoothstep(0.60, 0.74, uv.y) * smoothstep(1.02, 0.86, uv.y);
    if (below <= 0.0) return 0.0;
    float depth = max(uv.y - horizon, 0.001);
    float inv = 1.0 / depth;
    float vx = (uv.x - 0.5) * inv * 1.25 + 0.5;
    float rail = abs(fract(vx * 6.0) - 0.5);
    float rails = smoothstep(0.455, 0.5, rail);
    // Cross lines get closer together toward the horizon.
    float rows = abs(fract(inv * 1.10 - t * 0.015) - 0.5);
    float cross = smoothstep(0.46, 0.5, rows);
    float fade = smoothstep(0.58, 0.70, uv.y) * (1.0 - smoothstep(0.86, 1.0, uv.y));
    return (rails * 0.55 + cross * 0.45) * fade;
}

// ---------------------------------------------------------------------------
// Diagonal glass sheen sliding across the whole chart panel
// ---------------------------------------------------------------------------

float glassSheen(vec2 uv, float t) {
    float pos = fract(t * 0.028);
    float band = uv.x * 0.82 + (1.0 - uv.y) * 0.42;
    float d = band - (pos * 1.7 - 0.25);
    float mainBeam = exp(-abs(d) * 11.0);
    float echo = exp(-abs(d - 0.16) * 20.0) * 0.45;
    float shimmer = 0.75 + 0.25 * sin(uv.y * 22.0 + t * 0.4);
    return (mainBeam + echo) * shimmer * 0.85;
}

// ---------------------------------------------------------------------------
// Twinkling sparkle field above the bars
// ---------------------------------------------------------------------------

vec3 sparkleField(vec2 p, float t, float warm) {
    vec3 acc = vec3(0.0);
    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        float scale = 7.0 + fl * 4.0;
        vec2 q = p * scale + vec2(fl * 3.1, t * (0.05 + fl * 0.02));
        vec2 id = floor(q);
        vec2 f = fract(q) - 0.5;
        float h = hash21(id + fl * 13.0);
        float h2 = hash21(id * 2.3 + fl * 7.0);
        float gate = smoothstep(0.72, 0.96, h);
        vec2 c = vec2(h2 - 0.5, hash21(id + 4.0) - 0.5) * 0.55;
        vec2 d = f - c;
        float tw = 0.35 + 0.65 * abs(sin(t * (1.4 + h2 * 2.2) + h * 32.0));
        // Four-point cross sparkle.
        float cross = exp(-abs(d.x) * 85.0) * exp(-abs(d.y) * 16.0);
        cross += exp(-abs(d.y) * 85.0) * exp(-abs(d.x) * 16.0);
        float core = smoothstep(0.10, 0.0, length(d));
        float fade = smoothstep(-0.42, -0.05, p.y) * smoothstep(0.42, 0.16, p.y);
        acc += mix(barGlow(warm), vec3(1.0, 0.96, 0.86), h2) * (cross + core * 0.8) * gate * tw * fade;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Horizon arc glow behind the chart columns
// ---------------------------------------------------------------------------

float horizonArc(vec2 uv, float t) {
    vec2 d = vec2((uv.x - 0.5) * 1.0, (uv.y - 0.63) * 1.25);
    float r = length(d);
    float arc = exp(-abs(r - 0.34) * 32.0) * (0.6 + 0.4 * sin(atan(d.y, d.x) * 2.0 + t * 0.2));
    float inner = exp(-r * 5.5) * 0.45;
    return arc * 0.8 + inner;
}

// ---------------------------------------------------------------------------
// Forecast wicks and dotted projection to the right of each bar top
// ---------------------------------------------------------------------------

float forecastWicks(vec2 chart, float t) {
    float wick = 0.0;
    for (int i = 0; i < 12; i++) {
        float fi = float(i);
        float cx = columnCenter(fi);
        float h = columnHeight(fi, t, 1.0);
        float top = h + 0.045 + 0.012 * sin(t * 0.5 + fi * 0.9);
        // Thin wick rising from the bar cap.
        vec2 d = chart - vec2(cx, top);
        float stem = smoothstep(0.0035, 0.001, abs(d.x)) * smoothstep(-0.045, -0.036, d.y) * smoothstep(0.016, 0.008, d.y);
        float tip = smoothstep(0.0085, 0.003, length(vec2(d.x, d.y - 0.018)));
        wick = max(wick, stem * 0.75 + tip * 0.95);
        // Dotted projection to the next column.
        if (i < 11) {
            float nextH = columnHeight(fi + 1.0, t, 1.0) + 0.045;
            float u = clamp((chart.x - cx) / (columnCenter(fi + 1.0) - cx), 0.0, 1.0);
            float yLine = mix(top, nextH, u);
            float dotY = abs(chart.y - yLine);
            float pulsePos = fract(u * 5.0 - t * 0.25);
            float dots = smoothstep(0.085, 0.055, abs(pulsePos - 0.5));
            float line = smoothstep(0.0045, 0.001, dotY) * dots;
            float gate = step(0.0, chart.x - cx) * step(chart.x, cx + 0.01);
            wick = max(wick, line * gate * 0.55);
        }
    }
    return wick;
}

// ---------------------------------------------------------------------------
// Right-hand scale: ticks and a dotted target line
// ---------------------------------------------------------------------------

float sideAxis(vec2 chart, float t) {
    float x = chart.x - 0.985;
    float ticks = smoothstep(0.006, 0.0, abs(fract(chart.y * 5.0 + 0.5) - 0.5));
    ticks *= smoothstep(0.028, 0.010, abs(x)) * step(-0.12, chart.y) * step(chart.y, 0.82);
    float spine = smoothstep(0.0025, 0.0, abs(x)) * smoothstep(-0.14, -0.08, chart.y) * smoothstep(0.84, 0.78, chart.y);
    // A dotted average line across the chart.
    float avg = 0.52 + 0.03 * sin(t * 0.17);
    float dots = smoothstep(0.24, 0.10, abs(fract(chart.x * 34.0) - 0.5));
    float dotted = smoothstep(0.0045, 0.001, abs(chart.y - avg)) * dots;
    dotted *= smoothstep(1.0, 0.86, abs(chart.x)) * 0.55;
    return clamp(ticks * 0.85 + spine * 0.40 + dotted, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Inner bezel highlight around the panel
// ---------------------------------------------------------------------------

float bezel(vec2 uv) {
    vec2 d = abs(uv - 0.5);
    float box = max(d.x * 1.0, d.y * 1.0);
    float line = smoothstep(0.014, 0.0, abs(box - 0.465));
    float cornerGlow = smoothstep(0.55, 0.30, length(d)) * 0.25;
    return clamp(line * (0.45 + cornerGlow), 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

void main() {
    vec2 frag = FlutterFragCoord().xy;
    vec2 size = max(uSize, vec2(1.0));
    float aspect = size.x / size.y;
    vec2 uv = frag / size;
    vec2 p = vec2((uv.x - 0.5) * aspect, 1.0 - uv.y);
    float t = uTime;
    float warm = clamp(uWarmth, 0.0, 2.0);

    vec3 ink = deepInk(warm);
    vec3 glow = barGlow(warm);
    vec3 baseCol = barBase(warm);
    vec3 grid = gridColor(warm);

    // Chart window is x in [-0.92, 0.92] with baseline at y = 0.13.
    float chartX = p.x;
    float chartY = p.y - 0.13;

    // Backdrop: radial heat behind the chart plus diagonal light bands.
    vec3 col = ink;
    float rad = exp(-length(vec2((uv.x - 0.5) * aspect * 0.72, (uv.y - 0.52) * 0.95)) * 2.5);
    col += baseCol * rad * 0.42;
    col += glow * exp(-length(vec2((uv.x - 0.5) * aspect * 0.55, (uv.y - 0.34) * 0.7)) * 4.2) * 0.20;

    // Faint diagonal backlight sweeps.
    float sweepPos = fract(t * 0.032) * 1.6 - 0.3;
    float sweep = exp(-abs((uv.x * 0.85 + uv.y * 0.35) - sweepPos) * 13.0);
    col += baseCol * sweep * 0.14;

    // Top edge fade so overlay text stays readable.
    float topFade = smoothstep(0.58, 0.0, uv.y);
    col *= 1.0 - topFade * 0.30;

    // Grid lines behind the bars.
    if (chartY > -0.16 && chartY < 0.86) {
        float gl = gridLines(vec2(chartX, chartY), 0.012);
        float fadeX = smoothstep(1.02, 0.86, abs(chartX));
        float fadeY = smoothstep(-0.16, 0.02, chartY) * smoothstep(0.90, 0.62, chartY);
        col += grid * gl * fadeX * fadeY * 0.34;
    }

    // Baseline and floor.
    float baseLine = smoothstep(0.005, 0.001, abs(chartY));
    float baseGlow = exp(-abs(chartY) * 34.0) * smoothstep(1.0, 0.82, abs(chartX));
    col += glow * baseLine * 0.55 + glow * baseGlow * 0.26;

    // Column loop: bars, reflections, glows and cap flares.
    float idx = columnIndex(chartX);
    if (idx >= 0.0 && idx < COLUMNS) {
        // Floor reflection first (only below the baseline).
        if (chartY < 0.0) {
            float refl = reflectionMask(vec2(chartX, chartY), idx, t);
            vec3 rCol = mix(baseCol, glow, smoothstep(0.0, -0.28, chartY) * 0.5);
            col += rCol * refl * 0.30;
        }

        // Bar body above the baseline.
        float qy = chartY;
        float cx = columnCenter(idx);
        float hw = barHalfWidth();
        float h = columnHeight(idx, t, warm);
        float aa = 0.004;
        float ax = abs(chartX - cx);

        if (qy > -0.01) {
            float body = smoothstep(hw + aa, hw - aa, ax) * smoothstep(-0.004, 0.004, qy) * smoothstep(h + 0.005, h - 0.005, qy);
            float v = clamp(qy / max(h, 0.001), 0.0, 1.0);
            // Rounded cap.
            float cornerD = length(vec2(max(ax - (hw - 0.026), 0.0), max(qy - (h - 0.026), 0.0)));
            body *= smoothstep(0.026 + 0.002, 0.026 - 0.002, cornerD);
            vec3 bCol = mix(baseCol * 0.72, baseCol * 0.98, v);
            bCol = mix(bCol, glow, smoothstep(0.62, 1.0, v) * 0.72);
            // Inner vertical sheen: brighter near the left edge and at the top.
            float sheen = exp(-abs(chartX - (cx - hw * 0.52)) * 58.0) * 0.36;
            float topSheen = smoothstep(h - 0.10, h, qy) * 0.22;
            float grain = noise2(vec2(chartX * 76.0, qy * 40.0 + t * 0.8)) - 0.5;
            bCol += glow * (sheen + topSheen);
            bCol *= 1.0 + grain * 0.09;
            // Selection pulse on the tallest column.
            float pulse = 1.0 + 0.10 * sin(t * 1.5 + cx * 2.0);
            col = mix(col, bCol * pulse, body * 0.92);
        }

        // Cap flare and upward glow cone.
        vec2 cap = vec2(cx, h);
        float capD = length(vec2((chartX - cx) * 1.9, qy - h));
        col += glow * exp(-capD * 30.0) * 0.46;
        col += glow * smoothstep(0.011, 0.0, abs(qy - h)) * smoothstep(hw * 1.05, hw * 0.7, ax) * 0.72;
        // Downward light bleed over the bar top.
        col += glow * exp(-max(h - qy, 0.0) * 22.0) * smoothstep(hw * 1.3, 0.0, ax) * step(qy, h) * 0.14;
    }

    // Trend curve and nodes sit above the bars.
    float curve = trendCurve(vec2(chartX, chartY), t);
    col += mix(glow, vec3(1.0, 0.94, 0.78), 0.35) * curve * 0.78;
    float nodes = trendNodes(vec2(chartX, chartY), t);
    col += vec3(1.0, 0.96, 0.86) * nodes * 0.85;

    // Scanning ticker band across the backdrop.
    float scan = tickerScan(uv.y * 0.9 + 0.05, t);
    col += grid * scan * 0.10;

    // Tick marks along the left axis.
    float axisTick = smoothstep(0.012, 0.003, abs(fract(chartY * 5.0 + 0.5) - 0.5));
    float tickX = smoothstep(0.045, 0.030, abs(chartX + 0.96));
    col += grid * axisTick * tickX * 0.42;

    // Perspective floor below the chart plane.
    float floorFx = floorGrid(uv, t);
    col += baseCol * floorFx * 0.26 + glow * floorFx * 0.05;

    // Horizon arc and glass sheen.
    col += mix(baseCol, glow, 0.45) * horizonArc(uv, t) * 0.30;
    col += vec3(1.0, 0.90, 0.74) * glassSheen(uv, t) * 0.045;

    // Forecast wicks and the right-hand scale.
    col += grid * forecastWicks(vec2(chartX, chartY), t) * 0.62;
    col += grid * sideAxis(vec2(chartX, chartY), t) * 0.46;

    // Sparkles above the bars.
    col += sparkleField(p, t, warm) * 0.72;

    // Embers drifting upward.
    col += embers(p, t, warm) * 0.75;

    // Dark floor gradient below the chart.
    float below = smoothstep(0.12, -0.28, chartY);
    col *= 1.0 - below * 0.52;

    // Soft inner border vignette and top/bottom fade to ink.
    col *= 1.0 - smoothstep(0.40, 0.95, length(vec2((uv.x - 0.5) * 1.06, (uv.y - 0.52) * 1.02))) * 0.52;
    float edgeFade = smoothstep(0.0, 0.10, uv.y) * smoothstep(1.0, 0.92, uv.y);
    col *= 0.86 + 0.14 * edgeFade;

    // Inner glass bezel.
    col += mix(glow, vec3(1.0, 0.94, 0.82), 0.4) * bezel(uv) * 0.22;

    // Fine grain and filmic finish.
    float grain = hash21(frag + vec2(floor(t * 10.0) * 3.7, floor(t * 10.0) * 8.1)) - 0.5;
    col += vec3(grain) * 0.035;
    col = max(col, vec3(0.0));
    col = col / (1.0 + col * 0.32);
    col = mix(col, col * vec3(1.05, 1.0, 0.93), clamp(warm * 0.5, 0.0, 0.6));

    fragColor = vec4(col, 1.0);
}
