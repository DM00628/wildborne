shader_type spatial;
render_mode specular_disabled, cull_disabled, unshaded;
#include "storybook.gdshaderinc"
uniform vec3 light_col = vec3(1.0);
void fragment() {
	vec2 p = vec2(UV.x * 14.0, UV.y * 1.7 - TIME * 1.5);
	float n = vnoise(p) * 0.6 + vnoise(p * vec2(2.3, 1.2) + 3.0) * 0.4;
	vec3 c = mix(vec3(0.36, 0.62, 0.68), vec3(0.93, 0.98, 1.0), smoothstep(0.35, 0.75, n));
	ALBEDO = c * light_col;
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	ALPHA = edge * (0.55 + 0.4 * n);
}
