#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;

// Kova Unified Display Calibration Shader (Desktop & Laptop — AMD / Intel / NVIDIA)
const float CAL_BRIGHTNESS = /*KOVA_BRIGHTNESS*/1.000;
const float CAL_CONTRAST   = /*KOVA_CONTRAST*/1.000;
const float CAL_GAMMA      = /*KOVA_GAMMA*/1.000;
const float CAL_VIBRANCE   = /*KOVA_VIBRANCE*/1.000;
const vec3  CAL_RGB        = vec3(/*KOVA_RED*/1.000, /*KOVA_GREEN*/1.000, /*KOVA_BLUE*/1.000);

void main() {
    vec4 pixColor = texture(tex, v_texcoord);
    vec3 col = pixColor.rgb;

    // 1. Per-channel RGB white-balance gain & software brightness
    col *= CAL_RGB * CAL_BRIGHTNESS;

    // 2. Mid-point contrast curve
    col = (col - 0.5) * CAL_CONTRAST + 0.5;
    col = clamp(col, 0.0, 1.0);

    // 3. Perceptual gamma lift / crush (NVIDIA Control Panel style: >1.0 lifts dark shadows; guard >0 for GLES fast-math)
    col = pow(max(col, vec3(1e-6)), vec3(1.0 / max(0.25, CAL_GAMMA)));

    // 4. Perceptual Digital Vibrance (0.0 = grayscale, 1.0 = neutral, >1.0 = vivid pop without clipping)
    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    if (CAL_VIBRANCE >= 1.0) {
        float mx = max(col.r, max(col.g, col.b));
        float mn = min(col.r, min(col.g, col.b));
        float sat = mx - mn;
        float boost = (CAL_VIBRANCE - 1.0) * (1.0 - sat * 0.55);
        col = mix(vec3(luma), col, 1.0 + boost);
    } else {
        col = mix(vec3(luma), col, clamp(CAL_VIBRANCE, 0.0, 1.0));
    }

    fragColor = vec4(clamp(col, 0.0, 1.0), pixColor.a);
}
