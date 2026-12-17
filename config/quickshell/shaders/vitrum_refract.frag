#version 440

// Vitrum True Optical Liquid Glass Fragment Shader v2 (Qt 6 / QSB)
// Features:
//   - Real-time Snell's Law (IOR 1.50) refraction through a 3D convex squircle bezel
//   - Per-corner radii + seamless monitor edge attachment (zero rim/shadow on attached edges)
//   - 16-tap mipmap-accelerated golden-angle Gaussian blur (sharper rim, creamy interior)
//   - Tunable RGB chromatic dispersion, color vibrancy, specular rim & adaptive corner-light rim
//   - Interactive optical caustic click ripple (radially bends backdrop along wavefront!)
//   - VisionOS cursor-reactive spotlight & rim glint + soft outer optical drop shadow

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 uTintColor;       // Material You adaptive tint RGB + tint mix strength (0..1)
    vec4 uAccentColor;     // Material You primary RGB + active highlight weight (0..1)
    vec4 uRadii;           // Per-corner radii in px: (topLeft, topRight, bottomRight, bottomLeft)
    vec4 uAttached;        // Edge-attach flags (0 or 1): (left, right, top, bottom)
    vec2 uItemSize;        // Full ShaderEffect size in px (glassSize + 2 * pad)
    vec2 uGlassSize;       // Glass slab dimensions in px
    vec2 uSrcSize;         // Backdrop texture size in px
    vec2 uSrcOrigin;       // Glass slab top-left position inside backdrop texture, px
    vec2 uMouse;           // Cursor position relative to glass slab top-left, px
    vec2 uRipplePos;       // Click ripple origin relative to glass slab top-left, px
    float uPad;            // Padding around glass slab for soft drop shadow, px
    float uBezel;          // Curved refracting bezel width, px
    float uThickness;      // Optical refraction lateral displacement strength, px
    float uDispersion;     // Chromatic RGB split factor along curved bezel
    float uBlurPx;         // Interior Gaussian blur radius, px
    float uMagnify;        // Subtle vertical slab lens magnification
    float uRim;            // Specular rim intensity (0..1.5)
    float uVibrancy;       // Backdrop color saturation boost (0.8..1.6)
    float uCornerRim;      // 1.0 = diagonal adaptive corner-light rim, 0.0 = full studio rim
    float uHover;          // Smooth 0..1 cursor hover weight
    float uRippleProgress; // 0..1 click caustic ripple animation progress (0 = idle)
    float uIsDark;         // 1.0 = dark theme, 0.0 = light theme
    float uShadow;         // Outer optical drop shadow intensity (0..1)
    float uGrain;          // Monochrome etched glass grain amplitude
};

layout(binding = 1) uniform sampler2D uBackdrop;

const int   TAPS   = 16;
const float GOLDEN = 2.39996323;

// Signed distance to a rounded rectangle with independent per-corner radii (TL, TR, BR, BL)
float sdRoundedBox4(vec2 p, vec2 hs, vec4 r) {
    float rad = (p.x > 0.0)
        ? ((p.y > 0.0) ? r.z : r.y)
        : ((p.y > 0.0) ? r.w : r.x);
    rad = clamp(rad, 0.0, min(hs.x, hs.y));
    vec2 d = abs(p) - (hs - vec2(rad));
    return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - rad;
}

// Analytical outward edge normal for per-corner rounded box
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

// Interleaved gradient noise for per-pixel disk rotation (eliminates banding/ghosts)
float ign(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

// Fine monochrome hash for triangular-distribution glass grain
float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

vec4 sampleBackdropLod(vec2 pSrc, float lod) {
    vec2 uv = pSrc / max(uSrcSize, vec2(1.0));
    return textureLod(uBackdrop, clamp(uv, vec2(0.0015), vec2(0.9985)), lod);
}

// Mipmap-accelerated golden-angle Gaussian disk blur with adaptive chromatic dispersion:
// - Flat glass interior (sub-pixel RGB split): 16 single-tap RGBA reads (3x faster GPU!)
// - Curved refracting bezel: full 3-channel RGB dispersion along Snell's Law offset
vec3 refractedBlur(vec2 pSrc, vec2 disp, float dispSplit, float blurRad) {
    float R   = max(blurRad, 0.45) * 1.45;
    float gap = R * sqrt(3.14159265 / float(TAPS));
    float lod = clamp(log2(max(gap, 1.0)) + 0.30, 0.0, 5.5);
    float rot = ign(gl_FragCoord.xy) * 6.2831853;

    vec3 acc = vec3(0.0);
    float wsum = 0.0;
    bool splitChannels = (length(disp) * abs(dispSplit)) >= 0.18;

    if (!splitChannels) {
        vec2 basePos = pSrc + disp;
        for (int i = 0; i < TAPS; ++i) {
            float fi = float(i) + 0.5;
            float r  = sqrt(fi / float(TAPS));
            float a  = fi * GOLDEN + rot;
            float w  = exp(-2.15 * r * r);
            vec2  o  = vec2(cos(a), sin(a)) * (r * R);
            acc  += sampleBackdropLod(basePos + o, lod).rgb * w;
            wsum += w;
        }
    } else {
        vec2 dR = disp * (1.0 + dispSplit);
        vec2 dG = disp;
        vec2 dB = disp * (1.0 - dispSplit);

        for (int i = 0; i < TAPS; ++i) {
            float fi = float(i) + 0.5;
            float r  = sqrt(fi / float(TAPS));
            float a  = fi * GOLDEN + rot;
            float w  = exp(-2.15 * r * r);
            vec2  o  = vec2(cos(a), sin(a)) * (r * R);

            vec3 c;
            c.r = sampleBackdropLod(pSrc + o + dR, lod).r;
            c.g = sampleBackdropLod(pSrc + o + dG, lod).g;
            c.b = sampleBackdropLod(pSrc + o + dB, lod).b;
            acc  += c * w;
            wsum += w;
        }
    }
    return acc / max(wsum, 0.0001);
}

void main() {
    vec2 pItem = qt_TexCoord0 * uItemSize;
    vec2 pGlass = pItem - vec2(uPad);
    vec2 hs = max(uGlassSize * 0.5, vec2(1.0));

    // Extend SDF outward on monitor-attached edges so those sides melt seamlessly with zero rim/bezel
    float extL = uAttached.x * 96.0;
    float extR = uAttached.y * 96.0;
    float extT = uAttached.z * 96.0;
    float extB = uAttached.w * 96.0;
    vec2 boxMin = vec2(-extL, -extT);
    vec2 boxMax = uGlassSize + vec2(extR, extB);
    vec2 boxCenter = (boxMin + boxMax) * 0.5;
    vec2 hsEff = max((boxMax - boxMin) * 0.5, vec2(1.0));
    vec2 qEff = pGlass - boxCenter;
    vec2 qLocal = pGlass - hs;

    float sd = sdRoundedBox4(qEff, hsEff, uRadii);
    // Clip cleanly to visible slab bounds when an edge is monitor-attached
    float clipBound = max(max(-pGlass.x, pGlass.x - uGlassSize.x), max(-pGlass.y, pGlass.y - uGlassSize.y));
    float sdClip = max(sd, clipBound);
    float cov = clamp(0.5 - sdClip, 0.0, 1.0);

    // Soft outer optical drop shadow (capped <= 0.24 alpha so Hyprland ignore_alpha=0.30 ignores it!)
    float shadow = 0.0;
    if (uShadow > 0.005 && uPad > 0.5) {
        float sds = sdRoundedBox4(qEff - vec2(0.0, 2.5), hsEff, uRadii);
        shadow = 0.24 * clamp(uShadow, 0.0, 1.0) * (1.0 - smoothstep(-1.5, uPad * 0.92, sds));
        // Suppress shadow outside attached screen edges
        if (uAttached.x > 0.5 && pGlass.x < 0.0) shadow = 0.0;
        if (uAttached.y > 0.5 && pGlass.x > uGlassSize.x) shadow = 0.0;
        if (uAttached.z > 0.5 && pGlass.y < 0.0) shadow = 0.0;
        if (uAttached.w > 0.5 && pGlass.y > uGlassSize.y) shadow = 0.0;
    }

    if (sdClip > 0.85) {
        fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity;
        return;
    }

    // Inward distance & outward normal from free (non-attached) glass edges
    float t = max(-sd, 0.0);
    vec2 g = roundedBoxNormal4(qEff, hsEff, uRadii);

    // 1. 3D Convex 4th-order squircle bezel profile -> physical surface normal
    float bz = max(uBezel, 2.0);
    float u = clamp(t / bz, 0.0, 1.0);
    float om = 1.0 - u;
    float om4 = om * om * om * om;
    float slope = min((om * om * om) / pow(max(1.0 - om4, 0.001), 0.75), 6.5);
    vec3 N = normalize(vec3(g * slope, 1.0));

    // 2. Snell's Law refraction through optical crown glass (IOR n = 1.50)
    vec3 ray = refract(vec3(0.0, 0.0, -1.0), N, 1.0 / 1.50);
    vec2 disp = (ray.xy / max(-ray.z, 0.22)) * uThickness;

    // 3. Interactive optical caustic click ripple (radially bends backdrop + glowing crest!)
    float rippleGlow = 0.0;
    if (uRippleProgress > 0.001 && uRippleProgress < 0.999) {
        vec2 rv = pGlass - uRipplePos;
        float rDist = length(rv);
        float maxSpan = length(uGlassSize) * 0.72 + 24.0;
        float waveR = uRippleProgress * maxSpan;
        float waveBand = exp(-pow((rDist - waveR) / 22.0, 2.0));
        float env = sin(uRippleProgress * 3.14159265) * (1.0 - uRippleProgress * 0.45);
        vec2 rDir = (rDist > 0.001) ? (rv / rDist) : vec2(0.0);
        disp += rDir * waveBand * env * 11.0;
        rippleGlow = waveBand * env;
    }

    // Gentle vertical optical lens magnification across the slab
    vec2 pMagnified = vec2(
        pGlass.x,
        (pGlass.y - hs.y) * (1.0 - uMagnify) + hs.y
    );
    vec2 pSrc = uSrcOrigin + pMagnified;

    // Sharper clarity on the curved refracting lip, creamier blur in the interior
    float localBlur = uBlurPx * mix(0.32, 1.0, smoothstep(0.0, bz, t));

    vec3 col = refractedBlur(pSrc, disp, uDispersion, localBlur);

    // 4. Optical vibrancy & Material You crystal grading
    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(luma), col, clamp(uVibrancy, 0.7, 1.7));

    col = mix(col, uTintColor.rgb, clamp(uTintColor.a, 0.0, 0.78));
    col += mix(0.048, 0.018, uIsDark);

    // Apply subtle caustic light along click ripple crest
    if (rippleGlow > 0.001) {
        col += mix(vec3(1.0), uAccentColor.rgb, 0.30) * rippleGlow * (uIsDark > 0.5 ? 0.20 : 0.24);
    }

    // 5. Physical glass depth: top studio dome + subtle thick-glass absorption
    float ty = clamp((qLocal.y + hs.y) / max(uGlassSize.y, 1.0), 0.0, 1.0);
    col += (1.0 - ty) * mix(0.042, 0.030, uIsDark);
    col *= 1.0 - 0.11 * exp(-t / 6.0) * max(g.y, 0.0);
    col *= 1.0 - 0.09 * exp(-t / max(bz * 0.45, 1.5));

    // 6. Dynamic backdrop-tinted double specular rim + meniscus + optional Corner Light Rim
    vec3 rimCol = mix(vec3(0.96, 0.98, 1.0), clamp(col * 1.55 + vec3(0.18), 0.0, 1.0), 0.70);
    float act = clamp(uAccentColor.a, 0.0, 1.0);
    if (act > 0.01) {
        rimCol = mix(rimCol, clamp(uAccentColor.rgb * 1.25 + vec3(0.18), 0.0, 1.0), act * 0.75);
    }

    vec2 keyLight = normalize(vec2(-0.55, -0.83));
    float facing = dot(g, keyLight);
    float spec = pow(max(facing, 0.0), 1.55) + 0.55 * pow(max(-facing, 0.0), 2.15);

    float hair = exp(-t / 1.15);
    float wide = exp(-t / 5.2);
    float edgeHi = (hair * (0.18 + 0.82 * spec) + wide * 0.10 * (0.28 + spec)) * uRim;
    col += edgeHi * rimCol;

    // Secondary optical meniscus inside the curved bevel
    float mx = (t - bz * 0.48) / (bz * 0.22 + 1.0);
    float meniscus = exp(-mx * mx);
    col += meniscus * 0.075 * (0.35 + spec) * uRim * rimCol;

    // Outer razor crystal ring: Adaptive Corner Light Rim OR full directional studio ring
    float ring = 1.0 - smoothstep(0.45, 1.35, t);
    if (uCornerRim > 0.5) {
        // Diagonal Corner Light Rim (radiant at TL & BR corners, fades out smoothly toward TR & BL)
        float maxRad = max(max(uRadii.x, uRadii.y), max(uRadii.z, uRadii.w));
        float fall = max(maxRad * 3.0, min(uGlassSize.x, uGlassSize.y) * 0.55);
        float wTR = pow(clamp(1.0 - length(qLocal - vec2( hs.x, -hs.y)) / fall, 0.0, 1.0), 1.25);
        float wBL = pow(clamp(1.0 - length(qLocal - vec2(-hs.x,  hs.y)) / fall, 0.0, 1.0), 1.25);
        float cw = clamp(1.0 - max(wTR, wBL) + act * 0.5, 0.0, 1.0);
        float glow = exp(-t / 3.2) * 0.28;
        vec3 cornerCol = mix(clamp(col * 1.95 + vec3(0.20), 0.0, 1.0), rimCol, 0.35);
        col = mix(col, cornerCol, clamp((ring + glow) * cw * clamp(uRim * 0.90, 0.0, 1.0), 0.0, 0.92));
    } else {
        float ringFade = 0.42 + 0.58 * clamp(spec * 0.85 + act * 0.65, 0.0, 1.0);
        col = mix(col, rimCol, ring * ringFade * clamp(uRim * 0.72, 0.0, 0.88));
    }

    // 7. VisionOS cursor-reactive spotlight & specular rim glint
    if (uHover > 0.005) {
        float mouseDist = length(pGlass - uMouse);
        float spread = max(min(uGlassSize.x, uGlassSize.y) * 0.95, 58.0);
        float bodyGlint = exp(-pow(mouseDist / spread, 2.0)) * uHover;
        float edgeGlint = exp(-pow(mouseDist / 72.0, 2.0)) * hair * uHover;

        col += mix(vec3(1.0), uAccentColor.rgb, 0.18) * bodyGlint * (uIsDark > 0.5 ? 0.075 : 0.11);
        col += vec3(1.0) * edgeGlint * (uIsDark > 0.5 ? 0.42 : 0.48);
    }

    // 8. Triangular-distribution monochrome fine grain
    float gn = hash12(gl_FragCoord.xy) + hash12(gl_FragCoord.xy * 1.7 + 17.0) - 1.0;
    col += vec3(gn * uGrain);

    col = clamp(col, 0.0, 1.0);

    float aOut = cov + shadow * (1.0 - cov);
    fragColor = vec4(col * cov, aOut) * qt_Opacity;
}
