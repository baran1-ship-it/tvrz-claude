extends Node3D
## Blyšť! – 3D kuchyně (domeček s odkrytou stěnou) a hratelnost úklidu.
## Režim "menu": jen se pomalu otáčí za hlavním menu. Režim "hra": úklid jednoho dne.

signal den_dokoncen(den: int, hvezdy: int, zisk: int)
signal chce_odejit

const S := 0.75  # měřítko modelů KayKit
const TEX := "res://tex/"

var rezim := "menu"
var den := 1
var cfg := {}

# kamera
var cam: Camera3D
var th := 0.55
var ph := 1.0
var r := 10.5
var cil := Vector3(0.3, 1.1, 0.3)
var cas := 0.0

# ovládání
var nastroj := "hadr"
var dotyky := {}
var pohyb := 0.0
var pinch0 := 0.0
var pinch_r := 0.0

# stav úrovně
var spiny: Array = []      # slovníky se špínou
var nadobi: Array = []
var pavuciny: Array = []
var bubaci: Array = []
var bubaci_chyceno := 0
var bubaci_zbyva := 0
var bubak_timer := 0.0
var nadobi_hotovo := 0
var pavuciny_hotovo := 0
var dokonceno := false
var zbyva_cas := 0.0
var cas_bonus := false
var kombo := 1
var kombo_max := 1
var kombo_davka := 0.0
var kombo_posledni := -10.0
var zvyraznit_do := 0.0
var stirani_pocet := 0
var hlasky_hotovo := {}
var skrinka_uzel: Node3D
var skrinka_znacka: Node3D
var skrinka_cil := 3
var skrinka_hotovo := 0
var skrinka_otevrena := false
var skrinka_priklad := {}
var bubak_priklad := {}
var veci: Array = []
var cile := {}
var nesena := {}
var veci_hotovo := 0
var veci_cil := 0
var zoom_fov := 70.0
var posledni_rada := ""
var rada_tw: Tween

# uzly
var hud: CanvasLayer
var ui := {}
var mourek: Node3D
var mourek_hlava: Node3D
var mourek_ocas: Node3D
var mourek_bublina: Label3D
var ohen_svetlo: OmniLight3D
var ohen_zare: MeshInstance3D
var plaminek: MeshInstance3D
var zarovky: Array = []
var hvezda: MeshInstance3D
var drez := Vector3(1.25, 0.95, -2.35)
var stetce := {}
var tex_hvezdicka: Texture2D
var tex_zare: Texture2D
var mat_cache := {}

func _ready() -> void:
	tex_hvezdicka = load(TEX + "hvezdicka.png")
	tex_zare = load(TEX + "zare.png")
	_prostredi()
	_mistnost()
	_venku()
	_kamna()
	_modely()
	_cile()
	_vyzdoba()
	_mourek()
	_kamera()
	_hud()
	_priprav_stetce()
	nastav_rezim("menu")

# ======================================================================
#  STAVBA SCÉNY
# ======================================================================
func _mat(barva: Color, drsnost: float = 0.8) -> StandardMaterial3D:
	var klic := barva.to_html() + str(drsnost)
	if mat_cache.has(klic):
		return mat_cache[klic]
	var m := StandardMaterial3D.new()
	m.albedo_color = barva
	m.roughness = drsnost
	mat_cache[klic] = m
	return m

func _svitici(barva: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = barva
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _tex_mat(cesta: String, uv: Vector2 = Vector2.ONE, drsnost: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(cesta)
	m.uv1_scale = Vector3(uv.x, uv.y, 1)
	m.roughness = drsnost
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _sit(mesh: Mesh, mat: Material, pos: Vector3, rodic: Node3D = null, stin: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if stin else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(rodic if rodic else self).add_child(mi)
	return mi

func _kvadr(vel: Vector3, mat: Material, pos: Vector3, rodic: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = vel
	return _sit(b, mat, pos, rodic)

func _koule(rad: float, mat: Material, pos: Vector3, rodic: Node3D = null, stin: bool = true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = rad
	s.height = rad * 2.0
	s.radial_segments = 16
	s.rings = 10
	return _sit(s, mat, pos, rodic, stin)

func _valec(r_dole: float, r_nahore: float, vyska: float, mat: Material, pos: Vector3, rodic: Node3D = null, seg: int = 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r_dole
	c.top_radius = r_nahore
	c.height = vyska
	c.radial_segments = seg
	return _sit(c, mat, pos, rodic)

func _zare(barva: Color, velikost: float, pos: Vector3, rodic: Node3D = null, sila: float = 0.8) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(velikost, velikost)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex_zare
	m.albedo_color = Color(barva.r, barva.g, barva.b, sila)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	return _sit(q, m, pos, rodic, false)

func _prostredi() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("160E3D")
	sm.sky_horizon_color = Color("5A4FC6")
	sm.ground_bottom_color = Color("2A2460")
	sm.ground_horizon_color = Color("5A4FC6")
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("D9CCF5")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	add_child(we)
	# lampa nad stolem – hlavní světlo se stíny
	var lampa := SpotLight3D.new()
	lampa.light_color = Color("FFE2B8")
	lampa.light_energy = 2.4
	lampa.spot_range = 7.5
	lampa.spot_angle = 72.0
	lampa.spot_attenuation = 0.6
	lampa.shadow_enabled = true
	lampa.shadow_blur = 1.5
	lampa.position = Vector3(0.6, 2.75, 0.6)
	lampa.rotation_degrees = Vector3(-90, 0, 0)
	add_child(lampa)
	# měkké doplňkové světlo do celé místnosti
	var vypln := OmniLight3D.new()
	vypln.light_color = Color("FFEBD2")
	vypln.light_energy = 0.7
	vypln.omni_range = 9.0
	vypln.position = Vector3(0.0, 2.6, 0.5)
	add_child(vypln)

func _mistnost() -> void:
	_kvadr(Vector3(8, 0.3, 6), _tex_mat(TEX + "podlaha.png", Vector2(1.25, 0.95), 0.6), Vector3(0, -0.15, 0))
	var stena := _tex_mat(TEX + "tapeta.png", Vector2(3, 1.2))
	var obklad := _mat(Color("FF8A8A"))
	var lista := _mat(Color("FFF3DC"))
	var ram := _mat(Color.WHITE)
	# zadní stěna s oknem (okno x 0.6–2.2, y 1.4–2.6)
	_kvadr(Vector3(4.6, 3.2, 0.15), stena, Vector3(-1.7, 1.6, -3.075))
	_kvadr(Vector3(1.8, 3.2, 0.15), stena, Vector3(3.1, 1.6, -3.075))
	_kvadr(Vector3(1.6, 1.4, 0.15), stena, Vector3(1.4, 0.7, -3.075))
	_kvadr(Vector3(1.6, 0.6, 0.15), stena, Vector3(1.4, 2.9, -3.075))
	# levá stěna (kamna)
	_kvadr(Vector3(0.15, 3.2, 6.3), stena, Vector3(-4.075, 1.6, 0))
	# pravá stěna s oknem (okno z -0.6–0.8, y 1.4–2.6)
	_kvadr(Vector3(0.15, 3.2, 2.55), stena, Vector3(4.075, 1.6, -1.875))
	_kvadr(Vector3(0.15, 3.2, 2.35), stena, Vector3(4.075, 1.6, 1.975))
	_kvadr(Vector3(0.15, 1.4, 1.4), stena, Vector3(4.075, 0.7, 0.1))
	_kvadr(Vector3(0.15, 0.6, 1.4), stena, Vector3(4.075, 2.9, 0.1))
	# přední stěna (dveře)
	_kvadr(Vector3(8.3, 3.2, 0.15), stena, Vector3(0, 1.6, 3.075))
	# obklad a lišty dokola
	_kvadr(Vector3(8.0, 0.95, 0.06), obklad, Vector3(0, 0.48, -2.97))
	_kvadr(Vector3(8.0, 0.95, 0.06), obklad, Vector3(0, 0.48, 2.97))
	_kvadr(Vector3(0.06, 0.95, 6.0), obklad, Vector3(-3.97, 0.48, 0))
	_kvadr(Vector3(0.06, 0.95, 6.0), obklad, Vector3(3.97, 0.48, 0))
	_kvadr(Vector3(8.0, 0.08, 0.1), lista, Vector3(0, 0.98, -2.95))
	_kvadr(Vector3(8.0, 0.08, 0.1), lista, Vector3(0, 0.98, 2.95))
	_kvadr(Vector3(0.1, 0.08, 6.0), lista, Vector3(-3.95, 0.98, 0))
	_kvadr(Vector3(0.1, 0.08, 6.0), lista, Vector3(3.95, 0.98, 0))
	# strop s trámy
	_kvadr(Vector3(8.3, 0.15, 6.3), _mat(Color("F2DDBE")), Vector3(0, 3.275, 0))
	var tram := _mat(Color("8A5A3B"))
	for i in 5:
		_kvadr(Vector3(0.22, 0.22, 6.0), tram, Vector3(-3.2 + i * 1.6, 3.09, 0))
	_kvadr(Vector3(8.0, 0.14, 0.14), lista, Vector3(0, 3.13, -2.93))
	_kvadr(Vector3(8.0, 0.14, 0.14), lista, Vector3(0, 3.13, 2.93))
	# rámy oken
	_kvadr(Vector3(1.9, 0.12, 0.3), ram, Vector3(1.4, 1.37, -2.97))
	_kvadr(Vector3(1.8, 0.1, 0.24), ram, Vector3(1.4, 2.63, -3.05))
	_kvadr(Vector3(0.1, 1.3, 0.24), ram, Vector3(0.6, 2.0, -3.05))
	_kvadr(Vector3(0.1, 1.3, 0.24), ram, Vector3(2.2, 2.0, -3.05))
	_kvadr(Vector3(0.06, 1.2, 0.08), ram, Vector3(1.4, 2.0, -3.06))
	_kvadr(Vector3(1.6, 0.06, 0.08), ram, Vector3(1.4, 2.0, -3.06))
	_kvadr(Vector3(0.3, 0.12, 1.5), ram, Vector3(3.97, 1.37, 0.1))
	_kvadr(Vector3(0.24, 0.1, 1.4), ram, Vector3(4.05, 2.63, 0.1))
	_kvadr(Vector3(0.24, 1.3, 0.1), ram, Vector3(4.05, 2.0, -0.6))
	_kvadr(Vector3(0.24, 1.3, 0.1), ram, Vector3(4.05, 2.0, 0.8))
	_kvadr(Vector3(0.08, 1.2, 0.06), ram, Vector3(4.06, 2.0, 0.1))
	_kvadr(Vector3(0.08, 0.06, 1.4), ram, Vector3(4.06, 2.0, 0.1))
	# závěsná lampa nad stolem
	_valec(0.012, 0.012, 0.45, _mat(Hra.INK), Vector3(0.6, 2.97, 0.6), null, 6)
	_valec(0.32, 0.07, 0.26, _mat(Hra.CORAL, 0.5), Vector3(0.6, 2.66, 0.6))
	_koule(0.09, _svitici(Color("FFF1C9")), Vector3(0.6, 2.53, 0.6), null, false)
	_zare(Color("FFD98A"), 1.3, Vector3(0.6, 2.5, 0.6), null, 0.75)

func _venku() -> void:
	var snih_m := _mat(Color("8E9BDA"), 1.0)
	var snih := PlaneMesh.new()
	snih.size = Vector2(80, 80)
	_sit(snih, snih_m, Vector3(0, -0.35, 0), null, false)
	_koule(0.75, _svitici(Color("FFF3C4")), Vector3(5.5, 7.0, -16), null, false)
	_zare(Color("FFE9A8"), 5.0, Vector3(5.5, 7.0, -15.8), null, 0.55)
	var jehl := _mat(Color("2BA66F"))
	var stromy := [[0.1, -6.0, 1.0], [2.8, -5.4, 0.8], [4.6, -8.0, 1.2], [-1.0, -8.5, 1.1], [1.6, -9.5, 0.9], [7.0, -1.5, 1.0], [8.5, 1.8, 1.2], [10.0, -0.2, 0.9], [7.5, 4.0, 1.0]]
	for p in stromy:
		var sx: float = p[2]
		for k in 3:
			_valec((0.8 - k * 0.2) * sx, 0.0, 1.0 * sx, jehl, Vector3(p[0], (0.25 + k * 0.55) * sx - 0.35, p[1]), null, 8)
		_valec(0.3 * sx, 0.0, 0.3 * sx, _mat(Color.WHITE), Vector3(p[0], 1.7 * sx - 0.35, p[1]), null, 8)
	var dum := Node3D.new()
	dum.position = Vector3(-1.6, -0.35, -11)
	add_child(dum)
	_kvadr(Vector3(1.6, 1.1, 1.2), _mat(Color("FF8A8A")), Vector3(0, 0.55, 0), dum)
	var strecha := _valec(1.25, 0.0, 0.8, _mat(Color.WHITE), Vector3(0, 1.5, 0), dum, 4)
	strecha.rotation.y = PI / 4
	var okno := QuadMesh.new()
	okno.size = Vector2(0.35, 0.35)
	_sit(okno, _svitici(Color("FFD36B")), Vector3(0.3, 0.6, 0.61), dum, false)
	_zare(Color("FFC93C"), 1.4, Vector3(0.3, 0.6, 0.75), dum, 0.7)
	for i in 90:
		var a := randf() * TAU
		var d := randf_range(16.0, 22.0)
		_koule(0.06, _svitici(Color("FFF6C8")), Vector3(cos(a) * d, randf_range(5, 14), sin(a) * d), null, false)
	for kde in [[Vector3(1.4, 5.5, -7.5), Vector3(6, 0.2, 4)], [Vector3(8.5, 5.5, 0.5), Vector3(4, 0.2, 5)]]:
		var cp := CPUParticles3D.new()
		cp.amount = 160
		cp.lifetime = 9.0
		cp.preprocess = 9.0
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cp.emission_box_extents = kde[1]
		cp.position = kde[0]
		cp.direction = Vector3(0, -1, 0)
		cp.spread = 15.0
		cp.gravity = Vector3(0.15, -0.25, 0)
		cp.initial_velocity_min = 0.3
		cp.initial_velocity_max = 0.6
		cp.scale_amount_min = 0.6
		cp.scale_amount_max = 1.2
		var vq := QuadMesh.new()
		vq.size = Vector2(0.09, 0.09)
		var vm := StandardMaterial3D.new()
		vm.albedo_texture = load(TEX + "vlocka.png")
		vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		vq.material = vm
		cp.mesh = vq
		add_child(cp)

func _kamna() -> void:
	var k := _kvadr(Vector3(1.0, 1.9, 1.2), _tex_mat(TEX + "kachle.png", Vector2(1, 1), 0.35), Vector3(-3.45, 0.95, 0.9))
	k.name = "Kamna"
	_kvadr(Vector3(1.16, 0.16, 1.36), _mat(Color("24164A")), Vector3(-3.45, 1.97, 0.9))
	_kvadr(Vector3(1.16, 0.16, 1.36), _mat(Color("2D3E9A")), Vector3(-3.45, 0.08, 0.9))
	var cerna := _mat(Color("2B2B33"), 0.4)
	_valec(0.11, 0.11, 1.1, cerna, Vector3(-3.45, 2.6, 0.9), null, 14)
	_kvadr(Vector3(0.06, 0.46, 0.62), cerna, Vector3(-2.95, 0.48, 0.9))
	_kvadr(Vector3(0.07, 0.04, 0.5), _mat(Color("C9A15A"), 0.3), Vector3(-2.92, 0.74, 0.9))
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.32)
	var f := _sit(q, _svitici(Color("FF9A3C")), Vector3(-2.915, 0.48, 0.9), null, false)
	f.rotation.y = PI / 2
	ohen_zare = _zare(Color("FF8A3C"), 1.7, Vector3(-2.8, 0.5, 0.9))
	ohen_svetlo = OmniLight3D.new()
	ohen_svetlo.light_color = Color("FF9A4C")
	ohen_svetlo.light_energy = 1.6
	ohen_svetlo.omni_range = 4.5
	ohen_svetlo.position = Vector3(-2.5, 0.6, 0.9)
	add_child(ohen_svetlo)

func _model(nazev: String, pos: Vector3, rot_y: float = 0.0, meritko: float = S) -> Node3D:
	var sc: PackedScene = load("res://models/" + nazev + ".gltf")
	var n: Node3D = sc.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * meritko
	add_child(n)
	return n

func _modely() -> void:
	_model("stove_single", Vector3(-3.25, 0, -2.25))
	_model("kitchencounter_straight_A_decorated", Vector3(-1.75, 0, -2.25))
	_model("kitchencounter_straight_A_backsplash", Vector3(-0.25, 0, -2.25))
	_model("kitchencounter_sink", Vector3(1.25, 0, -2.25))
	_model("kitchencabinet", Vector3(-1.75, 0, -3.0))
	skrinka_uzel = _model("kitchencabinet", Vector3(-0.25, 0, -3.0))
	_model("pot_A", Vector3(-3.35, 0.91, -2.2), 0.3, 0.5)
	_model("jar_A_medium", Vector3(-0.55, 0.9, -2.5), 0.0, 0.55)
	_model("jar_B_small", Vector3(-0.15, 0.9, -2.55), 0.0, 0.55)
	_model("table_medium", Vector3(0.6, 0, 0.6))
	_model("chair_A_wood", Vector3(0.6, 0, -0.35), 0.0)
	_model("chair_A_wood", Vector3(0.6, 0, 1.6), PI)
	_model("chair_A_wood", Vector3(1.65, 0, 0.6), -PI / 2)
	_model("rug_oval_A", Vector3(0.6, 0.002, 0.6), 0.0, 1.0)
	_model("armchair_pillows", Vector3(-2.95, 0, 2.3), PI / 2 + 0.5)
	_model("lamp_standing", Vector3(-3.55, 0, 2.6), 0.0, 0.6)
	_model("shelf_B_small_decorated", Vector3(-4.0, 1.75, 2.0), PI / 2, 0.8)
	_model("fridge_A", Vector3(-3.36, 0, -0.85), PI / 2, 0.65)
	_model("pictureframe_large_A", Vector3(-4.0, 2.45, -0.85), PI / 2, 0.5)
	_model("pictureframe_large_A", Vector3(4.0, 2.4, -1.9), -PI / 2, 0.55)
	_model("crate_carrots", Vector3(-0.85, 0, -0.95), 0.4, 0.42)
	_model("cabinet_medium_decorated", Vector3(-0.9, 0, 2.62), PI)
	_model("door_A", Vector3(2.4, 0, 2.95), PI)

func _vyzdoba() -> void:
	# adventní věnec – zapálená první svíčka
	var ven := Node3D.new()
	ven.position = Vector3(0.6, 0.76, 0.6)
	add_child(ven)
	var t := TorusMesh.new()
	t.inner_radius = 0.15
	t.outer_radius = 0.29
	_sit(t, _mat(Color("2BA66F")), Vector3(0, 0.04, 0), ven)
	var barvy := [Color("7A5CFA"), Color("7A5CFA"), Color("FF8FB8"), Color("7A5CFA")]
	for i in 4:
		var a := i * PI / 2 + 0.4
		var p := Vector3(cos(a) * 0.22, 0.15, sin(a) * 0.22)
		_valec(0.04, 0.04, 0.2, _mat(barvy[i]), p, ven, 12)
		if i == 0:
			plaminek = _koule(0.028, _svitici(Color("FFD36B")), p + Vector3(0, 0.15, 0), ven, false)
			plaminek.scale = Vector3(1, 1.8, 1)
			_zare(Color("FFB13C"), 0.5, p + Vector3(0, 0.16, 0), ven, 0.9)
	# stromeček
	var strom := Node3D.new()
	strom.position = Vector3(3.15, 0, -2.0)
	add_child(strom)
	_valec(0.3, 0.24, 0.3, _mat(Color("FF6B7A")), Vector3(0, 0.15, 0), strom)
	var jehl := _mat(Color("2BA66F"))
	for p in [[0.88, 1.0, 0.8], [0.7, 0.9, 1.4], [0.5, 0.8, 1.95]]:
		_valec(p[0], 0.0, p[1], jehl, Vector3(0, p[2], 0), strom, 12)
	var hq := QuadMesh.new()
	hq.size = Vector2(0.42, 0.42)
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = tex_hvezdicka
	hm.albedo_color = Hra.GOLD
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hvezda = _sit(hq, hm, Vector3(0, 2.48, 0), strom, false)
	_zare(Hra.GOLD, 1.2, Vector3(0, 2.45, 0), strom, 0.9)
	var bb := [Color("FFC93C"), Color("FF6B7A"), Color("5BB8FF"), Color("FF8FB8"), Color("7BE3BF")]
	for i in 26:
		var y := 0.5 + (float(i) / 26.0) * 1.75
		var rr := 0.86 * (1.0 - (y - 0.3) / 2.15) + 0.06
		var a := i * 2.4
		var p := Vector3(cos(a) * rr, y, sin(a) * rr)
		var b := _koule(0.055, _svitici(bb[i % 5]), p, strom, false)
		var z := _zare(bb[i % 5], 0.32, p, strom, 0.75)
		zarovky.append([b, z])
	for d in [[Color("FF6B7A"), -0.7, 0.15], [Color("5BB8FF"), -0.2, 0.25], [Color("FFC93C"), 0.55, 0.05]]:
		_kvadr(Vector3(0.32, 0.26, 0.32), _mat(d[0]), Vector3(d[1], 0.13, 0.75 + d[2]), strom)
		_kvadr(Vector3(0.34, 0.27, 0.06), _mat(Color.WHITE), Vector3(d[1], 0.135, 0.75 + d[2]), strom)
	var sv := OmniLight3D.new()
	sv.light_color = Hra.GOLD
	sv.light_energy = 0.9
	sv.omni_range = 3.5
	sv.position = Vector3(3.0, 1.3, -1.4)
	add_child(sv)
	# girlanda nad oknem
	var body := [Vector3(0.45, 2.92, -2.88), Vector3(0.95, 2.66, -2.84), Vector3(1.4, 2.76, -2.84), Vector3(1.85, 2.66, -2.84), Vector3(2.35, 2.92, -2.88)]
	var krivka := Curve3D.new()
	for p in body:
		krivka.add_point(p)
	var delka := krivka.get_baked_length()
	var zelena := _mat(Color("2BA66F"))
	var n := 34
	for i in n + 1:
		var p := krivka.sample_baked(delka * i / n)
		_koule(0.075, zelena, p, null, false)
	for i in range(1, 8):
		var p := krivka.sample_baked(delka * i / 8.0) + Vector3(0, -0.1, 0.05)
		_koule(0.06, _mat(bb[i % 5], 0.3), p, null, false)

func _mourek() -> void:
	mourek = Node3D.new()
	mourek.position = Vector3(-2.3, 0, 2.0)
	mourek.rotation.y = 0.9
	add_child(mourek)
	var srst := _mat(Color("6A6688"), 1.0)
	var telo := _koule(0.28, srst, Vector3(0, 0.25, 0), mourek)
	telo.scale = Vector3(1.25, 0.9, 0.95)
	_koule(0.15, _mat(Color.WHITE), Vector3(0.22, 0.3, 0), mourek)
	mourek_hlava = Node3D.new()
	mourek_hlava.position = Vector3(0.32, 0.52, 0)
	mourek.add_child(mourek_hlava)
	_koule(0.2, srst, Vector3.ZERO, mourek_hlava)
	for z in [-0.1, 0.1]:
		_valec(0.075, 0.0, 0.15, srst, Vector3(-0.02, 0.2, z), mourek_hlava, 4)
		_koule(0.035, _svitici(Hra.GOLD), Vector3(0.17, 0.04, z * 0.75), mourek_hlava, false)
		_koule(0.016, _svitici(Hra.INK), Vector3(0.2, 0.04, z * 0.75), mourek_hlava, false)
	_koule(0.022, _mat(Color("FF8FB8")), Vector3(0.2, -0.03, 0), mourek_hlava, false)
	mourek_ocas = Node3D.new()
	mourek_ocas.position = Vector3(-0.3, 0.2, 0)
	mourek.add_child(mourek_ocas)
	for i in 7:
		var a := float(i) / 6.0 * 2.2
		_koule(0.05, srst, Vector3(-sin(a) * 0.22, 0.02 + (1.0 - cos(a)) * 0.08, cos(a) * 0.22 - 0.22), mourek_ocas)
	var sala := TorusMesh.new()
	sala.inner_radius = 0.1
	sala.outer_radius = 0.18
	var s := _sit(sala, _mat(Hra.CORAL), Vector3(0.3, 0.38, 0), mourek)
	s.rotation = Vector3(0, PI / 2, 0.5)
	var hit := _telo_tuk(0.5, "kocka", null)
	mourek.add_child(hit)
	hit.position = Vector3(0, 0.35, 0)
	mourek_bublina = _stitek("Mňau! Jsi šikovná!", Hra.GOLD)
	mourek_bublina.position = Vector3(0, 1.2, 0)
	mourek_bublina.visible = false
	mourek.add_child(mourek_bublina)

func _telo_tuk(polomer: float, druh: String, data_obj) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = polomer
	cs.shape = sh
	sb.add_child(cs)
	sb.set_meta("druh", druh)
	if data_obj != null:
		sb.set_meta("obj", data_obj)
	return sb

func _stitek(text: String, pozadi: Color = Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Hra.font_nadpis
	l.font_size = 72
	l.pixel_size = 0.0021
	l.modulate = Hra.INK
	l.outline_modulate = pozadi
	l.outline_size = 26
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	return l

func _kamera() -> void:
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	th = 0.6
	ph = 1.05
	r = 2.6
	_umisti_kameru()

func _umisti_kameru() -> void:
	## kamera je uvnitř místnosti a krouží kolem jejího středu
	ph = clampf(ph, 0.55, 1.4)
	r = clampf(r, 1.0, 2.9)
	var smer := Vector3(sin(ph) * sin(th), cos(ph), sin(ph) * cos(th))
	var vzd := r
	for i in 40:
		var p := cil + smer * vzd
		if p.x > -3.0 and p.x < 3.0 and p.z > -2.0 and p.z < 2.0 and p.y > 1.2 and p.y < 2.85:
			break
		vzd -= 0.1
	cam.position = cil + smer * max(vzd, 0.3)
	cam.look_at(cil, Vector3.UP)

# ======================================================================
#  ŠPÍNA – maska na textuře
# ======================================================================
func _priprav_stetce() -> void:
	var tony := [Color8(104, 74, 48), Color8(128, 98, 66), Color8(86, 70, 58), Color8(190, 195, 205), Color8(160, 165, 180)]
	for ti in tony.size():
		var col: Color = tony[ti]
		for vel_v in [28, 44, 64, 88]:
			var vel: int = vel_v
			var img := Image.create(vel, vel, false, Image.FORMAT_RGBA8)
			var c: float = vel / 2.0
			for y in vel:
				for x in vel:
					var d: float = Vector2(x - c + 0.5, y - c + 0.5).length() / c
					var a: float = 0.88 * clampf((1.0 - d) / 0.45, 0.0, 1.0)
					img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
			stetce[str(ti) + "_" + str(vel)] = img

func _vytvor_spinu(nazev: String, w: float, h: float, pos: Vector3, rot: Vector3, kapek: int, seed_: int, tony: Array) -> void:
	var iw := 256
	var ih := int(round(256.0 * h / w))
	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var velikosti := [28, 44, 64, 88]
	for i in kapek:
		var vel: int = velikosti[rng.randi_range(0, 3)]
		var ton: int = tony[rng.randi_range(0, tony.size() - 1)]
		var st: Image = stetce[str(ton) + "_" + str(vel)]
		var x := rng.randi_range(-vel / 3, iw - vel / 2)
		var y := rng.randi_range(-vel / 3, ih - vel / 2)
		img.blend_rect(st, Rect2i(0, 0, vel, vel), Vector2i(x, y))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(1.0, 0.42, 0.0)
	m.emission_energy_multiplier = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w, 0.05, h)
	cs.shape = bx
	sb.add_child(cs)
	mi.add_child(sb)
	var celkem := _soucet_alfa(img)
	var sp := {"nazev": nazev, "mesh": mi, "img": img, "tex": tex, "mat": m, "w": w, "h": h, "iw": iw, "ih": ih, "celkem": celkem, "zbyva": celkem, "hotovo": false}
	sb.set_meta("spina", sp)
	spiny.append(sp)

func _soucet_alfa(img: Image) -> float:
	var data := img.get_data()
	var s := 0.0
	var i := 3
	var n := data.size()
	while i < n:
		s += data[i]
		i += 4
	return s / 255.0

func _setri(sp: Dictionary, bod: Vector3) -> float:
	if sp["hotovo"]:
		return 0.0
	var mi: MeshInstance3D = sp["mesh"]
	var lok := mi.to_local(bod)
	var iw: int = sp["iw"]
	var ih: int = sp["ih"]
	var sw: float = sp["w"]
	var sh: float = sp["h"]
	var px: float = (lok.x / sw + 0.5) * iw
	var py: float = (lok.z / sh + 0.5) * ih
	var R: float = clampf(0.4 / sw * iw, 11.0, 38.0)
	var img: Image = sp["img"]
	var odebrano := 0.0
	var x0: int = max(0, int(px - R))
	var x1: int = min(iw - 1, int(px + R))
	var y0: int = max(0, int(py - R))
	var y1: int = min(ih - 1, int(py + R))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d: float = Vector2(x - px, y - py).length() / R
			if d >= 1.0:
				continue
			var c := img.get_pixel(x, y)
			if c.a <= 0.003:
				continue
			var na: float = c.a * clampf(d * 1.4 - 0.4, 0.0, 1.0)
			odebrano += c.a - na
			c.a = na
			img.set_pixel(x, y, c)
	if odebrano > 0.0:
		sp["tex"].update(img)
		sp["zbyva"] = max(0.0, sp["zbyva"] - odebrano)
	return odebrano

func _postup(sp: Dictionary) -> float:
	if sp["celkem"] <= 0.0:
		return 1.0
	return clamp((1.0 - sp["zbyva"] / sp["celkem"]) / 0.9, 0.0, 1.0)

# ======================================================================
#  REŽIMY A ÚROVEŇ
# ======================================================================
func nastav_rezim(novy: String) -> void:
	rezim = novy
	hud.visible = rezim == "hra"
	if rezim == "menu":
		_vycisti_uroven()
		r = 2.8
		ph = 1.1
		Hra.ambient("amb_ohen", -16.0)

func _vycisti_uroven() -> void:
	for sp in spiny:
		sp["mesh"].queue_free()
	spiny.clear()
	for n in nadobi:
		if is_instance_valid(n["uzel"]):
			n["uzel"].queue_free()
	nadobi.clear()
	for p in pavuciny:
		if is_instance_valid(p["uzel"]):
			p["uzel"].queue_free()
	pavuciny.clear()
	for b in bubaci:
		if is_instance_valid(b["uzel"]):
			b["uzel"].queue_free()
	bubaci.clear()
	for v in veci:
		if is_instance_valid(v["uzel"]):
			v["uzel"].queue_free()
	veci.clear()
	nesena = {}
	if is_instance_valid(skrinka_znacka):
		skrinka_znacka.queue_free()
	skrinka_znacka = null
	dotyky.clear()

func zacni_den(n: int) -> void:
	den = n
	cfg = Hra.DNY[n]
	_vycisti_uroven()
	dokonceno = false
	nadobi_hotovo = 0
	pavuciny_hotovo = 0
	bubaci_chyceno = 0
	bubak_timer = 2.0
	kombo = 1
	kombo_max = 1
	kombo_davka = 0.0
	stirani_pocet = 0
	zbyva_cas = float(cfg["cas"])
	cas_bonus = zbyva_cas > 0.0
	skrinka_cil = int(cfg["skrinka"])
	skrinka_hotovo = 0
	skrinka_otevrena = false
	bubak_priklad = {}
	var sd: int = cfg["seed"]
	_vytvor_spinu("podlaha", 7.6, 5.6, Vector3(0, 0.03, 0.1), Vector3.ZERO, 75, sd, [0, 1, 2])
	_vytvor_spinu("stul", 1.45, 1.45, Vector3(0.6, 0.757, 0.6), Vector3.ZERO, 14, sd + 1, [0, 1, 2])
	_vytvor_spinu("okno", 1.5, 1.18, Vector3(1.4, 2.0, -2.995), Vector3(PI / 2, 0, 0), 26, sd + 2, [3, 4, 2])
	veci_hotovo = 0
	nesena = {}
	for k in cile.keys():
		cile[k]["plne"] = 0
	_pridej_veci(int(cfg["veci"]), sd + 5)
	_pridej_pavucinu(Vector3(-3.98 + 0.375, 2.97 - 0.375, -2.985), 0.0)
	_pridej_pavucinu(Vector3(-3.985, 2.97 - 0.375, 2.95 - 0.375), PI / 2)
	_pridej_skrinku()
	th = 0.6
	ph = 1.05
	r = 2.6
	zoom_fov = 70.0
	cam.fov = 70.0
	_umisti_kameru()
	nastav_rezim("hra")
	_postav_ukoly()
	ui["titul"].text = cfg["nazev"]
	ui["podtitul"].text = "Den " + str(n) + " · Blyšť! v" + Hra.VERZE
	ui["cas"].get_parent().visible = cas_bonus
	ui["vyhra"].visible = false
	ui["pauza"].visible = false
	ui["numpad"].visible = false
	ui["bubak_karta"].visible = int(cfg["bubaci"]) > 0
	ui["napoveda"].modulate.a = 1.0
	if int(cfg["bubaci"]) > 0:
		_novy_bubak_priklad()
	_aktualizuj()
	Hra.hudba("hudba_hra")
	Hra.ambient("amb_ohen", -18.0)
	_toast(cfg["popis"])

func _pridej_nadobi(model: String, text: String, pos: Vector3) -> void:
	var u := _model(model, pos, randf() * TAU, 0.4)
	var hit := _telo_tuk(0.85, "nadobi", null)
	u.add_child(hit)
	hit.position = Vector3(0, 0.4, 0)
	var st := _stitek(text)
	st.pixel_size = 0.0021 / 0.4
	st.position = Vector3(0, 0.9, 0)
	u.add_child(st)
	var zaz := {"uzel": u, "stitek": st, "hotovo": false}
	hit.set_meta("obj", zaz)
	nadobi.append(zaz)

func _pridej_pavucinu(pos: Vector3, rot_y: float) -> void:
	var u := Node3D.new()
	u.position = pos
	u.rotation.y = rot_y
	add_child(u)
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + "pavucina.png")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var plocha := _sit(q, m, Vector3.ZERO, u, false)
	var pavouk := Node3D.new()
	pavouk.position = Vector3(0.0, -0.05, 0.03)
	u.add_child(pavouk)
	_koule(0.055, _mat(Hra.INK, 0.5), Vector3.ZERO, pavouk, false)
	for s in [-1, 1]:
		_koule(0.014, _svitici(Color.WHITE), Vector3(s * 0.02, 0.015, 0.045), pavouk, false)
	var hit := _telo_tuk(0.5, "pavucina", null)
	u.add_child(hit)
	var zaz := {"uzel": u, "mat": m, "pavouk": pavouk, "hotovo": false}
	hit.set_meta("obj", zaz)
	pavuciny.append(zaz)

func _spawn_bubaka() -> void:
	var u := Node3D.new()
	var kraje := [Vector3(-3.4, 0, -1.2), Vector3(-2.0, 0, 2.4), Vector3(3.4, 0, 2.2), Vector3(3.4, 0, 0.0), Vector3(0.5, 0, 2.4)]
	u.position = kraje[randi() % kraje.size()]
	add_child(u)
	var telo := Node3D.new()
	u.add_child(telo)
	var srst := _mat(Color("8A86A0"), 1.0)
	_koule(0.2, srst, Vector3(0, 0.2, 0), telo)
	for i in 10:
		var a := i * TAU / 10.0
		_koule(0.075, srst, Vector3(cos(a) * 0.17, 0.2 + sin(i * 1.7) * 0.08, sin(a) * 0.17), telo, false)
	for s in [-1, 1]:
		_koule(0.05, _svitici(Color.WHITE), Vector3(0.16, 0.27, s * 0.07), telo, false)
		_koule(0.025, _svitici(Hra.INK), Vector3(0.2, 0.27, s * 0.07), telo, false)
	var cedule := _stitek("?", Color.WHITE)
	cedule.font_size = 140
	cedule.position = Vector3(0, 0.62, 0)
	u.add_child(cedule)
	var hit := _telo_tuk(0.45, "bubak", null)
	hit.position = Vector3(0, 0.25, 0)
	u.add_child(hit)
	var zaz := {"uzel": u, "telo": telo, "cedule": cedule, "cislo": 0, "cil": _nahodny_cil(), "rychlost": randf_range(0.7, 1.1), "faze": randf() * 10.0, "hotovo": false}
	hit.set_meta("obj", zaz)
	bubaci.append(zaz)
	# číslo: pokud žádný živý bubák nemá správný výsledek, dostane ho tenhle
	var ma_spravny := false
	for b in bubaci:
		if not b["hotovo"] and b != zaz and int(b["cislo"]) == int(bubak_priklad.get("vysledek", -1)):
			ma_spravny = true
	_nastav_cislo(zaz, int(bubak_priklad.get("vysledek", 0)) if not ma_spravny else Hra.spatna_odpoved(int(bubak_priklad.get("vysledek", 10))))
	u.scale = Vector3.ONE * 0.01
	create_tween().tween_property(u, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Hra.zvuk("pisk", randf_range(0.9, 1.1), -8.0)

func _nahodny_cil() -> Vector3:
	for i in 10:
		var p := Vector3(randf_range(-3.3, 3.3), 0, randf_range(-1.3, 2.7))
		# vyhni se stolu a kamnům
		if Vector2(p.x - 0.6, p.z - 0.6).length() < 1.2:
			continue
		if p.x < -2.7 and p.z > 0.1 and p.z < 1.7:
			continue
		return p
	return Vector3(2.0, 0, 2.0)

# ======================================================================
#  HUD
# ======================================================================
func _panel(barva: Color, radius: int = 22) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Hra.styl(barva, radius, 4, 6)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", s)
	return p

func _hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	ui["root"] = root
	var lista := _panel(Hra.PAPER)
	lista.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lista.offset_left = 12
	lista.offset_right = -12
	lista.offset_top = 12
	root.add_child(lista)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	lista.add_child(hb)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -6)
	hb.add_child(tv)
	ui["titul"] = Hra.popisek("Kuchyně", 34, Hra.CORAL, Hra.font_nadpis)
	tv.add_child(ui["titul"])
	ui["podtitul"] = Hra.popisek("", 14, Hra.MUTE, Hra.font_tucny)
	tv.add_child(ui["podtitul"])
	var mer := HBoxContainer.new()
	mer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mer.alignment = BoxContainer.ALIGNMENT_CENTER
	mer.add_theme_constant_override("separation", 12)
	hb.add_child(mer)
	mer.add_child(Hra.popisek("Čistota", 20, Hra.INK, Hra.font_tucny))
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(280, 26)
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("E9E1F7")
	bg.set_corner_radius_all(14)
	bg.set_border_width_all(3)
	bg.border_color = Hra.INK
	var fl := StyleBoxFlat.new()
	fl.bg_color = Hra.MINT
	fl.set_corner_radius_all(14)
	fl.set_border_width_all(3)
	fl.border_color = Hra.INK
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fl)
	mer.add_child(pb)
	ui["mer"] = pb
	ui["pct"] = Hra.popisek("0 %", 22, Hra.INK, Hra.font_tucny)
	ui["pct"].custom_minimum_size = Vector2(70, 0)
	mer.add_child(ui["pct"])
	var hv := _panel(Hra.GRAPE, 30)
	hb.add_child(hv)
	var hvb := HBoxContainer.new()
	hv.add_child(hvb)
	var ik := TextureRect.new()
	ik.texture = tex_hvezdicka
	ik.modulate = Hra.GOLD
	ik.custom_minimum_size = Vector2(28, 28)
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hvb.add_child(ik)
	ui["hvezdy"] = Hra.popisek(str(int(Hra.data["hvezdy"])), 24, Color.WHITE, Hra.font_tucny)
	hvb.add_child(ui["hvezdy"])
	var pauza := Hra.tlacitko("II", Color.WHITE, 24, 64)
	pauza.pressed.connect(_pauza)
	hb.add_child(pauza)
	# časovač
	var cp := _panel(Hra.CORAL, 30)
	cp.position = Vector2(24, 104)
	root.add_child(cp)
	ui["cas"] = Hra.popisek("4:00", 30, Color.WHITE, Hra.font_nadpis)
	cp.add_child(ui["cas"])
	# karta s příkladem pro bubáky
	var bk := _panel(Hra.GOLD, 24)
	bk.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bk.offset_bottom = -18
	root.add_child(bk)
	var bkh := HBoxContainer.new()
	bkh.add_theme_constant_override("separation", 14)
	bk.add_child(bkh)
	bkh.add_child(Hra.popisek("Chyť bu·bá·ka s vý·sled·kem:", 24, Hra.INK, Hra.font_nadpis))
	ui["bubak_priklad"] = Hra.popisek("7 · 8 = ?", 38, Hra.INK, Hra.font_nadpis)
	bkh.add_child(ui["bubak_priklad"])
	ui["bubak_karta"] = bk
	# úkoly
	var uk := _panel(Hra.PAPER)
	uk.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	uk.offset_left = -396
	uk.offset_right = -12
	uk.offset_top = 104
	root.add_child(uk)
	var ukv := VBoxContainer.new()
	ukv.add_theme_constant_override("separation", 8)
	uk.add_child(ukv)
	ukv.add_child(Hra.popisek("ÚKOLY", 15, Hra.GRAPE, Hra.font_tucny))
	var seznam := VBoxContainer.new()
	seznam.add_theme_constant_override("separation", 6)
	ukv.add_child(seznam)
	ui["seznam"] = seznam
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 8)
	ukv.add_child(tl)
	var prec := Hra.tlacitko("Přečíst", Hra.SKY, 18)
	prec.pressed.connect(_precti_ukoly)
	tl.add_child(prec)
	var kde := Hra.tlacitko("Kde je špína?", Hra.GOLD, 18)
	kde.pressed.connect(func():
		zvyraznit_do = cas + 2.2
		Hra.zvuk("trpyt", 1.0, -10.0))
	tl.add_child(kde)
	# nápověda
	var nap := Hra.obrys(Hra.popisek("Nejdřív věci přetáhni na místo · potom utírej · táhni jinde = rozhlížení", 18, Color.WHITE, Hra.font_tucny), Hra.INK, 10)
	nap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	nap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nap.offset_bottom = -110
	nap.offset_top = -140
	nap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(nap)
	ui["napoveda"] = nap
	var ko := Hra.obrys(Hra.popisek("KOMBO ×2!", 72, Hra.GOLD, Hra.font_nadpis), Hra.INK, 22)
	ko.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ko.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ko.offset_top = 150
	ko.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ko.modulate.a = 0.0
	root.add_child(ko)
	ui["kombo"] = ko
	var to := _panel(Hra.GOLD, 18)
	to.set_anchors_preset(Control.PRESET_CENTER_TOP)
	to.grow_horizontal = Control.GROW_DIRECTION_BOTH
	to.offset_top = 104
	to.modulate.a = 0.0
	to.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(to)
	ui["toast_l"] = Hra.popisek("", 26, Hra.INK, Hra.font_nadpis)
	to.add_child(ui["toast_l"])
	ui["toast"] = to
	var rp := _panel(Color("DFF7EE"), 20)
	rp.position = Vector2(24, 176)
	rp.visible = false
	rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rp)
	var rh := VBoxContainer.new()
	rh.add_theme_constant_override("separation", 0)
	rp.add_child(rh)
	rh.add_child(Hra.popisek("Mourek radí:", 20, Hra.GRAPE, Hra.font_nadpis))
	var rl := Hra.popisek("", 24, Hra.INK, Hra.font_nadpis)
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rl.custom_minimum_size = Vector2(500, 0)
	rh.add_child(rl)
	ui["rada"] = rp
	ui["rada_l"] = rl
	var zb := VBoxContainer.new()
	zb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	zb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	zb.offset_right = -18
	zb.offset_bottom = -18
	zb.add_theme_constant_override("separation", 10)
	root.add_child(zb)
	var zp := Hra.tlacitko("+", Color.WHITE, 40, 84)
	zp.pressed.connect(func(): _zoom(-12.0))
	zb.add_child(zp)
	var zm := Hra.tlacitko("-", Color.WHITE, 40, 84)
	zm.pressed.connect(func(): _zoom(12.0))
	zb.add_child(zm)
	_hud_numpad(root)
	_hud_vyhra(root)
	_hud_pauza(root)

func _overlay(root: Control) -> Control:
	var o := ColorRect.new()
	o.color = Color(0.141, 0.086, 0.29, 0.55)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(o)
	return o

func _hud_vyhra(root: Control) -> void:
	var o := _overlay(root)
	ui["vyhra"] = o
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(cc)
	var p := _panel(Hra.PAPER, 30)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := Hra.popisek("Kuchyně se blyští!", 52, Hra.CORAL, Hra.font_nadpis)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var hv := HBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 6)
	hv.custom_minimum_size = Vector2(560, 70)
	v.add_child(hv)
	ui["vyhra_hvezdy"] = hv
	ui["vyhra_info"] = Hra.popisek("", 22, Hra.MUTE, Hra.font_tucny)
	ui["vyhra_info"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ui["vyhra_info"])
	var tl := HBoxContainer.new()
	tl.alignment = BoxContainer.ALIGNMENT_CENTER
	tl.add_theme_constant_override("separation", 14)
	v.add_child(tl)
	var k := Hra.tlacitko("Do kalendáře", Hra.MINT, 26, 240)
	k.pressed.connect(func(): emit_signal("chce_odejit"))
	tl.add_child(k)
	var z := Hra.tlacitko("Znovu", Color.WHITE, 26, 160)
	z.pressed.connect(func(): zacni_den(den))
	tl.add_child(z)

func _hud_pauza(root: Control) -> void:
	var o := _overlay(root)
	ui["pauza"] = o
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(cc)
	var p := _panel(Hra.PAPER, 30)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var t := Hra.popisek("Pauza", 52, Hra.GRAPE, Hra.font_nadpis)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var a := Hra.tlacitko("Pokračovat", Hra.GOLD, 30, 320)
	a.pressed.connect(func(): ui["pauza"].visible = false)
	v.add_child(a)
	var b := Hra.tlacitko("Do kalendáře", Color.WHITE, 26, 320)
	b.pressed.connect(func():
		ui["pauza"].visible = false
		emit_signal("chce_odejit"))
	v.add_child(b)

func _pauza() -> void:
	ui["pauza"].visible = true

func _ukol_radek(klic: String, text: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var kr := Panel.new()
	kr.custom_minimum_size = Vector2(26, 26)
	kr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := StyleBoxFlat.new()
	s.bg_color = Color.WHITE
	s.set_corner_radius_all(13)
	s.set_border_width_all(3)
	s.border_color = Hra.INK
	kr.add_theme_stylebox_override("panel", s)
	h.add_child(kr)
	var l := Hra.popisek(text, 22, Hra.INK, Hra.font_nadpis)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var n := Hra.popisek("", 15, Hra.MUTE, Hra.font_tucny)
	n.custom_minimum_size = Vector2(50, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	ui["seznam"].add_child(h)
	ui["u_" + klic] = {"styl": s, "text": l, "n": n}

func _postav_ukoly() -> void:
	for c in ui["seznam"].get_children():
		c.queue_free()
	_ukol_radek("veci", "1. U·kliď vě·ci na mís·to")
	_ukol_radek("pavuciny", "2. Smeť pa·vu·či·ny")
	_ukol_radek("podlaha", "3. Se·tři pod·la·hu")
	_ukol_radek("stul", "3. Se·tři stůl")
	_ukol_radek("okno", "3. U·myj ok·no")
	_ukol_radek("skrinka", "O·de·mkni skříň·ku (?)")
	if int(cfg["bubaci"]) > 0:
		_ukol_radek("bubaci", "Chyť pra·cho·vé bu·bá·ky")

func _ukol(klic: String, hotovo: bool, popis: String) -> void:
	if not ui.has("u_" + klic):
		return
	var u: Dictionary = ui["u_" + klic]
	u["n"].text = popis
	u["styl"].bg_color = Hra.MINT if hotovo else Color.WHITE
	u["text"].add_theme_color_override("font_color", Color("9A93B5") if hotovo else Hra.INK)

func _precti_ukoly() -> void:
	var t := "Setři podlahu. Setři stůl. Umyj okno. Smeť pavučiny. Ukliď věci na místo. Odemkni skříňku s otazníkem."
	if int(cfg.get("bubaci", 0)) > 0:
		t += " Chyť bubáka s výsledkem: " + String(bubak_priklad.get("cteni", ""))
	if ui["rada"].visible and posledni_rada != "":
		t = posledni_rada
	if ui["numpad"].visible:
		t = String(skrinka_priklad.get("cteni", ""))
	if not Hra.precti(t):
		_toast("Čtení nahlas tu nejde")

func _nastav_nastroj(_n: String) -> void:
	pass

func _toast(text: String) -> void:
	ui["toast_l"].text = text
	var t: Control = ui["toast"]
	t.reset_size()
	var tw := create_tween()
	tw.tween_property(t, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.8)
	tw.tween_property(t, "modulate:a", 0.0, 0.35)

func _ukaz_kombo() -> void:
	var k: Label = ui["kombo"]
	k.text = "KOMBO ×" + str(kombo) + "!"
	k.pivot_offset = k.size / 2.0
	k.scale = Vector2(0.4, 0.4)
	k.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(k, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(0.7)
	tw.tween_property(k, "modulate:a", 0.0, 0.4)
	Hra.zvuk("kombo", 0.9 + kombo * 0.12, -2.0)

# ======================================================================
#  PRŮBĚH
# ======================================================================
func _aktualizuj() -> void:
	if rezim != "hra":
		return
	var hlasky := {"podlaha": "Podlaha se blyští!", "stul": "Stůl je čistý!", "okno": "Okno je jako nové!"}
	var vahy := {"podlaha": 26.0, "stul": 10.0, "okno": 10.0}
	var pct := 0.0
	for sp in spiny:
		var v := _postup(sp)
		var k: String = sp["nazev"]
		pct += v * vahy[k]
		_ukol(k, v >= 1.0, str(int(v * 100)) + " %" if _veci_hotove() else "potom")
		if v >= 1.0 and not sp["hotovo"]:
			sp["hotovo"] = true
			var mi: MeshInstance3D = sp["mesh"]
			var tw := create_tween()
			tw.tween_property(sp["mat"], "albedo_color:a", 0.0, 0.5)
			tw.tween_callback(mi.hide)
			_vybuch(mi.global_position + Vector3(0, 0.2, 0), 40, 1.6)
			Hra.zvuk("hotovo", 1.0, -4.0)
			_toast(hlasky[k])
	pct += float(pavuciny_hotovo) / 2.0 * 12.0
	_ukol("pavuciny", pavuciny_hotovo >= 2, str(pavuciny_hotovo) + "/2" if _veci_hotove() else "potom")
	pct += float(veci_hotovo) / float(max(1, veci_cil)) * 26.0
	_ukol("veci", veci_hotovo >= veci_cil, str(veci_hotovo) + "/" + str(veci_cil))
	pct += float(skrinka_hotovo) / float(max(1, skrinka_cil)) * 16.0
	_ukol("skrinka", skrinka_otevrena, str(skrinka_hotovo) + "/" + str(skrinka_cil))
	var bub_celkem := int(cfg["bubaci"])
	if bub_celkem > 0:
		var vb := minf(1.0, float(bubaci_chyceno) / float(bub_celkem))
		pct = pct * 0.85 + vb * 15.0
		_ukol("bubaci", bubaci_chyceno >= bub_celkem, str(mini(bubaci_chyceno, bub_celkem)) + "/" + str(bub_celkem))
		if bubaci_chyceno >= bub_celkem:
			ui["bubak_karta"].visible = false
	var cele := int(round(pct))
	ui["mer"].value = cele
	ui["pct"].text = str(cele) + " %"
	if cele >= 100 and not dokonceno:
		_vyhra()

func _vyhra() -> void:
	dokonceno = true
	var hv := 3 + (kombo_max - 1)
	var info := "Kombo ×" + str(kombo_max)
	if cas_bonus and zbyva_cas > 0.0:
		hv += 2
		info += " · Stihla jsi to! +2"
	var zisk := Hra.zapis_den(den, hv)
	ui["hvezdy"].text = str(int(Hra.data["hvezdy"]))
	for i in 4:
		get_tree().create_timer(i * 0.25).timeout.connect(func():
			_vybuch(Vector3(randf_range(-2, 3), 1.5, randf_range(-1, 2)), 30, 1.5))
	Hra.zvuk("fanfara", 1.0, 0.0)
	Hra.hudba_vyska(1.0)
	await get_tree().create_timer(1.0).timeout
	var box: HBoxContainer = ui["vyhra_hvezdy"]
	for c in box.get_children():
		c.queue_free()
	ui["vyhra_info"].text = info + ("   (nový rekord +" + str(zisk) + ")" if zisk > 0 else "")
	ui["vyhra"].visible = true
	for i in hv:
		var t := TextureRect.new()
		t.texture = tex_hvezdicka
		t.modulate = Hra.GOLD
		t.custom_minimum_size = Vector2(60, 60)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.pivot_offset = Vector2(30, 30)
		t.scale = Vector2.ZERO
		box.add_child(t)
		var tw := create_tween()
		tw.tween_interval(0.2 + i * 0.18)
		tw.tween_property(t, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_callback(func(): Hra.zvuk("ding", 1.0 + i * 0.08, -4.0))
	emit_signal("den_dokoncen", den, hv, zisk)

func _process(delta: float) -> void:
	cas += delta
	var fl := sin(cas * 9.0) * 0.25 + sin(cas * 23.0) * 0.15
	ohen_svetlo.light_energy = 1.6 + fl
	ohen_zare.transparency = 0.3 - fl * 0.3
	if plaminek:
		plaminek.scale.x = 1.0 + sin(cas * 13.0) * 0.12
	for i in zarovky.size():
		var on := sin(cas * 2.0 + i * 1.7) > -0.5
		zarovky[i][0].visible = on
		zarovky[i][1].visible = on
	hvezda.rotation.z = sin(cas * 1.3) * 0.15
	mourek_hlava.rotation.z = sin(cas * 0.8) * 0.1
	mourek_ocas.rotation.y = sin(cas * 1.6) * 0.3
	if is_instance_valid(skrinka_znacka):
		skrinka_znacka.position.y = 2.25 + sin(cas * 2.5) * 0.05
	if rezim == "menu":
		th += delta * 0.09
		ph = 1.1 + sin(cas * 0.2) * 0.08
		_umisti_kameru()
		return
	if ui["pauza"].visible or ui["vyhra"].visible or ui["numpad"].visible:
		return
	_zvyrazni_cile(cas)
	var hl := 0.0
	if cas < zvyraznit_do:
		hl = 0.5 + 0.5 * sin(cas * 10.0)
	for sp in spiny:
		sp["mat"].emission_energy_multiplier = hl * 1.4
	if kombo > 1 and cas - kombo_posledni > 1.3:
		kombo = 1
		kombo_davka = 0.0
		Hra.hudba_vyska(1.0)
	if cas_bonus and not dokonceno:
		var pred := zbyva_cas
		zbyva_cas = max(0.0, zbyva_cas - delta)
		var s := int(ceil(zbyva_cas))
		ui["cas"].text = "%d:%02d" % [s / 60, s % 60]
		if zbyva_cas <= 10.0 and int(ceil(pred)) != s and s > 0:
			Hra.zvuk("tik", 1.0, -8.0)
		if zbyva_cas <= 0.0 and pred > 0.0:
			_toast("Čas vypršel – dokonči to v klidu")
			ui["cas"].text = "0:00"
	# bubáci: drž 2–3 živé, dokud nejsou všichni chyceni
	var bub_celkem := int(cfg.get("bubaci", 0))
	if bub_celkem > 0 and bubaci_chyceno < bub_celkem:
		bubak_timer -= delta
		var zivi := 0
		for b in bubaci:
			if not b["hotovo"]:
				zivi += 1
		if bubak_timer <= 0.0 and zivi < 3:
			bubak_timer = randf_range(2.0, 4.0) if zivi >= 1 else 0.8
			_spawn_bubaka()
	for b in bubaci:
		if b["hotovo"]:
			continue
		var u: Node3D = b["uzel"]
		var cilp: Vector3 = b["cil"]
		var smer := cilp - u.position
		smer.y = 0
		if smer.length() < 0.2:
			b["cil"] = _nahodny_cil()
		else:
			u.position += smer.normalized() * b["rychlost"] * delta
			u.rotation.y = lerp_angle(u.rotation.y, atan2(-smer.z, smer.x), delta * 8.0)
		b["faze"] += delta * 11.0
		b["telo"].position.y = abs(sin(b["faze"])) * 0.12

# ======================================================================
#  VSTUP
# ======================================================================
func _unhandled_input(event: InputEvent) -> void:
	if rezim != "hra" or ui["pauza"].visible or ui["vyhra"].visible or ui["numpad"].visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var stirat := false
			var nest := false
			if dotyky.is_empty():
				var hv := _paprsek(event.position, 2)
				if not hv.is_empty() and hv["collider"].has_meta("druh") and hv["collider"].get_meta("druh") == "vec":
					var v: Dictionary = hv["collider"].get_meta("obj")
					if not v["hotovo"]:
						nest = true
						nesena = v
						v["uzel"].scale = Vector3.ONE * float(v["meritko"]) * 1.2
						Hra.zvuk("klik", 1.2, -8.0)
				if not nest and _veci_hotove():
					stirat = not _paprsek(event.position, 1).is_empty()
			dotyky[event.index] = {"pos": event.position, "stirat": stirat, "nest": nest}
			pohyb = 0.0
			if dotyky.size() == 2:
				var v: Array = dotyky.values()
				pinch0 = (v[0]["pos"] - v[1]["pos"]).length()
				pinch_r = zoom_fov
				for d in dotyky.values():
					d["stirat"] = false
				if not nesena.is_empty():
					var vv: Dictionary = nesena
					nesena = {}
					vv["uzel"].scale = Vector3.ONE * float(vv["meritko"])
					_vrat_vec(vv)
				for d in dotyky.values():
					d["nest"] = false
			if stirat:
				_stirej(event.position)
			ui["napoveda"].modulate.a = 0.0
		else:
			var dz: Dictionary = dotyky.get(event.index, {})
			if dz.get("nest", false):
				if pohyb < 14.0 and not nesena.is_empty():
					var vv: Dictionary = nesena
					nesena = {}
					vv["uzel"].scale = Vector3.ONE * float(vv["meritko"])
					_vrat_vec(vv)
					_toast("Pře·táh·ni to prs·tem na správ·né mís·to")
				else:
					_pust(event.position)
			elif dotyky.size() == 1 and pohyb < 14.0:
				_tukni(event.position)
			dotyky.erase(event.index)
			if dotyky.size() < 2:
				pinch0 = 0.0
	elif event is InputEventScreenDrag:
		if not dotyky.has(event.index):
			return
		pohyb += event.relative.length()
		var dd: Dictionary = dotyky[event.index]
		dd["pos"] = event.position
		if dotyky.size() >= 2:
			var v: Array = dotyky.values()
			var d: float = (v[0]["pos"] - v[1]["pos"]).length()
			if pinch0 > 0.0 and d > 0.0:
				zoom_fov = clampf(pinch_r * pinch0 / d, 28.0, 75.0)
				cam.fov = zoom_fov
			th -= event.relative.x * 0.0025
			ph -= event.relative.y * 0.002
			_umisti_kameru()
			return
		if dd.get("nest", false):
			_nes(event.position)
		elif dd["stirat"]:
			_stirej(event.position)
		else:
			var citl := zoom_fov / 70.0
			th -= event.relative.x * 0.005 * citl
			ph -= event.relative.y * 0.004 * citl
			_umisti_kameru()

func _paprsek(pos: Vector2, maska: int) -> Dictionary:
	var od := cam.project_ray_origin(pos)
	var do_ := od + cam.project_ray_normal(pos) * 60.0
	var q := PhysicsRayQueryParameters3D.create(od, do_, maska)
	return get_world_3d().direct_space_state.intersect_ray(q)

func _stirej(pos: Vector2) -> void:
	var hit := _paprsek(pos, 1)
	if hit.is_empty():
		return
	stirej_bod(hit["collider"], hit["position"])

func stirej_bod(col: Object, bod: Vector3) -> void:
	if not col.has_meta("spina"):
		return
	var sp: Dictionary = col.get_meta("spina")
	var od := _setri(sp, bod)
	if od <= 0.0:
		return
	stirani_pocet += 1
	if stirani_pocet % 3 == 0:
		_vybuch(bod + Vector3(0, 0.05, 0), 2, 0.2, true)
	if stirani_pocet % 4 == 0:
		Hra.zvuk("swish", randf_range(0.85, 1.25) + (kombo - 1) * 0.05, -8.0)
	# kombo
	if cas - kombo_posledni < 0.6:
		kombo_davka += od
	else:
		kombo_davka = od
	kombo_posledni = cas
	var nove: int = min(5, 1 + int(kombo_davka / 650.0))
	if nove > kombo:
		kombo = nove
		kombo_max = max(kombo_max, kombo)
		_ukaz_kombo()
		Hra.hudba_vyska(1.0 + (kombo - 1) * 0.02)
	_aktualizuj()

func _veci_hotove() -> bool:
	for v in veci:
		if not v["hotovo"]:
			return false
	return true

func _tukni(pos: Vector2) -> void:
	var hit := _paprsek(pos, 2)
	if not _veci_hotove():
		var je_pavucina: bool = not hit.is_empty() and hit["collider"].has_meta("druh") and hit["collider"].get_meta("druh") == "pavucina"
		if je_pavucina or (hit.is_empty() and not _paprsek(pos, 1).is_empty()):
			_rada("Nejdřív ukliď věci na místo. Utírání a pavučiny přijdou potom.")
			return
	if hit.is_empty():
		return
	tukni_na(hit["collider"])

func tukni_na(col: Object) -> void:
	if not col.has_meta("druh"):
		return
	var druh: String = col.get_meta("druh")
	match druh:
		"nadobi":
			var o: Dictionary = col.get_meta("obj")
			if o["hotovo"]:
				return
			o["hotovo"] = true
			o["stitek"].visible = false
			col.collision_layer = 0
			var u: Node3D = o["uzel"]
			var od := u.position
			var stred := (od + drez) / 2.0 + Vector3(0, 1.0, 0.5)
			Hra.zvuk("vzum", 1.0, -10.0)
			var let := func(k: float) -> void:
				var a := od.lerp(stred, k)
				var b := stred.lerp(drez, k)
				u.position = a.lerp(b, k)
				u.rotation.y = k * 7.0
				var sc: float = 0.4 * (1.0 if k < 0.8 else (1.0 - k) / 0.2)
				u.scale = Vector3.ONE * maxf(sc, 0.01)
			var tw := create_tween()
			tw.tween_method(let, 0.0, 1.0, 0.9)
			tw.tween_callback(func():
				u.visible = false
				_vybuch(drez, 22, 0.5)
				Hra.zvuk("cink", 1.0, -8.0)
				nadobi_hotovo += 1
				_toast("Nádobí je v dřezu!" if nadobi_hotovo >= 2 else "Šup do dřezu!")
				_aktualizuj())
		"pavucina":
			var p: Dictionary = col.get_meta("obj")
			if p["hotovo"]:
				return
			p["hotovo"] = true
			col.collision_layer = 0
			var u: Node3D = p["uzel"]
			_vybuch(u.global_position, 16, 0.5)
			Hra.zvuk("trpyt", 1.0, -10.0)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(p["mat"], "albedo_color:a", 0.0, 0.6)
			tw.tween_property(p["pavouk"], "position:y", -1.6, 0.6).set_ease(Tween.EASE_IN)
			tw.tween_property(u, "scale", Vector3.ONE * 0.5, 0.6)
			tw.chain().tween_callback(func():
				u.visible = false
				pavuciny_hotovo += 1
				_toast("Pavučina je pryč!")
				_aktualizuj())
		"skrinka":
			_otevri_numpad()
		"bubak":
			var b: Dictionary = col.get_meta("obj")
			if b["hotovo"]:
				return
			var u: Node3D = b["uzel"]
			if int(b["cislo"]) != int(bubak_priklad.get("vysledek", -1)):
				# špatně – bubák uskočí a zahihňá se
				Hra.zvuk("pisk", 1.3, -8.0)
				kombo = 1
				var tw2 := create_tween()
				tw2.tween_property(b["telo"], "scale", Vector3(1.3, 0.7, 1.3), 0.08)
				tw2.tween_property(b["telo"], "scale", Vector3.ONE, 0.15)
				b["cil"] = _nahodny_cil()
				b["rychlost"] = 1.8
				_toast(Hra.cislo_text(int(b["cislo"])) + " to není – zkus jiného")
				return
			b["hotovo"] = true
			col.collision_layer = 0
			_vybuch(u.position + Vector3(0, 0.3, 0), 24, 0.4)
			Hra.zvuk("pop", randf_range(0.9, 1.1), -6.0)
			var tw := create_tween()
			tw.tween_property(u, "scale", Vector3(1.4, 0.3, 1.4), 0.08)
			tw.tween_property(u, "scale", Vector3.ONE * 0.01, 0.15)
			tw.tween_callback(u.hide)
			bubaci_chyceno += 1
			_toast("Správně! " + str(bubak_priklad["text"]) + " = " + Hra.cislo_text(int(b["cislo"])))
			_novy_bubak_priklad()
			_aktualizuj()
		"kocka":
			mourek_bublina.visible = true
			Hra.zvuk("mnau", randf_range(0.95, 1.05), -8.0)
			var tw := create_tween()
			tw.tween_property(mourek, "position:y", 0.3, 0.18).set_ease(Tween.EASE_OUT)
			tw.tween_property(mourek, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN)
			get_tree().create_timer(1.8).timeout.connect(func(): mourek_bublina.visible = false)

# ======================================================================
#  TŘPYTKY
# ======================================================================
func _vybuch(pos: Vector3, pocet: int, rozptyl: float, male: bool = false) -> void:
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.explosiveness = 1.0
	cp.amount = max(1, pocet)
	cp.lifetime = 0.9 if not male else 0.6
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = rozptyl * 0.5
	cp.direction = Vector3.UP
	cp.spread = 70.0
	cp.initial_velocity_min = 0.8 if male else 1.6
	cp.initial_velocity_max = 1.4 if male else 3.2
	cp.gravity = Vector3(0, -3.5, 0)
	cp.angular_velocity_min = -360.0
	cp.angular_velocity_max = 360.0
	cp.scale_amount_min = 0.6
	cp.scale_amount_max = 1.3
	var krivka := Curve.new()
	krivka.add_point(Vector2(0, 1))
	krivka.add_point(Vector2(1, 0))
	cp.scale_amount_curve = krivka
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Hra.GOLD)
	g.add_point(0.3, Color("7BE3BF"))
	g.add_point(0.6, Color("FF8FB8"))
	g.add_point(0.8, Hra.SKY)
	cp.color_initial_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16) if not male else Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex_hvezdicka
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	cp.mesh = q
	cp.position = pos
	add_child(cp)
	cp.emitting = true
	get_tree().create_timer(cp.lifetime + 0.3).timeout.connect(cp.queue_free)

# ======================================================================
#  AUTOMATICKÝ TEST (headless)
# ======================================================================
func test_stirej(podil: float) -> void:
	## automatický test: setře část špíny pravidelnou mřížkou
	for sp in spiny:
		var mi: MeshInstance3D = sp["mesh"]
		var body: StaticBody3D = mi.get_child(0)
		var n := 34
		for iy in n:
			for ix in n:
				if float(iy * n + ix) / float(n * n) > podil:
					break
				var lp := Vector3((float(ix) / (n - 1) - 0.5) * float(sp["w"]), 0, (float(iy) / (n - 1) - 0.5) * float(sp["h"]))
				stirej_bod(body, mi.to_global(lp))
		print("TEST: ", sp["nazev"], " postup ", _postup(sp))

func test_tukej() -> void:
	for v in veci.duplicate():
		uloz_vec(v)
	for skupina in [pavuciny]:
		for n in skupina.duplicate():
			for c in n["uzel"].get_children():
				if c is StaticBody3D:
					tukni_na(c)
	while not skrinka_otevrena:
		_otevri_numpad()
		odpovez_skrinka(int(skrinka_priklad["vysledek"]))
	var pojistka := 0
	while bubaci_chyceno < int(cfg["bubaci"]) and pojistka < 60:
		pojistka += 1
		var zivi := 0
		for b in bubaci:
			if not b["hotovo"]:
				zivi += 1
		if zivi < 3:
			_spawn_bubaka()
		for b in bubaci.duplicate():
			if not b["hotovo"] and int(b["cislo"]) == int(bubak_priklad["vysledek"]):
				for c in b["uzel"].get_children():
					if c is StaticBody3D:
						tukni_na(c)
				break
	print("TEST: bubáci ", bubaci_chyceno, " skříňka ", skrinka_otevrena)

func smoke_test() -> void:
	print("SMOKE: start den 2")
	zacni_den(2)
	test_tukej()
	test_stirej(1.0)
	_aktualizuj()
	print("SMOKE: kombo max ", kombo_max, " procenta ", ui["pct"].text)

func _pridej_skrinku() -> void:
	## zamčená horní skříňka – otevře se po vyřešení příkladů
	skrinka_znacka = Node3D.new()
	skrinka_znacka.position = Vector3(-0.25, 2.25, -2.45)
	add_child(skrinka_znacka)
	var l := _stitek("?", Hra.GOLD)
	l.font_size = 120
	skrinka_znacka.add_child(l)
	_zare(Hra.GOLD, 1.4, Vector3(0, 0, -0.05), skrinka_znacka, 0.6)
	var hit := _telo_tuk(0.6, "skrinka", null)
	skrinka_znacka.add_child(hit)

func _nastav_cislo(b: Dictionary, c: int) -> void:
	b["cislo"] = c
	b["cedule"].text = Hra.cislo_text(c)

func _novy_bubak_priklad() -> void:
	bubak_priklad = Hra.priklad()
	ui["bubak_priklad"].text = bubak_priklad["text"] + " = ?"
	var zivi := []
	for b in bubaci:
		if not b["hotovo"]:
			zivi.append(b)
	if zivi.is_empty():
		return
	var spravny: Dictionary = zivi[randi() % zivi.size()]
	for b in zivi:
		_nastav_cislo(b, int(bubak_priklad["vysledek"]) if b == spravny else Hra.spatna_odpoved(int(bubak_priklad["vysledek"])))

func _hud_numpad(root: Control) -> void:
	var o := _overlay(root)
	ui["numpad"] = o
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(cc)
	var p := _panel(Hra.PAPER, 30)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	ui["np_nadpis"] = Hra.popisek("Zamčená skříňka · 1/3", 26, Hra.GRAPE, Hra.font_nadpis)
	ui["np_nadpis"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ui["np_nadpis"])
	ui["np_priklad"] = Hra.popisek("7 · 8", 50, Hra.INK, Hra.font_nadpis)
	ui["np_priklad"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui["np_priklad"].custom_minimum_size = Vector2(420, 0)
	ui["np_priklad"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ui["np_priklad"])
	var od := PanelContainer.new()
	var ods := Hra.styl(Color.WHITE, 16, 4, 0)
	od.add_theme_stylebox_override("panel", ods)
	v.add_child(od)
	ui["np_odpoved"] = Hra.popisek("", 46, Hra.INK, Hra.font_nadpis)
	ui["np_odpoved"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui["np_odpoved"].custom_minimum_size = Vector2(0, 60)
	od.add_child(ui["np_odpoved"])
	ui["np_ramecek"] = ods
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Smaž", "0", "OK"]:
		var barva := Color.WHITE
		if k == "OK":
			barva = Hra.MINT
		elif k == "Smaž":
			barva = Color("F3C1C7")
		var b := Hra.tlacitko(k, barva, 30, 130)
		b.pressed.connect(func(): _numpad_klavesa(k))
		g.add_child(b)
	var z := Hra.tlacitko("Zavřít", Color.WHITE, 20)
	z.pressed.connect(func(): ui["numpad"].visible = false)
	v.add_child(z)

func _otevri_numpad() -> void:
	if skrinka_otevrena:
		return
	skrinka_priklad = Hra.priklad()
	ui["np_nadpis"].text = "Zamčená skříňka · " + str(skrinka_hotovo + 1) + "/" + str(skrinka_cil)
	ui["np_priklad"].text = skrinka_priklad["text"] + " ="
	ui["np_odpoved"].text = ""
	ui["np_ramecek"].bg_color = Color.WHITE
	ui["numpad"].visible = true

func _numpad_klavesa(k: String) -> void:
	var t: String = ui["np_odpoved"].text
	if k == "Smaž":
		ui["np_odpoved"].text = t.substr(0, max(0, t.length() - 1))
		return
	if k == "OK":
		odpovez_skrinka(int(t) if t != "" else -999999)
		return
	if t.length() < 6:
		ui["np_odpoved"].text = t + k

func odpovez_skrinka(cislo: int) -> void:
	if cislo == int(skrinka_priklad["vysledek"]):
		skrinka_hotovo += 1
		Hra.zvuk("hotovo", 1.0, -6.0)
		ui["np_ramecek"].bg_color = Hra.MINT
		if skrinka_hotovo >= skrinka_cil:
			skrinka_otevrena = true
			ui["numpad"].visible = false
			if is_instance_valid(skrinka_znacka):
				_vybuch(skrinka_znacka.global_position, 40, 0.8)
				skrinka_znacka.queue_free()
			Hra.zvuk("trpyt", 1.0, -6.0)
			_toast("Skříňka je otevřená! Uvnitř byla zlatá ozdoba.")
			_aktualizuj()
		else:
			get_tree().create_timer(0.5).timeout.connect(_otevri_numpad)
	else:
		Hra.zvuk("dvirka", 0.8, -6.0)
		ui["np_ramecek"].bg_color = Color("F3C1C7")
		ui["np_odpoved"].text = ""
		_toast("Ještě jednou – spočítej to v klidu")

func _cile() -> void:
	## místa, kam se věci ukládají (recyklační koše, police, křeslo, dřez)
	var kose := [["papir", "PA·PÍR", Color("2F6FD8"), Vector3(3.55, 0, 1.4)], ["plast", "PLAST", Color("F2C230"), Vector3(3.55, 0, 1.95)], ["sklo", "SKLO", Color("2BA66F"), Vector3(3.55, 0, 2.5)]]
	for k in kose:
		var u := Node3D.new()
		u.position = k[3]
		add_child(u)
		var barva: Color = k[2]
		_valec(0.22, 0.25, 0.62, _mat(barva, 0.6), Vector3(0, 0.31, 0), u, 16)
		_valec(0.27, 0.27, 0.06, _mat(barva.darkened(0.25), 0.6), Vector3(0, 0.65, 0), u, 16)
		_kvadr(Vector3(0.12, 0.05, 0.04), _mat(barva.darkened(0.25)), Vector3(0, 0.7, 0), u)
		_kvadr(Vector3(0.36, 0.14, 0.02), _mat(Color.WHITE), Vector3(-0.18, 0.4, 0), u).rotation.y = PI / 2
		_pridej_cil(k[0], k[1], u, Vector3(0, 0.65, 0), Vector3(0, 1.05, 0), 0.5)
	# police na knížky na pravé stěně
	_model("shelf_A_big", Vector3(3.98, 1.45, -1.9), -PI / 2)
	var p := Node3D.new()
	p.position = Vector3(3.72, 1.53, -1.9)
	add_child(p)
	_pridej_cil("police", "PO·LI·CE", p, Vector3.ZERO, Vector3(0, 0.55, 0), 0.65)
	var kr := Node3D.new()
	kr.position = Vector3(-2.95, 0.62, 2.3)
	add_child(kr)
	_pridej_cil("kreslo", "KŘES·LO", kr, Vector3.ZERO, Vector3(0, 0.85, 0), 0.6)
	var ld := Node3D.new()
	ld.position = Vector3(-2.75, 1.0, -0.85)
	add_child(ld)
	_pridej_cil("lednice", "LED·NI·CE", ld, Vector3.ZERO, Vector3(-0.1, 0.95, 0), 0.7)
	var dz := Node3D.new()
	dz.position = drez
	add_child(dz)
	_pridej_cil("drez", "DŘEZ", dz, Vector3.ZERO, Vector3(0, 0.6, 0), 0.55)

func _pridej_cil(kat: String, text: String, uzel: Node3D, bod: Vector3, stitek_pos: Vector3, polomer: float) -> void:
	var st := _stitek(text, Color("DFF7EE"))
	st.position = stitek_pos
	uzel.add_child(st)
	var sb := StaticBody3D.new()
	sb.collision_layer = 4
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = polomer
	cs.shape = sh
	sb.add_child(cs)
	sb.position = bod
	uzel.add_child(sb)
	sb.set_meta("kat", kat)
	cile[kat] = {"uzel": uzel, "bod": bod, "stitek": st, "body": sb, "plne": 0}

func _vec_model(druh: String) -> Node3D:
	var u := Node3D.new()
	add_child(u)
	match druh:
		"kniha", "kniha2":
			var m := _model("book_single", Vector3.ZERO, 0.0, 0.7)
			remove_child(m)
			u.add_child(m)
			m.rotation = Vector3(0, 0, PI / 2)
			m.position = Vector3(0, 0.13, 0)
		"polstar":
			var m := _model("pillow_A" if randf() < 0.5 else "pillow_B", Vector3.ZERO, 0.0, 0.8)
			remove_child(m)
			u.add_child(m)
			m.position = Vector3(0, 0.08, 0)
		"kecup", "horcice":
			var m := _model("ketchup" if druh == "kecup" else "mustard", Vector3.ZERO, 0.0, 0.45)
			remove_child(m)
			u.add_child(m)
		"sklenice":
			var m := _model("jar_A_small", Vector3.ZERO, 0.0, 0.5)
			remove_child(m)
			u.add_child(m)
		"lahev":
			var sklo := StandardMaterial3D.new()
			sklo.albedo_color = Color(0.3, 0.75, 0.45, 0.8)
			sklo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sklo.roughness = 0.15
			_valec(0.075, 0.075, 0.24, sklo, Vector3(0, 0.12, 0), u, 14)
			_valec(0.03, 0.06, 0.08, sklo, Vector3(0, 0.28, 0), u, 12)
			_valec(0.032, 0.032, 0.05, sklo, Vector3(0, 0.34, 0), u, 12)
		"pet":
			var pm := StandardMaterial3D.new()
			pm.albedo_color = Color(0.75, 0.9, 1.0, 0.7)
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pm.roughness = 0.2
			_valec(0.07, 0.07, 0.26, pm, Vector3(0, 0.13, 0), u, 14)
			_valec(0.028, 0.065, 0.07, pm, Vector3(0, 0.295, 0), u, 12)
			_valec(0.032, 0.032, 0.04, _mat(Color("2F6FD8")), Vector3(0, 0.35, 0), u, 12)
			_valec(0.072, 0.072, 0.08, _mat(Color("FF6B7A")), Vector3(0, 0.15, 0), u, 14)
		"kelimek":
			_valec(0.06, 0.08, 0.12, _mat(Color("FFFFFF"), 0.5), Vector3(0, 0.06, 0), u, 16)
			_valec(0.082, 0.082, 0.01, _mat(Color("FFC93C")), Vector3(0, 0.125, 0), u, 16)
			_valec(0.071, 0.075, 0.04, _mat(Color("7BC6FF")), Vector3(0, 0.07, 0), u, 16)
		"noviny":
			_kvadr(Vector3(0.36, 0.035, 0.26), _mat(Color("E8E6E0")), Vector3(0, 0.02, 0), u)
			for i in 4:
				_kvadr(Vector3(0.28, 0.004, 0.02), _mat(Color("8A8796")), Vector3(0, 0.04, -0.08 + i * 0.05), u)
		"krabice":
			_kvadr(Vector3(0.28, 0.2, 0.22), _mat(Color("C9925A")), Vector3(0, 0.1, 0), u)
			_kvadr(Vector3(0.06, 0.205, 0.225), _mat(Color("E8C27A")), Vector3(0, 0.1, 0), u)
	return u

const VECI := [
	["talir", "TA·LÍŘ", "drez"], ["miska", "MIS·KA", "drez"], ["kniha", "KNÍŽ·KA", "police"], ["polstar", "POL·ŠTÁŘ", "kreslo"],
	["kecup", "KE·ČUP", "lednice"], ["noviny", "STA·RÉ NO·VI·NY", "papir"], ["pet", "PRÁZD·NÁ\nPET LAH·EV", "plast"], ["lahev", "SKLE·NĚ·NÁ\nLAH·EV", "sklo"],
	["kniha2", "SE·ŠIT", "police"], ["kelimek", "PLAS·TO·VÝ\nKE·LÍ·MEK", "plast"], ["krabice", "PA·PÍ·RO·VÁ\nKRA·BI·CE", "papir"], ["horcice", "HOŘ·ČI·CE", "lednice"],
	["sklenice", "PRÁZD·NÁ\nSKLE·NI·CE", "sklo"],
]
const RADY := {
	"drez": "Špinavé nádobí se myje. Patří do DŘEZU pod oknem.",
	"lednice": "Kečup a hořčice jsou jídlo. Jídlo patří do LEDNICE vedle kamen.",
	"police": "Knížky a sešity mají své místo na POLICI u pravého okna.",
	"kreslo": "Polštář patří zpátky do KŘESLA u kamen.",
	"plast": "Je to plastový odpad. Plast patří do ŽLUTÉHO koše PLAST.",
	"papir": "Je to odpad z papíru. Papír patří do MODRÉHO koše PAPÍR.",
	"sklo": "Je to odpad ze skla. Sklo patří do ZELENÉHO koše SKLO.",
}

func _pridej_veci(pocet: int, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var obsazeno := []
	for i in min(pocet, VECI.size()):
		var d: Array = VECI[i]
		var u: Node3D
		var pos := Vector3.ZERO
		if d[0] == "talir":
			u = _model("plate_dirty", Vector3.ZERO, rng.randf() * TAU, 0.4)
			pos = Vector3(0.1, 0.755, 1.05)
		elif d[0] == "miska":
			u = _model("bowl_dirty", Vector3.ZERO, rng.randf() * TAU, 0.4)
			pos = Vector3(1.1, 0.755, 0.15)
		else:
			u = _vec_model(d[0])
			for pokus in 30:
				pos = Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-1.3, 2.4))
				var ok := true
				if Vector2(pos.x - 0.6, pos.z - 0.6).length() < 1.25:
					ok = false
				if pos.x < -2.6 and pos.z > 0.0:
					ok = false
				if pos.x > 2.9 and pos.z > 1.0:
					ok = false
				if pos.x > 1.7 and pos.x < 3.1 and pos.z > 2.1:
					ok = false
				for o in obsazeno:
					if pos.distance_to(o) < 0.7:
						ok = false
				if ok:
					break
			u.rotation.y = rng.randf() * TAU
		obsazeno.append(pos)
		u.position = pos
		var meritko := u.scale.x
		var st := _stitek(d[1])
		st.pixel_size = 0.0021 / meritko
		st.position = Vector3(0, 0.55 / meritko, 0)
		u.add_child(st)
		var hit := _telo_tuk(0.32 / meritko, "vec", null)
		hit.position = Vector3(0, 0.12 / meritko, 0)
		u.add_child(hit)
		var zaz := {"uzel": u, "stitek": st, "kat": d[2], "nazev": d[1], "start": pos, "meritko": meritko, "hotovo": false, "body": hit, "chyby": 0}
		hit.set_meta("obj", zaz)
		veci.append(zaz)
	veci_cil = veci.size()

func _nes(pos: Vector2) -> void:
	if nesena.is_empty():
		return
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if d.y > -0.02:
		return
	var t := (0.95 - o.y) / d.y
	var p := o + d * t
	p.x = clampf(p.x, -3.7, 3.7)
	p.z = clampf(p.z, -2.6, 2.7)
	var u: Node3D = nesena["uzel"]
	u.position = u.position.lerp(p, 0.6)

func _pust(pos: Vector2) -> void:
	if nesena.is_empty():
		return
	var v: Dictionary = nesena
	nesena = {}
	var u: Node3D = v["uzel"]
	u.scale = Vector3.ONE * float(v["meritko"])
	var cil_kat := ""
	var hit := _paprsek(pos, 4)
	if not hit.is_empty():
		cil_kat = hit["collider"].get_meta("kat")
	else:
		var nejbliz := 150.0
		for k in cile.keys():
			var c: Dictionary = cile[k]
			var wp: Vector3 = c["uzel"].global_position + c["bod"]
			if cam.is_position_behind(wp):
				continue
			var sd := cam.unproject_position(wp).distance_to(pos)
			if sd < nejbliz:
				nejbliz = sd
				cil_kat = k
	if cil_kat == "":
		_rada("Pusť věc přímo nad cedulkou místa, kam patří (DŘEZ, POLICE, KŘESLO nebo koš).")
		_vrat_vec(v)
		return
	if cil_kat == v["kat"]:
		uloz_vec(v)
	else:
		Hra.zvuk("pisk", 0.8, -10.0)
		v["chyby"] = int(v["chyby"]) + 1
		var t := String(v["nazev"]).replace("·", "").replace("\n", " ").to_upper() + " sem nepatří. " + String(RADY[v["kat"]])
		if int(v["chyby"]) >= 2:
			t += " Správné místo teď bliká."
			ukaz_cil(String(v["kat"]))
		_rada(t)
		_vrat_vec(v)

func _vrat_vec(v: Dictionary) -> void:
	var u: Node3D = v["uzel"]
	var tw := create_tween()
	tw.tween_property(u, "position", v["start"], 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func uloz_vec(v: Dictionary) -> void:
	if v["hotovo"]:
		return
	v["hotovo"] = true
	v["body"].collision_layer = 0
	v["stitek"].visible = false
	var c: Dictionary = cile[v["kat"]]
	var u: Node3D = v["uzel"]
	var cilpos: Vector3 = c["uzel"].global_position + c["bod"]
	var zustane: bool = v["kat"] == "police" or v["kat"] == "kreslo"
	var konec := cilpos
	if v["kat"] == "police":
		konec = cilpos + Vector3(0, 0.175, -0.55 + c["plne"] * 0.24)
	elif v["kat"] == "kreslo":
		konec = cilpos + Vector3(0.05 * c["plne"], 0.08 + 0.12 * c["plne"], 0)
	c["plne"] = int(c["plne"]) + 1
	var od := u.position
	var stred := (od + konec) / 2.0 + Vector3(0, 0.8, 0)
	var m0: float = v["meritko"]
	var pohyb_f := func(k: float) -> void:
		var a := od.lerp(stred, k)
		var b := stred.lerp(konec, k)
		u.position = a.lerp(b, k)
		if not zustane:
			u.scale = Vector3.ONE * maxf(0.01, m0 * (1.0 if k < 0.75 else (1.0 - k) / 0.25))
	var tw := create_tween()
	tw.tween_method(pohyb_f, 0.0, 1.0, 0.55)
	if v["kat"] == "police":
		tw.parallel().tween_property(u, "rotation", Vector3(0, PI / 2, 0), 0.55)
		for ch in u.get_children():
			if ch is Node3D and not (ch is Label3D) and not (ch is StaticBody3D):
				tw.parallel().tween_property(ch, "rotation", Vector3.ZERO, 0.55)
				tw.parallel().tween_property(ch, "position", Vector3(0, 0.0, 0), 0.55)
	tw.tween_callback(func():
		if not zustane:
			u.visible = false
		_vybuch(konec, 20, 0.4)
		Hra.zvuk("cink" if v["kat"] in ["sklo", "drez"] else "ding", 1.0 + veci_hotovo * 0.03, -8.0)
		veci_hotovo += 1
		if veci_hotovo >= veci_cil:
			Hra.zvuk("hotovo", 1.0, -4.0)
			_rada("Věci jsou uklizené! Teď smeť pavučiny a utři špínu z podlahy, stolu a okna.")
		else:
			_toast("Správně! " + String(v["nazev"]).replace("\n", " ") + " → " + String(c["stitek"].text))
		_aktualizuj())

func ukaz_cil(kat: String) -> void:
	cile[kat]["ukaz_do"] = cas + 6.0
	posledni_rada = String(RADY[kat])

func _zvyrazni_cile(t: float) -> void:
	var nese := not nesena.is_empty()
	for k in cile.keys():
		var c: Dictionary = cile[k]
		var st: Label3D = c["stitek"]
		var s := 1.0
		var barva := Color("DFF7EE")
		if nese:
			s = 1.2 + 0.1 * sin(t * 8.0)
			barva = Color("FFE9A8")
		if t < float(c.get("ukaz_do", 0.0)):
			s = 1.6 + 0.25 * sin(t * 10.0)
			barva = Hra.GOLD
			if int(t * 4.0) != int(c.get("jiskra", -1)):
				c["jiskra"] = int(t * 4.0)
				_vybuch(c["uzel"].global_position + c["bod"] + Vector3(0, 0.3, 0), 4, 0.3, true)
		st.scale = Vector3.ONE * s
		st.outline_modulate = barva

func _rada(text: String) -> void:
	posledni_rada = text
	ui["rada_l"].text = text
	var p: Control = ui["rada"]
	p.reset_size()
	p.visible = true
	p.modulate.a = 0.0
	if rada_tw and rada_tw.is_valid():
		rada_tw.kill()
	rada_tw = create_tween()
	rada_tw.tween_property(p, "modulate:a", 1.0, 0.2)
	rada_tw.tween_interval(5.0)
	rada_tw.tween_property(p, "modulate:a", 0.0, 0.5)
	rada_tw.tween_callback(p.hide)

func _zoom(krok: float) -> void:
	zoom_fov = clampf(zoom_fov + krok, 28.0, 75.0)
	var tw := create_tween()
	tw.tween_property(cam, "fov", zoom_fov, 0.25).set_trans(Tween.TRANS_QUAD)
	Hra.zvuk("klik", 1.0 if krok > 0 else 1.2, -10.0)
