#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova GPU Shader: Retro CRT Scanlines + Subtle Vignette
const float INTENSITY = /*KOVA_STRENGTH*/0.55;

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    float k = clamp(INTENSITY, 0.0, 1.0);
    vec2 res = vec2(textureSize(tex, 0));
    float scan = sin(v_texcoord.y * res.y * 3.14159265);
    float scanMask = 1.0 - (0.18 * k) * (0.5 - 0.5 * scan);
    // Subtle corner vignette
    vec2 centered = v_texcoord * 2.0 - 1.0;
    float vig = 1.0 - dot(centered, centered) * (0.14 * k);
    vec3 col = pixColor.rgb * scanMask * clamp(vig, 0.65, 1.0);
    // Gentle phosphor warmth
    col *= vec3(1.0 + 0.02 * k, 1.0, 1.0 - 0.02 * k);
    fragColor = vec4(clamp(col, 0.0, 1.0), pixColor.a);
}
