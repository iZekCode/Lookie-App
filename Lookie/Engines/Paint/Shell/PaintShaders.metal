#include <metal_stdlib>
using namespace metal;

// Wet paint simulated on the GPU.

struct PaintStamp {
    float4 segment;
    float4 color;
    float4 brush;
    float4 motion;
    float4 shape;
    float4 extra;
};

struct PaintParams {
    float4 frame;
    float4 size;
    float4 tune;
    float4 shade;
    float4 canvas;
    float4 light;
    float4 shadow;
};

// Paint thinner than this cannot be seen; a wipe takes it off completely and the map does not count it.
constant float leastSeen = 0.012;

static float hash21(int2 p) {
    uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
    h = (h ^ (h >> 13)) * 1274126177u;
    h ^= h >> 16;
    return float(h & 0xFFFFu) / 65535.0 * 2.0 - 1.0;
}

/// Smooth value noise in -1…1.
static float noise(float2 p) {
    int2 i = int2(floor(p));
    float2 f = p - floor(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i), b = hash21(i + int2(1, 0)), c = hash21(i + int2(0, 1)), d = hash21(i + int2(1, 1));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

/// The linen weave under the paint (0…1): warp and weft threads passing over and under each other.
static float weave(float2 p, float pitch) {
    float2 q = p / pitch;
    float2 cell = floor(q), f = q - cell;
    float warp = sin(M_PI_F * f.x), weft = sin(M_PI_F * f.y);
    bool warpOnTop = fmod(cell.x + cell.y, 2.0) < 0.5;
    float top = warpOnTop ? warp * (0.75 + 0.25 * weft) : weft * (0.75 + 0.25 * warp);
    return max(top, (warpOnTop ? weft : warp) * 0.55);
}

/// One simulation step: moves, levels and dries the wet paint, then lays this frame's brush dabs and scrubs.
kernel void paintStep(texture2d<float, access::sample> paintIn [[texture(0)]],
                      texture2d<float, access::sample> flowIn [[texture(1)]],
                      texture2d<float, access::write> paintOut [[texture(2)]],
                      texture2d<float, access::write> flowOut [[texture(3)]],
                      constant PaintParams &P [[buffer(0)]],
                      constant PaintStamp *stamps [[buffer(1)]],
                      uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= uint(P.size.x) || gid.y >= uint(P.size.y)) return;
    const bool fresh = P.size.w > 0.5;
    constexpr sampler lin(coord::pixel, filter::linear, address::clamp_to_edge);
    const float dt = P.frame.w;
    const float2 pos = float2(gid) + 0.5;

    float4 f0 = flowIn.sample(lin, pos);
    float2 shift = f0.xy * saturate(f0.z) * dt;
    float2 from = length(shift) > 0.05 ? pos - shift : pos;
    float4 p = paintIn.sample(lin, from);
    float4 f = flowIn.sample(lin, from);
    float wet = f.z;
    float relief = f.w;

    float thickness = p.a;
    float3 color = p.rgb;
    float4 nb[4];
    float runny = 0;
    for (int k = 0; k < 4; k++) {
        float2 o = k == 0 ? float2(1, 0) : k == 1 ? float2(-1, 0) : k == 2 ? float2(0, 1) : float2(0, -1);
        nb[k] = paintIn.sample(lin, from + o);
        float nw = flowIn.sample(lin, from + o).z;
        if (nb[k].a > 0.02) runny = max(runny, nw);
    }
    float soak = noise(pos * 0.035) * 0.65 + noise(pos * 0.12) * 0.35;
    bool blooming = runny > 1.2 && soak > -0.3;
    float level = clamp(P.tune.y * max(wet, blooming ? runny : 0.0) * dt, 0.0, 0.25);
    if (level > 1e-4 && (p.a > 0.02 || blooming)) {
        float sumA = p.a;
        float3 sumC = p.rgb * p.a;
        for (int k = 0; k < 4; k++) {
            bool painted = nb[k].a > 0.02 || blooming;
            sumA += painted ? nb[k].a : p.a;
            sumC += painted ? nb[k].rgb * nb[k].a : p.rgb * p.a;
        }
        thickness = mix(p.a, sumA * 0.2, level);
        float3 premul = mix(p.rgb * p.a, sumC * 0.2, level);
        color = p.a > 0.02 ? p.rgb : (thickness > 1e-4 ? premul / thickness : p.rgb);
        if (blooming) wet = max(wet, runny * mix(0.86, 0.95, saturate(soak + 0.5)));
    }

    float2 velocity = f.xy * exp(-P.tune.z * dt);
    velocity.y += P.tune.w * max(thickness - P.shadow.w, 0.0) * wet * dt;
    if (length(velocity) < 2.0) velocity = float2(0);
    wet *= exp(-P.tune.x * dt * (wet > 1.2 ? 0.45 : 1.0));
    if (wet < 0.02) { wet = 0; velocity = float2(0); }

    if (fresh) {
        color = float3(1);
        thickness = 0.0;
        wet = 0.0;
        relief = 0.0;
        velocity = float2(0);
    }

    const float2 world = float2(P.frame.x + pos.x * P.frame.z, P.frame.y - pos.y * P.frame.z);
    const int count = int(P.size.z);
    for (int s = 0; s < count; s++) {
        PaintStamp st = stamps[s];
        float2 a = st.segment.xy, b = st.segment.zw;
        float radius = st.brush.x;
        float2 seg = b - a;
        float len2 = dot(seg, seg);
        float t = len2 > 1e-10 ? clamp(dot(world - a, seg) / len2, 0.0, 1.0) : 0.0;
        float2 offset = world - (a + seg * t);
        float dist = length(offset);
        if (dist > radius * 1.5) continue;
        float aspect = max(st.shape.y, 1.0);
        if (aspect > 1.0) {
            float2 nib = float2(cos(st.shape.x), sin(st.shape.x));
            float2 across = float2(-nib.y, nib.x);
            float2 pn = float2(dot(world - a, nib), dot(world - a, across) * aspect);
            float2 sn = float2(dot(seg, nib), dot(seg, across) * aspect);
            float tn = dot(sn, sn) > 1e-10 ? clamp(dot(pn, sn) / dot(sn, sn), 0.0, 1.0) : 0.0;
            dist = length(pn - sn * tn);
            if (dist > radius * 1.5) continue;
        }

        if (st.color.w > 2.5) {
            // The frog's wipe: how much goes depends on how much of the way across the body passed over this texel, and a little on the time it stayed, so neither the speed nor the frame rate matters.
            float len = sqrt(len2);
            float2 dir = len > 1e-5 ? seg / len : float2(1, 0);
            float s = dot(world - a, dir);
            float side = length(world - a - dir * s);
            if (len <= 1e-5) { side = dist; s = 0.0; }
            float edge = 1.0 - smoothstep(radius * 0.92, radius, side);
            float chord = sqrt(max(radius * radius - side * side, 1e-8));
            float overlap = max(min(len, s + chord) - max(0.0, s - chord), 0.0);
            float stay = len > 1e-5 ? overlap / len : (dist < radius ? 1.0 : 0.0);
            float gone = st.motion.x * overlap / (2.0 * chord) + st.motion.y * stay;
            float keep = exp(-gone * edge);
            thickness *= keep;
            relief *= keep;
            if (keep < 0.9999 && thickness < leastSeen) { thickness = 0.0; relief = 0.0; }
            continue;
        }
        if (st.color.w > 1.5) {
            if (thickness > 0.002) color = mix(color, st.color.rgb, 1.0 - smoothstep(radius * 0.9, radius, dist));
            continue;
        }
        if (st.color.w > 0.5) {
            float k = 1.0 - smoothstep(radius * 0.55, radius, dist);
            thickness *= 1.0 - k * st.motion.z;
            relief *= 1.0 - k * st.motion.z;
            if (thickness < 0.008) { thickness = 0.0; relief = 0.0; }
            wet = max(wet, 0.6 * k);
            continue;
        }

        float seed = st.brush.w;
        float2 seedOffset = float2(seed * 3.1, seed * 7.3);
        float ragged = noise(world * 9.0 + seedOffset) * 0.7 + noise(world * 23.0 + seedOffset) * 0.3;
        float swell = noise(world * 2.2 + seedOffset * 0.37) * 0.7 + noise(world * 4.7 + seedOffset) * 0.3;
        float x = dist / (radius * (1.0 + 0.22 * ragged + 0.18 * swell));
        if (x >= 1.15) continue;

        const float bristles = st.shape.z, watery = st.shape.w, knife = st.extra.x;
        const float impasto = st.extra.y, runs = st.extra.z, blender = st.extra.w;
        float edge = mix(mix(0.7, 0.88, knife), 0.35, watery);
        float profile = 1.0 - smoothstep(edge, 1.0, x);

        float len = sqrt(len2);
        float2 dir = len > 1e-5 ? seg / len : float2(1, 0);
        float rim = (x - 0.9) / 0.1;
        float pastEnd = len > 1e-4 ? max(-dot(world - a, dir), dot(world - b, dir)) : -1.0;
        float sides = 1.0 - smoothstep(0.0, radius * 0.5, pastEnd);
        float rimLift = (0.45 + 0.7 * knife) * (1.0 + impasto) * (1.0 - watery) * exp(-rim * rim) * sides;
        float u = dot(world, float2(-dir.y, dir.x));
        float along = dot(world, dir);
        float uw = u + 0.012 * noise(float2(along * 3.0, seed));
        float press = 0.75 + 0.45 * noise(float2(along * 5.0 + seed, uw * 20.0));
        float groove = (0.45 * sin(uw * 140.0 + seed) + 0.25 * sin(uw * 61.0 + seed * 1.7)
                     + 0.5 * noise(float2(uw * 260.0, along * 4.0 + seed))) * press;
        groove = mix(groove, 0.4 * noise(float2(u * 90.0, seed)), knife);
        float bristle = mix(1.0, 0.68 + 0.36 * groove, bristles);
        float dry = st.brush.z;
        float streak = max(0.0, bristle - dry * 0.5) / (1.0 - dry * 0.5);
        float deposit = st.brush.y * (profile + rimLift) * streak;
        if (dry > 0.01) {
            float threads = weave(pos, P.canvas.x);
            float speck = noise(world * 70.0 + seedOffset) * 0.5 + 0.5;
            float catches = 0.6 * threads + 0.3 * speck + 0.2 * groove;
            float need = 0.3 * dry + 0.3 * dry * smoothstep(0.45, 1.0, x);
            deposit *= mix(1.0, smoothstep(need, need + 0.12, catches), dry);
        }

        float push = saturate(1.1 - x);
        velocity = mix(velocity, st.motion.xy, push * st.motion.w);
        velocity.y += runs * 160.0 * push;
        wet = max(wet, push);
        float comb = saturate(push * 2.0) * saturate(len * 400.0 + 0.15) * (1.0 - watery) * (1.0 - blender);
        relief = mix(relief, groove * 0.6 * max(bristles, knife) + rimLift, comb);

        if (blender > 0.5) {
            float k = push;
            float sumA = 0.0, painted = 0.0;
            float3 sumC = float3(0);
            for (int n = 0; n < 4; n++) {
                float2 o = n == 0 ? float2(4, 0) : n == 1 ? float2(-4, 0) : n == 2 ? float2(0, 4) : float2(0, -4);
                float4 q = paintIn.sample(lin, from + o);
                if (q.a > 0.02) { sumA += q.a; sumC += q.rgb * q.a; painted += 1.0; }
            }
            if (painted > 0.0 && thickness > 0.02) {
                color = mix(color, sumC / sumA, 0.5 * k);
                thickness = mix(thickness, sumA / painted, 0.25 * k);
            }
            relief *= 1.0 - 0.4 * k;
            continue;
        }
        if (deposit <= 1e-6) continue;
        float cap = mix(0.55 + 0.1 * ragged, 0.12 + 0.03 * ragged, watery);
        cap = mix(cap, 0.95 + 0.05 * ragged, impasto);
        cap *= mix(0.8 + 0.3 * swell + 0.12 * ragged, 1.0, watery);
        cap = mix(cap, 0.07 + 0.03 * ragged, st.brush.z);
        float add = deposit * max(0.0, cap - thickness);
        float blend = saturate(deposit * 40.0);
        float pooled = 1.0 - 0.22 * watery * smoothstep(0.55, 0.95, x);
        float streaks = 1.0 + 0.07 * groove * bristles * (1.0 - knife) + 0.04 * ragged;
        float3 pigment = st.color.rgb * streaks * pooled;
        pigment = mix(pigment, mix(float3(1), pigment, 0.6), watery);
        color = mix(color, pigment, blend);
        thickness += add;
        wet = max(wet, 1.0 + 2.0 * watery);
    }

    paintOut.write(float4(color, thickness), gid);
    flowOut.write(float4(velocity, wet, relief), gid);
}

constant float kPaintLift = 0.9;
constant float kCanvasShadow = 0.55;
constant float3 kShadowColor = float3(0.16, 0.13, 0.12);
constant float kOilSaturation = 1.8;
constant float kOilDepth = 1.8;
constant float kThinFilm = 0.75;
constant float kDrySheen = 0.42;
constant float kWetSheen = 0.32;

/// Surface height at a texel: a low paint body plus the bristle relief and a faint grain.
static float surfaceHeight(texture2d<float, access::read> paint, texture2d<float, access::read> flow,
                           int2 c, int2 size, float4 shade, float4 canvas) {
    c = clamp(c, int2(0), size - 1);
    float a = paint.read(uint2(c)).a;
    float covered = saturate(a * 20.0);
    float relief = flow.read(uint2(c)).w;
    float thin = covered * (1.0 - smoothstep(0.05, 0.4, a));
    float grain = canvas.z * (hash21(c) * 0.5 + 0.5) * covered * (1.0 - 0.3 * saturate(a / 0.55));
    return a * shade.w + relief * shade.z * covered + 0.006 * noise(float2(c) * 0.9) * covered
         + weave(float2(c), canvas.x) * canvas.y * thin + grain;
}

/// How tall the paint stands at a texel, without the fine canvas detail: what casts a shadow.
static float bodyHeight(texture2d<float, access::read> paint, texture2d<float, access::read> flow,
                        int2 c, int2 size, float4 shade) {
    c = clamp(c, int2(0), size - 1);
    float a = paint.read(uint2(c)).a;
    return a * shade.w + flow.read(uint2(c)).w * shade.z * saturate(a * 20.0);
}

/// How much of the key light a texel loses to thicker paint in the way (0 = lit, 1 = in shadow).
static float castShadow(texture2d<float, access::read> paint, texture2d<float, access::read> flow,
                        int2 c, int2 size, float start, constant PaintParams &P) {
    const float gain = P.shade.x * P.light.w;
    const float2 toward = P.light.xy;
    const float rise = P.light.z;
    const float pace = P.shadow.y;
    const float soft = P.shadow.z;
    const float from = start * gain;
    float dark = 0.0;
    for (int i = 1; i <= 10; i++) {
        float d = float(i) * pace;
        int2 q = c + int2(round(toward * d));
        float above = bodyHeight(paint, flow, q, size, P.shade) * gain - (from + d * rise);
        dark = max(dark, saturate(above / soft) * (1.0 - 0.06 * float(i)));
    }
    return dark;
}

/// Turns the simulation into what the material samples: color, coverage, normals, shadow and roughness.
kernel void paintShade(texture2d<float, access::read> paint [[texture(0)]],
                       texture2d<float, access::read> flow [[texture(1)]],
                       texture2d<float, access::write> albedo [[texture(2)]],
                       texture2d<float, access::write> normalMap [[texture(3)]],
                       texture2d<float, access::write> roughness [[texture(4)]],
                       texture2d<float, access::write> glow [[texture(5)]],
                       constant PaintParams &P [[buffer(0)]],
                       uint2 gid [[thread_position_in_grid]]) {
    const int2 size = int2(P.size.xy);
    if (int(gid.x) >= size.x || int(gid.y) >= size.y) return;
    float4 p = paint.read(gid);
    #define h(o) surfaceHeight(paint, flow, int2(gid) + (o), size, P.shade, P.canvas)
    float hc = h(int2(0));
    float hl = h(int2(-1, 0)), hr = h(int2(1, 0)), hu = h(int2(0, -1)), hd = h(int2(0, 1));
    float htl = h(int2(-1, -1)), htr = h(int2(1, -1)), hbl = h(int2(-1, 1)), hbr = h(int2(1, 1));
    float strength = P.shade.x;
    float gx = ((htl - htr) + 2.0 * (hl - hr) + (hbl - hbr)) * 0.25;
    float gy = ((hbl - htl) + 2.0 * (hd - hu) + (hbr - htr)) * 0.25;
    float3 n = normalize(float3(gx * strength, gy * strength, 1.0));

    float around = (h(int2(-3, 0)) + h(int2(3, 0)) + h(int2(0, -3)) + h(int2(0, 3))) * 0.25;
    float cavity = 1.0 - saturate((around - hc) * P.shade.y);
    float coverage = smoothstep(0.004, 0.05, p.a);
#undef h

    const bool overCamera = P.canvas.w > 0.5;
    float shade = 0.0;
    if (!overCamera || coverage > 0.0) {
        shade = castShadow(paint, flow, int2(gid), size, bodyHeight(paint, flow, int2(gid), size, P.shade), P) * P.shadow.x;
    }

    float wet = saturate(flow.read(gid).z);
    float3 base = p.rgb;
    if (p.a < 0.08) {
        float sumA = 0.0;
        float3 sumC = float3(0);
        for (int j = -2; j <= 2; j++) {
            for (int i = -2; i <= 2; i++) {
                float4 q = paint.read(uint2(clamp(int2(gid) + int2(i, j) * 2, int2(0), size - 1)));
                sumA += q.a;
                sumC += q.rgb * q.a;
            }
        }
        if (sumA > 0.01) base = mix(sumC / sumA, p.rgb, saturate(p.a / 0.08));
    }
    float3 oil = pow(saturate(mix(float3(dot(base, float3(0.299, 0.587, 0.114))), base, kOilSaturation)), kOilDepth);
    float3 shaded = oil * cavity * (1.0 - shade * (1.0 - 0.35 * base));
    float3 shown = pow(saturate(shaded), kPaintLift);
    float opacity = coverage * mix(kThinFilm, 1.0, smoothstep(0.03, 0.2, p.a));
    if (!overCamera && coverage < 1.0 && shade > 0.0) {
        float onCanvas = shade * kCanvasShadow * (1.0 - coverage);
        float total = coverage + onCanvas;
        shown = (shown * coverage + kShadowColor * onCanvas) / max(total, 1e-4);
        opacity = total;
    }
    float3 linearColor = pow(shown, 2.2);
    albedo.write(float4(linearColor, opacity), gid);
    glow.write(float4(linearColor * smoothstep(0.04, 0.12, p.a), 1), gid);
    normalMap.write(float4(n * 0.5 + 0.5, 1), gid);
    float sheen = mix(kDrySheen, kWetSheen, wet);
    roughness.write(float4(float3(mix(1.0, sheen, sqrt(coverage) * smoothstep(0.03, 0.2, p.a))), 1), gid);
}

/// Marks each square of a small map that still has paint a child can see.
kernel void paintMap(texture2d<float, access::read> paint [[texture(0)]],
                     device uchar *map [[buffer(0)]],
                     constant uint4 &shape [[buffer(1)]],
                     uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= shape.x || gid.y >= shape.y) return;
    const uint2 start = gid * shape.z;
    const uint2 end = min(start + shape.z, uint2(paint.get_width(), paint.get_height()));
    float most = 0.0;
    for (uint y = start.y; y < end.y; y++) {
        for (uint x = start.x; x < end.x; x++) most = max(most, paint.read(uint2(x, y)).a);
    }
    map[gid.y * shape.x + gid.x] = most >= leastSeen ? 1 : 0;
}
