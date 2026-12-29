shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float amount = 0.0;
uniform vec3 center = vec3(0.0);
varying float a;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 p = o;
	p.y -= TIME * 17.0;
	p = center + mod(p - center, vec3(26.0, 14.0, 26.0)) - vec3(13.0, 4.0, 13.0);
	vec4 v = VIEW_MATRIX * vec4(p + vec3(0.0, VERTEX.y, 0.0), 1.0);
	v.x += VERTEX.x;
	POSITION = PROJECTION_MATRIX * v;
	a = step(fract(float(INSTANCE_ID) * 0.618), amount);
}
void fragment() { ALBEDO = vec3(0.72, 0.82, 0.90); ALPHA = a * 0.30; }
