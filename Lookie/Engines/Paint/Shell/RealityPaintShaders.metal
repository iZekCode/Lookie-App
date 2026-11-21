#include <metal_stdlib>
using namespace metal;

// RealityKit draws see-through things thinner than asked (it shows 1 - (1 - a)^0.75 of a colour asked at a), so the amount is raised first. The colour picture's own alpha stays 1, because RealityKit multiplies it in as well.
static float realityOpacity(float a) {
    return 1.0 - pow(1.0 - saturate(a), 1.0 / 0.75);
}

// The wet paint as RealityKit shows it, matched to the SceneKit canvas: the shaded colour lifted towards white (in screen terms) the way the canvas's studio light and sheen lift it, darkened a little where the paint's bumps face away from the light. RealityKit then shows it as it is (in Display P3), with no light or tone step of its own (those dulled the colours).
kernel void paintShow(texture2d<float, access::read> albedo [[texture(0)]],
                      texture2d<float, access::read> normalMap [[texture(1)]],
                      texture2d<float, access::write> shown [[texture(2)]],
                      texture2d<float, access::write> opacity [[texture(3)]],
                      constant float &sheen [[buffer(0)]],
                      uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= shown.get_width() || gid.y >= shown.get_height()) return;
    float4 colour = albedo.read(gid);
    float3 bump = normalize(normalMap.read(gid).rgb * 2.0 - 1.0);
    float relief = 0.88 + 0.24 * saturate(dot(bump, normalize(float3(0.0, 0.6, 1.0))));
    float3 screen = mix(pow(max(colour.rgb, 0.0), 1.0 / 2.2), float3(1.0), sheen);
    // RealityKit reads the picture in Display P3, so the sRGB colour is moved into it.
    const float3x3 toDisplayP3 = float3x3(float3(0.8225, 0.0332, 0.0171), float3(0.1774, 0.9669, 0.0724), float3(0.0, 0.0, 0.9108));
    shown.write(float4(toDisplayP3 * (pow(screen, 2.2) * relief), 1.0), gid);
    opacity.write(float4(realityOpacity(colour.a)), gid);
}

static float times(float x, int count) {
    float out = 1.0;
    for (int c = 0; c < count; c++) out *= x;
    return out;
}

struct PaintLookPlace {
    float2 topLeft;
    float pixelSize;
    float exposure;
};

// The wet paint lit the way the SceneKit canvas lit it, from the numbers measured on its pictures (see PaintLook.swift): the light that comes back is a sum of small terms of the colour, the lean of the bumps (across, up and away from straight), the roughness, the glow and the place on the canvas, then the camera's exposure. RealityKit shows the result as it is, in Display P3.
kernel void paintLook(texture2d<float, access::read> albedo [[texture(0)]],
                      texture2d<float, access::read> normalMap [[texture(1)]],
                      texture2d<float, access::read> roughness [[texture(2)]],
                      texture2d<float, access::read> glow [[texture(3)]],
                      texture2d<float, access::write> shown [[texture(4)]],
                      texture2d<float, access::write> opacity [[texture(5)]],
                      constant float *weights [[buffer(0)]],
                      constant PaintLookPlace &place [[buffer(1)]],
                      uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= shown.get_width() || gid.y >= shown.get_height()) return;
    float4 colour = albedo.read(gid);
    float3 n = normalize(normalMap.read(gid).rgb * 2.0 - 1.0);
    float r = roughness.read(gid).r;
    float3 g = glow.read(gid).rgb;
    float2 spot = place.topLeft + float2(float(gid.x) + 0.5, -(float(gid.y) + 0.5)) * place.pixelSize;
    float lean[20];
    int t = 0;
    for (int d = 0; d <= 3; d++) {
        for (int i = 0; i <= d; i++) {
            for (int j = 0; j <= d - i; j++) {
                int k = d - i - j;
                lean[t++] = times(n.x, i) * times(n.y, j) * times(1.0 - n.z, k);
            }
        }
    }
    float3 light = float3(0.0);
    float shine = 0.0;
    for (int m = 0; m < 20; m++) {
        light += colour.rgb * lean[m] * weights[m];
        shine += lean[m] * (weights[20 + m] + r * weights[40 + m] + r * r * weights[60 + m]);
    }
    light += shine + g * weights[80] + colour.rgb * (spot.x / 3.0 * weights[81] + spot.y / 2.0 * weights[82]);
    const float3x3 toDisplayP3 = float3x3(float3(0.8225, 0.0332, 0.0171), float3(0.1774, 0.9669, 0.0724), float3(0.0, 0.0, 0.9108));
    shown.write(float4(toDisplayP3 * max(light * place.exposure, 0.0), 1.0), gid);
    opacity.write(float4(realityOpacity(colour.a)), gid);
}
