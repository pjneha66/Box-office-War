// Box Office War — title_rays.frag
// Hero masthead backdrop: a warm projector sunburst that fans out from behind
// the studio name, crossed by slow searchlight sweeps, drifting dust motes,
// an anamorphic lens streak, bokeh, flare ghosts, star spikes, curtain light,
// film scratches, printed paper grain and a cinema vignette.
//
// Uniform contract (set by BowShader / _ShaderPainter):
//   0 uSize    vec2  logical surface size * devicePixelRatio
//   1 uTime    float seconds, wrapping loop
//   2 uWarmth  float palette heat: 0 cool, 1 front page, 2 gold rush
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uWarmth;

out vec4 fragColor;

const float TAU = 6.28318530718;
const float PI = 3.14159265359;

// ---------------------------------------------------------------------------
// Hashing and value noise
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

float fbm3(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
    for (int i = 0; i < 3; i++) {
        v += a * noise2(p);
        p = rot * p * 2.03 + vec2(13.7, 7.1);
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
        p = rot * p * 2.03 + vec2(13.7, 7.1);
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
// Palette helpers
// ---------------------------------------------------------------------------

vec3 inkColor() { return vec3(0.055, 0.041, 0.034); }

vec3 emberColor(float warm) {
    vec3 cool = vec3(0.78, 0.23, 0.36);
    vec3 hot = vec3(0.955, 0.365, 0.125);
    return mix(cool, hot, clamp(warm, 0.0, 1.0));
}

vec3 goldColor(float warm) {
    vec3 paper = vec3(0.95, 0.80, 0.48);
    vec3 gold = vec3(0.995, 0.74, 0.28);
    return mix(paper, gold, clamp(warm - 0.4, 0.0, 1.0));
}

// ---------------------------------------------------------------------------
// Sunburst rays — counter-rotating layers of radial beams
// ---------------------------------------------------------------------------

float rayStreaks(vec2 origin, float ang, float count, float sharp, float seed, float t) {
    float drift = t * (0.035 + 0.02 * sin(seed * 3.1));
    float wobble = sin(ang * 3.0 + t * 0.19 + seed) * 0.17;
    wobble += sin(ang * 7.0 - t * 0.11 + seed * 2.3) * 0.065;
    wobble += sin(ang * 13.0 + t * 0.07 + seed * 5.1) * 0.025;
    float band = ang + wobble + drift + seed * TAU;
    float s1 = 0.5 + 0.5 * sin(band * count);
    float s2 = 0.5 + 0.5 * sin(band * count * 0.537 + 1.7 + seed * 4.0);
    float s3 = 0.5 + 0.5 * sin(band * count * 1.71 + 0.4 + seed * 2.0);
    float rays = pow(s1, sharp) * 0.70 + pow(s2, sharp * 0.6) * 0.42 + pow(s3, sharp * 1.8) * 0.24;
    float breathe = 0.78 + 0.22 * sin(t * 0.43 + seed * 9.0 + ang * 2.0);
    return rays * breathe;
}

float radialFade(vec2 d, float inner, float mid, float outer) {
    float r = length(d);
    float in_ = smoothstep(0.015, inner, r);
    float out_ = 1.0 - smoothstep(mid, outer, r);
    return in_ * out_;
}

float sunburst(vec2 p, float t) {
    vec2 d = p - vec2(0.0, -0.045);
    float ang = atan(d.y, d.x);
    float r = length(d);
    float inner = 0.025 + 0.090 * r;
    float mid = 0.42 + 0.11 * sin(t * 0.11);
    float outer = 1.08;
    float fade = radialFade(d, inner, mid, outer);
    float main = rayStreaks(p, ang, 9.0, 5.2, 0.13, t);
    float fine = rayStreaks(p, ang, 19.0, 9.0, 0.57, t * 0.8 + 4.0);
    float halo = exp(-r * 4.2) * 0.85 + exp(-r * 1.7) * 0.35;
    return fade * (main * 0.62 + fine * 0.22) + halo;
}

// ---------------------------------------------------------------------------
// Searchlight sweep — a broad beam and a narrow one crossing the backdrop
// ---------------------------------------------------------------------------

float angleDelta(float a, float b) {
    float d = a - b;
    return atan(sin(d), cos(d));
}

float sweepBeam(vec2 p, float t, float phase, float speed, float width) {
    vec2 d = p - vec2(-0.22, -0.18);
    float ang = atan(d.y, d.x);
    float r = length(d);
    float target = phase + 0.26 * sin(t * speed) + 0.09 * sin(t * speed * 2.7 + 1.3);
    float delta = abs(angleDelta(ang, target));
    float soft = smoothstep(width, 0.0, delta);
    float core = smoothstep(width * 0.22, 0.0, delta);
    return (soft * 0.22 + core * 0.20) * exp(-r * 1.25);
}

// ---------------------------------------------------------------------------
// Anamorphic lens streak through the light source
// ---------------------------------------------------------------------------

float lensStreak(vec2 p, float t) {
    vec2 c = vec2(0.0, -0.045);
    float dx = abs(p.x - c.x);
    float dy = abs(p.y - c.y);
    float horizontal = exp(-dy * 46.0) * exp(-dx * 1.15);
    float core = exp(-dy * 17.0) * exp(-dx * 4.4) * 0.55;
    float shimmer = 0.82 + 0.18 * sin(p.x * 26.0 - t * 1.4);
    return (horizontal + core) * shimmer;
}

// ---------------------------------------------------------------------------
// Drifting dust motes that catch the projector light
// ---------------------------------------------------------------------------

vec3 dustMotes(vec2 p, float t, vec3 tintA, vec3 tintB) {
    vec3 acc = vec3(0.0);
    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        float scale = 6.5 + fl * 4.2;
        vec2 drift = vec2(t * (0.040 + fl * 0.022), t * (-0.062 - fl * 0.012));
        vec2 q = p * vec2(scale, scale * 1.25) + drift + vec2(fl * 4.3, fl * 2.1);
        vec2 id = floor(q);
        vec2 f = fract(q) - 0.5;
        float h = hash21(id + vec2(fl * 17.0, fl * 9.0));
        float h2 = hash21(id * 1.7 + vec2(3.1, 8.4));
        vec2 off = vec2(h2 - 0.5, hash21(id * 2.3 + 1.9) - 0.5) * 0.52;
        float d = length(f - off);
        float radius = 0.028 + 0.052 * h2;
        float disc = smoothstep(radius, 0.0, d);
        float twinkle = 0.45 + 0.55 * sin(t * (1.1 + h * 2.4) + h * 37.0);
        float gate = smoothstep(0.54, 0.86, h) * step(0.30, h2);
        float bokeh = smoothstep(radius * 1.9, radius * 0.2, d) * 0.14;
        float amount = (disc * 0.95 + bokeh) * twinkle * gate;
        vec3 tint = mix(tintA, tintB, h2);
        acc += tint * amount;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Large out-of-focus bokeh discs drifting across the dark corners
// ---------------------------------------------------------------------------

vec3 bokehField(vec2 p, float t, vec3 tintA, vec3 tintB) {
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float scale = 3.2 + fi * 2.1;
        vec2 drift = vec2(t * (0.028 + fi * 0.011), t * (0.017 - fi * 0.008));
        vec2 q = p * scale + drift + vec2(fi * 5.7, fi * 2.3);
        vec2 id = floor(q);
        vec2 f = fract(q) - 0.5;
        float h = hash21(id + fi * 11.0);
        float h2 = hash21(id * 2.1 + 4.0);
        vec2 off = vec2(h2 - 0.5, hash21(id * 1.3 + 7.0) - 0.5) * 0.46;
        vec2 d = f - off;
        float r = 0.16 + 0.18 * h;
        float dist = length(d);
        float disc = smoothstep(r, r * 0.82, dist);
        float ring = smoothstep(r * 1.06, r, dist) * smoothstep(r * 0.78, r * 0.90, dist);
        float gate = smoothstep(0.58, 0.92, h);
        float breathe = 0.55 + 0.45 * sin(t * (0.4 + h2 * 0.7) + h * 21.0);
        // Hexagonal aperture hint: clip corners of the disc.
        float hex = abs(d.x) * 1.15 + abs(d.y);
        disc *= smoothstep(r * 1.32, r * 1.20, hex);
        vec3 tint = mix(tintA, tintB, h2);
        acc += tint * (disc * 0.32 + ring * 0.28) * gate * breathe;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Lens flare ghosts along the line through the projector lamp
// ---------------------------------------------------------------------------

vec3 flareGhosts(vec2 p, float t, vec3 tint) {
    vec3 acc = vec3(0.0);
    vec2 src = vec2(0.0, -0.045);
    vec2 axis = vec2(0.62, 0.36);
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float along = 0.28 + fi * 0.23 + 0.04 * sin(t * 0.37 + fi * 1.8);
        vec2 c = src + axis * along * (fi < 2.0 ? -1.0 : 1.0);
        vec2 d = p - c;
        d = rot2(d, t * 0.05 + fi * 0.6);
        float r = 0.035 + fi * 0.018;
        float dist = length(d);
        float soft = smoothstep(r * 1.35, r * 0.25, dist);
        float ring = smoothstep(r * 1.12, r, dist) * smoothstep(r * 0.80, r * 0.94, dist);
        // Hexagonal ghost shape.
        float poly = max(abs(d.x) * 0.866 + abs(d.y) * 0.5, abs(d.y));
        soft *= smoothstep(r * 1.10, r * 0.92, poly);
        float pulse = 0.55 + 0.45 * sin(t * (0.5 + fi * 0.17) + fi * 2.4);
        vec3 gc = mix(tint, vec3(0.92, 0.55, 0.34), fract(fi * 0.37 + 0.2));
        acc += gc * (soft * 0.20 + ring * 0.26) * pulse;
    }
    // A thin rainbow halo near the lamp.
    float hd = length(p - vec2(0.20, -0.14));
    float halo = smoothstep(0.012, 0.0, abs(hd - 0.22)) * (0.5 + 0.5 * sin(atan(p.y + 0.14, p.x - 0.20) * 3.0 + t * 0.2));
    acc += mix(vec3(0.95, 0.45, 0.28), vec3(0.98, 0.82, 0.45), halo) * halo * 0.10;
    return acc;
}

// ---------------------------------------------------------------------------
// Star spikes on the main light source
// ---------------------------------------------------------------------------

float starSpikes(vec2 p, float t) {
    vec2 d = p - vec2(0.0, -0.045);
    float r = length(d) + 0.0001;
    float a = atan(d.y, d.x) + t * 0.035;
    float spikes = pow(abs(cos(a * 3.0)), 46.0) + pow(abs(cos(a * 3.0 + 0.52)), 80.0) * 0.55;
    spikes += pow(abs(cos(a * 4.0 + 1.57)), 120.0) * 0.28;
    return spikes * exp(-r * 4.4) * smoothstep(0.0, 0.03, r);
}

// ---------------------------------------------------------------------------
// Curtain light: soft vertical folds passing over the rays
// ---------------------------------------------------------------------------

float curtainSweep(vec2 uv, float t) {
    float fold = sin(uv.x * 19.0 + sin(uv.y * 4.0 + t * 0.22) * 1.4 + t * 0.16);
    float folds = 0.5 + 0.5 * fold;
    folds = pow(folds, 3.0);
    float sweep = fract(uv.x * 0.55 + t * 0.026);
    float beam = smoothstep(0.0, 0.20, sweep) * smoothstep(0.46, 0.22, sweep);
    float top = smoothstep(0.22, 0.95, uv.y);
    return folds * beam * top;
}

float topLight(vec2 uv) {
    float top = smoothstep(0.58, 1.0, uv.y);
    float beam = top * (0.6 + 0.4 * sin(uv.x * 5.0 - 0.8));
    return beam;
}

// ---------------------------------------------------------------------------
// Film scratches and dust on the print
// ---------------------------------------------------------------------------

float filmScratches(vec2 uv, float t) {
    float cov = 0.0;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float slot = floor(t * (0.35 + fi * 0.11) + fi * 7.3);
        float h = hash11(slot * 3.17 + fi * 11.0);
        float x = 0.10 + 0.80 * hash11(slot * 7.31 + fi * 5.0);
        float wob = sin(uv.y * 13.0 + t * 2.2 + fi * 4.0) * 0.0016;
        float w = 0.0007 + 0.0009 * h;
        float line = smoothstep(w, 0.0, abs(uv.x - x + wob));
        float broken = smoothstep(0.22, 0.42, noise2(vec2(uv.y * 26.0 + fi * 9.0, slot * 2.7)));
        float gate = step(0.62, h);
        cov = max(cov, line * broken * gate);
    }
    // Occasional dust blobs.
    float ds = floor(t * 7.0);
    vec2 g = uv * vec2(9.0, 16.0);
    vec2 id = floor(g);
    float dh = hash21(id + vec2(ds * 3.1, ds * 7.7));
    vec2 f = fract(g) - 0.5;
    vec2 off = vec2(hash21(id + 2.0) - 0.5, hash21(id + 5.0) - 0.5) * 0.5;
    float blob = smoothstep(0.055, 0.0, length(f - off + 0.03)) * step(0.955, dh);
    cov += blob * 0.8;
    return clamp(cov, 0.0, 1.0);
}

float projectorFlicker(float t) {
    float slow = 0.5 + 0.5 * sin(t * 2.1);
    float fast = 0.5 + 0.5 * sin(t * 17.3 + 0.7);
    float tick = 0.5 + 0.5 * sin(t * 51.0);
    return 0.985 + 0.010 * slow + 0.004 * fast + 0.003 * tick;
}

// ---------------------------------------------------------------------------
// Faint film sprocket / projector flicker bands at the edges
// ---------------------------------------------------------------------------

float edgeFlicker(vec2 uv, float t) {
    float left = smoothstep(0.030, 0.0, uv.x);
    float right = smoothstep(0.970, 1.0, uv.x);
    float band = 0.5 + 0.5 * sin(uv.y * 44.0 - t * 0.6);
    float holes = smoothstep(0.30, 0.62, band);
    float flick = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * 8.3) * sin(t * 3.1 + 1.0));
    return (left + right) * holes * flick;
}

// ---------------------------------------------------------------------------
// Paper grain and fibre
// ---------------------------------------------------------------------------

float paperGrain(vec2 frag, vec2 p, float t) {
    float slow = floor(t * 9.0);
    float g1 = hash21(frag + vec2(slow * 7.13, slow * 3.71));
    float g2 = hash21(frag * 1.31 + vec2(slow * 2.17, slow * 9.27) + 41.0);
    float fibre = noise2(p * vec2(46.0, 110.0));
    float tooth = fbm3(p * 13.0 + 5.0);
    return (g1 - 0.5) * 0.55 + (g2 - 0.5) * 0.30 + (fibre - 0.5) * 0.30 + (tooth - 0.5) * 0.35;
}

float vignette(vec2 p) {
    vec2 q = p * vec2(0.86, 1.10);
    float r = length(q);
    float v = smoothstep(0.46, 1.18, r);
    float corners = smoothstep(0.72, 1.34, length(p * vec2(1.05, 1.22)));
    return clamp(1.0 - v * 0.62 - corners * 0.28, 0.0, 1.0);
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

    vec3 ink = inkColor();
    vec3 ember = emberColor(warm);
    vec3 gold = goldColor(warm);

    // Base wash: ink in the corners, warm glow near the light source.
    float d0 = length(p - vec2(0.0, -0.045));
    vec3 col = ink;
    col = mix(col, ink * 1.9 + ember * 0.10, exp(-d0 * 1.9) * 0.55);

    // Broad halo behind the title.
    float halo = exp(-d0 * 2.7) * 0.42 + exp(-d0 * 6.5) * 0.35;
    col += ember * halo * 0.55;

    // Sunburst rays.
    float burst = sunburst(p, t);
    vec3 rayTint = mix(ember, gold, clamp(burst * 0.75, 0.0, 1.0));
    col += rayTint * burst * 0.52;
    col += gold * pow(burst, 3.0) * 0.16;

    // A second, softer fan from the opposite side for depth.
    vec2 d2 = p - vec2(0.42 * aspect, -0.30);
    float ang2 = atan(d2.y, d2.x);
    float fan2 = rayStreaks(p, ang2, 7.0, 6.5, 0.77, t * 0.65);
    fan2 *= radialFade(d2, 0.05, 0.55, 1.3);
    col += ember * fan2 * 0.14;

    // Searchlight sweeps.
    float beamA = sweepBeam(p, t, 1.02, 0.21, 0.26);
    float beamB = sweepBeam(p, t, 2.12, 0.17, 0.22);
    col += gold * beamA * 0.36;
    col += ember * beamB * 0.30;

    // Lens streak and stars on the lamp.
    float streak = lensStreak(p, t);
    col += mix(ember, gold, 0.55) * streak * 0.55;
    float spikes = starSpikes(p, t);
    col += mix(gold, vec3(1.0, 0.95, 0.82), 0.45) * spikes * 0.42;

    // Out-of-focus bokeh and lens flare ghosts.
    col += bokehField(p, t, ember, gold) * 0.32;
    col += flareGhosts(p, t, mix(gold, ember, 0.35)) * 0.50;

    // Top light shaft and passing curtain folds.
    float top = topLight(uv);
    col += ember * top * 0.055;
    col += gold * curtainSweep(uv, t) * 0.055;

    // Dust motes in the projector beam.
    vec3 motes = dustMotes(p, t, ember, gold);
    col += motes * (0.55 + 0.18 * warm);

    // Edge sprocket flicker and print scratches.
    float sprocket = edgeFlicker(uv, t);
    col += vec3(0.98, 0.82, 0.55) * sprocket * 0.022;
    float scratches = filmScratches(uv, t);
    col += vec3(0.98, 0.90, 0.78) * scratches * 0.075;

    // Heat shimmer: nudge the colour with low-frequency breathing noise.
    float shimmer = fbm3(p * 2.4 + vec2(t * 0.05, -t * 0.04)) - 0.5;
    col += vec3(0.07, 0.035, 0.012) * shimmer * (0.45 + warm * 0.15);

    // Paper tooth and grain.
    float grain = paperGrain(frag, p, t);
    col += vec3(grain) * (0.050 + 0.012 * warm);

    // Faint horizontal print lines like an old trade paper.
    float printLine = 0.5 + 0.5 * sin(uv.y * size.y * 1.31);
    col *= 0.985 + printLine * 0.015;
    col *= projectorFlicker(t);

    // Vignette.
    col *= vignette(p);

    // Final filmic lift: keep blacks warm, roll off highlights.
    col = max(col, vec3(0.0));
    col = col / (1.0 + col * 0.26);
    col = pow(col, vec3(0.92));
    col = mix(col, col * vec3(1.07, 0.99, 0.90), clamp(warm * 0.55, 0.0, 0.6));

    // Alpha stays opaque; hero artwork is drawn beneath translucent ink panels.
    fragColor = vec4(col, 1.0);
}
