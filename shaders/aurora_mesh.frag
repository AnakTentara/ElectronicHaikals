#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uIsDark;

out vec4 fragColor;

float blob(vec2 uv, vec2 center, float radius) {
  float d = length(uv - center);
  return smoothstep(radius, 0.0, d);
}

void main() {
  vec2 res = max(uSize, vec2(1.0));
  vec2 uv = FlutterFragCoord().xy / res;
  float aspect = res.x / res.y;
  vec2 p = vec2(uv.x * aspect, uv.y);

  float t = uTime * 0.35;

  vec2 c1 = vec2((0.25 + 0.18 * sin(t * 0.9)) * aspect, 0.22 + 0.14 * cos(t * 0.7));
  vec2 c2 = vec2((0.78 + 0.16 * cos(t * 0.8)) * aspect, 0.34 + 0.18 * sin(t * 1.1));
  vec2 c3 = vec2((0.45 + 0.22 * sin(t * 0.6 + 2.0)) * aspect, 0.78 + 0.14 * cos(t * 0.85));
  vec2 c4 = vec2((0.18 + 0.15 * cos(t * 1.05 + 1.2)) * aspect, 0.68 + 0.16 * sin(t * 0.75));

  float w1 = blob(p, c1, 0.85);
  float w2 = blob(p, c2, 0.90);
  float w3 = blob(p, c3, 0.95);
  float w4 = blob(p, c4, 0.78);

  vec3 baseDark = vec3(0.0235, 0.0314, 0.0784); // #060814
  vec3 baseLight = vec3(0.956, 0.965, 0.984);   // #F4F6FA

  vec3 blue = vec3(0.231, 0.510, 0.965);   // #3B82F6
  vec3 purple = vec3(0.545, 0.361, 0.965); // #8B5CF6
  vec3 teal = vec3(0.024, 0.714, 0.831);   // #06B6D4
  vec3 pink = vec3(0.925, 0.282, 0.600);   // #EC4899

  vec3 darkColor = baseDark;
  darkColor = mix(darkColor, blue, w1 * 0.44);
  darkColor = mix(darkColor, purple, w2 * 0.42);
  darkColor = mix(darkColor, teal, w3 * 0.30);
  darkColor = mix(darkColor, pink, w4 * 0.22);

  vec3 lightColor = baseLight;
  lightColor = mix(lightColor, vec3(0.75, 0.85, 1.0), w1 * 0.52);
  lightColor = mix(lightColor, vec3(0.86, 0.80, 1.0), w2 * 0.48);
  lightColor = mix(lightColor, vec3(0.74, 0.94, 0.98), w3 * 0.42);
  lightColor = mix(lightColor, vec3(0.99, 0.82, 0.92), w4 * 0.34);

  vec3 color = mix(lightColor, darkColor, clamp(uIsDark, 0.0, 1.0));
  fragColor = vec4(color, 1.0);
}
