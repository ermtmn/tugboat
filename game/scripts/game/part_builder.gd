class_name PartBuilder
## Köşe renkli küçük parçaları tek ağda toplar (tek malzeme = tek çizim çağrısı). ADR-0040.

var st := SurfaceTool.new()
static var _mat: StandardMaterial3D

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.55
		_mat.metallic = 0.1
	return _mat

func _add(m: PrimitiveMesh, x: Transform3D, col: Color) -> void:
	var arr := m.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var nb := x.basis.inverse().transposed()
	for i in idx:
		st.set_color(col)
		st.set_normal((nb * ns[i]).normalized())
		st.add_vertex(x * vs[i])

func box(c: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(m, Transform3D(Basis.from_euler(rot), c), col)

func cyl(c: Vector3, r0: float, r1: float, h: float, col: Color, rot := Vector3.ZERO, seg := 10) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = seg
	m.rings = 0
	_add(m, Transform3D(Basis.from_euler(rot), c), col)

## İki nokta arasında çubuk
func rod(a: Vector3, b: Vector3, r: float, col: Color, seg := 6) -> void:
	var d := b - a
	var y := d.normalized()
	var s := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r
	m.height = d.length()
	m.radial_segments = seg
	m.rings = 0
	_add(m, Transform3D(Basis(s, y, s.cross(y)), (a + b) * 0.5), col)

func ball(c: Vector3, r: float, col: Color, sc := Vector3.ONE) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 5
	_add(m, Transform3D(Basis.from_scale(sc), c), col)

func ring(c: Vector3, r_in: float, r_out: float, col: Color, rot := Vector3.ZERO) -> void:
	var m := TorusMesh.new()
	m.inner_radius = r_in
	m.outer_radius = r_out
	m.rings = 14
	m.ring_segments = 6
	_add(m, Transform3D(Basis.from_euler(rot), c), col)

func commit() -> ArrayMesh:
	var m := st.commit()
	m.surface_set_material(0, material())
	return m

func node(n: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = commit()
	return mi
