#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uRadius;
uniform float uIsDark;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 res = max(uSize, vec2(1.0));
  vec2 px = FlutterFragCoord().xy;
  vec2 uv = px / res;

  vec2 center = res * 0.5;
  vec2 halfSize = res * 0.5;
  float r = min(uRadius, min(halfSize.x, halfSize.y));
  float dist = sdRoundedBox(px - center, halfSize, r);

  if (dist > 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  // Specular curved bezel + liquid prismatic edge
  float edgeGlow = smoothstep(-5.0, -0.5, dist) * (1.0 - smoothstep(-0.5, 0.5, dist));
  float topSheen = pow(max(0.0, 1.0 - uv.y * 1.65), 2.2) * (0.20 + 0.14 * (1.0 - uIsDark));
  float cornerGlint = pow(max(0.0, 1.0 - length(uv - vec2(0.14, 0.12))), 3.5) * 0.24;

  vec3 prism = mix(
    vec3(0.38, 0.68, 1.0),
    vec3(0.75, 0.52, 1.0),
    uv.x
  );

  vec3 rgb = mix(vec3(1.0), prism, 0.35);
  float alpha = clamp(edgeGlow * 0.35 + topSheen + cornerGlint, 0.0, 0.55);
  fragColor = vec4(rgb * alpha, alpha);
}
