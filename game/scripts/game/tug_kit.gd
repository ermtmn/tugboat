class_name TugKit
## Römorkör sınıflarına ayrı siluet, geliştirme kademelerine göre görünen donanım ve güvertede kaptan (ADR-0040).
## Ölçüler Standart römorkörün ham uzayında (NORM diğer modelleri buna çevirir): x = yan (±3), y = yukarı (güverte ≈1, köprü üstü ≈4), z = boy (kıç −8, baş +8).

const STEEL := Color("5c6670")
const DARK := Color("1c2126")
const YELLOW := Color("f2b51d")
const RED := Color("c8322b")
const ORANGE := Color("ee6a1c")
const WHITE := Color("e9edf0")
const CHROME := Color("c9d2d9")
const GOLD := Color("ffc93a")

## Modellerin ham ölçüsü ÷ Standart'ınki (x, y kayması, z)
const NORM := {
	ShipClasses.LIGHT: [0.825, -0.1, 0.906],
	ShipClasses.STANDARD: [1.0, 0.0, 1.0],
	ShipClasses.HEAVY: [1.21, 0.25, 1.3125],
	ShipClasses.SUPPORT: [0.92, 0.0, 1.0],
}

static var _kits := {}
static var _hulls := {}

## fit() + sınıf silueti + donanım. Oyun, lobi ve seçim ekranı bunu kullanır.
static func build(cid: String, length: float, width: float, upg := {}) -> Node3D:
	var d: Dictionary = ShipClasses.DATA[cid]
	var pivot := ModelLib.fit(d.model, length, width)
	var inst: Node3D = pivot.get_child(0)
	_reshape(inst, cid)
	var key := "%s|%d|%d|%d" % [cid, int(upg.get("motor", 0)), int(upg.get("zirh", 0)), int(upg.get("vinc", 0))]
	if not _kits.has(key):
		_kits[key] = _kit(cid, upg)
	var mi := MeshInstance3D.new()
	mi.name = "KitParts"
	mi.mesh = _kits[key]
	var n: Array = NORM[cid]
	mi.position.y = n[1]
	mi.scale = Vector3(n[0], 1.0, n[2])
	inst.add_child(mi)
	return pivot

# ------------------------------------------------------------------ siluet

## Köşeyi sınıfa göre kaydırır
static func _warp(cid: String, v: Vector3) -> Vector3:
	match cid:
		ShipClasses.LIGHT:   # sivri baş, dar kıç, basık köprü üstü
			v.x *= 1.0 - 0.5 * smoothstep(1.0, 8.0, v.z) - 0.12 * smoothstep(-4.0, -8.0, v.z)
			if v.y > 2.0:
				v.y = 2.0 + (v.y - 2.0) * 0.68
		ShipClasses.HEAVY:   # küt baş, yüksek köprü üstü
			v.x *= 1.0 + 0.16 * smoothstep(3.0, 7.0, v.z)
			if v.y > 2.0:
				v.y = 2.0 + (v.y - 2.0) * 1.25
		ShipClasses.SUPPORT:   # köprü üstü başa yakın: kıçta geniş çalışma güvertesi
			if v.y > 2.05 and v.z > -3.6 and v.z < 3.2:
				v.x *= 0.88
	return v

static func _reshape(inst: Node3D, cid: String) -> void:
	if cid == ShipClasses.STANDARD:
		return
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not (mi.mesh is ArrayMesh) or CCMaterials.key_of(String(mi.name)) in ["Mesh", "FlagCloth"]:
			continue
		var k := "%s|%s" % [cid, mi.name]
		if not _hulls.has(k):
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != inst:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var nn: Array = NORM[cid]
			t = Transform3D(Basis.from_scale(Vector3(1.0 / nn[0], 1.0, 1.0 / nn[2])), Vector3(0, -nn[1], 0)) * t   # Standart uzayı
			var inv := t.affine_inverse()
			var out := ArrayMesh.new()
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for i in vs.size():
					vs[i] = inv * _warp(cid, t * vs[i])
				arr[Mesh.ARRAY_VERTEX] = vs
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				out.surface_set_material(s, mi.mesh.surface_get_material(s))
			_hulls[k] = out
		var ov := []
		for s in mi.mesh.get_surface_count():
			ov.append(mi.get_surface_override_material(s))
		mi.mesh = _hulls[k]
		for s in ov.size():
			mi.set_surface_override_material(s, ov[s])

# ------------------------------------------------------------------ donanım

static func _kit(cid: String, upg: Dictionary) -> ArrayMesh:
	var p := PartBuilder.new()
	match cid:
		ShipClasses.LIGHT: _light(p)
		ShipClasses.HEAVY: _heavy(p)
		ShipClasses.SUPPORT: _support(p)
		_: _standard(p)
	_motor(p, cid, clampi(int(upg.get("motor", 0)), 0, 5))
	_armor(p, cid, clampi(int(upg.get("zirh", 0)), 0, 5))
	_winch(p, cid, clampi(int(upg.get("vinc", 0)), 0, 5))
	_captain(p, Vector3(1.0 if cid != ShipClasses.LIGHT else 0.0, 1.45, 4.2))
	return p.commit()

static func _roof(cid: String) -> float:
	return {ShipClasses.LIGHT: 3.35, ShipClasses.HEAVY: 4.6}.get(cid, 4.05)

## Hafif: yarış şeridi, kıç kanadı, sivri burun
static func _light(p: PartBuilder) -> void:
	p.box(Vector3(0, 3.45, 0.0), Vector3(1.0, 0.12, 4.6), RED)
	for sx in [-1.0, 1.0]:
		p.rod(Vector3(sx * 1.9, 1.6, -5.4), Vector3(sx * 2.0, 3.9, -6.6), 0.13, WHITE)
	p.box(Vector3(0, 4.0, -6.7), Vector3(5.4, 0.16, 1.3), RED, Vector3(0.18, 0, 0))
	for sx in [-1.0, 1.0]:
		p.box(Vector3(sx * 2.7, 4.1, -6.7), Vector3(0.14, 0.7, 1.5), WHITE)
	p.box(Vector3(0, 2.1, 5.4), Vector3(0.7, 0.14, 3.6), RED)

## Standart: köprü üstünde mavi ışık barı
static func _standard(p: PartBuilder) -> void:
	p.box(Vector3(0, 4.15, -1.6), Vector3(2.6, 0.22, 0.4), Color("2f7fd0"))

## Ağır: iki iri baca, ikinci kaptan köşkü, başta itme tamponu
static func _heavy(p: PartBuilder) -> void:
	for sx in [-1.0, 1.0]:
		p.cyl(Vector3(sx * 1.75, 4.2, -3.3), 0.78, 0.7, 5.2, DARK, Vector3.ZERO, 14)
		p.cyl(Vector3(sx * 1.75, 5.5, -3.3), 0.79, 0.77, 0.9, RED, Vector3.ZERO, 14)
		p.cyl(Vector3(sx * 1.75, 6.85, -3.3), 0.8, 0.8, 0.18, STEEL, Vector3.ZERO, 14)
	p.box(Vector3(0, 5.25, 0.2), Vector3(2.9, 1.3, 2.4), WHITE)
	p.box(Vector3(0, 5.4, 0.2), Vector3(2.96, 0.55, 2.46), DARK)
	p.box(Vector3(0, 6.0, 0.2), Vector3(3.3, 0.18, 2.8), RED)
	for sx in [-1.5, 0.0, 1.5]:
		p.box(Vector3(sx, 1.5, 8.45), Vector3(1.15, 2.6, 0.9), DARK)
		p.box(Vector3(sx, 1.5, 8.93), Vector3(0.8, 2.0, 0.08), YELLOW)

## Destek: kıçta büyük vinç (kule, bom, halat, kanca)
static func _support(p: PartBuilder) -> void:
	var base := Vector3(0, 1.2, -5.9)
	p.cyl(base + Vector3(0, 0.3, 0), 1.25, 1.1, 0.8, STEEL, Vector3.ZERO, 14)
	p.box(base + Vector3(0, 1.4, 0), Vector3(1.7, 1.7, 1.7), ORANGE)
	p.box(base + Vector3(0.0, 1.6, 0.87), Vector3(1.2, 0.8, 0.06), DARK)
	var a := base + Vector3(0, 2.1, 0)
	var tip := Vector3(0, 8.6, 1.6)
	for sx in [-0.45, 0.45]:   # kafes bom
		p.rod(a + Vector3(sx, 0, 0), tip + Vector3(sx * 0.35, 0, 0), 0.15, ORANGE)
	p.rod(a + Vector3(0, 0.8, -0.3), tip, 0.12, ORANGE)
	for i in range(1, 8):
		var q := a.lerp(tip, i / 8.0)
		var w := lerpf(0.45, 0.16, i / 8.0)
		p.rod(q + Vector3(-w, 0, 0), q + Vector3(w, 0.35, 0.15), 0.07, ORANGE, 4)
	p.rod(tip, tip + Vector3(0, -2.4, 0), 0.05, DARK, 4)
	p.box(tip + Vector3(0, -2.6, 0), Vector3(0.45, 0.5, 0.45), YELLOW)
	p.box(base + Vector3(0, 1.5, -1.2), Vector3(1.8, 1.0, 0.8), DARK)   # karşı ağırlık

## Motor: her kademede köprü üstü arkasına bir krom egzoz; 5. kademe altın uçlu
static func _motor(p: PartBuilder, cid: String, lv: int) -> void:
	var y0 := 1.2
	var top := _roof(cid) + 0.5
	for i in lv:
		var x := (i - (lv - 1) * 0.5) * 0.62
		var h := top - y0 + 0.25 * (i % 2)
		p.cyl(Vector3(x, y0 + h * 0.5, -3.55), 0.2, 0.2, h, CHROME)
		p.cyl(Vector3(x, y0 + h + 0.05, -3.55), 0.27, 0.27, 0.35, GOLD if lv >= 5 else DARK)

## Gövde: her kademede iki bordaya birer çelik levha; 5. kademe sarı uyarı kenarlı
static func _armor(p: PartBuilder, cid: String, lv: int) -> void:
	for i in lv:
		var z := 3.1 - i * 2.05
		var hw := absf(_warp(cid, Vector3(2.95, 1.2, z)).x)
		for sx in [-1.0, 1.0]:
			p.box(Vector3(sx * (hw + 0.02), 2.05, z), Vector3(0.22, 0.62, 1.85), STEEL)
			p.box(Vector3(sx * (hw + 0.02), 2.4, z), Vector3(0.34, 0.14, 1.85), GOLD if lv >= 5 else YELLOW)

## Vinç: tamburun iki yanına büyüyen sarı flanş; 3. kademeden sonra ikinci tambur, 5'te altın
static func _winch(p: PartBuilder, cid: String, lv: int) -> void:
	if lv <= 0:
		return
	var z := -4.45
	var col := GOLD if lv >= 5 else YELLOW
	var r := 0.62 + 0.1 * lv
	var side := Vector3(0, 0, PI * 0.5)
	for sx in [-1.0, 1.0]:
		p.cyl(Vector3(sx * 1.05, 1.6, z), r, r, 0.16, col, side, 14)
	p.cyl(Vector3(0, 1.6, z), r * 0.72, r * 0.72, 2.0, Color("c9a062"), side, 12)
	if lv >= 3 and cid != ShipClasses.SUPPORT:
		for sx in [-1.0, 1.0]:
			p.cyl(Vector3(sx * 1.05, 1.5, -6.3), r * 0.8, r * 0.8, 0.16, col, side, 14)
		p.cyl(Vector3(0, 1.5, -6.3), r * 0.55, r * 0.55, 2.0, Color("c9a062"), side, 12)

## Baş güvertede turuncu yelekli kaptan
static func _captain(p: PartBuilder, at: Vector3) -> void:
	var o := at
	for sx in [-0.14, 0.14]:
		p.cyl(o + Vector3(sx, 0.35, 0), 0.12, 0.13, 0.7, Color("20304a"), Vector3.ZERO, 6)
	p.box(o + Vector3(0, 1.02, 0), Vector3(0.56, 0.68, 0.34), ORANGE)
	p.box(o + Vector3(0, 1.0, 0), Vector3(0.58, 0.1, 0.36), WHITE)
	for sx in [-1.0, 1.0]:
		p.rod(o + Vector3(sx * 0.32, 1.28, 0), o + Vector3(sx * 0.44, 0.72, 0.14), 0.09, Color("20304a"), 5)
	p.ball(o + Vector3(0, 1.58, 0), 0.21, Color("d9a37c"))
	p.cyl(o + Vector3(0, 1.76, 0), 0.23, 0.25, 0.14, WHITE)
	p.box(o + Vector3(0, 1.69, 0.22), Vector3(0.3, 0.04, 0.18), DARK)
