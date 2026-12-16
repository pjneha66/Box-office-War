// Box Office War — print_ink.frag
// A living newsprint plate: warm paper stock, graduated halftone dots,
// misregistered ink bands, fibre and speckle, a soft folding crease and a
// slow ink bleed that moves as the plate "dries" over time.
//
// Uniform contract:
//   0 uSize    vec2
//   1 uTime    float
//   2 uWarmth  float  0 cool blue-black ink, 1 warm front-page, 2 hot ember
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uWarmth;

out vec4 fragColor;

const float PI = 3.14159265359;

// ---------------------------------------------------------------------------
// Noise toolbox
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

float hash31(vec3 p3) {
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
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
        p = rot * p * 2.07 + vec2(11.3, 5.9);
        a *= 0.5;
    }
    return v;
}

float fbm5(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
    for (int i = 0; i < 5; i++) {
        v += a * noise2(p);
        p = rot * p * 2.07 + vec2(11.3, 5.9);
        a *= 0.5;
    }
    return v;
}

float fbm6(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
    for (int i = 0; i < 6; i++) {
        v += a * noise2(p);
        p = rot * p * 2.02 + vec2(11.3, 5.9);
        a *= 0.5;
    }
    return v;
}

vec2 rot2(vec2 p, float a) {
    float c = cos(a);
    float s = sin(a);
    return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

// ---------------------------------------------------------------------------
// Halftone field — rotated dot screen with a graduated radius
// ---------------------------------------------------------------------------

float halftone(vec2 p, float cell, float angle, float density) {
    vec2 q = rot2(p, angle) / cell;
    vec2 id = floor(q);
    vec2 f = fract(q) - 0.5;
    // Dot radius follows a smooth wave plus a little stochastic jitter.
    float wave = 0.5 + 0.5 * sin(id.x * 0.21 + id.y * 0.13);
    float radius = mix(0.10, 0.47, clamp(density, 0.0, 1.0) * (0.55 + 0.45 * wave));
    float d = length(f);
    float aa = 0.055 + 0.03 * density;
    return smoothstep(radius + aa, radius - aa, d);
}

// ---------------------------------------------------------------------------
// Paper stock: base tone, fibre, tooth and soft mottling
// ---------------------------------------------------------------------------

vec3 paperTone(float warm) {
    vec3 cool = vec3(0.86, 0.87, 0.86);
    vec3 bone = vec3(0.965, 0.925, 0.840);
    vec3 hot = vec3(0.985, 0.880, 0.720);
    vec3 base = mix(cool, bone, clamp(warm, 0.0, 1.0));
    return mix(base, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 inkTone(float warm) {
    vec3 cool = vec3(0.060, 0.085, 0.120);
    vec3 warmInk = vec3(0.105, 0.070, 0.050);
    vec3 hot = vec3(0.330, 0.110, 0.040);
    vec3 a = mix(cool, warmInk, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

float paperTooth(vec2 p, float t) {
    float n1 = noise2(p * vec2(180.0, 210.0));
    float n2 = noise2(p * vec2(61.0, 47.0) + 17.0);
    float n3 = fbm4(p * 24.0 + vec2(t * 0.01, 0.0));
    return (n1 - 0.5) * 0.42 + (n2 - 0.5) * 0.33 + (n3 - 0.5) * 0.45;
}

float paperFibre(vec2 p) {
    vec2 q = vec2(p.x * 26.0 + sin(p.y * 11.0) * 0.8, p.y * 160.0);
    float f = noise2(q);
    float g = noise2(vec2(p.x * 170.0, p.y * 22.0 + cos(p.x * 9.0) * 0.7) + 9.0);
    return smoothstep(0.62, 0.92, f) * 0.5 + smoothstep(0.66, 0.94, g) * 0.35;
}

// ---------------------------------------------------------------------------
// Ink bands and misregistration
// ---------------------------------------------------------------------------

float inkBands(vec2 uv, float t, float warm) {
    float drift = t * 0.018;
    // Three broad diagonal bands that wrap the plate.
    float a = fract((uv.x * 0.85 + uv.y * 0.55) + drift + 0.12);
    float b = fract((uv.x * 0.35 - uv.y * 0.80) - drift * 0.7 + 0.58);
    float c = fract((uv.x * 1.20 + uv.y * 0.15) + drift * 1.3 + 0.31);
    float bandA = smoothstep(0.02, 0.10, a) * (1.0 - smoothstep(0.30, 0.46, a));
    float bandB = smoothstep(0.52, 0.66, b) * (1.0 - smoothstep(0.74, 0.88, b));
    float bandC = smoothstep(0.66, 0.70, c) * (1.0 - smoothstep(0.82, 0.90, c));
    float wob = fbm4(vec2(uv.x * 3.0 + drift * 2.0, uv.y * 5.0)) * 0.35;
    float amount = bandA * 0.50 + bandB * 0.36 + bandC * 0.18 + wob * 0.12;
    return clamp(amount * (0.72 + 0.25 * warm), 0.0, 1.0);
}

float misregister(vec2 uv, float channel, float t) {
    // Slight channel offset creates a printed-plate ghost at edges.
    vec2 off = vec2(0.0032 * channel, -0.0024 * channel);
    float drift = 0.0012 * sin(t * 0.37 + channel * 2.1);
    vec2 q = uv + off + vec2(drift, -drift * 0.6);
    float warp = fbm4(q * vec2(9.0, 7.0) + channel * 3.1);
    float edge = smoothstep(0.0, 0.08, q.x) * smoothstep(1.0, 0.92, q.x);
    return warp * edge;
}

// ---------------------------------------------------------------------------
// Fold crease and plate edge darkening
// ---------------------------------------------------------------------------

float foldCrease(vec2 uv) {
    float horiz = exp(-abs(uv.y - 0.5) * 170.0);
    float vert = exp(-abs(uv.x - 0.5) * 130.0);
    float haloH = exp(-abs(uv.y - 0.5) * 22.0) * 0.35;
    float haloV = exp(-abs(uv.x - 0.5) * 18.0) * 0.25;
    return horiz * 0.55 + vert * 0.40 + haloH + haloV;
}

float plateEdge(vec2 uv) {
    float ex = min(uv.x, 1.0 - uv.x);
    float ey = min(uv.y, 1.0 - uv.y);
    float edge = smoothstep(0.075, 0.0, ex) + smoothstep(0.075, 0.0, ey);
    float corner = smoothstep(0.15, 0.0, length(vec2(ex, ey)));
    return clamp(edge * 0.55 + corner * 0.55, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Drying ink bleed: slowly expanding dark blooms
// ---------------------------------------------------------------------------

vec3 inkBloom(vec2 p, float t, vec3 ink, float warm) {
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 c = vec2(hash11(fi * 3.17 + 1.1), hash11(fi * 7.31 + 4.4)) * 1.0;
        float phase = 0.5 + 0.5 * sin(t * (0.07 + fi * 0.023) + fi * 2.7);
        float r = 0.12 + 0.22 * phase;
        vec2 q = p - c;
        q.x *= 1.0 + 0.2 * sin(q.y * 9.0 + t * 0.2 + fi);
        float n = fbm4(q * 5.5 + fi * 4.0) - 0.5;
        float d = length(q) + n * 0.10;
        float bloom = smoothstep(r, r * 0.32, d);
        float ring = smoothstep(r * 1.06, r * 0.98, d) * smoothstep(r * 0.90, r * 0.98, d);
        acc += ink * bloom * (0.15 + 0.06 * warm) + ink * ring * 0.08;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Specks and registration marks
// ---------------------------------------------------------------------------

float printSpecks(vec2 p) {
    vec2 q = p * 84.0;
    vec2 id = floor(q);
    vec2 f = fract(q) - 0.5;
    float h = hash21(id + 19.7);
    float gate = smoothstep(0.90, 0.985, h);
    vec2 off = vec2(hash21(id + 3.3) - 0.5, hash21(id + 8.9) - 0.5) * 0.55;
    float speck = smoothstep(0.10 + 0.12 * h, 0.0, length(f - off));
    return speck * gate;
}

float crossMark(vec2 uv, vec2 c, float size) {
    vec2 d = (uv - c) * vec2(1.0, 1.0);
    float arm = max(abs(d.x), abs(d.y));
    float thick = 0.0045;
    float inside = smoothstep(size, size * 0.85, arm);
    float cross = (smoothstep(thick, thick * 0.45, abs(d.x)) + smoothstep(thick, thick * 0.45, abs(d.y)));
    // Keep only the short arms near each end.
    float ring = smoothstep(0.012, 0.006, abs(max(abs(d.x), abs(d.y)) - size * 0.62));
    return clamp(cross * inside * 0.6 + ring * 0.45, 0.0, 1.0);
}

float registrationMarks(vec2 uv) {
    float a = crossMark(uv, vec2(0.055, 0.5), 0.024);
    float b = crossMark(uv, vec2(0.945, 0.5), 0.024);
    float c = crossMark(uv, vec2(0.5, 0.06), 0.024);
    float d = crossMark(uv, vec2(0.16, 0.93), 0.017);
    float e = crossMark(uv, vec2(0.84, 0.93), 0.017);
    return clamp(a + b + c + d + e, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Second halftone screen at an opposing angle, creating a printed rosette
// ---------------------------------------------------------------------------

float rosetteField(vec2 p, float density) {
    float a = halftone(p + vec2(0.013, 0.009), 0.0185, 0.96, density * 0.85);
    float b = halftone(p + vec2(-0.011, 0.015), 0.0145, -0.72, density * 0.70);
    float gate = smoothstep(0.35, 0.80, density);
    return (a * 0.55 + b * 0.45) * gate;
}

// ---------------------------------------------------------------------------
// Old water stain with a tide-mark ring and feathered inner wash
// ---------------------------------------------------------------------------

float waterStain(vec2 uv, float t) {
    vec2 c = vec2(0.80, 0.22) + vec2(0.012 * sin(t * 0.06), 0.010 * cos(t * 0.05));
    vec2 d = uv - c;
    float wob = fbm4(d * vec2(7.0, 9.0) + 3.0) - 0.5;
    float r = length(d * vec2(1.0, 1.35)) + wob * 0.06;
    float ring = smoothstep(0.185, 0.168, r) * smoothstep(0.148, 0.166, r);
    float wash = smoothstep(0.20, 0.05, r) * 0.35;
    float inner = fbm4(d * vec2(24.0, 28.0) + t * 0.02) - 0.5;
    float stain = ring * 0.75 + wash * (0.5 + inner * 0.5);
    // Feather the edge so it does not read as a clean circle.
    stain *= 0.55 + 0.45 * smoothstep(0.25, 0.65, fbm4(d * 31.0 + 9.0));
    return clamp(stain, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Editorial column rules, header rule and pica tick marks
// ---------------------------------------------------------------------------

float columnRules(vec2 uv) {
    float rules = 0.0;
    float ruleW = 0.0012;
    // Two column dividers.
    rules += smoothstep(ruleW, 0.0, abs(uv.x - 0.335));
    rules += smoothstep(ruleW, 0.0, abs(uv.x - 0.665));
    // A thin rule beneath the masthead zone with a heavier companion line.
    rules += smoothstep(0.0018, 0.0, abs(uv.y - 0.105)) * 0.85;
    rules += smoothstep(0.0008, 0.0, abs(uv.y - 0.113)) * 0.55;
    // Pica ticks along the right margin.
    float tick = smoothstep(0.40, 0.46, fract(uv.y * 34.0));
    float tickCol = smoothstep(0.012, 0.004, abs(uv.x - 0.955));
    rules += tick * tickCol * 0.40;
    // Only apply rules inside the live area, fading at the plate edge.
    float margin = smoothstep(0.03, 0.08, uv.x) * smoothstep(0.97, 0.92, uv.x);
    margin *= smoothstep(0.06, 0.10, uv.y) * smoothstep(0.97, 0.92, uv.y);
    return clamp(rules * margin, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Ink smudges wiped across the plate during printing
// ---------------------------------------------------------------------------

float inkSmudge(vec2 p, float t) {
    float cov = 0.0;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 c = vec2(-0.42 + fi * 0.38 + 0.03 * sin(t * 0.05 + fi), -0.22 + fi * 0.21);
        vec2 d = p - c;
        d.x *= 0.55;
        float n = fbm4(p * vec2(11.0, 19.0) + fi * 5.0);
        float streak = exp(-abs(d.y) * (26.0 - fi * 4.0)) * exp(-abs(d.x) * 2.2);
        float mask = smoothstep(0.38, 0.80, n + 0.18 * sin(d.x * 18.0 + t * 0.13 + fi));
        cov += streak * mask * (0.30 - fi * 0.05);
    }
    return clamp(cov, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Deckled plate edge: rough, torn-paper teeth around the printing area
// ---------------------------------------------------------------------------

float deckleEdge(vec2 uv) {
    float ex = min(uv.x, 1.0 - uv.x);
    float ey = min(uv.y, 1.0 - uv.y);
    float edge = min(ex, ey);
    float tooth = fbm4(uv * vec2(46.0, 38.0)) - 0.5;
    float rough = edge + tooth * 0.012;
    float cut = smoothstep(0.018, 0.004, rough);
    float lip = smoothstep(0.030, 0.018, rough) * (1.0 - cut);
    return clamp(cut * 0.85 + lip * 0.40, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Bottom-right paper curl: lifted corner catches light, throws a shadow
// ---------------------------------------------------------------------------

float paperCurl(vec2 uv) {
    vec2 q = vec2((1.0 - uv.x), uv.y);
    float diag = q.x * 1.10 + q.y * 0.90;
    float band = smoothstep(0.20, 0.02, diag);
    float crease = smoothstep(0.010, 0.0, abs(diag - 0.10));
    float shadow = smoothstep(0.30, 0.10, diag) * smoothstep(0.02, 0.12, diag);
    return clamp(band * crease * 0.9 + shadow * 0.35, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Lint hairs and long fibres pressed into the paper stock
// ---------------------------------------------------------------------------

float lintHairs(vec2 p) {
    float cov = 0.0;
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float y0 = -0.34 + fi * 0.21;
        float x0 = -0.55 + hash11(fi * 4.7 + 1.0) * 0.9;
        float len = 0.10 + hash11(fi * 9.1 + 2.0) * 0.16;
        float bend = (hash11(fi * 2.9 + 5.0) - 0.5) * 0.06;
        float ang = hash11(fi * 6.3 + 3.0) * 1.2 - 0.6;
        vec2 d = p - vec2(x0, y0);
        float lx = d.x * cos(ang) + d.y * sin(ang);
        float ly = -d.x * sin(ang) + d.y * cos(ang);
        float curve = ly - bend * (lx / len) * (lx / len) * 4.0;
        float hair = smoothstep(0.0016, 0.0004, abs(curve));
        hair *= step(0.0, lx) * step(lx, len);
        hair *= 0.5 + 0.5 * sin(lx * 90.0 + fi * 3.0);
        cov = max(cov, hair * (0.45 + 0.25 * hash11(fi * 8.0)));
    }
    return clamp(cov, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Foxing: small warm age spots that creep in from the plate corners
// ---------------------------------------------------------------------------

float cornerFoxing(vec2 p, float t) {
    float cov = 0.0;
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float px = -0.55 + fi * 0.34 + 0.015 * sin(t * 0.04 + fi * 1.7);
        float py = -0.36 + (fi - floor(fi * 0.5) * 2.0) * 0.22;
        float radius = 0.010 + 0.010 * hash11(fi * 3.3 + 1.0);
        float breathe = 0.85 + 0.15 * sin(t * 0.11 + fi * 2.2);
        float d = length(p - vec2(px, py));
        float spot = smoothstep(radius, radius * 0.25, d);
        float halo = smoothstep(radius * 2.4, radius, d) * 0.28;
        cov = max(cov, (spot * 0.8 + halo) * breathe);
    }
    return cov;
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

void main() {
    vec2 frag = FlutterFragCoord().xy;
    vec2 size = max(uSize, vec2(1.0));
    float aspect = size.x / size.y;
    vec2 uv = frag / size;
    vec2 p = vec2((uv.x - 0.5) * aspect, (1.0 - uv.y) - 0.5);
    float t = uTime;
    float warm = clamp(uWarmth, 0.0, 2.0);

    vec3 paper = paperTone(warm);
    vec3 ink = inkTone(warm);

    // Broad paper mottling so the stock never looks flat.
    float mottle = fbm4(vec2(uv.x * 3.0, uv.y * 2.2) + vec2(t * 0.012, 0.0));
    float mottleFine = fbm6(vec2(uv.x * 11.0, uv.y * 9.0) + 3.0);
    vec3 col = paper;
    col *= 0.955 + 0.070 * mottle + 0.030 * (mottleFine - 0.5);

    // Paper tooth and fibre.
    float tooth = paperTooth(p, t);
    float fibre = paperFibre(p);
    col += vec3(tooth) * 0.050;
    col += vec3(0.95, 0.92, 0.86) * fibre * 0.055;

    // Graduated halftone field: denser at the bottom and edges.
    float gradient = clamp(0.28 + uv.y * 0.52 + (mottle - 0.5) * 0.35, 0.0, 1.0);
    float gentleWave = 0.5 + 0.5 * sin(uv.x * 4.2 + t * 0.11);
    float density = clamp(gradient * (0.70 + 0.25 * gentleWave), 0.0, 1.0);
    float dotsCoarse = halftone(p, 0.022, 0.26, density);
    float dotsFine = halftone(p + vec2(0.011, -0.007), 0.0125, -0.19, density * 0.92);
    float dots = dotsCoarse * 0.42 + dotsFine * 0.24;
    col = mix(col, mix(paper * 0.62, ink, 0.42), dots * 0.55);

    // Ink band wash with soft edges.
    float bands = inkBands(uv, t, warm);
    float bandNoise = fbm5(vec2(uv.x * 8.0, uv.y * 6.0) + t * 0.03);
    float bandMask = smoothstep(0.20, 0.72, bands + (bandNoise - 0.5) * 0.30);
    col = mix(col, ink, bandMask * 0.62);

    // Drying blooms.
    col += inkBloom(p, t, ink, warm);

    // Misregistered colour ghost (subtle ember/cyan split).
    float ghostR = misregister(uv, 1.0, t);
    float ghostB = misregister(uv, 2.0, t);
    float ghostEdge = smoothstep(0.62, 0.92, max(ghostR, ghostB)) * 0.22;
    vec3 ghostTint = mix(vec3(0.10, 0.32, 0.44), vec3(0.88, 0.32, 0.10), clamp(warm * 0.7, 0.0, 1.0));
    col = mix(col, ghostTint, ghostEdge);

    // Registration crosses in the margins.
    float marks = registrationMarks(uv);
    col = mix(col, ink, marks * 0.72);

    // Printer's specks.
    float specks = printSpecks(p);
    col = mix(col, ink, specks * 0.75);

    // Fold creases catch the light on one side and shade the other.
    float crease = foldCrease(uv);
    vec2 grad = vec2(uv.x - 0.5, uv.y - 0.5);
    float side = sign(uv.y - 0.5 + (uv.x - 0.5) * 0.2);
    col += vec3(0.98, 0.94, 0.86) * crease * 0.085 * side;
    col -= vec3(0.10, 0.075, 0.05) * crease * 0.060 * (1.0 - side * 0.5);

    // Plate edge stain and vignette.
    float edge = plateEdge(uv);
    col = mix(col, ink, edge * 0.30);
    float vig = smoothstep(0.42, 1.10, length(p * vec2(0.88, 1.08)));
    col *= 1.0 - vig * 0.26;

    // Second halftone screen and rosette texture over the shadow side.
    float rosette = rosetteField(p + vec2(0.0, 0.004 * sin(t * 0.08)), density);
    col = mix(col, mix(paper * 0.58, ink, 0.46), rosette * 0.30);

    // Editorial column rules and pica ticks.
    float rules = columnRules(uv);
    col = mix(col, ink, rules * 0.34);

    // Smudged ink, old water stain and loose lint hairs.
    float smudge = inkSmudge(p, t);
    col = mix(col, ink * 1.1, smudge * 0.52);
    float stain = waterStain(uv, t);
    vec3 stainTint = mix(vec3(0.42, 0.30, 0.16), ink, 0.35);
    col = mix(col, col * 0.72 + stainTint * 0.28, stain * 0.55);
    float lint = lintHairs(p);
    col += vec3(0.20, 0.16, 0.11) * lint * 0.35;

    // Warm age spots near the corners.
    // They drift very slowly as the plate ages.
    float foxing = cornerFoxing(p, t);
    col = mix(col, vec3(0.54, 0.38, 0.20), foxing * 0.22);

    // Torn deckle edges and a lifted bottom-right corner.
    float deckle = deckleEdge(uv);
    col = mix(col, paper * 0.72, deckle * 0.55);
    float curl = paperCurl(uv);
    col += vec3(0.98, 0.94, 0.86) * curl * 0.10;
    col -= ink * curl * 0.05;

    // Slow ink drying shimmer at low amplitude.
    float dry = fbm5(p * 7.0 + vec2(t * 0.06, -t * 0.03));
    col *= 0.965 + 0.070 * dry;

    // Warm tone grade and gentle highlight roll-off.
    col = max(col, vec3(0.0));
    col = col / (1.0 + col * 0.10);
    col = mix(col, col * vec3(1.035, 1.0, 0.94), clamp(warm * 0.5, 0.0, 0.6));

    fragColor = vec4(col, 1.0);
}
