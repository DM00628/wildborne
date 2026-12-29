shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "storybook.gdshaderinc"
// COLOR.a: 0 = rigid (bark, stone), 1 = leaf that sways and turns with the season.
uniform float sway = 0.12;
uniform float evergreen = 0.0;
varying float leaf;
varying vec3 wpos;
void vertex() {
	leaf = 1.0 - COLOR.a;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + w.x * 0.21 + w.z * 0.17;
	float s = leaf * sway * wind;
	VERTEX.x += (sin(t) + 0.5 * sin(t * 2.7 + VERTEX.y)) * s;
	VERTEX.z += cos(t * 0.8 + VERTEX.x) * s * 0.7;
	wpos = w;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float n = vnoise(wpos.xz * 1.7 + wpos.y * 1.3);
	c *= 0.82 + 0.34 * n;
	vec3 fall = mix(vec3(0.80, 0.42, 0.13), vec3(0.86, 0.62, 0.18), n) * (0.45 + 1.1 * c.g);
	c = mix(c, fall, leaf * autumn * (1.0 - evergreen) * 0.85);
	c *= 1.0 - 0.18 * wetness;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) { NORMAL = normalize(mix(NORMAL, -NORMAL, leaf)); }
	// Thin leaves catch a little sky so shaded canopies stay readable.
	EMISSION = c * leaf * 0.07 * (1.0 - night);
}
void light() {
	float d = smoothstep(0.22, 0.95, dot(NORMAL, LIGHT) * 0.5 + 0.5);
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.35;
	DIFFUSE_LIGHT += (d + back) * ATTENUATION * LIGHT_COLOR / PI;
}
