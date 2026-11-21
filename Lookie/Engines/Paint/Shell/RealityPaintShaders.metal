#include <metal_stdlib>
using namespace metal;

// The wet paint as RealityKit shows it, matched to the SceneKit canvas: the shaded colour lifted towards white (in screen terms) the way the canvas's studio light and sheen lift it, darkened a little where the paint's bumps face away from the light. RealityKit then shows it as it is (in Display P3), with no light or tone step of its own (those dulled the colours).
kernel void paintShow(texture2d<float, access::read> albedo [[texture(0)]],
                      texture2d<float, access::read> normalMap [[texture(1)]],
                      texture2d<float, access::write> shown [[texture(2)]],
                      constant float &sheen [[buffer(0)]],
                      uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= shown.get_width() || gid.y >= shown.get_height()) return;
    float4 colour = albedo.read(gid);
    float3 bump = normalize(normalMap.read(gid).rgb * 2.0 - 1.0);
    float relief = 0.88 + 0.24 * saturate(dot(bump, normalize(float3(0.0, 0.6, 1.0))));
    float3 screen = mix(pow(max(colour.rgb, 0.0), 1.0 / 2.2), float3(1.0), sheen);
    // RealityKit reads the picture in Display P3, so the sRGB colour is moved into it.
    const float3x3 toDisplayP3 = float3x3(float3(0.8225, 0.0332, 0.0171), float3(0.1774, 0.9669, 0.0724), float3(0.0, 0.0, 0.9108));
    shown.write(float4(toDisplayP3 * (pow(screen, 2.2) * relief), colour.a), gid);
}
