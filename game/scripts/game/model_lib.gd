class_name ModelLib
## Kenney Watercraft Kit (CC0) modellerini yükler ve sim ölçülerine oturtur.
## Kenney modellerinde baş +Z yönündedir; oyunda ileri +X olduğu için 90° çevrilir.

static var _cache := {}

static func scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

## Modeli verilen uzunluk (ileri) × genişlik (yan) ölçüsüne getirip ileri +X olacak şekilde döndürür.
static func fit(path: String, length: float, width: float, height_scale := -1.0) -> Node3D:
	var inst: Node3D = scene(path).instantiate()
	var aabb := _aabb(inst)
	var sx := width / maxf(aabb.size.x, 0.01)
	var sz := length / maxf(aabb.size.z, 0.01)
	var sy := (sx + sz) * 0.5 if height_scale < 0.0 else height_scale
	var pivot := Node3D.new()
	pivot.rotation.y = PI * 0.5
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
		(c as GeometryInstance3D).transparency = 1.0 - alpha
