#include <metal_stdlib>
using namespace metal;

// Wet paint simulated on the GPU.
// paint texture: rgb = pigment color, a = paint thickness (0…1).
// flow texture:  xy = velocity in texels/s (y points down the texture), z = wetness (0…1, up to 3 for
//                runny watercolor that keeps blooming outward), w = bristle relief.

struct PaintStamp {
    float4 segment;   // a.xy, b.xy in world units
    float4 color;     // rgb, kind (0 = paint, 1 = erase, 2 = recolour the paint already there)
    float4 brush;     // radius, amount, dryness, seed
    float4 motion;    // brush velocity (texels/s) xy, erase rate, push
    float4 shape;     // nib angle, nib aspect (1 = round), bristles (0…1), watery (0…1)
    float4 extra;     // palette knife, impasto, runs, blend (each 0…1)
};

struct PaintParams {
    float4 frame;     // left, top (world), world units per texel, dt
    float4 size;      // width, height, stamp count, clear
    float4 tune;      // dry rate, leveling, velocity damping, gravity
    float4 shade;     // normal strength, cavity darkening, bristle relief, paint body
    float4 canvas;    // weave thread pitch (texels), weave depth under thin paint, per-texel grain height, over camera
    float4 light;     // direction toward the key light across the texture (xy, texels), its rise per texel, shadow height gain
    float4 shadow;    // shadow darkness, march step (texels), softness (texels), sag threshold
};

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

/// One simulation step: advect paint along its velocity, level and blend wet paint,
/// let thick paint sag, dry, then apply this frame's brush dabs and starfish scrubs.
/// flow.w holds the bristle relief: the brush texture of the last stroke that passed, which is carried
/// along with the paint but never leveled, so strokes keep their texture instead of puffing up.
kernel void paintStep(texture2d<float, access::sample> paintIn [[texture(0)]],
                      texture2d<float, access::sample> flowIn [[texture(1)]],
                      texture2d<float, access::write> paintOut [[texture(2)]],
                      texture2d<float, access::write> flowOut [[texture(3)]],
                      constant PaintParams &P [[buffer(0)]],
                      constant PaintStamp *stamps [[buffer(1)]],
                      uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= uint(P.size.x) || gid.y >= uint(P.size.y)) return;
    // A cleared canvas starts this frame bare, and this frame's dabs are still laid on it.
    const bool fresh = P.size.w > 0.5;
    constexpr sampler lin(coord::pixel, filter::linear, address::clamp_to_edge);
    const float dt = P.frame.w;
    const float2 pos = float2(gid) + 0.5;

    // Semi-Lagrangian advection: wet paint is carried along by its own flow. Resting paint is read
    // exactly (no resampling), otherwise bilinear filtering would slowly blur every texture away.
    float4 f0 = flowIn.sample(lin, pos);
    float2 shift = f0.xy * saturate(f0.z) * dt;
    float2 from = length(shift) > 0.05 ? pos - shift : pos;
    float4 p = paintIn.sample(lin, from);
    float4 f = flowIn.sample(lin, from);
    float wet = f.z;
    float relief = f.w;

    // Leveling: wet paint relaxes toward its painted neighbours, mixing colors where they meet.
    // Oil paint never creeps out onto bare canvas (strokes would swell); runny watercolor (wetness > 1.2)
    // does, blooming outward until it dries.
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
    // The canvas soaks paint up unevenly, so a bloom creeps out in soft fingers instead of a clean ring.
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
        // Colours never mix here (only the blender mixes them): paint keeps its own colour, and only bare canvas that the
        // wash blooms onto takes its neighbours'.
        color = p.a > 0.02 ? p.rgb : (thickness > 1e-4 ? premul / thickness : p.rgb);
        if (blooming) wet = max(wet, runny * mix(0.86, 0.95, saturate(soak + 0.5)));   // the bloom carries on, a little weaker each texel
    }

    // Flow slows down (viscous paint) and stops, thick wet blobs sag downward, and everything dries.
    float2 velocity = f.xy * exp(-P.tune.z * dt);
    velocity.y += P.tune.w * max(thickness - P.shadow.w, 0.0) * wet * dt;
    if (length(velocity) < 2.0) velocity = float2(0);
    // Runny paint stays runny a little longer, so it has time to bleed out past the brush's edge.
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
        // A flat nib is an ellipse (full width along its edge, thin across it) swept along the segment:
        // measure in nib space, where the ellipse is a circle, so the sweep has clean edges.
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

        if (st.color.w > 1.5) {
            // Recolour: the paint keeps its body and texture and only takes the new colour.
            if (thickness > 0.002) color = mix(color, st.color.rgb, 1.0 - smoothstep(radius * 0.9, radius, dist));
            continue;
        }
        if (st.color.w > 0.5) {
            // Starfish scrub: smear thin and wipe away.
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
        // The stroke swells and thins along its length, like a real brush loading and running out, instead of an even tube.
        float swell = noise(world * 2.2 + seedOffset * 0.37) * 0.7 + noise(world * 4.7 + seedOffset) * 0.3;
        float x = dist / (radius * (1.0 + 0.22 * ragged + 0.18 * swell));
        if (x >= 1.15) continue;

        const float bristles = st.shape.z, watery = st.shape.w, knife = st.extra.x;
        const float impasto = st.extra.y, runs = st.extra.z, blender = st.extra.w;
        // Flat top (a brush lays a sheet, not a tube) with paint pushed up into a rim at the edges.
        // A knife leaves a crisper edge and a taller ridge; watercolor fades out softly.
        float edge = mix(mix(0.7, 0.88, knife), 0.35, watery);
        float profile = 1.0 - smoothstep(edge, 1.0, x);

        float len = sqrt(len2);
        float2 dir = len > 1e-5 ? seg / len : float2(1, 0);
        float rim = (x - 0.9) / 0.1;
        // The rim runs along the stroke's sides only: the round ends of each piece sit inside the stroke where the next piece
        // joins, and a rim there would show as a ridge across the stroke at every join.
        float pastEnd = len > 1e-4 ? max(-dot(world - a, dir), dot(world - b, dir)) : -1.0;
        float sides = 1.0 - smoothstep(0.0, radius * 0.5, pastEnd);
        float rimLift = (0.45 + 0.7 * knife) * (1.0 + impasto) * (1.0 - watery) * exp(-rim * rim) * sides;
        // Bristle grooves running along the stroke; a fast brush goes dry and streaky.
        float u = dot(world, float2(-dir.y, dir.x));
        float along = dot(world, dir);
        // The bristles wander a little sideways along the stroke and press harder in some places than others.
        float uw = u + 0.012 * noise(float2(along * 3.0, seed));
        float press = 0.75 + 0.45 * noise(float2(along * 5.0 + seed, uw * 20.0));
        float groove = (0.45 * sin(uw * 140.0 + seed) + 0.25 * sin(uw * 61.0 + seed * 1.7)
                     + 0.5 * noise(float2(uw * 260.0, along * 4.0 + seed))) * press;
        // A knife drags only a few fine streaks through its sheet.
        groove = mix(groove, 0.4 * noise(float2(u * 90.0, seed)), knife);
        float bristle = mix(1.0, 0.68 + 0.36 * groove, bristles);
        float dry = st.brush.z;
        float streak = max(0.0, bristle - dry * 0.5) / (1.0 - dry * 0.5);
        float deposit = st.brush.y * (profile + rimLift) * streak;
        if (dry > 0.01) {
            // A fast, dry brush only touches the raised threads of the canvas and leaves paint on the tips of its bristles,
            // so it lays a thin, broken skin with bare canvas showing through, more broken toward the stroke's edge.
            float threads = weave(pos, P.canvas.x);
            float speck = noise(world * 70.0 + seedOffset) * 0.5 + 0.5;
            float catches = 0.6 * threads + 0.3 * speck + 0.2 * groove;
            float need = 0.3 * dry + 0.3 * dry * smoothstep(0.45, 1.0, x);
            deposit *= mix(1.0, smoothstep(need, need + 0.12, catches), dry);
        }

        // The brush drags whatever wet paint it passes through, and combs its own bristle marks into it.
        float push = saturate(1.1 - x);
        velocity = mix(velocity, st.motion.xy, push * st.motion.w);
        // Runny paint slides downhill (texture y points down) while the brush keeps it wet.
        velocity.y += runs * 160.0 * push;
        wet = max(wet, push);
        float comb = saturate(push * 2.0) * saturate(len * 400.0 + 0.15) * (1.0 - watery) * (1.0 - blender);
        relief = mix(relief, groove * 0.6 * max(bristles, knife) + rimLift, comb);

        if (blender > 0.5) {
            // Blender: no new paint. Mix the paint under it with the paint a few texels around,
            // and soften the bristle marks, so colors smudge into each other.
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
        // A brush lays a coat of paint, it doesn't build a mound: thickness tops out at a cap.
        // Watercolor is a thin glaze, so washes build up layer by layer.
        float cap = mix(0.55 + 0.1 * ragged, 0.12 + 0.03 * ragged, watery);
        cap = mix(cap, 0.95 + 0.05 * ragged, impasto);
        // Oil paint goes on lumpy: thicker where the brush was loaded, thinner where it ran dry.
        cap *= mix(0.8 + 0.3 * swell + 0.12 * ragged, 1.0, watery);
        // A dry brush has little paint left: what it leaves is a thin film, not a coat.
        cap = mix(cap, 0.07 + 0.03 * ragged, st.brush.z);
        float add = deposit * max(0.0, cap - thickness);
        // The newest paint covers what is below it: colours never blend (only the blender mixes them), so wherever the
        // brush lays paint the colour is simply the brush's.
        float blend = saturate(deposit * 40.0);
        // Watercolor pigment gathers at the wash's edge and dries darker there.
        float pooled = 1.0 - 0.22 * watery * smoothstep(0.55, 0.95, x);
        // Each bristle carries a little more or less pigment, so a stroke has light and dark streaks running along it.
        float streaks = 1.0 + 0.07 * groove * bristles * (1.0 - knife) + 0.04 * ragged;
        float3 pigment = st.color.rgb * streaks * pooled;
        // Watercolor is a pale tint of its pigment (whatever is below does not show through).
        pigment = mix(pigment, mix(float3(1), pigment, 0.6), watery);
        color = mix(color, pigment, blend);
        thickness += add;
        wet = max(wet, 1.0 + 2.0 * watery);
    }

    paintOut.write(float4(color, thickness), gid);
    flowOut.write(float4(velocity, wet, relief), gid);
}

constant float kPaintLift = 0.9;          // < 1 lifts the mid tones of the displayed paint (Paint.oilLift)
constant float kCameraMinOpacity = 0.45;  // over the camera, the palest paint still keeps this much body
constant float kCanvasShadow = 0.55;      // how dark a paint shadow falls on the bare canvas
constant float3 kShadowColor = float3(0.16, 0.13, 0.12);
constant float kOilSaturation = 1.8;     // how much more colourful oil paint is than its pigment value (Paint.oilSaturation)
constant float kOilDepth = 1.8;          // > 1 deepens the mid tones of oil paint (Paint.oilDepth)
constant float kThinFilm = 0.75;         // how opaque the thinnest film of paint is
constant float kDrySheen = 0.42;          // roughness of dried oil paint
constant float kWetSheen = 0.32;          // roughness of fresh, wet oil paint


/// Surface height at a clamped texel: a low, flat paint body plus the bristle relief and a faint grain.
/// Thin paint follows the canvas weave underneath; a thick coat buries it.
static float surfaceHeight(texture2d<float, access::read> paint, texture2d<float, access::read> flow,
                           int2 c, int2 size, float4 shade, float4 canvas) {
    c = clamp(c, int2(0), size - 1);
    float a = paint.read(uint2(c)).a;
    float covered = saturate(a * 20.0);
    float relief = flow.read(uint2(c)).w;
    float thin = covered * (1.0 - smoothstep(0.05, 0.4, a));
    // Per-texel canvas tooth that shows through the paint, a little less where the coat is thick.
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

/// How much of the key light a texel loses to thicker paint standing between it and the light (0 = lit, 1 = in shadow).
/// Walks a few steps toward the light and checks whether the paint there rises above the ray.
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
        // Further away, a ridge throws a softer, paler shadow.
        dark = max(dark, saturate(above / soft) * (1.0 - 0.06 * float(i)));
    }
    return dark;
}

/// Turns the simulation into what the material samples: color + coverage, a per-pixel normal map
/// (so every ridge and bristle groove catches the light), a soft shadow under thick paint, and roughness.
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
    // Sobel gradient (scaled to match a central difference): smoother than 4 taps, so ridges and grain
    // read as soft relief instead of per-texel noise.
    float gx = ((htl - htr) + 2.0 * (hl - hr) + (hbl - hbr)) * 0.25;
    float gy = ((hbl - htl) + 2.0 * (hd - hu) + (hbr - htr)) * 0.25;
    float3 n = normalize(float3(gx * strength, gy * strength, 1.0));

    // Cavities (grooves, the dip inside a rim) read darker, like real impasto.
    float around = (h(int2(-3, 0)) + h(int2(3, 0)) + h(int2(0, -3)) + h(int2(0, 3))) * 0.25;
    float cavity = 1.0 - saturate((around - hc) * P.shade.y);
    float coverage = smoothstep(0.004, 0.05, p.a);
#undef h

    // Thick paint throws a shadow away from the light: onto thinner paint, and onto the bare canvas beside a stroke.
    const bool overCamera = P.canvas.w > 0.5;
    float shade = 0.0;
    if (!overCamera || coverage > 0.0) {
        shade = castShadow(paint, flow, int2(gid), size, bodyHeight(paint, flow, int2(gid), size, P.shade), P) * P.shadow.x;
    }

    float wet = saturate(flow.read(gid).z);
    // Pigment colors are sRGB values; the material samples this texture as linear.
    // Texels with no paint hold white, and the texture filter would mix that white into the stroke's edge (a white halo over
    // the camera picture): borrow the colour of the paint just beside the edge instead.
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
    // A mild lift of the mid tones (whites stay white): wet paint reads bright and a dried coat would look dull next to it.
    // A shadow on paint is a deeper shade of the same colour, not grey.
    // Oil paint shows its pigment strong and deep, like a primary colour straight from the tube, not a pastel.
    float3 oil = pow(saturate(mix(float3(dot(base, float3(0.299, 0.587, 0.114))), base, kOilSaturation)), kOilDepth);
    float3 shaded = oil * cavity * (1.0 - shade * (1.0 - 0.35 * base));
    float3 shown = pow(saturate(shaded), kPaintLift);
    // Over the camera picture there is no white canvas: the white mixed into pale paint turns into see-through instead,
    // so a thin wash shows the picture below it rather than a white film. On the fabric it would look the same either way.
    // A thin film of paint lets a little of the canvas show through; a proper coat hides it.
    float opacity = coverage * mix(kThinFilm, 1.0, smoothstep(0.03, 0.2, p.a));
    if (overCamera) {
        float see = max(1.0 - min(min(shown.r, shown.g), shown.b), kCameraMinOpacity);
        shown = saturate((shown - (1.0 - see)) / see);
        opacity *= see;
    } else if (coverage < 1.0 && shade > 0.0) {
        // Where the shadow falls past the paint's edge, it darkens the bare canvas with a see-through, warm grey.
        float onCanvas = shade * kCanvasShadow * (1.0 - coverage);
        float total = coverage + onCanvas;
        shown = (shown * coverage + kShadowColor * onCanvas) / max(total, 1e-4);
        opacity = total;
    }
    float3 linearColor = pow(shown, 2.2);
    albedo.write(float4(linearColor, opacity), gid);
    // The paint's own glow (see PaintLayer.emission) only on a proper coat: a thin wash edge glowing would show as a white outline.
    glow.write(float4(linearColor * smoothstep(0.04, 0.12, p.a), 1), gid);
    normalMap.write(float4(n * 0.5 + 0.5, 1), gid);
    // Oil paint has a broad, soft sheen, never a mirror: a little glossier while wet, satin once dry.
    // Bare canvas and the thin outer edge stay matte, or the edge catches the light as a white rim.
    float sheen = mix(kDrySheen, kWetSheen, wet);
    roughness.write(float4(float3(mix(1.0, sheen, sqrt(coverage) * smoothstep(0.03, 0.2, p.a))), 1), gid);
}
