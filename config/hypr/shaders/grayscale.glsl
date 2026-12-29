#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova GPU Shader: Grayscale Focus Mode (Rec.709 luminance)
const float AMOUNT = /*KOVA_STRENGTH*/1.00;

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    float gray = dot(pixColor.rgb, vec3(0.2126, 0.7152, 0.0722));
    fragColor = vec4(mix(pixColor.rgb, vec3(gray), clamp(AMOUNT, 0.0, 1.0)), pixColor.a);
}
