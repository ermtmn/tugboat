// Catch & Capital denizi: 6 Gerstner dalgası, dalga normal dokusu, köpük, Fresnel gökyüzü yansıması, tekne izleri.
// Kaynak: catch-and-capital src/ui/g3d.js OCEAN_VS / OCEAN_FS
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float uT = 0.0;
uniform float uQ = 0.36;
uniform vec4 uW[6];
uniform float uAmp = 0.1;
uniform vec3 uSun = vec3(0.3, 0.8, 0.5);
uniform vec3 uSunCol = vec3(2.6, 2.4, 2.2);
uniform vec3 uDeep : source_color = vec3(0.02, 0.2, 0.29);
uniform vec3 uShal : source_color = vec3(0.1, 0.55, 0.6);
uniform vec3 uSkyTop : source_color = vec3(0.32, 0.52, 0.78);
uniform vec3 uSkyHor : source_color = vec3(0.75, 0.84, 0.92);
uniform float uCalm = 1.0;
uniform sampler2D uWN : filter_linear_mipmap, repeat_enable;
uniform vec4 uBoats[8];   // x, z, heading (rad, +x ileri), hız
uniform int uBN = 0;

varying vec3 vW;
varying vec3 vN;
varying float vH;
varying float vJ;

void vertex() {
	vec2 xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 p = vec3(xz.x, 0.0, xz.y);
	vec3 n = vec3(0.0, 1.0, 0.0);
	float jac = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 D = uW[i].xy; float A = uW[i].z; float L = uW[i].w;
		if (A <= 0.0) continue;
		float k = 6.2831853 / L; float w = sqrt(9.8 * k);
		float ph = k * dot(D, xz) - w * uT + float(i) * 1.7;
		float Cc = cos(ph); float S = sin(ph);
		p.x += uQ * A * D.x * Cc; p.z += uQ * A * D.y * Cc; p.y += A * S;
		n.x -= D.x * k * A * Cc; n.z -= D.y * k * A * Cc; n.y -= uQ * k * A * S; jac += uQ * k * A * S;
	}
	vH = p.y; vN = n; vJ = jac;
	p.y += MODEL_MATRIX[3].y;
	vW = p;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; } return s; }

vec3 sky(vec3 r) {
	float t = clamp(r.y, 0.0, 1.0);
	return mix(uSkyHor, uSkyTop, pow(t, 0.6));
}

void fragment() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 v = normalize(cam - vW);
	float dist = length(cam - vW);
	vec3 n = normalize(vN);
	vec2 q = vW.xz * 0.32 + vec2(uT * 0.22, uT * 0.15); float e = 0.07;
	float b0 = fbm(q); float bx = fbm(q + vec2(e, 0.0)); float bz = fbm(q + vec2(0.0, e));
	float det = exp(-dist / 80.0) * (1.0 - uCalm * 0.85);
	vec3 w1 = texture(uWN, vW.xz * 0.045 + vec2(uT * 0.012, uT * 0.007)).xyz * 2.0 - 1.0;
	vec3 w2 = texture(uWN, vW.xz * 0.13 - vec2(uT * 0.021, -uT * 0.015)).xyz * 2.0 - 1.0;
	vec3 w3 = texture(uWN, vW.xz * 0.41 + vec2(uT * 0.04, uT * 0.03)).xyz * 2.0 - 1.0;
	vec2 rip = (w1.xy * 0.9 + w2.xy * 0.6 + w3.xy * 0.35 * exp(-dist / 30.0));
	n = normalize(n + (vec3(rip.x, 0.0, rip.y) * 0.55 + vec3(b0 - bx, 0.0, b0 - bz) * 0.6) * max(det, 0.35));
	float hN = clamp(vH / (uAmp * 1.6 + 0.01) * 0.5 + 0.5, 0.0, 1.0);
	vec3 base = mix(uDeep, uShal, pow(hN, 1.7) * 0.7);
	vec3 sunD = normalize(uSun);
	float sss = pow(max(dot(v, -sunD) * 0.5 + 0.5, 0.0), 4.0) * hN; base += uShal * sss * 0.9;
	vec3 r = reflect(-v, n); r.y = abs(r.y);
	float fr = 0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	vec3 col = mix(base, sky(r), clamp(fr, 0.0, 1.0) * 0.92);
	float sp = max(dot(r, sunD), 0.0);
	col += uSunCol * (pow(sp, 600.0) * 14.0 + pow(sp, 60.0) * 0.35);
	float fn = fbm(vW.xz * 0.55 + uT * 0.27);
	float foam = smoothstep(0.6, 1.1, vJ + fn * 0.55) * (1.0 - uCalm);
	foam += smoothstep(0.8, 1.0, hN) * smoothstep(0.45, 0.85, fn) * 0.55 * (1.0 - uCalm);
	// tekne izleri (kıç dalgası ve V izi)
	for (int i = 0; i < 8; i++) {
		if (i >= uBN) break;
		vec4 B = uBoats[i];
		if (B.w < 0.3) continue;
		vec2 rel = vW.xz - B.xy;
		float ch = cos(B.z); float sh = sin(B.z);
		float fwd = rel.x * ch + rel.y * sh;     // teknenin ilerisi
		float lat = -rel.x * sh + rel.y * ch;
		float back = -fwd - 2.5;
		if (back > -1.0) {
			float wdt = 1.0 + max(back, 0.0) * 0.34;
			float edge = abs(abs(lat) - wdt * 0.9);
			float wk = (smoothstep(wdt * 0.6, 0.0, abs(lat)) * 0.35 + smoothstep(0.7, 0.0, edge) * 0.45)
				* exp(-max(back, 0.0) / (3.0 + B.w * 0.9)) * smoothstep(0.42, 0.8, fn + 0.2) * smoothstep(-1.0, 0.5, back);
			foam += wk * min(1.0, B.w / 3.0);
		}
		// bordada köpük
		float d2 = length(vec2(max(abs(fwd) - 3.0, 0.0), max(abs(lat) - 1.2, 0.0)));
		foam += smoothstep(0.6, 0.0, d2) * smoothstep(0.45, 0.85, fn + 0.15) * 0.3 * min(1.0, B.w / 4.0);
	}
	foam = clamp(foam, 0.0, 1.0);
	col = mix(col, vec3(0.9, 0.94, 0.96) + uSunCol * 0.08, foam * 0.85);
	ALBEDO = col;
}
