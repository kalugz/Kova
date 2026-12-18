#version 440

// Vitrum Optical Loupe — Real Physical Magnifying Glass Lens Fragment Shader (Qt 6 / QSB)
// Features:
//   - Crisp pixel-accurate center magnification (2x..12x) with subtle etched pixel grid at >= 6x
//   - 1-pixel glowing crosshair frame showing the exact inspected pixel
//   - 3D curved outer glass lens bezel with spherical Snell's Law refraction + RGB chromatic dispersion
//   - Studio dome reflection, specular crystal rim & soft outer drop shadow

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 uAccentColor;     // Material You primary RGB + alpha
    vec4 uTertiaryColor;   // Material You tertiary RGB
    vec2 uItemSize;        // Square ShaderEffect size in px (2 * (lensR + padPx))
    vec2 uScreenSize;      // Captured monitor resolution in px
    vec2 uSamplePos;       // Inspected pixel coordinate on monitor in px
    float uLensR;          // Optical lens radius in px (e.g. 96.0)
    float uPadPx;          // Shadow padding in px
    float uZoom;           // Magnification factor (2.0 .. 12.0)
    float uShowGrid;       // 1.0 = draw crisp etched pixel grid at high zoom
    float uDispersion;     // Chromatic RGB rim split strength
    float uRim;            // Specular rim intensity
    float uIsDark;         // 1.0 dark theme, 0.0 light theme
};

layout(binding = 1) uniform sampler2D uScreen;

vec3 sampleSharp(vec2 screenPx) {
    // Snap to texel center for razor-sharp pixel inspection at high magnification
    vec2 clamped = clamp(screenPx, vec2(0.0), max(uScreenSize - vec2(1.0), vec2(1.0)));
    vec2 snapped = floor(clamped) + vec2(0.5);
    return texture(uScreen, snapped / max(uScreenSize, vec2(1.0))).rgb;
}

vec3 sampleSmooth(vec2 screenPx) {
    vec2 uv = clamp((screenPx + vec2(0.5)) / max(uScreenSize, vec2(1.0)), vec2(0.0005), vec2(0.9995));
    return texture(uScreen, uv).rgb;
}

void main() {
    vec2 pItem  = qt_TexCoord0 * uItemSize;
    vec2 center = uItemSize * 0.5;
    vec2 p      = pItem - center;
    float r     = length(p);
    vec2 radDir = (r > 0.0001) ? (p / r) : vec2(0.0, -1.0);

    float sd  = r - uLensR;
    float cov = clamp(0.5 - sd, 0.0, 1.0);

    // Soft optical drop shadow outside the circular crystal lens
    float sdSh   = length(p - vec2(0.0, 4.0)) - uLensR;
    float shadow = 0.30 * (1.0 - smoothstep(-1.5, max(uPadPx * 0.88, 6.0), sdSh));

    if (sd > 0.90) {
        fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity;
        return;
    }

    float t = max(-sd, 0.0); // distance inward from lens outer edge

    // 1. Curved convex glass lens lip (outer 16 px exhibits real spherical distortion + RGB split)
    float bz = min(uLensR * 0.24, 18.0);
    float rimZone = 1.0 - smoothstep(0.0, bz, t);
    float bend = rimZone * rimZone * 0.32;

    // Magnified screen coordinate relative to uSamplePos
    float zoom = max(uZoom, 1.0);
    vec2 localScreenOffset = (p / zoom) * (1.0 + bend);
    vec2 samplePx = floor(uSamplePos) + vec2(0.5) + localScreenOffset;

    // 2. Sample magnified screen with chromatic dispersion along curved bezel lip
    vec3 col;
    float dispPx = (rimZone * rimZone) * uDispersion * (3.6 / zoom);
    if (zoom >= 3.5) {
        if (dispPx > 0.05) {
            col.r = sampleSharp(samplePx + radDir * dispPx).r;
            col.g = sampleSharp(samplePx).g;
            col.b = sampleSharp(samplePx - radDir * dispPx).b;
        } else {
            col = sampleSharp(samplePx);
        }
    } else {
        if (dispPx > 0.05) {
            col.r = sampleSmooth(samplePx + radDir * dispPx).r;
            col.g = sampleSmooth(samplePx).g;
            col.b = sampleSmooth(samplePx - radDir * dispPx).b;
        } else {
            col = sampleSmooth(samplePx);
        }
    }

    // 3. Subtle etched pixel grid when zoomed >= 5x (fades smoothly near curved rim)
    if (uShowGrid > 0.5 && zoom >= 5.0) {
        vec2 cellF = fract(samplePx);
        float pxLine = min(min(cellF.x, 1.0 - cellF.x), min(cellF.y, 1.0 - cellF.y)) * zoom;
        float gridMask = (1.0 - smoothstep(0.35, 0.95, pxLine)) * smoothstep(2.0, bz, t);
        float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
        vec3 gridCol = (luma > 0.55) ? vec3(0.0) : vec3(1.0);
        col = mix(col, gridCol, gridMask * 0.22);
    }

    // 4. Precision 1-pixel target box + subtle crosshair arms at exact center
    vec2 pixelDelta = abs(samplePx - (floor(uSamplePos) + vec2(0.5)));
    float boxDist = max(pixelDelta.x, pixelDelta.y);
    float boxHalf = 0.5;
    float boxEdgePx = abs(boxDist - boxHalf) * zoom;
    float targetBox = 1.0 - smoothstep(0.65, 1.45, boxEdgePx);

    // Subtle hairline reticle outside the center pixel box
    float crossHair = 0.0;
    if (r > max(zoom * 0.65, 6.0) && r < (uLensR - bz * 0.75)) {
        float axisDist = min(abs(p.x), abs(p.y));
        crossHair = (1.0 - smoothstep(0.45, 1.15, axisDist)) * 0.28;
    }

    float centerLuma = dot(sampleSharp(floor(uSamplePos) + vec2(0.5)), vec3(0.2126, 0.7152, 0.0722));
    vec3 reticleCol = (centerLuma > 0.62) ? vec3(0.06, 0.08, 0.12) : vec3(1.0);
    col = mix(col, reticleCol, crossHair);
    col = mix(col, mix(uAccentColor.rgb, vec3(1.0), 0.35), clamp(targetBox * 0.92, 0.0, 0.95));

    // 5. Physical optical glass lens curvature: top crescent glint + double crystal rim
    vec2 keyLight = normalize(vec2(-0.52, -0.85));
    float facing  = dot(radDir, keyLight);
    float spec    = pow(max(facing, 0.0), 1.6) + 0.50 * pow(max(-facing, 0.0), 2.2);

    // Top dome crescent highlight (very subtle so inspected colors stay true!)
    float domeArc = smoothstep(0.0, 1.0, 1.0 - length((p - vec2(-uLensR * 0.16, -uLensR * 0.42)) / (uLensR * 0.78)));
    col += domeArc * rimZone * 0.14;

    // Thick-glass peripheral absorption & luminous Fresnel rim
    col *= 1.0 - 0.14 * exp(-t / 5.5);
    float hair = exp(-t / 1.35);
    float wide = exp(-t / 5.5);
    float ring = 1.0 - smoothstep(0.45, 1.65, t);
    vec3 rimCol = mix(vec3(0.96, 0.98, 1.0), clamp(uAccentColor.rgb * 1.25 + vec3(0.22), 0.0, 1.0), 0.55);

    col += (hair * (0.24 + 0.85 * spec) + wide * 0.10 * (0.30 + spec)) * uRim * rimCol;
    col = mix(col, rimCol, ring * (0.52 + 0.48 * spec) * clamp(uRim * 0.88, 0.0, 0.95));

    col = clamp(col, 0.0, 1.0);
    float aOut = cov + shadow * (1.0 - cov);
    fragColor = vec4(col * cov, aOut) * qt_Opacity;
}
