#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova GPU Shader: Perceptual Digital Vibrance (protects already-saturated tones from clipping)
const float VIBRANCE = /*KOVA_STRENGTH*/1.25;

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    vec3 rgb = pixColor.rgb;
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    float mx = max(rgb.r, max(rgb.g, rgb.b));
    float mn = min(rgb.r, min(rgb.g, rgb.b));
    float sat = mx - mn;
    float boost = (VIBRANCE - 1.0) * (1.0 - sat * 0.55);
    vec3 outRgb = mix(vec3(luma), rgb, 1.0 + boost);
    fragColor = vec4(clamp(outRgb, 0.0, 1.0), pixColor.a);
}
