class_name MeshUtil
## Prosedürel basit modeller (geçici görseller; sanat Faz 4'te gelir).

static func mat(color: Color, rough := 0.7, emission := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
	if color.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## 2D çokgeni (x = ileri, y = yan) y0..y1 yüksekliği arasında yükseltir. Çokgen saat yönünün tersine verilmeli.
static func extrude(poly: PackedVector2Array, y0: float, y1: float, material: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	# üst yüz (yelpaze)
	for i in range(1, n - 1):
		for p in [poly[0], poly[i], poly[i + 1]]:
			st.add_vertex(Vector3(p.x, y1, p.y))
	# yan yüzler
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var a0 := Vector3(a.x, y0, a.y)
		var a1 := Vector3(a.x, y1, a.y)
		var b0 := Vector3(b.x, y0, b.y)
		var b1 := Vector3(b.x, y1, b.y)
		for v in [a0, b0, b1, a0, b1, a1]:
			st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, material)
	return m

static func box(size: Vector3, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = material
	mi.mesh = bm
	mi.position = pos
	return mi

static func cylinder(radius: float, height: float, material: Material, pos := Vector3.ZERO, segments := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	cm.material = material
	mi.mesh = cm
	mi.position = pos
	return mi

static func sphere(radius: float, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	sm.material = material
	mi.mesh = sm
	mi.position = pos
	return mi

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

static var _shaders := {}

## Aynı kod için tek Shader (8 teknenin her biri kendi kopyasını derlemesin: maç açılışı hızlanır)
static func shader(code: String) -> Shader:
	if not _shaders.has(code):
		var sh := Shader.new()
		sh.code = code
		_shaders[code] = sh
	return _shaders[code]
