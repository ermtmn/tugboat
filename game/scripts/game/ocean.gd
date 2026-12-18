class_name Ocean
## Deniz dalgaları (Catch & Capital G3.Ocean.setWaves, liman/sakin ayarı). Shader ile aynı formül;
## teknelerin dalgayla inip kalkması ve yalpası buradan hesaplanır.

static var waves: Array = []     ## [dx, dz, A, L]
static var q := 0.36
static var amp := 0.1
static var time := 0.0

static func setup(force := 2.0, dir := 0.6, calm := true) -> void:
	var k := 0.25 if calm else 1.0
	var a := (0.1 + force * 0.15) * k
	q = clampf(0.35 + force * 0.06, 0.35, 0.85) * (0.6 if calm else 1.0)
	var base := [[16, 1, 0], [10, 0.6, 0.6], [6.5, 0.35, -0.7], [4.2, 0.2, 1.2], [3, 0, -1.4], [2, 0, 2]] if calm \
		else [[34, 1, 0], [21, 0.62, 0.45], [13.5, 0.4, -0.5], [8.2, 0.22, 0.9], [5.6, 0.08, -1.1], [3.2, 0, 1.6]]
	waves.clear()
	for b in base:
		var ang: float = dir + b[2]
		waves.append([cos(ang), sin(ang), a * b[1], float(b[0])])
	amp = waves[0][2] + waves[1][2]

static func apply(mat: ShaderMaterial) -> void:
	var arr: Array[Vector4] = []
	for w in waves:
		arr.append(Vector4(w[0], w[1], w[2], w[3]))
	mat.set_shader_parameter("uW", arr)
	mat.set_shader_parameter("uQ", q)
	mat.set_shader_parameter("uAmp", amp)
	mat.set_shader_parameter("uWN", load("res://assets/cc_tex/water_n.jpg"))

static func height(x: float, z: float) -> float:
	var y := 0.0
	for i in waves.size():
		var w: Array = waves[i]
		if w[2] <= 0.0:
			continue
		var kk := TAU / float(w[3])
		y += float(w[2]) * sin(kk * (w[0] * x + w[1] * z) - sqrt(9.8 * kk) * time + i * 1.7)
	return y

## Teknenin boyuna ve enine eğimi (rad): [pitch, roll]
static func tilt(x: float, z: float, heading: float, length: float, width: float) -> Vector2:
	var f := Vector2.from_angle(heading)
	var s := f.orthogonal()
	var hb := height(x + f.x * length * 0.5, z + f.y * length * 0.5)
	var hs := height(x - f.x * length * 0.5, z - f.y * length * 0.5)
	var hl := height(x + s.x * width * 0.5, z + s.y * width * 0.5)
	var hr := height(x - s.x * width * 0.5, z - s.y * width * 0.5)
	return Vector2(atan2(hb - hs, length), atan2(hl - hr, width))
