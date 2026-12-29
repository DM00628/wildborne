shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// One draw call for a whole swarm. Instances wander on the GPU.
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.35);
uniform float amount = 1.0;
uniform float wander = 1.6;
uniform float blink = 1.0;
varying float a;
void vertex() {
	float id = float(INSTANCE_ID) * 1.618;
	vec3 o = MODEL_MATRIX[3].xyz;
	o += vec3(sin(TIME * 0.5 + id * 3.1), sin(TIME * 0.7 + id * 5.3) * 0.5, cos(TIME * 0.43 + id * 2.3)) * wander;
	a = mix(1.0, smoothstep(0.1, 0.9, sin(TIME * 1.6 + id * 7.0) * 0.5 + 0.5), blink) * amount;
	float s = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(o, 1.0) + vec4(VERTEX.xy * s, 0.0, 0.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float g = pow(max(1.0 - d, 0.0), 2.2) + smoothstep(0.25, 0.1, d);
	ALBEDO = tint * g * a;
	ALPHA = clamp(g * a, 0.0, 1.0);
}
