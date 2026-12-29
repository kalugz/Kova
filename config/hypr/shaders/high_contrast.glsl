#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova GPU Shader: High-Contrast Crisp Legibility
const float CONTRAST = /*KOVA_STRENGTH*/1.20;

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    vec3 col = (pixColor.rgb - 0.5) * CONTRAST + 0.5;
    fragColor = vec4(clamp(col, 0.0, 1.0), pixColor.a);
}
