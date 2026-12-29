#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova GPU Shader: Deuteranopia (Green-Blind) LMS Daltonization Compensation
const float STRENGTH = /*KOVA_STRENGTH*/0.85;

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    vec3 c = pixColor.rgb;
    float L = 17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b;
    float M = 3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b;
    float S = 0.02996 * c.r + 0.18431 * c.g + 1.46709 * c.b;
    float m = 0.494207 * L + 1.24827 * S;
    vec3 sim = vec3(
        0.080944 * L - 0.130504 * m + 0.116721 * S,
        -0.010248 * L + 0.054019 * m - 0.113615 * S,
        -0.000365 * L - 0.004122 * m + 0.693511 * S
    );
    vec3 err = c - sim;
    vec3 corr = vec3(err.r + 0.7 * err.g, 0.0, 0.7 * err.g + err.b);
    fragColor = vec4(clamp(c + corr * clamp(STRENGTH, 0.0, 1.0), 0.0, 1.0), pixColor.a);
}
