class_name ModelLib
## Catch & Capital'dan dışa aktarılan modelleri yükler ve sim ölçülerine oturtur.
## C&C teknelerinde baş +Z yönündedir; oyunda ileri +X olduğu için 90° çevrilir.

static var _cache := {}

static func scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

## Modeli verilen uzunluk (ileri) × genişlik (yan) ölçüsüne getirip ileri +X olacak şekilde döndürür.
static func fit(path: String, length: float, width: float, height_scale := -1.0, long_axis_z := true) -> Node3D:
	var inst: Node3D = scene(path).instantiate()
	var aabb := _aabb(inst)
	var sx := (width if long_axis_z else length) / maxf(aabb.size.x, 0.01)
	var sz := (length if long_axis_z else width) / maxf(aabb.size.z, 0.01)
	var sy := (sx + sz) * 0.5 if height_scale < 0.0 else height_scale
	CCMaterials.apply(inst)
	var pivot := Node3D.new()
	pivot.rotation.y = PI * 0.5 if long_axis_z else 0.0
	inst.scale = Vector3(sx, sy, sz)
	inst.position = -Vector3(aabb.get_center().x * sx, 0.0, aabb.get_center().z * sz)
	pivot.add_child(inst)
	return pivot

static func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var a := mi.transform * mi.get_aabb()
		if first:
			box = a
			first = false
		else:
			box = box.merge(a)
	return box

## Liman modelindeki yazılı tabelaları (BALIK HALİ, AKARYAKIT …) kaldırır:
## dokulu, kalınlığı sıfır düz levhalar.
static func strip_signs(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var sz := mi.get_aabb().size
		if minf(sz.x, minf(sz.y, sz.z)) > 0.001:
			continue
		var m := mi.get_active_material(0)
		if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
			mi.queue_free()

## Liman içindeki beton iskeleyi (ve üstündeki babaları, usturmaçaları) kaldırır.
## İskele liman modelinin yerel koordinatlarında x 44,5–49,5, z −4,75–22,75 aralığındadır.
static func strip_pier(root: Node3D) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := Transform3D.IDENTITY
		var c: Node = mi
		while c != null and c != root:
			if c is Node3D:
				t = (c as Node3D).transform * t
			c = c.get_parent()
		var p := (t * mi.get_aabb()).get_center()
		if p.x > SimWorld.HARBOR_HW - 11.5 and p.x < SimWorld.HARBOR_HW - 6.5 and p.z > -4.75 and p.z < 22.75:
			mi.queue_free()

## Liman modelinin kendi (tabelasız) akaryakıt kulübesini siler (lobide yerine C&C'nin tabelalı kulübesi var; maçta hiç yok)
static func strip_fuel_kiosk(harbor: Node3D) -> void:
	var fx := SimWorld.HARBOR_HW * 0.42
	strip_region(harbor, AABB(Vector3(fx - 4.0, 1.85, -12.6), Vector3(8.0, 6.0, 4.3)))

## Birleşik ağlardan bir bölgeyi siler: ağırlık merkezi kutunun (liman yerel koordinatı) içinde kalan üçgenler atılır.
static func strip_region(root: Node3D, box: AABB) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var c: Node = mi
		while c != null and c != root:
			if c is Node3D:
				t = (c as Node3D).transform * t
			c = c.get_parent()
		if not (t * mi.get_aabb()).intersects(box):
			continue
		var src := mi.mesh
		var out := ArrayMesh.new()
		var changed := false
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(verts.size())
				for k in verts.size():
					idx[k] = k
			var keep := PackedInt32Array()
			for k in range(0, idx.size(), 3):
				var cen := t * ((verts[idx[k]] + verts[idx[k + 1]] + verts[idx[k + 2]]) / 3.0)
				if box.has_point(cen):
					changed = true
					continue
				keep.append(idx[k])
				keep.append(idx[k + 1])
				keep.append(idx[k + 2])
			if keep.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
		if changed:
			mi.mesh = out

## Römorkörün bordasına adını (dile göre, Türkçe harflerle) yazar ve bayrağını takar.
## Modeldeki "NamePlate_*_w###_h##" yer işaretleri ve "FlagCloth" örtüsü kullanılır.
## Gövde boyası (ADR-0036): hull_f ağındaki koyu lacivert borda rengini seçilen boyayla değiştirir
## (kırmızı karina ve sarı şerit kalır). "klasik" = modelin kendi rengi.
const PAINT_SHADER := """
shader_type spatial;
uniform vec4 paint : source_color = vec4(0.6, 0.1, 0.1, 1.0);
uniform float rough = 0.6;
void fragment() {
	vec3 c = COLOR.rgb;
	float k = 1.0 - smoothstep(0.02, 0.05, distance(c, vec3(0.01, 0.04, 0.09)));
	ALBEDO = mix(c, paint.rgb, k);
	ROUGHNESS = rough;
}
"""
static var _paint_shader: Shader

static func set_paint(root: Node, paint_id: String) -> void:
	var p := Economy.paint(paint_id)
	for m in root.find_children("hull_f*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		if p[0] == "klasik":
			mi.material_override = null
			continue
		if _paint_shader == null:
			_paint_shader = Shader.new()
			_paint_shader.code = PAINT_SHADER
		var sm := ShaderMaterial.new()
		sm.shader = _paint_shader
		sm.set_shader_parameter("paint", p[2])
		var base = mi.get_active_material(0)
		if base is BaseMaterial3D:
			sm.set_shader_parameter("rough", base.roughness)
		mi.material_override = sm

## Akaryakıt kulübesinin tabelası ("AKARYAKIT"): Türkçe dışındaki dillerde "FUEL". Yalnız b_fuel.glb için çağrılır.
static func localize_signs(root: Node) -> void:
	if TranslationServer.get_locale().begins_with("tr"):
		return
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		for i in mi.mesh.get_surface_count():
			var mat = mi.get_active_material(i)
			if mat is BaseMaterial3D and mat.albedo_texture != null and mat.albedo_texture.get_width() == 1024 and mat.albedo_texture.get_height() == 256:
				var nm: BaseMaterial3D = mat.duplicate()
				nm.albedo_texture = load("res://assets/harbor/lobby/fuel_sign_en.png")
				mi.set_surface_override_material(i, nm)

static func dress(root: Node, country: String, hull_name := "") -> void:
	set_hull_name(root, hull_name)
	_flag(root, country)

## Bordadaki adı yazar/değiştirir (boşsa "RÖMORKÖR")
static func set_hull_name(root: Node, hull_name: String) -> void:
	var text := hull_name if hull_name != "" else Loc.up(TranslationServer.translate("RÖMORKÖR"))
	for n in root.find_children("NamePlate_*", "", true, false):
		for old in n.get_children():
			if old is Label3D:
				old.queue_free()
		var parts := String(n.name).split("_")
		var w := 4.0
		var h := 0.6
		for p in parts:
			if p.begins_with("w"):
				w = p.substr(1).to_float() / 100.0
			elif p.begins_with("h"):
				h = p.substr(1).to_float() / 100.0
		var l := Label3D.new()
		l.text = text
		l.font = UiTheme.bold()
		l.font_size = 96
		l.outline_size = 10
		l.outline_modulate = Color(1, 1, 1)
		l.modulate = Color(1, 1, 1)
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.double_sided = false
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var tw := UiTheme.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		l.pixel_size = minf(w * 0.85 / maxf(tw, 1.0), h * 0.9 / 96.0)
		l.position = Vector3(0, -h * 0.12, 0.04)   # Ö/Ü noktaları borda üst kenarında kalmasın
		n.add_child(l)

static func _flag(root: Node, country: String) -> void:
	var tex := Loc.flag_texture(country)
	for f in root.find_children("FlagCloth*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.85
		m.uv1_scale = Vector3(1, -1, 1)   # dışa aktarımda dikey ters
		m.uv1_offset = Vector3(0, 1, 0)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		(f as MeshInstance3D).material_override = m

## Saydamlık (hayalet, sis) için tüm modeli soluklaştırır.
static func set_fade(n: Node, alpha: float) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := c as GeometryInstance3D
		if gi.material_override is ShaderMaterial or (gi is MeshInstance3D and (gi as MeshInstance3D).get_surface_override_material(0) is ShaderMaterial):
			gi.set_instance_shader_parameter("fade", alpha)
		else:
			gi.transparency = 1.0 - alpha

## Durağan modeldeki ağları malzemesine göre birleştirir (ADR-0040): yüzlerce küçük çizim yerine malzeme başına bir.
## Aynalı (eksi ölçekli) parçalar ve tek başına kalanlar da doğru dönüşümle eklenir; konum/dönüş kökte kalır.
static func merge_static(root: Node3D) -> Node3D:
	var groups := {}
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			var fmt: int = (mi.mesh as ArrayMesh).surface_get_format(s) & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TANGENT)
			var k := "%d|%d|%d" % [mat.get_instance_id() if mat != null else 0, fmt, int(t.basis.determinant() < 0.0)]
			if not groups.has(k):
				groups[k] = {"st": SurfaceTool.new(), "mat": mat, "flip": t.basis.determinant() < 0.0}
			(groups[k].st as SurfaceTool).append_from(mi.mesh, s, t)
	var out := Node3D.new()
	out.name = root.name + "Merged"
	out.transform = root.transform
	for k in groups:
		var g: Dictionary = groups[k]
		var m: ArrayMesh = (g.st as SurfaceTool).commit()
		if g.flip:   # aynalama üçgen yönünü çevirir: geri çevir
			var arr := m.surface_get_arrays(0)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size(), 3):
				var q := idx[i]
				idx[i] = idx[i + 1]
				idx[i + 1] = q
			arr[Mesh.ARRAY_INDEX] = idx
			m = ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, g.mat)
		var mo := MeshInstance3D.new()
		mo.mesh = m
		out.add_child(mo)
	root.free()
	return out
