// Metal adaptation of the Peel material in UI Library's paint.ts.
#include <metal_stdlib>
using namespace metal;

struct Particle {
    float3 point;
    float3 normal;
    float2 rest;
    float contact;
};

struct Surface {
    float4 position [[position]];
    float3 point;
    float3 normal;
    float2 rest;
    float contact;
};

struct Scene {
    float2 size;
    float2 halfBody;
    float camera;
    float radius;
    float4 tint;
};

vertex Surface surfaceVertex(uint id [[vertex_id]], uint instance [[instance_id]],
                             const device Particle *vertices [[buffer(0)]],
                             constant Scene &scene [[buffer(1)]]) {
    Particle p = vertices[id];
    float2 mid = scene.size * 0.5;
    float2 screen = mid + (p.point.xy - mid) * scene.camera / (scene.camera - p.point.z);
    // The first nine instances sample a soft shadow, the final instance is the film.
    if (instance < 9) {
        float angle = float(instance) * 2.39996;
        float2 spread = float2(cos(angle), sin(angle)) * sqrt(float(instance));
        screen = p.point.xy + p.point.z * float2(.22, .46) + spread * 1.35;
    }
    float2 clip = (screen / mid - 1) * float2(1, -1);
    return {float4(clip, 0, 1), p.point, p.normal, p.rest, p.contact};
}

float rounded(float2 p, float2 halfSize, float r) {
    float2 q = abs(p) - halfSize + r;
    return length(max(q, 0.f)) + min(max(q.x, q.y), 0.f) - r;
}

float4 coat(float4 base, float3 color, float opacity) {
    return mix(base, float4(color, 1), opacity);
}

float windows(float3 ray, float2 p) {
    float sky = mix(.8f, .42f, smoothstep(-.7f, .8f, ray.y));
    float d = dot(.0018 * p + .28 * ray.xy, float2(.92, .39));
    d -= .54 * floor(d / .54 + .5);
    float wide = 1 - smoothstep(.018f, .062f, abs(d + .05));
    float thin = 1 - smoothstep(.004f, .016f, abs(d - .1));
    return sky + 1.25 * wide + .9 * thin;
}

fragment float4 shadeFilm(Surface in [[stage_in]], constant Scene &scene [[buffer(1)]],
                          constant bool &shadow [[buffer(2)]]) {
    float body = rounded(in.rest, scene.halfBody, scene.radius);
    float tab = rounded(in.rest - float2(scene.halfBody.x + 5, 0), float2(19, 10), 8);
    float h = max(6.f - abs(body - tab), 0.f);
    float sd = min(body, tab) - h * h / 24;
    float feather = max(fwidth(sd), .001f) * .7;
    float coverage = 1 - smoothstep(-feather, feather, sd);
    if (coverage < .003) discard_fragment();
    float onTab = smoothstep(-.5f, 2.f, body);
    float stuck = saturate(in.contact);
    if (shadow) {
        float darkness = .022 * (1 - stuck) + .075 * smoothstep(0.f, 20.f, in.point.z);
        return float4(0, 0, 0, darkness * coverage * (1 + .25 * onTab) / 9);
    }

    float2 mid = scene.size * .5;
    float3 eye = normalize(float3(mid, scene.camera) - in.point);
    float3 normal = normalize(in.normal);
    float facing = dot(normal, eye);
    float4 result = float4(0, .29, .71, 1) * .028;
    result = coat(result, float3(1), mix(facing < 0 ? .085f : .06f, .045f, stuck));
    if (scene.tint.a > 0) result = scene.tint;
    result = coat(result, float3(.93, .94, .96), onTab * .6);
    float2 grip = abs(in.rest - float2(scene.halfBody.x + 13.5, 0));
    float ridge = 1 - smoothstep(.45f, 1.05f, min(grip.x, abs(grip.x - 3.6)));
    result = coat(result, float3(.42, .44, .5), ridge * .3 * (1 - smoothstep(4.f, 4.9f, grip.y)));

    float mirror = mix(.07f, .045f, stuck);
    mirror = min(.5f, mirror + (1 - mirror) * powr(saturate(1 - abs(facing)), 4.f));
    float light = windows(reflect(-eye, normal), in.point.xy - mid);
    if (scene.tint.a > 0) {
        result.rgb *= mix(.72f, 1.f, saturate(facing));
        mirror *= smoothstep(.02f, .45f, length(normal.xy));
    }
    result = coat(result, float3(light), mirror);
    float turn = length(normal.xy);
    result.rgb += .13 * smoothstep(.15f, .3f, turn) * (1 - smoothstep(.38f, .55f, turn));
    result = coat(result, float3(.52), smoothstep(-1.7f, -.3f, sd) * .17);
    return result * coverage;
}
