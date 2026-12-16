// Box Office War — studio_lot.frag
// The back lot at golden hour: layered sunset sky, low sun with bloom, drifting
// clouds, distant hills, a row of soundstages with lit windows and arched
// stage doors, a water tower, swaying palms, lamp posts with warm cones and a
// stretch of asphalt with painted bays. Used behind start, lot and game-over UI.
//
// Uniform contract:
//   0 uSize    vec2
//   1 uTime    float
//   2 uWarmth  float  0 cool teal dusk, 1 front-page sunset, 2 hot gold
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uWarmth;

out vec4 fragColor;

const float PI = 3.14159265359;

// ---------------------------------------------------------------------------
// Noise utilities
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
        p = rot * p * 2.05 + vec2(9.3, 4.7);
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
        p = rot * p * 2.05 + vec2(9.3, 4.7);
        a *= 0.5;
    }
    return v;
}

// ---------------------------------------------------------------------------
// Palette
// ---------------------------------------------------------------------------

vec3 skyTop(float warm) {
    vec3 cool = vec3(0.050, 0.095, 0.180);
    vec3 dusk = vec3(0.105, 0.080, 0.190);
    vec3 hot = vec3(0.160, 0.070, 0.140);
    vec3 a = mix(cool, dusk, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 skyMid(float warm) {
    vec3 cool = vec3(0.150, 0.220, 0.350);
    vec3 dusk = vec3(0.390, 0.170, 0.240);
    vec3 hot = vec3(0.560, 0.230, 0.170);
    vec3 a = mix(cool, dusk, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 skyLow(float warm) {
    vec3 cool = vec3(0.700, 0.520, 0.470);
    vec3 dusk = vec3(0.960, 0.520, 0.240);
    vec3 hot = vec3(1.000, 0.680, 0.300);
    vec3 a = mix(cool, dusk, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 sunTint(float warm) {
    vec3 cool = vec3(0.95, 0.88, 0.82);
    vec3 dusk = vec3(1.00, 0.80, 0.48);
    vec3 hot = vec3(1.00, 0.90, 0.62);
    vec3 a = mix(cool, dusk, clamp(warm, 0.0, 1.0));
    return mix(a, hot, clamp(warm - 1.0, 0.0, 1.0));
}

vec3 silhouetteTone() {
    return vec3(0.045, 0.030, 0.035);
}

// ---------------------------------------------------------------------------
// Sky: gradient, sun disc, bloom and horizon haze
// ---------------------------------------------------------------------------

vec3 skyColor(vec2 p, vec2 uv, float t, float warm) {
    float h = clamp((uv.y - 0.24) / 0.76, 0.0, 1.0);
    vec3 top = skyTop(warm);
    vec3 mid = skyMid(warm);
    vec3 low = skyLow(warm);
    vec3 col = mix(low, mid, smoothstep(0.0, 0.42, h));
    col = mix(col, top, smoothstep(0.30, 0.95, h));

    vec2 sunPos = vec2(0.235, 0.535);
    vec2 d = p - sunPos;
    float r = length(d);
    vec3 tint = sunTint(warm);

    // Wide atmospheric bloom around the sun.
    float bloom = exp(-r * 5.6) * 0.42 + exp(-r * 2.4) * 0.16;
    col += tint * bloom * mix(vec3(0.95, 0.62, 0.42), vec3(1.0, 0.70, 0.38), clamp(warm * 0.5, 0.0, 1.0));

    // Sun disc with soft limb.
    float disc = smoothstep(0.072, 0.064, r);
    col = mix(col, tint, disc * 0.97);
    col += tint * smoothstep(0.12, 0.072, r) * 0.22;

    // Horizon haze band.
    float haze = exp(-abs(uv.y - 0.30) * 21.0);
    col = mix(col, low * 1.08 + tint * 0.10, haze * 0.46);

    // High altitude warm wash, slightly drifting.
    float air = fbm4(vec2(p.x * 1.1 + t * 0.008, p.y * 2.2)) - 0.5;
    col += vec3(0.10, 0.045, 0.020) * air * (0.7 + 0.2 * warm);
    return col;
}

// ---------------------------------------------------------------------------
// Clouds: two stretched layers catching the sunset
// ---------------------------------------------------------------------------

vec3 cloudLayer(vec2 p, vec2 uv, float t, float warm, vec3 baseCol) {
    vec3 col = baseCol;
    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        float yBand = 0.52 + fl * 0.16;
        float band = exp(-pow((uv.y - yBand) / (0.085 + fl * 0.030), 2.0));
        vec2 q = vec2(p.x * (1.25 + fl * 0.55) + t * (0.008 + fl * 0.006) + fl * 7.0, p.y * (7.5 + fl * 2.5));
        float n = fbm5(q + vec2(fl * 2.3, 0.0));
        float detail = fbm4(q * 2.3 + 4.0);
        float mask = smoothstep(0.52, 0.76, n * 0.72 + detail * 0.28) * band;
        // Cloud colour: dark belly, bright rim toward the sun.
        vec2 sunPos = vec2(0.235, 0.535);
        float lit = smoothstep(0.90, 0.10, length(p - sunPos));
        vec3 shade = mix(vec3(0.090, 0.070, 0.115), vec3(0.190, 0.095, 0.105), clamp(warm * 0.6, 0.0, 1.0));
        vec3 rim = mix(vec3(0.92, 0.62, 0.55), vec3(1.00, 0.66, 0.34), clamp(warm * 0.7, 0.0, 1.0));
        vec3 cCol = mix(shade, rim, clamp(lit * 0.72 + detail * 0.18, 0.0, 1.0));
        col = mix(col, cCol, mask * (0.68 - fl * 0.18));
    }
    return col;
}

// ---------------------------------------------------------------------------
// Birds — small gliding marks near the sun
// ---------------------------------------------------------------------------

float birdFlock(vec2 p, float t) {
    float cov = 0.0;
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float speed = 0.014 + fi * 0.003;
        float bx = fract(0.12 + fi * 0.19 + t * speed) * 2.4 - 1.2;
        float by = 0.61 + fi * 0.040 + 0.020 * sin(t * 0.31 + fi * 1.9);
        vec2 d = p - vec2(bx, by);
        float flap = 0.020 + 0.008 * sin(t * 2.2 + fi * 2.4);
        float wing = abs(abs(d.x) * 1.0 - abs(d.y) * 1.6);
        float body = smoothstep(0.008, 0.0, abs(d.x)) * smoothstep(0.010, 0.0, abs(d.y + flap * 0.2));
        float wings = smoothstep(0.004, 0.0, abs(d.y - (abs(d.x) - 0.012) * 0.55 + flap * 0.4)) * step(abs(d.x), 0.030 + fi * 0.003);
        float shape = max(body, wings * 0.85);
        cov = max(cov, shape);
    }
    return cov;
}

// ---------------------------------------------------------------------------
// Hills and distant tree line
// ---------------------------------------------------------------------------

float hillHeight(float x) {
    float h = 0.315;
    h += 0.022 * sin(x * 2.1 + 0.6);
    h += 0.014 * sin(x * 4.7 + 2.3);
    h += 0.008 * sin(x * 9.3 + 4.1);
    return h;
}

float farRidgeHeight(float x) {
    float h = 0.335;
    h += 0.016 * sin(x * 1.4 + 2.9);
    h += 0.009 * sin(x * 3.8 + 0.4);
    return h;
}

// ---------------------------------------------------------------------------
// Building shapes
// ---------------------------------------------------------------------------

float buildingMask(vec2 p, vec2 base, vec2 halfSize, float roofH) {
    vec2 d = p - base;
    float aa = 0.0028;
    float wall = smoothstep(halfSize.x + aa, halfSize.x - aa, abs(d.x));
    wall *= smoothstep(-aa, aa, d.y);
    wall *= smoothstep(halfSize.y * 2.0 + aa, halfSize.y * 2.0 - aa, d.y);
    float rel = (d.y - halfSize.y * 2.0) / roofH;
    float tri = smoothstep(-0.02, 0.02, rel) * smoothstep(1.02, 0.98, rel);
    tri *= smoothstep(halfSize.x * (1.0 - rel) + aa, halfSize.x * (1.0 - rel) - aa, abs(d.x));
    return clamp(wall + tri, 0.0, 1.0);
}

float stageWall(vec2 p, vec2 base, vec2 halfSize) {
    vec2 d = p - base;
    float aa = 0.0028;
    float wall = smoothstep(halfSize.x + aa, halfSize.x - aa, abs(d.x));
    wall *= smoothstep(-aa, aa, d.y);
    wall *= smoothstep(halfSize.y * 2.0 + aa, halfSize.y * 2.0 - aa, d.y);
    return wall;
}

// Rows of small windows; returns lit coverage.
float windowLights(vec2 p, vec2 base, vec2 halfSize, float cols, float rows, float seed, float t) {
    vec2 d = p - base;
    vec2 size = vec2(halfSize.x * 2.0, halfSize.y * 2.0);
    vec2 w = d / size;
    float inside = step(0.0, w.x) * step(w.x, 1.0) * step(0.0, w.y) * step(w.y, 1.0);
    vec2 cell = vec2(floor(w.x * cols), floor(w.y * rows));
    vec2 f = fract(vec2(w.x * cols, w.y * rows));
    float pane = smoothstep(0.30, 0.36, f.x) * smoothstep(0.70, 0.64, f.x);
    pane *= smoothstep(0.32, 0.38, f.y) * smoothstep(0.72, 0.66, f.y);
    float h = hash21(cell + vec2(seed * 7.3, seed * 3.1));
    float lit = smoothstep(0.38, 0.46, h);
    float flicker = 0.86 + 0.14 * sin(t * (0.5 + h * 1.7) + h * 31.0);
    float ext = 0.72 + 0.28 * hash21(cell + seed + 5.0);
    return inside * pane * lit * flicker * ext;
}

// Big arched stage door silhouette + interior glow.
float archDoor(vec2 p, vec2 center, float halfW, float height) {
    vec2 d = p - center;
    float rect = smoothstep(halfW + 0.002, halfW - 0.002, abs(d.x)) * step(0.0, d.y) * step(d.y, height * 0.58);
    float dome = smoothstep(halfW + 0.002, halfW - 0.002, length(vec2(d.x, max(d.y - height * 0.58, 0.0))));
    dome *= step(height * 0.58, d.y);
    return clamp(rect + dome, 0.0, 1.0);
}

float stageDetail(vec2 p, vec2 base, vec2 halfSize, vec3 doorPos, float doorW, float doorH, vec3 warmLight) {
    // Returns an additive warm light amount from doors and lamps on the facade.
    float door = archDoor(p, doorPos.xy, doorW, doorH);
    // Corrugated wall ribs: vertical shading lines.
    float rib = 0.5 + 0.5 * sin((p.x - base.x + halfSize.x) * 86.0);
    float light = door * 0.75 + rib * 0.045;
    // Small lamp above the door.
    vec2 ld = p - (doorPos.xy + vec2(0.0, doorH + 0.014));
    light += exp(-length(ld) * 42.0) * 0.55 + smoothstep(0.010, 0.004, abs(ld.x)) * smoothstep(0.008, 0.003, abs(ld.y)) * 0.5;
    return light;
}

// ---------------------------------------------------------------------------
// Water tower
// ---------------------------------------------------------------------------

float towerTank(vec2 p, float t) {
    vec2 c = vec2(1.115, 0.670);
    vec2 d = p - c;
    float aa = 0.0025;
    float body = smoothstep(0.070 + aa, 0.070 - aa, abs(d.x)) * smoothstep(-0.075 - aa, -0.075 + aa, d.y) * smoothstep(0.070 + aa, 0.070 - aa, d.y);
    // Slight barrel bulge.
    body *= smoothstep(0.086 + aa, 0.076 - aa, abs(d.y) + abs(d.x) * 0.10);
    float ringBand = 0.5 + 0.5 * sin(d.y * 92.0);
    return body * (0.84 + 0.16 * ringBand);
}

float towerRoof(vec2 p) {
    vec2 c = vec2(1.115, 0.740);
    vec2 d = p - c;
    float aa = 0.0022;
    float rel = d.y / 0.066;
    float tri = smoothstep(-0.02, 0.02, rel) * smoothstep(1.02, 0.98, rel);
    tri *= smoothstep(0.082 * (1.0 - rel) + aa, 0.082 * (1.0 - rel) - aa, abs(d.x));
    float finial = smoothstep(0.006, 0.002, abs(d.x)) * smoothstep(0.020, 0.012, d.y) * step(0.060, d.y);
    return clamp(tri + finial, 0.0, 1.0);
}

float towerLegs(vec2 p) {
    float cov = 0.0;
    vec2 top = vec2(0.0, 0.595);
    vec2 base = vec2(0.0, 0.345);
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float side = fi < 2.0 ? -1.0 : 1.0;
        float depth = fi < 1.5 ? 0.050 : 0.030;
        vec2 t = vec2(1.115 + side * depth, 0.595);
        vec2 b = vec2(1.115 + side * (depth + 0.022), 0.345);
        vec2 ab = b - t;
        float h = clamp(dot(p - t, ab) / dot(ab, ab), 0.0, 1.0);
        vec2 q = t + ab * h;
        float dist = length(p - q);
        cov = max(cov, smoothstep(0.008, 0.003, dist));
    }
    // Cross braces.
    vec2 a1 = vec2(1.065, 0.590);
    vec2 b1 = vec2(1.167, 0.360);
    vec2 ab1 = b1 - a1;
    float h1 = clamp(dot(p - a1, ab1) / dot(ab1, ab1), 0.0, 1.0);
    float d1 = length(p - (a1 + ab1 * h1));
    cov = max(cov, smoothstep(0.004, 0.0015, d1) * step(0.36, p.y));
    vec2 a2 = vec2(1.167, 0.590);
    vec2 b2 = vec2(1.065, 0.360);
    vec2 ab2 = b2 - a2;
    float h2 = clamp(dot(p - a2, ab2) / dot(ab2, ab2), 0.0, 1.0);
    float d2 = length(p - (a2 + ab2 * h2));
    cov = max(cov, smoothstep(0.004, 0.0015, d2) * step(0.36, p.y));
    return cov;
}

// ---------------------------------------------------------------------------
// Palms
// ---------------------------------------------------------------------------

float palmMask(vec2 p, vec2 base, float h, float lean, float t) {
    float sway = sin(t * 0.62 + base.x * 2.7) * 0.035;
    float f = clamp((p.y - base.y) / h, 0.0, 1.0);
    float tx = base.x + lean * h * f * f + sway * h * f * f;
    float trunkW = 0.017 * (1.0 - f * 0.68) + 0.004;
    float trunk = smoothstep(trunkW, trunkW * 0.35, abs(p.x - tx));
    trunk *= step(0.0, p.y - base.y) * step(p.y - base.y, h);
    float cov = trunk;
    vec2 top = vec2(base.x + lean * h + sway * h, base.y + h);
    for (int j = 0; j < 7; j++) {
        float fj = float(j);
        float ang = PI + (fj - 3.0) * 0.44 + sin(t * 0.55 + fj * 1.7 + base.x) * 0.07;
        float len = 0.21 * (0.72 + 0.28 * sin(fj * 2.3 + base.x * 5.0));
        vec2 dir = vec2(cos(ang), sin(ang));
        for (int k = 0; k < 5; k++) {
            float fk = (float(k) + 0.5) / 5.0;
            vec2 q = top + dir * (len * fk) + vec2(0.0, -0.105 * fk * fk + 0.022 * sin(fk * 8.0 + fj + t * 0.8));
            float w = 0.020 * (1.0 - fk * 0.80);
            float leaf = smoothstep(w, w * 0.25, abs(p.x - q.x));
            leaf *= smoothstep(0.013, 0.003, abs(p.y - q.y));
            cov = max(cov, leaf);
        }
    }
    return cov;
}

// ---------------------------------------------------------------------------
// Lamp posts and light cones
// ---------------------------------------------------------------------------

float lampPost(vec2 p, float x, float t) {
    float baseY = 0.255;
    float topY = 0.430;
    vec2 d = p - vec2(x, baseY);
    float pole = smoothstep(0.007, 0.0025, abs(d.x)) * step(0.0, d.y) * step(d.y, topY - baseY);
    pole = max(pole, smoothstep(0.011, 0.004, length(vec2(d.x - 0.012, d.y - (topY - baseY) + 0.010))));
    pole = max(pole, smoothstep(0.009, 0.003, abs(d.y - (topY - baseY) + 0.004)) * step(0.0, d.x) * step(d.x, 0.022));
    return pole;
}

float lampGlow(vec2 p, float x, float t) {
    float bx = x + 0.022;
    float by = 0.432;
    vec2 d = p - vec2(bx, by);
    float flicker = 0.88 + 0.12 * sin(t * 5.3 + x * 4.0) * sin(t * 1.7 + x);
    float bulb = smoothstep(0.013, 0.004, length(d)) * 1.6;
    float halo = exp(-length(d) * 28.0) * 0.46;
    // Downward cone to the pavement.
    float cy = clamp((by - p.y) / (by - 0.255), 0.0, 1.0);
    float halfWidth = 0.012 + cy * 0.085;
    float cone = smoothstep(halfWidth, 0.0, abs(p.x - bx)) * step(0.255, p.y) * step(p.y, by);
    cone *= (1.0 - cy * 0.72) * 0.26;
    return (bulb + halo + cone) * flicker;
}

// ---------------------------------------------------------------------------
// Ground, pavement and painted bays
// ---------------------------------------------------------------------------

vec3 groundColor(vec2 p, vec2 uv, float t, float warm, vec3 baseCol) {
    vec3 col = baseCol;
    // Asphalt base.
    vec3 asphalt = vec3(0.050, 0.044, 0.050);
    float roadMask = smoothstep(0.285, 0.270, uv.y);
    col = mix(col, asphalt, roadMask);

    // Subtle aggregate and sheen.
    float agg = noise2(p * vec2(190.0, 260.0));
    float mottle = fbm4(p * vec2(9.0, 22.0));
    col += vec3(0.045, 0.040, 0.038) * (agg - 0.5) * 0.45;
    col += vec3(0.060, 0.040, 0.025) * (mottle - 0.5) * 0.36;

    // Curb line where the lots meet the road.
    float curb = smoothstep(0.008, 0.002, abs(uv.y - 0.283));
    col = mix(col, vec3(0.30, 0.24, 0.19), curb * 0.45);

    // Painted bay dashes across the foreground.
    float dashY = uv.y - 0.140;
    float dash = smoothstep(0.012, 0.004, abs(dashY));
    float dashX = fract(p.x * 2.2 + 0.15);
    dash *= smoothstep(0.08, 0.13, dashX) * smoothstep(0.52, 0.46, dashX);
    float wear = smoothstep(0.30, 0.66, fbm4(p * vec2(42.0, 60.0)));
    col = mix(col, vec3(0.74, 0.62, 0.42), dash * wear * 0.42);

    // Second lane line nearer the camera.
    float dash2 = smoothstep(0.010, 0.003, abs(uv.y - 0.075));
    float dx2 = fract(p.x * 1.35 + 0.55);
    dash2 *= smoothstep(0.10, 0.16, dx2) * smoothstep(0.62, 0.56, dx2);
    col = mix(col, vec3(0.68, 0.56, 0.38), dash2 * wear * 0.30);

    // Warm reflection of the sky and the sun down the center of the lot.
    float refl = exp(-abs(p.x - 0.235) * 2.8) * smoothstep(0.30, 0.0, uv.y) * 0.45;
    col += sunTint(warm) * refl * 0.26 * (0.6 + 0.4 * mottle);

    // Long shadows under the buildings.
    float shade = smoothstep(0.34, 0.27, uv.y) * (1.0 - smoothstep(0.0, 0.26, uv.y));
    col *= 1.0 - shade * 0.36;

    // Soft warm pools from lamps.
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float lx = -0.92 + fi * 0.80;
        vec2 lp = p - vec2(lx + 0.022, 0.262);
        float pool = exp(-length(lp * vec2(1.0, 2.7)) * 9.5);
        col += vec3(1.0, 0.68, 0.34) * pool * 0.16;
    }
    return col;
}

// ---------------------------------------------------------------------------
// Dust in the low sun
// ---------------------------------------------------------------------------

vec3 lotDust(vec2 p, float t, float warm) {
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float scale = 9.0 + fi * 6.0;
        vec2 q = p * vec2(scale, scale * 1.2) + vec2(t * 0.03 * (1.0 + fi), t * -0.05 + fi * 3.0);
        vec2 id = floor(q);
        vec2 f = fract(q) - 0.5;
        float h = hash21(id + fi * 23.0);
        vec2 off = (vec2(hash21(id + 2.0), hash21(id + 7.0)) - 0.5) * 0.6;
        float disc = smoothstep(0.05 + 0.04 * h, 0.0, length(f - off));
        float tw = 0.5 + 0.5 * sin(t * (0.9 + h * 2.0) + h * 25.0);
        float gate = smoothstep(0.55, 0.9, h);
        vec3 tint = mix(vec3(1.0, 0.72, 0.42), vec3(1.0, 0.86, 0.56), clamp(warm * 0.5, 0.0, 1.0));
        acc += tint * disc * tw * gate * 0.9;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Finishing grain and vignette
// ---------------------------------------------------------------------------

float filmGrain(vec2 frag, float t) {
    float s = floor(t * 10.0);
    return (hash21(frag + vec2(s * 5.1, s * 9.3)) - 0.5) * 0.055 + (hash21(frag * 0.6 + 17.0) - 0.5) * 0.03;
}

float vignette(vec2 uv) {
    vec2 q = uv - 0.5;
    float v = smoothstep(0.36, 0.86, length(q * vec2(1.08, 1.02)));
    return 1.0 - v * 0.46;
}

// ---------------------------------------------------------------------------
// Sky searchlights sweeping up from behind the soundstages
// ---------------------------------------------------------------------------

vec3 skySearchlights(vec2 p, float t, float warm) {
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        vec2 base = fi < 0.5 ? vec2(-0.95, 0.355) : vec2(0.78, 0.355);
        float swing = 0.24 * sin(t * 0.21 + fi * 2.1) + 0.06 * sin(t * 0.47 + fi);
        float ang = 1.5708 + (fi < 0.5 ? 0.44 : -0.38) + swing;
        vec2 dir = vec2(cos(ang), sin(ang));
        vec2 d = p - base;
        float along = dot(d, dir);
        float perp = abs(d.x * dir.y - d.y * dir.x);
        float w = 0.012 + 0.095 * max(along, 0.0);
        float beam = smoothstep(w, 0.0, perp) * smoothstep(-0.02, 0.05, along) * exp(-max(along, 0.0) * 2.2);
        float core = smoothstep(w * 0.24, 0.0, perp) * exp(-max(along, 0.0) * 2.8) * 0.55;
        float flicker = 0.78 + 0.22 * sin(t * 0.6 + fi * 3.0);
        vec3 beamTint = mix(vec3(1.0, 0.84, 0.58), vec3(0.86, 0.92, 1.0), fi * 0.40);
        acc += beamTint * (beam * 0.15 + core * 0.17) * flicker * smoothstep(0.345, 0.40, p.y);
    }
    // Dust inside the left beam catches a little extra warmth.
    float haze = exp(-length(p - vec2(-1.05, 0.62)) * 3.2) * 0.05;
    acc += sunTint(warm) * haze;
    return acc;
}

// ---------------------------------------------------------------------------
// Strings of triangular bunting flags hung between the lot landmarks
// ---------------------------------------------------------------------------

float bunting(vec2 p, vec2 a, vec2 b, float sag, float t) {
    vec2 ab = b - a;
    float len2 = max(dot(ab, ab), 0.0001);
    float s = clamp(dot(p - a, ab) / len2, 0.0, 1.0);
    float sway = 0.010 * sin(t * 0.55 + s * 9.0 + a.x);
    vec2 c = a + ab * s - vec2(0.0, sag * 4.0 * s * (1.0 - s) + sway);
    float dy = p.y - c.y;
    float cable = smoothstep(0.0034, 0.0009, abs(dy)) * step(0.0, s) * step(s, 1.0);
    float flags = 0.0;
    float n = 11.0;
    float sf = s * n;
    float id = floor(sf);
    float f = fract(sf);
    float span = abs(ab.x) / n;
    float fx = (f - 0.5) * span;
    float halfW = span * 0.30;
    float down = -dy;
    float fh = 0.042;
    float triW = halfW * (1.0 - down / fh);
    float tri = smoothstep(triW + 0.0025, triW - 0.0025, abs(fx));
    tri *= smoothstep(-0.002, 0.003, down) * smoothstep(fh, fh * 0.92, down);
    tri *= 0.78 + 0.22 * sin(t * 1.25 + id * 2.1 + a.x);
    flags = max(flags, tri);
    float knot = smoothstep(0.0075, 0.002, length(vec2(fx, dy)));
    return clamp(cable * 0.80 + flags + knot * 0.45, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Camera crane silhouette in the foreground
// ---------------------------------------------------------------------------

float craneMask(vec2 p, vec2 base, float h, float boom, float t) {
    vec2 top = base + vec2(0.0, h);
    vec2 d = p - base;

    // Wheeled base.
    float tread = smoothstep(0.032, 0.024, abs(d.x)) * smoothstep(0.0, 0.004, d.y) * smoothstep(0.022, 0.016, d.y);
    float cov = tread;

    // Lattice tower.
    float rail = smoothstep(0.0065, 0.0025, abs(abs(d.x) - 0.017));
    float inTower = smoothstep(-0.004, 0.010, d.y) * smoothstep(h + 0.004, h - 0.012, d.y);
    float rungPhase = fract(d.y / 0.070) - 0.5;
    float rung = smoothstep(0.0042, 0.001, abs(abs(rungPhase) * 0.070 - abs(d.x) * 0.42));
    cov = max(cov, (rail + rung * 0.85) * inTower);

    // Pivoting boom arm.
    float ang = -0.30 + 0.035 * sin(t * 0.22);
    vec2 dir = vec2(cos(ang), sin(ang));
    vec2 pivot = top + vec2(0.02, 0.035);
    vec2 q = p - pivot;
    float along = dot(q, dir);
    float perp = abs(q.x * dir.y - q.y * dir.x);
    float boomMask = smoothstep(0.0115, 0.006, perp);
    boomMask *= smoothstep(-0.075, -0.045, along) * smoothstep(boom, boom - 0.03, along);
    boomMask *= 0.72 + 0.28 * step(0.5, fract(along * 32.0));
    cov = max(cov, boomMask);

    // Counterweight block behind the pivot.
    vec2 cwPos = pivot + dir * (-0.062);
    vec2 cd = p - cwPos;
    float cwBox = smoothstep(0.042, 0.035, abs(cd.x)) * smoothstep(0.026, 0.019, abs(cd.y));
    float cwBar = smoothstep(0.014, 0.008, length(cd) - 0.004) * 0.0;
    cov = max(cov, cwBox);

    // Camera head and lens at the tip of the boom.
    vec2 head = pivot + dir * (boom * 0.92);
    vec2 hd = p - head;
    float headBox = smoothstep(0.050, 0.044, abs(hd.x)) * smoothstep(0.029, 0.023, abs(hd.y));
    float reel = smoothstep(0.021, 0.014, length(vec2(hd.x - 0.012, hd.y - 0.034)));
    float lens = smoothstep(0.020, 0.013, length(vec2(hd.x + 0.060, hd.y - 0.002)));
    cov = max(cov, max(max(headBox, reel), lens));

    // Hanging hook on a swinging cable.
    vec2 hookTop = head + vec2(0.042, -0.022);
    float swing = 0.024 * sin(t * 0.48 + 1.0);
    vec2 hookPos = hookTop + vec2(swing, -0.155);
    vec2 hab = hookPos - hookTop;
    float hh = clamp(dot(p - hookTop, hab) / max(dot(hab, hab), 0.0001), 0.0, 1.0);
    float cable = smoothstep(0.0034, 0.001, length(p - (hookTop + hab * hh)));
    float hook = smoothstep(0.020, 0.009, length(p - hookPos));
    cov = max(cov, max(cable, hook * 0.9));
    return clamp(cov, 0.0, 1.0);
}

// ---------------------------------------------------------------------------
// A studio-era saloon car parked in the foreground
// ---------------------------------------------------------------------------

float carMask(vec2 p, vec2 base, float s, float t) {
    float bob = 0.0022 * sin(t * 7.0);
    vec2 q = (p - base - vec2(0.0, bob)) / s;
    float aa = 0.004;
    // Lower body with a rounded bonnet and boot.
    float body = smoothstep(0.286, 0.274, abs(q.x));
    body *= smoothstep(0.032, 0.043, q.y) * smoothstep(0.120, 0.109, q.y);
    float nose = smoothstep(0.120, 0.095, abs(q.x)) * smoothstep(0.018, 0.030, q.y);
    body = max(body, nose);
    // Cabin: tapering trapezoid.
    float rel = (q.y - 0.105) / 0.074;
    float roofHalf = 0.150 * (1.0 - clamp(rel, 0.0, 1.0) * 0.52);
    float cabin = smoothstep(-0.03, 0.05, rel) * smoothstep(1.04, 0.96, rel);
    cabin *= smoothstep(roofHalf + aa, roofHalf - aa, abs(q.x + 0.012));
    // Wheels tucked under the arches.
    float wheels = 0.0;
    for (int i = 0; i < 2; i++) {
        float cx = i == 0 ? -0.165 : 0.170;
        float wd = length(q - vec2(cx, 0.030));
        wheels = max(wheels, smoothstep(0.048, 0.039, wd));
    }
    return clamp(max(max(body, cabin), wheels), 0.0, 1.0);
}

vec3 carLights(vec2 p, vec2 base, float s, float t) {
    vec2 q = (p - base) / s;
    vec3 acc = vec3(0.0);
    // Windscreen glass with a faint sky reflection.
    vec2 g = q - vec2(0.008, 0.143);
    float glass = smoothstep(0.088, 0.078, abs(g.x)) * smoothstep(0.030, 0.024, abs(g.y));
    float glassSheen = 0.6 + 0.4 * smoothstep(-0.06, 0.06, g.x + g.y * 0.5);
    acc += vec3(0.48, 0.60, 0.72) * glass * glassSheen * 0.65;
    // Chrome strip along the waistline and bumpers.
    float trim = smoothstep(0.004, 0.0, abs(q.y - 0.108)) * smoothstep(0.262, 0.238, abs(q.x));
    acc += vec3(0.95, 0.78, 0.52) * trim * 0.55;
    float bumperF = smoothstep(0.008, 0.002, abs(q.y - 0.050)) * smoothstep(0.295, 0.270, abs(q.x)) * step(0.20, q.x);
    acc += vec3(0.85, 0.72, 0.50) * bumperF * 0.50;
    // Headlight at the nose.
    vec2 hl = q - vec2(0.262, 0.080);
    float bulb = smoothstep(0.028, 0.010, length(hl * vec2(0.72, 1.0)));
    acc += vec3(1.0, 0.86, 0.58) * bulb * 1.15;
    acc += vec3(1.0, 0.72, 0.36) * exp(-length(hl) * 12.0) * 0.30;
    // Rear lamp.
    vec2 rl = q - vec2(-0.280, 0.082);
    acc += vec3(1.0, 0.26, 0.16) * smoothstep(0.020, 0.008, length(rl)) * 0.85;
    // Tyre wall highlight.
    for (int i = 0; i < 2; i++) {
        float cx = i == 0 ? -0.165 : 0.170;
        float wd = abs(length(q - vec2(cx, 0.030)) - 0.040);
        acc += vec3(0.35, 0.25, 0.18) * smoothstep(0.004, 0.0, wd) * 0.30;
    }
    return acc;
}

// ---------------------------------------------------------------------------
// Rain puddles on the asphalt reflecting sky and lamp light
// ---------------------------------------------------------------------------

float puddleMask(vec2 p, float t) {
    float cov = 0.0;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 c = vec2(-0.62 + fi * 0.60, -0.345 - fi * 0.032 + 0.012 * sin(fi * 2.3));
        vec2 d = p - c;
        d.x *= 0.52 + fi * 0.07;
        float wob = (fbm4(p * vec2(26.0, 34.0) + fi * 5.0) - 0.5) * 0.030;
        float r = length(d) + wob;
        float size = 0.070 + fi * 0.014;
        float body = smoothstep(size, size * 0.45, r);
        float ripples = 0.5 + 0.5 * sin(r * 240.0 - t * 2.8 + fi * 2.1);
        cov = max(cov, body * (0.62 + 0.38 * ripples));
    }
    return cov;
}

// ---------------------------------------------------------------------------
// Foreground reeds and grass at the bottom corners
// ---------------------------------------------------------------------------

float foregroundReeds(vec2 p, float t) {
    float cov = 0.0;
    for (int i = 0; i < 10; i++) {
        float fi = float(i);
        float side = fi < 5.0 ? 0.0 : 1.0;
        float k = fi < 5.0 ? fi : fi - 5.0;
        vec2 base = side < 0.5 ? vec2(-1.30 + k * 0.052, -0.505) : vec2(1.00 + k * 0.055, -0.505);
        float h = 0.17 + 0.17 * hash11(fi * 3.7 + 1.0);
        float f = clamp((p.y - base.y) / h, 0.0, 1.0);
        float sway = sin(t * 0.85 + fi * 1.3 + p.y * 5.0) * 0.036 * f * f;
        float x = base.x + sway + (hash11(fi * 7.1) - 0.5) * 0.07 * f;
        float w = 0.0065 * (1.0 - f * 0.85) + 0.0012;
        float blade = smoothstep(w, 0.0, abs(p.x - x)) * step(base.y, p.y) * step(p.y, base.y + h);
        cov = max(cov, blade);
    }
    return cov;
}

// ---------------------------------------------------------------------------
// Lens flare ghosts mirrored through the centre of the frame
// ---------------------------------------------------------------------------

float lensFlareGhosts(vec2 p, vec2 sunPos, float warm) {
    vec2 axis = vec2(0.0, 0.0) - sunPos;
    float axisLen = length(axis);
    float cov = 0.0;
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float along = 0.42 + fi * 0.30;
        vec2 c = sunPos + (axis / axisLen) * axisLen * along;
        float r = 0.035 + fi * 0.016;
        float d = length(p - c);
        float disc = smoothstep(r * 1.15, r * 0.25, d) * 0.55;
        float ring = smoothstep(r * 1.05, r, d) * smoothstep(r * 0.82, r * 0.94, d) * 0.75;
        float pulse = 0.55 + 0.45 * sin(0.0 + fi * 1.7 + warm * 2.0);
        // Keep ghosts faint and away from the sun so they read as lens artefacts.
        float fade = smoothstep(0.9, 0.3, d) * smoothstep(0.35, 0.9, along);
        cov += (disc + ring) * pulse * fade * (0.9 - fi * 0.12);
    }
    return clamp(cov, 0.0, 1.0);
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

    // Sky
    vec3 col = skyColor(p, uv, t, warm);
    col = cloudLayer(p, uv, t, warm, col);

    // Sweeping searchlights behind the stages.
    col += skySearchlights(p, t, warm);

    // Sun glare streak just above the horizon.
    vec2 sunPos = vec2(0.235, 0.535);
    float glare = exp(-abs(p.y - sunPos.y) * 34.0) * exp(-abs(p.x - sunPos.x) * 1.6);
    col += sunTint(warm) * glare * 0.26;

    // Birds.
    col = mix(col, vec3(0.10, 0.06, 0.07), birdFlock(p, t) * 0.72);

    // Distant ridge.
    float hazeTone = 1.0 - smoothstep(0.32, 0.52, uv.y);
    vec3 ridgeCol = mix(skyMid(warm), vec3(0.14, 0.09, 0.13), 0.55 + 0.25 * hazeTone);
    float ridge = smoothstep(0.0025, -0.0025, p.y - farRidgeHeight(p.x));
    col = mix(col, ridgeCol, ridge * 0.86);

    // Nearer hills and tree line.
    float hh = hillHeight(p.x);
    float hill = smoothstep(0.003, -0.003, p.y - hh);
    vec3 hillCol = vec3(0.070, 0.050, 0.070);
    col = mix(col, hillCol, hill);
    float tree = fbm4(vec2(p.x * 16.0, 0.0)) * 0.016 + 0.004;
    float treeline = smoothstep(0.003, -0.003, p.y - (hh + tree * smoothstep(0.0, 0.4, p.x + 0.8)));
    col = mix(col, vec3(0.040, 0.030, 0.038), treeline * 0.88);

    // Bunting strung from the palms across the lot.
    float buntA = bunting(p, vec2(-1.60, 0.790), vec2(-0.06, 0.715), 0.070, t);
    float buntB = bunting(p, vec2(0.72, 0.735), vec2(1.44, 0.745), 0.048, t * 0.9 + 2.0);
    vec3 flagA = mix(vec3(0.78, 0.24, 0.10), vec3(0.98, 0.82, 0.50), 0.5 + 0.5 * sin(p.x * 46.0));
    col = mix(col, flagA, buntA * 0.78);
    col = mix(col, mix(vec3(0.86, 0.72, 0.44), vec3(0.32, 0.42, 0.46), 0.4 + 0.4 * sin(p.x * 52.0 + 1.0)), buntB * 0.72);

    // Lens flare ghosts opposite the sun.
    col += mix(sunTint(warm), vec3(0.98, 0.56, 0.34), 0.55) * lensFlareGhosts(p, sunPos, warm) * 0.30;

    // Ground.
    col = groundColor(p, uv, t, warm, col);

    // Stage lamp posts (behind buildings for depth, then glow in front).
    vec3 sil = silhouetteTone();
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float lx = -0.92 + fi * 0.80;
        float post = lampPost(p, lx, t);
        col = mix(col, sil, post * 0.92);
    }

    // Buildings: back row first, then front stages.
    vec2 bBase;
    vec2 bHalf;
    float mask;

    // Far-left low annex.
    bBase = vec2(-1.52, 0.330);
    bHalf = vec2(0.20, 0.105);
    mask = buildingMask(p, bBase, bHalf, 0.060);
    col = mix(col, vec3(0.095, 0.070, 0.085), mask);
    col += vec3(1.0, 0.74, 0.42) * windowLights(p, bBase, bHalf, 5.0, 2.0, 3.0, t) * mask * 0.72;

    // Main stage A (left).
    bBase = vec2(-1.02, 0.335);
    bHalf = vec2(0.33, 0.155);
    mask = buildingMask(p, bBase, bHalf, 0.105);
    vec3 stageA = mix(vec3(0.105, 0.080, 0.095), vec3(0.155, 0.110, 0.100), smoothstep(0.33, 0.64, p.y));
    col = mix(col, stageA, mask);
    float aWin = windowLights(p, bBase, bHalf, 7.0, 2.0, 11.0, t);
    col += vec3(1.0, 0.72, 0.40) * aWin * mask * 0.85;
    col += sunTint(warm) * stageDetail(p, bBase, bHalf, vec3(-1.02, 0.335, 0.0), 0.058, 0.150, sunTint(warm)) * mask * 0.72;
    // Roof edge highlight toward the sun.
    float roofA = smoothstep(0.003, 0.0, abs(p.y - (bBase.y + bHalf.y * 2.0 - abs(p.x - bBase.x) * (0.105 / 0.33)))) * mask;
    col += sunTint(warm) * roofA * 0.28;

    // Stage B (center, tall).
    bBase = vec2(-0.30, 0.335);
    bHalf = vec2(0.275, 0.195);
    mask = buildingMask(p, bBase, bHalf, 0.090);
    vec3 stageB = mix(vec3(0.095, 0.070, 0.090), vec3(0.140, 0.100, 0.095), smoothstep(0.35, 0.72, p.y));
    col = mix(col, stageB, mask);
    float bWin = windowLights(p, bBase, bHalf, 6.0, 3.0, 23.0, t);
    col += vec3(0.98, 0.70, 0.38) * bWin * mask * 0.78;
    col += sunTint(warm) * stageDetail(p, bBase, bHalf, vec3(-0.30, 0.335, 0.0), 0.052, 0.185, sunTint(warm)) * mask * 0.78;
    float roofB = smoothstep(0.0028, 0.0, abs(p.y - (bBase.y + bHalf.y * 2.0 - abs(p.x - bBase.x) * (0.090 / 0.275)))) * mask;
    col += sunTint(warm) * roofB * 0.26;

    // Stage C (right of center, lower).
    bBase = vec2(0.34, 0.335);
    bHalf = vec2(0.245, 0.145);
    mask = buildingMask(p, bBase, bHalf, 0.080);
    vec3 stageC = mix(vec3(0.085, 0.062, 0.080), vec3(0.125, 0.088, 0.090), smoothstep(0.33, 0.62, p.y));
    col = mix(col, stageC, mask);
    float cWin = windowLights(p, bBase, bHalf, 5.0, 2.0, 37.0, t);
    col += vec3(0.95, 0.66, 0.36) * cWin * mask * 0.82;
    col += sunTint(warm) * stageDetail(p, bBase, bHalf, vec3(0.34, 0.335, 0.0), 0.044, 0.140, sunTint(warm)) * mask * 0.74;
    float roofC = smoothstep(0.0026, 0.0, abs(p.y - (bBase.y + bHalf.y * 2.0 - abs(p.x - bBase.x) * (0.080 / 0.245)))) * mask;
    col += sunTint(warm) * roofC * 0.24;

    // Water tower behind the right edge.
    float tLegs = towerLegs(p);
    col = mix(col, vec3(0.035, 0.026, 0.032), tLegs * 0.92);
    float tTank = towerTank(p, t);
    vec3 tankCol = mix(vec3(0.115, 0.085, 0.085), vec3(0.18, 0.125, 0.10), smoothstep(0.60, 0.74, p.y));
    col = mix(col, tankCol, tTank * 0.95);
    // Rim light from the sun on the tank's left face.
    float tankRim = tTank * smoothstep(0.02, 0.0, abs(p.x - 1.055)) * 0.30;
    col += sunTint(warm) * tankRim;
    // Painted lettering band on the tank.
    float bandY = smoothstep(0.010, 0.003, abs(p.y - 0.688));
    float bandX = smoothstep(0.058, 0.050, abs(p.x - 1.115));
    col = mix(col, vec3(0.72, 0.60, 0.42), bandY * bandX * tTank * 0.30);
    float tRoof = towerRoof(p);
    col = mix(col, vec3(0.055, 0.040, 0.045), tRoof * 0.95);
    col += sunTint(warm) * tRoof * smoothstep(0.03, 0.0, abs(p.x - 1.07)) * 0.22;

    // Right-side palm behind the low wall.
    float palmR = palmMask(p, vec2(1.44, 0.335), 0.46, 0.10, t);
    col = mix(col, vec3(0.030, 0.024, 0.030), palmR * 0.94);

    // Low garden wall on the right.
    vec2 wallBase = vec2(1.22, 0.322);
    vec2 wallHalf = vec2(0.35, 0.055);
    float wallMask = buildingMask(p, wallBase, wallHalf, 0.018);
    col = mix(col, vec3(0.090, 0.068, 0.070), wallMask);
    float plaster = fbm4(vec2(p.x * 28.0, p.y * 34.0));
    col += vec3(0.28, 0.20, 0.12) * (plaster - 0.5) * wallMask * 0.28;

    // Left foreground palm.
    float palmL = palmMask(p, vec2(-1.62, 0.300), 0.52, 0.12, t);
    col = mix(col, vec3(0.028, 0.022, 0.028), palmL * 0.96);

    // Lamp bulbs, halos and cones in front of the buildings.
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float lx = -0.92 + fi * 0.80;
        float glow = lampGlow(p, lx, t);
        vec3 lc = mix(vec3(1.0, 0.84, 0.62), vec3(1.0, 0.72, 0.38), clamp(warm * 0.5, 0.0, 1.0));
        col += lc * glow * 0.65;
        vec2 ld = p - vec2(lx + 0.022, 0.432);
        col += vec3(1.0, 0.94, 0.80) * smoothstep(0.010, 0.003, length(ld)) * 0.65;
    }

    // Reflections of warm windows on the asphalt.
    float wet = smoothstep(0.30, 0.26, uv.y) * smoothstep(0.06, 0.20, uv.y);
    float streak = fbm4(vec2(p.x * 2.6, p.y * 28.0 + t * 0.02)) - 0.5;
    col += vec3(1.0, 0.62, 0.30) * wet * smoothstep(0.10, 0.55, streak + 0.5 * exp(-abs(p.x + 0.55) * 3.0)) * 0.16;

    // Headlights of a car parked far right? A single warm oval of light.
    vec2 hd = p - vec2(0.92, 0.225);
    float headlight = exp(-length(hd * vec2(1.0, 1.8)) * 22.0);
    col += vec3(1.0, 0.86, 0.62) * headlight * 0.30;

    // Puddles catch the sky and the lamps.
    float puddle = puddleMask(p, t);
    if (puddle > 0.001) {
        vec3 skyRef = mix(skyMid(warm), skyLow(warm), 0.55) + sunTint(warm) * 0.18;
        col = mix(col, skyRef, puddle * 0.46);
        col += vec3(1.0, 0.80, 0.55) * puddle * 0.10 * (0.5 + 0.5 * sin(p.y * 210.0 + t * 2.2));
    }

    // Parked saloon car in the foreground with headlight bloom.
    vec2 carBase = vec2(-0.56, 0.222);
    float carS = 0.82;
    col += carLights(p, carBase, carS, t) * 0.85;
    float car = carMask(p, carBase, carS, t);
    col = mix(col, vec3(0.036, 0.028, 0.034), car * 0.94);
    // A narrow warm rim light along the roof and bonnet from the stage lamps.
    float rim = car * smoothstep(0.010, 0.0, abs((p.y - carBase.y) / carS - 0.178)) * 0.22;
    col += sunTint(warm) * rim;

    // Camera crane silhouette on the right side of the lot.
    float crane = craneMask(p, vec2(0.98, 0.235), 0.34, 0.33, t);
    col = mix(col, vec3(0.030, 0.024, 0.030), crane * 0.95);
    col += sunTint(warm) * crane * 0.035;

    // Reeds framing the bottom corners.
    float reeds = foregroundReeds(p, t);
    col = mix(col, vec3(0.024, 0.020, 0.026), reeds * 0.92);

    // Dust motes.
    col += lotDust(p, t, warm) * (0.55 + 0.12 * warm);

    // Soft top-to-bottom cinematic grade.
    float topShade = smoothstep(0.82, 1.0, uv.y);
    col = mix(col, skyTop(warm) * 0.9, topShade * 0.30);

    // Vignette, grain, tone.
    col *= vignette(uv);
    col += vec3(filmGrain(frag, t));
    col = max(col, vec3(0.0));
    col = col / (1.0 + col * 0.22);
    col = pow(col, vec3(0.94));
    col = mix(col, col * vec3(1.06, 1.00, 0.92), clamp(warm * 0.5, 0.0, 0.6));

    fragColor = vec4(col, 1.0);
}
