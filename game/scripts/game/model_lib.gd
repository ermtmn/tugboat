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

## Saydamlık (hayalet, sis) için tüm modeli soluklaştırır.
static func set_fade(n: Node, alpha: float) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := c as GeometryInstance3D
		if gi.material_override is ShaderMaterial or (gi is MeshInstance3D and (gi as MeshInstance3D).get_surface_override_material(0) is ShaderMaterial):
			gi.set_instance_shader_parameter("fade", alpha)
		else:
			gi.transparency = 1.0 - alpha
