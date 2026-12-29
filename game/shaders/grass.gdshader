shader_type spatial;
render_mode specular_disabled, cull_disabled, shadows_disabled;
#include "storybook.gdshaderinc"
global uniform vec3 player_pos;
varying float tip;
void vertex() {
	tip = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.7 + w.x * 0.35 + w.z * 0.28;
	vec2 bend = vec2(sin(t), cos(t * 0.7)) * 0.10 * wind;
	vec2 away = w.xz - player_pos.xz;
	float d = length(away);
	bend += (away / max(d, 0.05)) * (1.0 - smoothstep(0.2, 1.3, d)) * 0.45;
	w.xz += bend * tip * tip;
	w.y -= dot(bend, bend) * tip * 0.6;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	vec3 c = COLOR.rgb * mix(0.55, 1.18, tip);
	c = mix(c, vec3(0.72, 0.52, 0.20) * mix(0.5, 1.1, tip), autumn * 0.6);
	ALBEDO = c * (1.0 - 0.2 * wetness);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
void light() {
	float d = smoothstep(0.32, 0.95, dot(NORMAL, LIGHT) * 0.5 + 0.5);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
