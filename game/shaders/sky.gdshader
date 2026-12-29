shader_type sky;
uniform vec3 top : source_color = vec3(0.25, 0.5, 0.75);
uniform vec3 horizon : source_color = vec3(0.8, 0.85, 0.8);
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 cloud_col : source_color = vec3(1.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float stars = 0.0;
uniform float cover = 0.45;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 c = mix(horizon, top, pow(y, 0.55));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 8.0) * 0.22 + pow(s, 64.0) * 0.35);
	c = mix(c, sun_col * 1.3, smoothstep(0.9975, 0.9985, s));
	vec3 m = normalize(vec3(-sun_dir.x, max(-sun_dir.y, 0.25), -sun_dir.z - 0.4));
	float md = dot(d, m);
	c = mix(c, vec3(0.93, 0.94, 0.86), smoothstep(0.9982, 0.9988, md) * stars);
	c += vec3(0.35, 0.42, 0.6) * pow(max(md, 0.0), 90.0) * 0.5 * stars;
	if (d.y > 0.02) {
		vec2 p = d.xz / (d.y + 0.18);
		vec2 g = p * 26.0; vec2 id = floor(g);
		float st = step(0.955, h21(id)) * (1.0 - smoothstep(0.02, 0.14, length(fract(g) - 0.5)));
		c += st * stars * (0.6 + 0.4 * sin(TIME * 2.0 + h21(id + 2.0) * 40.0));
		vec2 q = p * vec2(1.1, 1.7) + vec2(TIME * 0.008, 0.0);
		float n = vn(q) * 0.55 + vn(q * 2.3 + 5.0) * 0.3 + vn(q * 5.1) * 0.15;
		float cl = smoothstep(1.0 - cover, 1.0 - cover + 0.22, n);
		c = mix(c, cloud_col, cl * 0.75 * smoothstep(0.02, 0.25, d.y));
	}
	COLOR = c;
}
