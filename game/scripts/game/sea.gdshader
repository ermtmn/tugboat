shader_type spatial;
render_mode unshaded;
uniform float time_s = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float w = sin(p.x * 0.35 + time_s * 1.2) * 0.5 + sin(p.y * 0.42 - time_s * 0.9) * 0.5;
	float w2 = sin(p.x * 0.6 + sin(p.y * 0.5 + time_s) * 2.0 + time_s * 1.5) * sin(p.y * 0.7 - time_s);
	vec3 deep = vec3(0.10, 0.52, 0.72);
	vec3 light = vec3(0.22, 0.70, 0.84);
	vec3 col = mix(deep, light, 0.5 + 0.25 * w);
	col += vec3(0.12) * smoothstep(0.97, 1.0, w2);
	ALBEDO = col;
}
