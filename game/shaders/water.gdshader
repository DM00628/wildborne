shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_always;
#include "storybook.gdshaderinc"
// UV.x = depth in metres, UV.y = distance downstream.
uniform vec3 deep : source_color = vec3(0.05, 0.22, 0.27);
uniform vec3 shallow : source_color = vec3(0.24, 0.52, 0.48);
uniform vec3 sky_tint : source_color = vec3(0.62, 0.78, 0.86);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(TIME * 1.4 + wpos.x * 0.7 + wpos.z * 0.5) * 0.03;
}
void fragment() {
	float depth = UV.x;
	vec2 flow = vec2(wpos.x, wpos.z - TIME * 1.5);
	float r = vnoise(flow * vec2(1.3, 0.45)) + 0.5 * vnoise(flow * vec2(3.2, 1.1) + 7.0);
	vec3 c = mix(shallow, deep, smoothstep(0.1, 1.7, depth));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = mix(c, sky_tint, clamp(fres * 0.65, 0.0, 0.7));
	// Brushed highlights that travel with the current, plus a lapping shoreline.
	float streak = smoothstep(0.98, 1.08, r);
	float lap = smoothstep(0.34, 0.0, depth + 0.13 * sin(TIME * 1.3 + r * 6.0));
	c = mix(c, vec3(0.86, 0.95, 0.93), clamp(streak * 0.38 + lap * 0.6, 0.0, 0.85));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	ALPHA = clamp(smoothstep(-0.05, 0.9, depth) * 0.55 + 0.38 + streak * 0.2, 0.0, 0.96);
}
void light() { DIFFUSE_LIGHT += (0.35 + 0.65 * clamp(LIGHT.y + 0.5, 0.0, 1.0)) * LIGHT_COLOR * 0.75 / PI; }
