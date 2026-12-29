#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

struct Uniforms {
    float time;
    float2 resolution;
};

// Fullscreen triangle (no vertex buffer needed!)
vertex VertexOut poolWaterVertex(uint vertexID [[vertex_id]]) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };
    VertexOut out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    out.uv = positions[vertexID] * 0.5 + 0.5;
    out.uv.y = 1.0 - out.uv.y; // Flip Y for top-down screen coordinates
    return out;
}

float2 hash22(float2 p) {
    p = float2(dot(p, float2(127.1, 311.7)), dot(p, float2(269.5, 183.3)));
    return fract(sin(p) * 43758.5453);
}

// Cellular Voronoi distance for crisp Frutiger Aero pool caustics
float causticLayer(float2 uv, float t) {
    float2 i = floor(uv);
    float2 f = fract(uv);
    float minDist = 1.0;

    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            float2 neighbor = float2(float(x), float(y));
            float2 pt = hash22(i + neighbor);
            pt = 0.5 + 0.42 * sin(t + 6.2831 * pt);
            float2 diff = neighbor + pt - f;
            float dist = length(diff);
            minDist = min(minDist, dist);
        }
    }
    return pow(clamp(minDist, 0.0, 1.0), 2.8);
}

fragment float4 poolWaterFragment(VertexOut in [[stage_in]],
                                  constant Uniforms& u [[buffer(0)]]) {
    float2 uv = in.uv;
    float aspect = u.resolution.x / max(u.resolution.y, 1.0);
    float2 p = float2(uv.x * aspect, uv.y);

    // Gentle liquid ripple distortion
    float t = u.time * 0.85;
    float2 ripple = float2(
        sin(p.y * 5.0 + t * 1.4) + cos(p.x * 4.0 - t * 1.1),
        cos(p.x * 5.5 + t * 1.2) + sin(p.y * 4.5 - t * 1.3)
    ) * 0.018;
    float2 warped = p + ripple;

    // Frutiger Aero pool water gradient (bright sky-aqua top -> deep turquoise bottom)
    float3 topAqua    = float3(0.45, 0.93, 0.98);
    float3 midCyan    = float3(0.06, 0.72, 0.88);
    float3 deepPool   = float3(0.01, 0.42, 0.68);

    float grad = clamp(uv.y + ripple.y * 1.5, 0.0, 1.0);
    float3 waterColor = mix(topAqua, midCyan, smoothstep(0.0, 0.55, grad));
    waterColor = mix(waterColor, deepPool, smoothstep(0.45, 1.0, grad));

    // Dual-layer shimmering caustics
    float c1 = causticLayer(warped * 4.5, t);
    float c2 = causticLayer(warped * 6.5 + float2(1.7, -2.3), -t * 0.8);
    float caustics = clamp((c1 + c2) * 0.85, 0.0, 1.0);

    // Sunlit caustic highlights (stronger near top of pool)
    float depthFade = 1.0 - smoothstep(0.15, 0.95, uv.y) * 0.45;
    waterColor += float3(0.55, 0.95, 1.0) * caustics * 0.65 * depthFade;

    // Glossy Frutiger Aero top-edge sun sheen
    float topSheen = pow(1.0 - uv.y, 5.0) * 0.35;
    waterColor += float3(0.85, 0.98, 1.0) * topSheen;

    // Subtle rising glossy bubbles
    for (int i = 0; i < 10; i++) {
        float fi = float(i);
        float speed = 0.08 + fract(sin(fi * 78.233) * 43758.5) * 0.09;
        float xPos = fract(sin(fi * 12.9898) * 43758.5) * aspect;
        xPos += sin(u.time * 1.5 + fi * 2.1) * 0.025;
        float yPos = 1.15 - fract(u.time * speed + fi * 0.37) * 1.3;

        float radius = 0.008 + fract(sin(fi * 45.164) * 12345.6) * 0.014;
        float d = length(p - float2(xPos, yPos));

        if (d < radius) {
            float edge = smoothstep(radius * 0.55, radius, d);
            float spec = smoothstep(radius * 0.45, 0.0, length(p - float2(xPos - radius * 0.3, yPos - radius * 0.3)));
            waterColor += float3(0.5, 0.9, 1.0) * edge * 0.35 + float3(1.0) * spec * 0.55;
        }
    }

    return float4(waterColor, 1.0);
}
