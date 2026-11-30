extends Node
## Blyšť! – hlavní tok: načítání → menu → adventní kalendář → den → zpět.

const KUCHYNE := preload("res://scripts/kuchyne.gd")
const K_NACTENI := [
	"res://models/stove_single.gltf", "res://models/kitchencounter_straight_A_decorated.gltf",
	"res://models/kitchencounter_straight_A_backsplash.gltf", "res://models/kitchencounter_sink.gltf",
	"res://models/kitchencabinet.gltf", "res://models/pot_A.gltf", "res://models/jar_A_medium.gltf",
	"res://models/jar_B_small.gltf", "res://models/table_medium.gltf", "res://models/chair_A_wood.gltf",
	"res://models/rug_oval_A.gltf", "res://models/armchair_pillows.gltf", "res://models/shelf_B_small_decorated.gltf",
	"res://models/pictureframe_large_A.gltf", "res://models/crate_carrots.gltf", "res://models/plate_dirty.gltf",
	"res://models/bowl_dirty.gltf", "res://audio/hudba_menu.ogg", "res://audio/hudba_hra.ogg",
]
const TIPY := [
	"TIP: Ťuk·ni na Mour·ka, on tě po·chvá·lí.",
	"TIP: Rych·lé stí·rá·ní = KOM·BO a víc hvěz·d!",
	"TIP: Ne·víš, kde je špí·na? Zmáčk·ni lu·pu.",
	"TIP: Ka·ždý den se o·tev·ře no·vé o·kén·ko.",
	"TIP: Táh·ni mi·mo špí·nu a roz·hlíž·íš se po ku·chy·ni.",
	"TIP: Chyť jen bu·bá·ka se správ·ným vý·sled·kem!",
	"TIP: Sk·říň·ka s o·taz·ní·kem se o·tev·ře po pří·kla·dech.",
]

var kuchyne
var vrstva: CanvasLayer
var nacitani: Control
var menu: Control
var kalendar: Control
var nastaveni: Control
var zatmeni: ColorRect
var smoke := false
var _tip_i := 0
var _klik_titul := 0
var _menu_hvezdy: Label
var _kal_hvezdy: Label
var _mrizka: GridContainer

func _ready() -> void:
	smoke = "--smoke" in OS.get_cmdline_user_args()
	vrstva = CanvasLayer.new()
	vrstva.layer = 5
	add_child(vrstva)
	var z := CanvasLayer.new()
	z.layer = 20
	add_child(z)
	zatmeni = ColorRect.new()
	zatmeni.color = Hra.NOC
	zatmeni.set_anchors_preset(Control.PRESET_FULL_RECT)
	zatmeni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zatmeni.modulate.a = 0.0
	z.add_child(zatmeni)
	_obrazovka_nacitani()
	_nacitej()

# ---------- pomocné ----------
func _plno(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c

func _snih_2d(rodic: Control, pocet: int = 90) -> void:
	var cp := CPUParticles2D.new()
	cp.texture = load("res://tex/vlocka.png")
	cp.amount = pocet
	cp.lifetime = 12.0
	cp.preprocess = 12.0
	cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cp.emission_rect_extents = Vector2(900, 10)
	cp.position = Vector2(640, -20)
	cp.direction = Vector2(0.15, 1)
	cp.spread = 12.0
	cp.gravity = Vector2(0, 8)
	cp.initial_velocity_min = 40.0
	cp.initial_velocity_max = 90.0
	cp.scale_amount_min = 0.4
	cp.scale_amount_max = 1.1
	cp.color = Color(1, 1, 1, 0.8)
	rodic.add_child(cp)

func _hvezdicka(rodic: Control, pos: Vector2, vel: float, barva: Color) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://tex/hvezdicka.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(vel, vel)
	t.position = pos - Vector2(vel, vel) / 2.0
	t.pivot_offset = Vector2(vel, vel) / 2.0
	t.modulate = barva
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rodic.add_child(t)
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "rotation", TAU, randf_range(5.0, 9.0)).from(0.0)
	var tw2 := t.create_tween().set_loops()
	tw2.tween_property(t, "scale", Vector2(1.25, 1.25), randf_range(0.8, 1.4)).set_trans(Tween.TRANS_SINE)
	tw2.tween_property(t, "scale", Vector2(0.8, 0.8), randf_range(0.8, 1.4)).set_trans(Tween.TRANS_SINE)
	return t

func _prechod(akce: Callable) -> void:
	var tw := create_tween()
	tw.tween_property(zatmeni, "modulate:a", 1.0, 0.35)
	tw.tween_callback(akce)
	tw.tween_property(zatmeni, "modulate:a", 0.0, 0.45)

func _panel(barva: Color, radius: int = 30) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Hra.styl(barva, radius, 5, 8)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 20
	s.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", s)
	return p

# ---------- NAČÍTÁNÍ ----------
var _prog: ProgressBar
var _tip: Label
var _nacit_start := 0.0

func _obrazovka_nacitani() -> void:
	nacitani = _plno(Control.new())
	vrstva.add_child(nacitani)
	var bg := ColorRect.new()
	bg.color = Hra.NOC
	nacitani.add_child(_plno(bg))
	_snih_2d(nacitani, 70)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	nacitani.add_child(v)
	var ik := TextureRect.new()
	ik.texture = load("res://art/icon_512.png")
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ik.custom_minimum_size = Vector2(220, 220)
	ik.pivot_offset = Vector2(110, 110)
	v.add_child(ik)
	var tw := ik.create_tween().set_loops()
	tw.tween_property(ik, "position:y", -12.0, 0.9).as_relative().set_trans(Tween.TRANS_SINE)
	tw.tween_property(ik, "position:y", 12.0, 0.9).as_relative().set_trans(Tween.TRANS_SINE)
	var t := Hra.obrys(Hra.popisek("Blyšť!", 96, Hra.GOLD, Hra.font_nadpis), Hra.INK, 24)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_prog = ProgressBar.new()
	_prog.custom_minimum_size = Vector2(520, 30)
	_prog.show_percentage = false
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color("3A2D7A")
	bgs.set_corner_radius_all(16)
	bgs.set_border_width_all(4)
	bgs.border_color = Color("140C30")
	var fls := StyleBoxFlat.new()
	fls.bg_color = Hra.GOLD
	fls.set_corner_radius_all(16)
	fls.set_border_width_all(4)
	fls.border_color = Color("140C30")
	_prog.add_theme_stylebox_override("background", bgs)
	_prog.add_theme_stylebox_override("fill", fls)
	v.add_child(_prog)
	_tip = Hra.popisek(TIPY[0], 24, Hra.PAPER, Hra.font_nadpis)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.custom_minimum_size = Vector2(760, 40)
	v.add_child(_tip)
	_hvezdicka(nacitani, Vector2(420, 170), 60, Hra.GOLD)
	_hvezdicka(nacitani, Vector2(880, 220), 40, Color.WHITE)
	_hvezdicka(nacitani, Vector2(340, 560), 34, Color("7BE3BF"))
	_hvezdicka(nacitani, Vector2(950, 600), 50, Color("FF8FB8"))
	var ver := Hra.popisek("v" + Hra.VERZE, 18, Hra.MUTE.lightened(0.3), Hra.font_tucny)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -110
	ver.offset_top = -40
	nacitani.add_child(ver)

func _nacitej() -> void:
	_nacit_start = Time.get_ticks_msec() / 1000.0
	Hra.hudba("hudba_menu")
	for c in K_NACTENI:
		ResourceLoader.load_threaded_request(c)
	var hotovo := false
	var tip_cas := 0.0
	while not hotovo:
		await get_tree().process_frame
		var soucet := 0.0
		hotovo = true
		for c in K_NACTENI:
			var p := []
			var st := ResourceLoader.load_threaded_get_status(c, p)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				soucet += 1.0
			elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				soucet += float(p[0]) if p.size() > 0 else 0.0
				hotovo = false
			elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				push_error("Nepodařilo se načíst " + c)
				soucet += 1.0
		var ted := Time.get_ticks_msec() / 1000.0 - _nacit_start
		var podil := soucet / K_NACTENI.size() * 0.8
		var minimum := clampf(ted / (0.2 if smoke else 3.0), 0.0, 1.0)
		_prog.value = min(podil, minimum) * 100.0
		if minimum < 1.0:
			hotovo = false
		tip_cas += get_process_delta_time()
		if tip_cas > 2.2:
			tip_cas = 0.0
			_dalsi_tip()
	for c in K_NACTENI:
		ResourceLoader.load_threaded_get(c)
	# postavení kuchyně (synchronně – modely už jsou v paměti)
	_prog.value = 85.0
	await get_tree().process_frame
	kuchyne = KUCHYNE.new()
	kuchyne.name = "Kuchyne"
	add_child(kuchyne)
	kuchyne.chce_odejit.connect(_z_dne_do_kalendare)
	kuchyne.den_dokoncen.connect(func(_d, _h, _z): _obnov_hvezdy())
	_prog.value = 100.0
	await get_tree().create_timer(0.3).timeout
	_obrazovka_menu()
	_obrazovka_kalendar()
	_obrazovka_nastaveni()
	kalendar.visible = false
	nastaveni.visible = false
	var tw := create_tween()
	tw.tween_property(nacitani, "modulate:a", 0.0, 0.6)
	tw.tween_callback(nacitani.queue_free)
	_ukaz_menu()
	if smoke:
		_smoke()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_snimky(a.substr(7))

func _dalsi_tip() -> void:
	_tip_i = (_tip_i + 1) % TIPY.size()
	var tw := create_tween()
	tw.tween_property(_tip, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func(): _tip.text = TIPY[_tip_i])
	tw.tween_property(_tip, "modulate:a", 1.0, 0.2)

# ---------- MENU ----------
func _obrazovka_menu() -> void:
	menu = _plno(Control.new())
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vrstva.add_child(menu)
	# levý pruh pro čitelnost
	var pruh := ColorRect.new()
	pruh.color = Color(0.141, 0.102, 0.29, 0.55)
	pruh.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	pruh.offset_right = 560
	pruh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(pruh)
	_snih_2d(menu, 60)
	var v := VBoxContainer.new()
	v.position = Vector2(70, 90)
	v.add_theme_constant_override("separation", 0)
	menu.add_child(v)
	var titul := Hra.obrys(Hra.popisek("Blyšť!", 150, Hra.GOLD, Hra.font_nadpis), Hra.INK, 30)
	titul.mouse_filter = Control.MOUSE_FILTER_STOP
	titul.gui_input.connect(_klik_na_titul)
	v.add_child(titul)
	var pod := Hra.obrys(Hra.popisek("VÁNOČNÍ CHALOUPKA", 38, Hra.PAPER, Hra.font_nadpis), Hra.INK, 14)
	v.add_child(pod)
	var mezera := Control.new()
	mezera.custom_minimum_size = Vector2(0, 40)
	v.add_child(mezera)
	var hrat := Hra.tlacitko("HRÁT", Hra.GOLD, 52, 360)
	hrat.pressed.connect(func(): _prechod(_ukaz_kalendar))
	v.add_child(hrat)
	var mez2 := Control.new()
	mez2.custom_minimum_size = Vector2(0, 16)
	v.add_child(mez2)
	var nast := Hra.tlacitko("Nastavení", Hra.SKY, 30, 360)
	nast.pressed.connect(func():
		nastaveni.visible = true
		menu.visible = false)
	v.add_child(nast)
	# houpání titulku
	titul.pivot_offset = Vector2(220, 90)
	var tw := titul.create_tween().set_loops()
	tw.tween_property(titul, "rotation", deg_to_rad(-3.0), 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(titul, "rotation", deg_to_rad(3.0), 1.4).set_trans(Tween.TRANS_SINE)
	_hvezdicka(menu, Vector2(500, 120), 70, Hra.GOLD)
	_hvezdicka(menu, Vector2(90, 110), 36, Color.WHITE)
	_hvezdicka(menu, Vector2(470, 300), 30, Color("7BE3BF"))
	# hvězdy vpravo nahoře
	var hp := _panel(Hra.GRAPE, 30)
	hp.get_theme_stylebox("panel").content_margin_top = 8
	hp.get_theme_stylebox("panel").content_margin_bottom = 10
	hp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hp.offset_left = -170
	hp.offset_right = -20
	hp.offset_top = 20
	menu.add_child(hp)
	var hb := HBoxContainer.new()
	hp.add_child(hb)
	var ik := TextureRect.new()
	ik.texture = load("res://tex/hvezdicka.png")
	ik.modulate = Hra.GOLD
	ik.custom_minimum_size = Vector2(34, 34)
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hb.add_child(ik)
	_menu_hvezdy = Hra.popisek(str(int(Hra.data["hvezdy"])), 30, Color.WHITE, Hra.font_tucny)
	hb.add_child(_menu_hvezdy)
	var ver := Hra.obrys(Hra.popisek("v" + Hra.VERZE, 18, Color.WHITE, Hra.font_tucny), Hra.INK, 8)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -100
	ver.offset_top = -40
	menu.add_child(ver)

func _klik_na_titul(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		_klik_titul += 1
		Hra.zvuk("ding", 1.0 + _klik_titul * 0.1, -6.0)
		if _klik_titul >= 7:
			_klik_titul = 0
			Hra.data["vse_odemceno"] = not Hra.data.get("vse_odemceno", false)
			Hra.uloz()
			Hra.zvuk("fanfara")
			_naplnit_kalendar()

func _ukaz_menu() -> void:
	menu.visible = true
	kalendar.visible = false
	nastaveni.visible = false
	kuchyne.nastav_rezim("menu")
	Hra.hudba("hudba_menu")
	_obnov_hvezdy()

func _obnov_hvezdy() -> void:
	if _menu_hvezdy:
		_menu_hvezdy.text = str(int(Hra.data["hvezdy"]))
	if _kal_hvezdy:
		_kal_hvezdy.text = str(int(Hra.data["hvezdy"]))

# ---------- NASTAVENÍ ----------
func _posuvnik(text: String, hodnota: float, zmena: Callable) -> Control:
	var v := VBoxContainer.new()
	v.add_child(Hra.popisek(text, 26, Hra.INK, Hra.font_nadpis))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = hodnota
	s.custom_minimum_size = Vector2(460, 44)
	var dr := StyleBoxFlat.new()
	dr.bg_color = Color("E9E1F7")
	dr.set_corner_radius_all(10)
	dr.set_border_width_all(3)
	dr.border_color = Hra.INK
	dr.content_margin_top = 8
	dr.content_margin_bottom = 8
	var pl := dr.duplicate()
	pl.bg_color = Hra.MINT
	s.add_theme_stylebox_override("slider", dr)
	s.add_theme_stylebox_override("grabber_area", pl)
	s.add_theme_stylebox_override("grabber_area_highlight", pl)
	s.value_changed.connect(zmena)
	v.add_child(s)
	return v

func _obrazovka_nastaveni() -> void:
	nastaveni = _plno(Control.new())
	vrstva.add_child(nastaveni)
	var cc := CenterContainer.new()
	nastaveni.add_child(_plno(cc))
	var p := _panel(Hra.PAPER)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	v.add_child(Hra.popisek("Nastavení", 52, Hra.GRAPE, Hra.font_nadpis))
	v.add_child(_posuvnik("Hudba", float(Hra.data["hudba"]), func(x: float): Hra.nastav_hlasitost_hudby(x)))
	v.add_child(_posuvnik("Zvuky", float(Hra.data["zvuky"]), func(x: float):
		Hra.data["zvuky"] = x
		Hra.zvuk("ding", 1.0, -6.0)))
	var z := Hra.tlacitko("Hotovo", Hra.MINT, 30, 460)
	z.pressed.connect(func():
		Hra.uloz()
		nastaveni.visible = false
		menu.visible = true)
	v.add_child(z)

# ---------- KALENDÁŘ ----------
func _obrazovka_kalendar() -> void:
	kalendar = _plno(Control.new())
	vrstva.add_child(kalendar)
	var dim := ColorRect.new()
	dim.color = Color(0.141, 0.102, 0.29, 0.45)
	kalendar.add_child(_plno(dim))
	var cc := CenterContainer.new()
	kalendar.add_child(_plno(cc))
	var p := _panel(Hra.PAPER)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var hl := HBoxContainer.new()
	hl.add_theme_constant_override("separation", 16)
	v.add_child(hl)
	var zpet := Hra.tlacitko("Zpět", Color.WHITE, 22)
	zpet.pressed.connect(func(): _prechod(_ukaz_menu))
	hl.add_child(zpet)
	var nadp := Hra.popisek("Adventní kalendář", 44, Hra.CORAL, Hra.font_nadpis)
	nadp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(nadp)
	var hp := HBoxContainer.new()
	hl.add_child(hp)
	var ik := TextureRect.new()
	ik.texture = load("res://tex/hvezdicka.png")
	ik.modulate = Hra.GOLD
	ik.custom_minimum_size = Vector2(36, 36)
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp.add_child(ik)
	_kal_hvezdy = Hra.popisek(str(int(Hra.data["hvezdy"])), 32, Hra.GRAPE, Hra.font_tucny)
	hp.add_child(_kal_hvezdy)
	_mrizka = GridContainer.new()
	_mrizka.columns = 8
	_mrizka.add_theme_constant_override("h_separation", 10)
	_mrizka.add_theme_constant_override("v_separation", 10)
	v.add_child(_mrizka)
	_naplnit_kalendar()

func _naplnit_kalendar() -> void:
	if _mrizka == null:
		return
	for c in _mrizka.get_children():
		c.queue_free()
	for n in range(1, 25):
		_mrizka.add_child(_okenko(n))

func _okenko(n: int) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(128, 138)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	var obsah := Hra.DNY.has(n)
	var odem := Hra.den_odemceny(n)
	var hotovo := Hra.den_hotovo(n)
	var barva := Color("D9D2EE")
	if odem and hotovo:
		barva = Hra.MINT
	elif odem:
		barva = Hra.GOLD
	elif n == 24:
		barva = Hra.CORAL.lightened(0.35)
	b.add_theme_stylebox_override("normal", Hra.styl(barva, 20, 4, 5))
	b.add_theme_stylebox_override("hover", Hra.styl(barva.lightened(0.08), 20, 4, 5))
	b.add_theme_stylebox_override("pressed", Hra.styl(barva.darkened(0.06), 20, 4, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var cislo := Hra.popisek(str(n), 50, Hra.INK if (odem or n == 24) else Color("8E86AE"), Hra.font_nadpis)
	cislo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cislo)
	var pod := ""
	if odem and obsah:
		pod = Hra.DNY[n]["nazev"]
		if hotovo:
			pod = "hotovo · " + str(Hra.den_hvezdy(n)) + " hv."
	elif obsah:
		var d := Hra.dni_do(n)
		pod = "za " + str(d) + (" den" if d == 1 else (" dny" if d < 5 else " dní"))
	elif n == 24:
		pod = "Štědrý den"
	else:
		pod = "brzy"
	var pl := Hra.popisek(pod, 15, Hra.INK if odem else Color("6E6890"), Hra.font_tucny)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.custom_minimum_size = Vector2(118, 0)
	v.add_child(pl)
	if odem and obsah and not hotovo:
		b.pivot_offset = Vector2(64, 69)
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	b.pressed.connect(func(): _otevri_den(n, b))
	return b

func _otevri_den(n: int, b: Button) -> void:
	if not (Hra.den_odemceny(n) and Hra.DNY.has(n)):
		Hra.zvuk("dvirka", 0.8, -4.0)
		var tw := b.create_tween()
		tw.tween_property(b, "rotation", 0.08, 0.06)
		tw.tween_property(b, "rotation", -0.08, 0.08)
		tw.tween_property(b, "rotation", 0.0, 0.06)
		return
	Hra.zvuk("dvirka", 1.0, 0.0)
	Hra.zvuk("trpyt", 1.0, -6.0)
	b.pivot_offset = Vector2(0, 69)
	var tw := b.create_tween()
	tw.tween_property(b, "scale:x", 0.0, 0.3).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): _prechod(func(): _spust_den(n)))

func _ukaz_kalendar() -> void:
	menu.visible = false
	nastaveni.visible = false
	kalendar.visible = true
	_naplnit_kalendar()
	_obnov_hvezdy()
	kuchyne.nastav_rezim("menu")
	Hra.hudba("hudba_menu")

func _spust_den(n: int) -> void:
	kalendar.visible = false
	menu.visible = false
	kuchyne.zacni_den(n)

func _z_dne_do_kalendare() -> void:
	_prechod(_ukaz_kalendar)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if kuchyne and kuchyne.rezim == "hra":
			kuchyne._pauza()
		elif kalendar and kalendar.visible:
			_prechod(_ukaz_menu)
		elif nastaveni and nastaveni.visible:
			nastaveni.visible = false
			menu.visible = true
		else:
			get_tree().quit()

# ---------- SMOKE TEST ----------
func _smoke() -> void:
	await get_tree().create_timer(0.5).timeout
	_ukaz_kalendar()
	await get_tree().create_timer(0.3).timeout
	kuchyne.smoke_test()
	await get_tree().create_timer(3.0).timeout
	kuchyne._aktualizuj()
	await get_tree().create_timer(2.0).timeout
	print("SMOKE: hvezdy ", Hra.data["hvezdy"])
	print("SMOKE OK")
	get_tree().quit()

# ---------- SNÍMKY OBRAZOVKY (kontrola vzhledu v CI) ----------
func _foto(slozka: String, nazev: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(slozka.path_join(nazev + ".png"))
	print("FOTO: ", nazev)

func _snimky(slozka: String) -> void:
	await get_tree().create_timer(2.0).timeout
	await _foto(slozka, "1_menu")
	_ukaz_kalendar()
	await get_tree().create_timer(1.2).timeout
	await _foto(slozka, "2_kalendar")
	_spust_den(2)
	await get_tree().create_timer(4.0).timeout
	await _foto(slozka, "3_kuchyne")
	kuchyne._otevri_numpad()
	await get_tree().create_timer(0.6).timeout
	await _foto(slozka, "3b_skrinka")
	kuchyne.ui["numpad"].visible = false
	kuchyne.th = 3.4
	kuchyne._umisti_kameru()
	await get_tree().create_timer(0.6).timeout
	await _foto(slozka, "3c_pohled")
	kuchyne._rada("PLASTOVÝ OBAL OD KEČUPU sem nepatří. " + kuchyne.RADY["plast"] + " Správné místo teď bliká.")
	kuchyne.ukaz_cil("plast")
	kuchyne.th = 2.2
	kuchyne._umisti_kameru()
	kuchyne._zoom(-12.0)
	await get_tree().create_timer(1.0).timeout
	await _foto(slozka, "3d_rada")
	kuchyne._zoom(12.0)
	kuchyne.th = 0.6
	kuchyne._umisti_kameru()
	kuchyne.test_stirej(0.5)
	await get_tree().create_timer(1.0).timeout
	await _foto(slozka, "4_uklid")
	kuchyne.test_stirej(1.0)
	kuchyne.test_tukej()
	await get_tree().create_timer(4.0).timeout
	kuchyne._aktualizuj()
	await get_tree().create_timer(3.0).timeout
	await _foto(slozka, "5_vyhra")
	get_tree().quit()
