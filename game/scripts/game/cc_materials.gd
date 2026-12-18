class_name CCMaterials
## Catch & Capital'dan aktarılan modellerin malzemelerini yeniden kurar.
## Dışa aktarılan her parçanın adı, C&C'deki malzeme anahtarıdır (concrete, paver, rock, wood, hull_f …).
## Kaynak: catch-and-capital src/ui/g3d.js MAT() ve TEXDEF.

const TEXDEF := {
	"net": [2.2, 1, 0],
	"deck": [0.56, 1, 1],
	"wood": [1.4, 0.8, 0.55],
	"paint": [0.7, 0.6, 0],
	"hullplank": [0.64, 0.9, 0],
	"concrete": [0.33, 1, 0.75],
	"paver": [0.5, 1, 1],
	"plaster": [0.45, 0.8, 0],
	"roof": [0.4, 1.2, 1],
	"metal": [1, 0.6, 0],
	"lambri": [0.9, 0.6, 0.85],
	"sole": [0.55, 0.8, 1],
	"ash": [1.3, 0.5, 0.9],
	"rope": [9, 1, 0],
	"cloth": [7, 1, 0],
	"knit": [9, 1.3, 0],
	"leather": [5, 0.8, 0],
	"sand": [0.22, 0.8, 1],
	"grass": [0.3, 1, 0.3],
	"beach": [0.28, 0.9, 0.85],
	"herring": [0.55, 1, 0.85],
	"rock": [0.5, 1.2, 0.6],
	"brick": [0.5, 1, 0.85],
	"stone": [0.42, 1.2, 0.85],
	"stucco": [0.45, 0.9, 0],
	"tiles": [0.55, 1.2, 0.9],
	"corr": [0.6, 1.1, 0],
	"sandst": [0.5, 1, 0.85],
	"facade": [0.33, 0.9, 0.55],
	"shutter": [0.7, 1, 0],
}
## anahtar -> [doku türü, pürüz, metal, etki(amt), ölçek(boşsa TEXDEF)]
const MATDEF := {
	"metal": ["metal", 0.45, 0.65, 1.0], "wood": ["wood", 0.8, 0.0, 1.0], "deck": ["deck", 0.85, 0.0, 1.0],
	"rope": ["rope", 0.95, 0.0, 1.0], "concrete": ["concrete", 0.92, 0.0, 1.0], "paver": ["paver", 0.9, 0.0, 1.0],
	"plaster": ["plaster", 0.9, 0.0, 1.0], "roof": ["roof", 0.8, 0.0, 1.0], "rock": ["rock", 0.9, 0.0, 1.0],
	"brick": ["brick", 0.9, 0.0, 1.0], "stone": ["stone", 0.9, 0.0, 1.0], "stucco": ["stucco", 0.9, 0.0, 1.0],
	"sandst": ["sandst", 0.9, 0.0, 1.0], "facade": ["facade", 0.9, 0.0, 1.0], "tiles": ["tiles", 0.75, 0.0, 1.0],
	"corr": ["corr", 0.5, 0.35, 1.0], "shutter": ["shutter", 0.5, 0.35, 1.0], "sand": ["sand", 0.95, 0.0, 1.0],
	"hull_w": ["hullplank", 0.45, 0.0, 0.45], "hull_s": ["metal", 0.45, 0.3, 0.35], "hull": ["paint", 0.3, 0.0, 0.25],
	"hull_f": ["paint", 0.3, 0.0, 0.25], "land": ["grass", 1.0, 0.0, 0.9], "beach": ["beach", 0.95, 0.0, 1.0],
	"herring": ["herring", 0.85, 0.0, 1.0], "lambri": ["lambri", 0.5, 0.0, 1.0], "sole": ["sole", 0.55, 0.0, 1.0],
	"ash": ["ash", 0.45, 0.0, 1.0], "pine": ["wood", 0.42, 0.0, 0.5, 2.4], "fabric": ["cloth", 0.95, 0.0, 1.0],
	"leather": ["leather", 0.5, 0.0, 1.0], "steel": ["metal", 0.28, 0.75, 0.12], "ipaint": ["paint", 0.55, 0.0, 0.15],
	"paint": ["paint", 0.5, 0.0, 1.0], "net": ["", 0.95, 0.0, 0.0], "rubber": ["", 0.6, 0.0, 0.0],
}

static var _shader: Shader
static var _cache := {}
static var _tex := {}

static func _t(name: String) -> Texture2D:
	if not _tex.has(name):
		var p := "res://assets/cc_tex/%s.jpg" % name
		_tex[name] = load(p) if ResourceLoader.exists(p) else null
	return _tex[name]

static func material(key: String) -> Material:
	if _cache.has(key):
		return _cache[key]
	var m: Material
	if key == "glass":
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.62, 0.77, 0.84, 0.3)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.05
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		m = g
	elif key == "emit":
		var em := StandardMaterial3D.new()
		em.vertex_color_use_as_albedo = true
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m = em
	else:
		var d: Array = MATDEF.get(key, MATDEF["paint"])
		if _shader == null:
			_shader = load("res://scripts/game/cc_surface.gdshader")
		var sm := ShaderMaterial.new()
		sm.shader = _shader
		var kind: String = d[0]
		var amt: float = d[3]
		sm.set_shader_parameter("rough", d[1])
		sm.set_shader_parameter("metal", d[2])
		if kind == "" or _t(kind + "_c") == null:
			sm.set_shader_parameter("use_tex", false)
		else:
			var td: Array = TEXDEF.get(kind, [0.5, 1.0, 0.0])
			sm.set_shader_parameter("tC", _t(kind + "_c"))
			sm.set_shader_parameter("tN", _t(kind + "_n"))
			sm.set_shader_parameter("tR", _t(kind + "_r"))
			sm.set_shader_parameter("tS", d[4] if d.size() > 4 else td[0])
			sm.set_shader_parameter("tNS", td[1] * (0.4 + 0.6 * amt))
			sm.set_shader_parameter("tRep", td[2])
			sm.set_shader_parameter("tAmt", amt)
		m = sm
	_cache[key] = m
	return m

static func key_of(n: String) -> String:
	var re := RegEx.new()
	re.compile("^([a-z_]+?)(_?\\d+)?$")
	var r := re.search(n)
	return r.get_string(1) if r else n

## Ağaçtaki tüm parçalara C&C malzemelerini uygular. Görüntü dokusu olan (isim levhası, bayrak) parçalar korunur.
static func apply(root: Node) -> void:
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var key := key_of(String(mi.name))
		if not MATDEF.has(key) and key != "glass" and key != "emit":
			continue
		var mat := material(key)
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, mat)
