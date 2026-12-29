shader_type spatial;
render_mode specular_disabled;
#include "storybook.gdshaderinc"
// UV = rest (z, y); UV2 = (rest x, part). COLOR.r = pale mask, .g = dark point mask, .b = kind.
uniform vec3 base_color : source_color = vec3(0.45, 0.33, 0.24);
uniform vec3 second_color : source_color = vec3(0.16, 0.12, 0.10);
uniform vec3 pale_color : source_color = vec3(0.93, 0.88, 0.80);
uniform vec3 eye_color : source_color = vec3(0.75, 0.80, 0.25);
uniform int pattern = 1; // 0 solid, 1 tabby, 2 spotted, 3 patched, 4 smoke-point
uniform float pale_amount = 1.0;
uniform float point_amount = 0.3;
uniform float pupil = 0.35;
uniform float hurt = 0.0;
varying vec3 rest;
varying float part;
void vertex() { rest = vec3(UV2.x, UV.y, UV.x); part = UV2.y; }
void fragment() {
	vec3 c = base_color;
	float glow = 0.0;
	if (COLOR.b > 0.8) {
		// Eye: UV carries disc coordinates in -1..1.
		vec2 e = UV;
		float r = length(e);
		c = mix(eye_color * 1.25, eye_color * 0.55, smoothstep(0.1, 1.0, r));
		float slit = length(e * vec2(1.0 / max(pupil, 0.08), 1.15));
		c = mix(vec3(0.015), c, smoothstep(0.82, 0.92, slit));
		c = mix(c, vec3(0.03), smoothstep(0.86, 0.96, r));
		float hi = 1.0 - smoothstep(0.15, 0.24, length(e - vec2(-0.28, 0.36)));
		c = mix(c, vec3(1.0), hi);
		glow = night * 0.55 * (1.0 - smoothstep(0.86, 0.96, r)) + hi * 0.4;
	} else if (COLOR.b > 0.3) {
		c = mix(vec3(0.66, 0.38, 0.36), second_color, 0.18);
	} else {
		float fur = vnoise(vec2(rest.z * 60.0, rest.y * 60.0 + rest.x * 40.0));
		float wob = vnoise(vec2(rest.z * 9.0 + rest.x * 5.0, rest.y * 9.0));
		float m = 0.0;
		if (pattern == 1) {
			float s = rest.z * 44.0 + sin(rest.y * 16.0) * 1.1 + wob * 2.2;
			if (part > 2.5) { s = abs(rest.x) * 62.0 + rest.y * 14.0 + wob; }
			else if (part > 1.5) { s = rest.z * 40.0; }
			else if (part > 0.5) { s = rest.y * 48.0 + wob * 1.5; }
			m = smoothstep(0.15, 0.55, sin(s));
			if (part < 0.5) { m = max(m * smoothstep(0.44, 0.60, rest.y), smoothstep(0.035, 0.015, abs(rest.x)) * step(0.6, rest.y)); }
			if (part > 2.5) { m *= smoothstep(0.85, 0.92, rest.y); }
		} else if (pattern == 2) {
			vec2 g = vec2(rest.z * 15.0 + rest.x * 4.0, rest.y * 15.0 + rest.x * 6.0);
			vec2 id = floor(g);
			vec2 o = vec2(hash21(id), hash21(id + 9.0)) * 0.4 + 0.3;
			m = (1.0 - smoothstep(0.20, 0.32, length(fract(g) - o))) * step(0.35, hash21(id + 3.0));
		} else if (pattern == 3) {
			float n = vnoise(vec2(rest.z * 5.5 + rest.x * 6.0 + 4.0, rest.y * 5.0 + rest.x * 3.0));
			m = smoothstep(0.50, 0.56, n);
		} else if (pattern == 4) {
			m = clamp(COLOR.g * 1.3 + smoothstep(0.58, 0.72, rest.y) * 0.25, 0.0, 1.0);
		}
		m = max(m, COLOR.g * point_amount);
		c = mix(base_color, second_color, m);
		c = mix(c, pale_color, clamp(COLOR.r * pale_amount, 0.0, 1.0));
		c *= 0.86 + 0.24 * fur;
	}
	c = mix(c, vec3(0.75, 0.16, 0.12), hurt * 0.6);
	c *= 1.0 - 0.15 * wetness;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * glow + c * rim * 0.28 + mix(vec3(0.0), vec3(0.10, 0.15, 0.26), night * rim);
}
void light() {
	float d = smoothstep(0.25, 0.85, dot(NORMAL, LIGHT) * 0.5 + 0.5);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
