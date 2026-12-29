#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova GPU Shader: Warm Reading Paper (gentle blue reduction + soft amber tone)
const float WARMTH = /*KOVA_STRENGTH*/0.45;

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    float w = clamp(WARMTH, 0.0, 1.0);
    vec3 tint = vec3(1.0 + 0.04 * w, 1.0 - 0.08 * w, 1.0 - 0.34 * w);
    vec3 warm = pixColor.rgb * tint;
    // Slight low-glare lift on deep shadows for comfortable reading
    warm = mix(warm, warm * 0.96 + vec3(0.020, 0.015, 0.006), 0.35 * w);
    fragColor = vec4(clamp(warm, 0.0, 1.0), pixColor.a);
}
