// Catch & Capital yüzey malzemesi: köşe rengi × nesne uzayında üç yönlü (triplanar) PBR doku.
// Kaynak: catch-and-capital src/ui/g3d.js texturize()
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D tC : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tN : filter_linear_mipmap, repeat_enable;
uniform sampler2D tR : filter_linear_mipmap, repeat_enable;
uniform float tS = 0.5;
uniform float tNS = 1.0;
uniform float tRep = 0.0;
uniform float tAmt = 1.0;
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform bool use_tex = true;
// hayalet/sis için ekran-kapısı saydamlığı (derinlik sıralaması gerektirmez, mobilde ucuz)
instance uniform float fade = 1.0;

varying vec3 vOP;
varying vec3 vON;

void vertex() {
	vOP = VERTEX;
	vON = NORMAL;
}

vec3 triW(vec3 n) { vec3 w = pow(abs(n), vec3(5.0)); return w / (w.x + w.y + w.z + 1e-5); }
#define TRI(t, p, w) (texture(t, (p).zy * tS) * (w).x + texture(t, (p).xz * tS) * (w).y + texture(t, (p).xy * tS) * (w).z)
vec3 triN(vec3 p, vec3 n, vec3 w) {
	vec3 a = texture(tN, p.zy * tS).xyz * 2.0 - 1.0;
	vec3 b = texture(tN, p.xz * tS).xyz * 2.0 - 1.0;
	vec3 c = texture(tN, p.xy * tS).xyz * 2.0 - 1.0;
	a.xy *= tNS; b.xy *= tNS; c.xy *= tNS;
	a = vec3(a.xy + n.zy, abs(a.z) * n.x);
	b = vec3(b.xy + n.xz, abs(b.z) * n.y);
	c = vec3(c.xy + n.xy, abs(c.z) * n.z);
	return normalize(a.zyx * w.x + b.xzy * w.y + c.xyz * w.z);
}

void fragment() {
	if (fade < 0.999) {
		vec2 q = mod(floor(FRAGCOORD.xy), 4.0);
		int i = int(q.x) + int(q.y) * 4;
		const float B[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
		float th = (B[i] + 0.5) / 16.0;
		if (fade < th) discard;
	}
	vec3 base = COLOR.rgb;
	float r = rough;
	if (use_tex) {
		vec3 on = normalize(vON);
		vec3 w = triW(on);
		vec3 c = TRI(tC, vOP, w).rgb;
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		base = (tRep > 0.0) ? mix(base * l * 2.0, c, tRep) : base * mix(vec3(1.0), c * (1.0 + 0.2 * (1.0 - tAmt)), tAmt);
		vec3 nobj = triN(vOP, on, w);
		vec3 nv = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(nobj, 0.0))).xyz);
		NORMAL = FRONT_FACING ? nv : -nv;
		r = clamp(rough * mix(1.0, 0.35 + 1.3 * TRI(tR, vOP, w).r, tAmt), 0.04, 1.0);
	}
	if (!FRONT_FACING) base = mix(base, vec3(0.42, 0.3, 0.19), 0.45);
	ALBEDO = base;
	ROUGHNESS = r;
	METALLIC = metal;
}
