#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

struct GlassUniforms {
    float time;
    float padding;
    float2 resolution;
};

vertex VertexOut liquidGlassVertex(uint vertexID [[vertex_id]]) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };
    VertexOut out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    out.uv = positions[vertexID] * 0.5 + 0.5;
    out.uv.y = 1.0 - out.uv.y;
    return out;
}

fragment float4 liquidGlassFragment(VertexOut in [[stage_in]],
                                    texture2d<float> waterTex [[texture(0)]],
                                    texture2d<float> textMask [[texture(1)]],
                                    sampler s [[sampler(0)]],
                                    constant GlassUniforms& u [[buffer(0)]]) {
    float2 uv = in.uv;
    float2 texel = 1.0 / max(u.resolution, float2(1.0));

    float mask = textMask.sample(s, uv).r;
    float2 stepOffset = texel * 3.0;

    float mL = textMask.sample(s, uv - float2(stepOffset.x, 0.0)).r;
    float mR = textMask.sample(s, uv + float2(stepOffset.x, 0.0)).r;
    float mU = textMask.sample(s, uv - float2(0.0, stepOffset.y)).r;
    float mD = textMask.sample(s, uv + float2(0.0, stepOffset.y)).r;

    float shadowMask = textMask.sample(s, uv - float2(0.0, texel.y * 6.0)).r * 0.5
                     + (mL + mR + mU + mD) * 0.125;

    float3 baseWater = waterTex.sample(s, uv).rgb;
    baseWater *= (1.0 - shadowMask * 0.28);

    if (mask <= 0.01) {
        return float4(baseWater, 1.0);
    }

    float2 grad = float2(mL - mR, mU - mD);
    float3 normal = normalize(float3(grad * 2.6, 1.0));

    float2 refractBase = normal.xy * 0.032;
    float r = waterTex.sample(s, uv + refractBase * 1.18).r;
    float g = waterTex.sample(s, uv + refractBase * 1.00).g;
    float b = waterTex.sample(s, uv + refractBase * 0.82).b;
    float3 refractedWater = float3(r, g, b);

    float3 glassBody = mix(refractedWater, float3(0.88, 0.98, 1.0), 0.28);

    float3 lightDir = normalize(float3(-0.35, -0.75, 0.56));
    float spec = pow(max(dot(normal, lightDir), 0.0), 18.0);
    float fresnel = pow(1.0 - max(normal.z, 0.0), 2.2);

    float glint = smoothstep(0.65, 1.0, sin(uv.x * 14.0 - uv.y * 8.0 + u.time * 1.6)) * 0.18;

    float3 finalGlass = glassBody
                      + float3(1.0, 1.0, 1.0) * (spec * 0.85 + fresnel * 0.45 + glint);

    float3 outColor = mix(baseWater, finalGlass, smoothstep(0.05, 0.45, mask));
    return float4(outColor, 1.0);
}
