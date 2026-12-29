shader_type spatial;
render_mode specular_disabled;
#include "storybook.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// Two scales of brush-like mottling keep the ground from reading flat.
	float a = vnoise(wpos.xz * vec2(0.55, 0.8));
	float b = vnoise(wpos.xz * vec2(3.1, 2.3) + a * 2.0);
	vec3 c = COLOR.rgb * (0.80 + 0.26 * a + 0.16 * b);
	c = mix(c, c * vec3(1.16, 0.98, 0.62), autumn * 0.55 * COLOR.a);
	c *= 1.0 - 0.28 * wetness;
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float d = smoothstep(0.32, 0.95, dot(NORMAL, LIGHT) * 0.5 + 0.5);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
