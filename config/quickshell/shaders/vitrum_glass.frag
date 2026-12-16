#version 440

// Vitrum Fresnel & Caustic Glass Overlay Shader (for Silk Frosted, Optical Lens & nested controls)

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 uFillColor;       // Base glass body RGB + alpha
    vec4 uAccentColor;     // Material You primary RGB + active glow weight (0..1)
    vec4 uTertiaryColor;   // Material You tertiary RGB (subtle counter-caustic)
    vec4 uRadii;           // Per-corner radii in px: (TL, TR, BR, BL)
    vec2 uSize;            // Logical pixel dimensions (width, height)
    vec2 uMouse;           // Local cursor position in pixels
    vec2 uRipplePos;       // Click caustic ripple origin in pixels
    float uLiquid;         // 0.0 = Silk Frosted, 1.0 = Vitrum Glass
    float uRim;            // Specular rim intensity (0..1.5)
    float uHover;          // 0.0 .. 1.0 smooth hover intensity
    float uRippleProgress; // 0..1 click caustic ripple progress
    float uIsDark;         // 1.0 = dark theme, 0.0 = light theme
    float uFlat;           // 1.0 = flat pill inside unified bar, 0.0 = full glass
};

float sdRoundedBox4(vec2 p, vec2 hs, vec4 r) {
    float rad = (p.x > 0.0)
        ? ((p.y > 0.0) ? r.z : r.y)
        : ((p.y > 0.0) ? r.w : r.x);
    rad = clamp(rad, 0.0, min(hs.x, hs.y));
    vec2 d = abs(p) - (hs - vec2(rad));
    return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - rad;
}

vec2 roundedBoxNormal4(vec2 p, vec2 hs, vec4 r) {
    float rad = (p.x > 0.0)
        ? ((p.y > 0.0) ? r.z : r.y)
        : ((p.y > 0.0) ? r.w : r.x);
    rad = clamp(rad, 0.0, min(hs.x, hs.y));
    vec2 d2 = abs(p) - (hs - vec2(rad));
    vec2 sg = vec2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    vec2 m = max(d2, vec2(0.0));
    if (length(m) > 0.0001) return normalize(m) * sg;
    return (d2.x > d2.y) ? vec2(sg.x, 0.0) : vec2(0.0, sg.y);
}

void main() {
    vec2 size = max(uSize, vec2(2.0));
    vec2 halfSize = size * 0.5;
    vec2 px = qt_TexCoord0 * size;
    vec2 p = px - halfSize;

    float d = sdRoundedBox4(p, halfSize, uRadii);
    float shape = 1.0 - smoothstep(-0.70, 0.55, d);
    if (shape <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    // Caustic click ripple calculation
    float rippleGlow = 0.0;
    if (uRippleProgress > 0.001 && uRippleProgress < 0.999) {
        float rDist = length(px - uRipplePos);
        float maxSpan = length(size) * 0.72 + 20.0;
        float waveR = uRippleProgress * maxSpan;
        float band = exp(-pow((rDist - waveR) / 20.0, 2.0));
        rippleGlow = band * sin(uRippleProgress * 3.14159265) * (1.0 - uRippleProgress * 0.40);
    }

    // Flat mode (nested modules inside Floating / Attached unified bar)
    if (uFlat > 0.5) {
        float flatAlpha = uFillColor.a * shape;
        vec3 flatRgb = uFillColor.rgb;
        if (uHover > 0.005) {
            float mouseDistF = length(px - uMouse);
            float spotF = exp(-pow(mouseDistF / max(min(size.x, size.y) * 1.05, 36.0), 2.0)) * uHover;
            flatRgb = mix(flatRgb, vec3(1.0), spotF * (uIsDark > 0.5 ? 0.10 : 0.16));
            flatAlpha = clamp(flatAlpha + spotF * 0.08 * shape, 0.0, 1.0);
        }
        if (rippleGlow > 0.001) {
            flatRgb = mix(flatRgb, vec3(1.0), rippleGlow * 0.35);
            flatAlpha = clamp(flatAlpha + rippleGlow * 0.18 * shape, 0.0, 1.0);
        }
        fragColor = vec4(clamp(flatRgb, 0.0, 1.0) * flatAlpha, flatAlpha) * qt_Opacity;
        return;
    }

    float edgeDist = max(-d, 0.0);
    vec2 n = roundedBoxNormal4(p, halfSize, uRadii);
    float liq = clamp(uLiquid, 0.0, 1.0);
    float dark = uIsDark;

    // 1. Translucent glass body + overhead studio sheen + Material You caustic bounce
    vec3 bodyRgb = uFillColor.rgb;
    float bodyAlpha = clamp(uFillColor.a, 0.0, 1.0);

    float topDome = smoothstep(0.55, 0.0, qt_TexCoord0.y);
    float domeStrength = mix(dark > 0.5 ? 0.04 : 0.14, dark > 0.5 ? 0.09 : 0.22, liq);
    bodyRgb = mix(bodyRgb, vec3(1.0), topDome * domeStrength);

    float botBounce = smoothstep(0.55, 1.0, qt_TexCoord0.y);
    vec3 causticTint = mix(uAccentColor.rgb, uTertiaryColor.rgb, qt_TexCoord0.x);
    bodyRgb = mix(bodyRgb, causticTint, botBounce * mix(0.05, 0.11, liq));

    if (rippleGlow > 0.001) {
        bodyRgb = mix(bodyRgb, mix(vec3(1.0), uAccentColor.rgb, 0.25), rippleGlow * 0.28);
        bodyAlpha = clamp(bodyAlpha + rippleGlow * 0.12, 0.0, 1.0);
    }

    // 2. Anisotropic optical Fresnel specular bevel
    vec2 keyLight = normalize(vec2(-0.56, -0.83));
    vec2 fillLight = normalize(vec2(0.54, 0.84));
    float keySpec = pow(max(dot(n, keyLight), 0.0), 1.50);
    float fillSpec = pow(max(dot(n, fillLight), 0.0), 2.00);

    float rimWidth = mix(1.05, 1.38, liq);
    float outerRim = exp(-pow(edgeDist / rimWidth, 2.0));
    float innerBevel = smoothstep(0.8, 2.6, edgeDist) * (1.0 - smoothstep(2.6, mix(5.5, 10.0, liq), edgeDist));

    bodyRgb = mix(bodyRgb, vec3(1.0), innerBevel * (0.20 + 0.80 * keySpec) * mix(dark > 0.5 ? 0.04 : 0.08, dark > 0.5 ? 0.14 : 0.24, liq));

    vec3 specRgb = mix(vec3(1.0), mix(vec3(1.0), causticTint * 1.25, 0.65), fillSpec * 0.75);

    float act = clamp(uAccentColor.a, 0.0, 1.0);
    if (act > 0.01) {
        vec3 activeRim = clamp(uAccentColor.rgb * 1.18 + vec3(0.20) * keySpec, 0.0, 1.0);
        specRgb = mix(specRgb, activeRim, act * 0.78);
    }

    // 3. Subtle prismatic dispersion in Liquid mode
    vec3 prismPremul = vec3(0.0);
    float prismAlpha = 0.0;
    if (liq > 0.05) {
        float dispR = exp(-pow((edgeDist - 0.45) / 0.95, 2.0));
        float dispG = exp(-pow((edgeDist - 1.15) / 1.05, 2.0));
        float dispB = exp(-pow((edgeDist - 1.85) / 1.15, 2.0));
        float dispStrength = (0.28 + 0.72 * keySpec) * liq * (dark > 0.5 ? 0.18 : 0.22);
        prismPremul = vec3(dispR * 1.0, dispG * 0.96, dispB * 1.08) * dispStrength;
        prismAlpha = max(dispR, max(dispG, dispB)) * dispStrength * 0.45;
    }

    // 4. Cursor-reactive VisionOS spotlight & rim glint
    float edgeHoverBoost = 0.0;
    if (uHover > 0.005) {
        float mouseDist = length(px - uMouse);
        float spread = max(min(size.x, size.y) * 0.95, 58.0);
        float bodyGlint = exp(-pow(mouseDist / spread, 2.0)) * uHover;
        float edgeGlint = exp(-pow(mouseDist / 72.0, 2.0)) * outerRim * uHover;

        bodyRgb = mix(bodyRgb, mix(vec3(1.0), uAccentColor.rgb, 0.20), bodyGlint * (dark > 0.5 ? 0.10 : 0.16));
        specRgb = mix(specRgb, vec3(1.0), clamp(edgeGlint * 0.85, 0.0, 1.0));
        edgeHoverBoost = edgeGlint * (dark > 0.5 ? 0.46 : 0.50);
    }

    // 5. Tactile etched-glass micro-grain
    float grain = (fract(sin(dot(floor(px), vec2(12.9898, 78.233))) * 43758.5453) - 0.5);
    bodyRgb += vec3(grain * (dark > 0.5 ? 0.013 : 0.009));

    float baseWrap = mix(dark > 0.5 ? 0.14 : 0.36, dark > 0.5 ? 0.20 : 0.48, liq);
    float keyBoost = keySpec * mix(dark > 0.5 ? 0.24 : 0.38, dark > 0.5 ? 0.54 : 0.68, liq);
    float fillBoost = fillSpec * mix(0.08, 0.24, liq);
    float specAlpha = clamp((outerRim * (baseWrap + keyBoost + fillBoost + act * 0.36) * uRim) + edgeHoverBoost + rippleGlow * outerRim * 0.35, 0.0, 0.92);

    vec3 bodyPremul = clamp(bodyRgb, 0.0, 1.0) * bodyAlpha;
    vec3 specPremul = clamp(specRgb, 0.0, 1.0) * specAlpha;

    vec3 outPremul = specPremul + bodyPremul * (1.0 - specAlpha) + prismPremul * (1.0 - specAlpha * 0.45);
    float outAlpha = clamp(specAlpha + bodyAlpha * (1.0 - specAlpha) + prismAlpha * (1.0 - specAlpha), 0.0, 1.0);
    outPremul = min(outPremul, vec3(outAlpha));

    fragColor = vec4(outPremul * shape, outAlpha * shape) * qt_Opacity;
}
