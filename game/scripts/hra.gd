extends Node
## Blyšť! – globální stav: uložení postupu, zvuk, hudba, vzhled tlačítek.

const VERZE := "1.2.1"
const ULOZENI := "user://blyst_ulozeni.json"

# Barvy (stejné jako v návrhu)
const INK := Color("24164A")
const PAPER := Color("FFF8EC")
const GOLD := Color("FFC93C")
const CORAL := Color("FF6B7A")
const MINT := Color("4FD1A5")
const SKY := Color("5BB8FF")
const GRAPE := Color("7A5CFA")
const MUTE := Color("6E6890")
const NOC := Color("241A4A")

# Dny adventního kalendáře, které už mají obsah
const DNY := {
	1: {"nazev": "Kuchyně", "popis": "Ukliď věci, setři špínu a odemkni skříňku", "bubaci": 0, "cas": 0, "seed": 7, "skrinka": 3, "veci": 8},
	2: {"nazev": "Prachoví bubáci", "popis": "Chyť bubáka se správným výsledkem!", "bubaci": 6, "cas": 0, "seed": 21, "skrinka": 3, "veci": 9},
	3: {"nazev": "Mourkova výzva", "popis": "Stihneš všechno za 4 minuty?", "bubaci": 4, "cas": 240, "seed": 33, "skrinka": 4, "veci": 11},
}

var data := {"hvezdy": 0, "dny": {}, "hudba": 0.7, "zvuky": 1.0, "vse_odemceno": false}
var font_nadpis: FontFile
var font_text: FontFile
var font_tucny: FontFile

var _hudba_a: AudioStreamPlayer
var _hudba_b: AudioStreamPlayer
var _hudba_aktivni: AudioStreamPlayer
var _sfx_pool: Array = []
var _sfx_cache := {}
var _amb: AudioStreamPlayer

func _ready() -> void:
	font_nadpis = load("res://fonts/baloo2_800.ttf")
	font_text = load("res://fonts/nunito_800.ttf")
	font_tucny = load("res://fonts/nunito_900.ttf")
	nacti()
	_hudba_a = AudioStreamPlayer.new()
	_hudba_b = AudioStreamPlayer.new()
	add_child(_hudba_a)
	add_child(_hudba_b)
	_hudba_aktivni = _hudba_a
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	_amb = AudioStreamPlayer.new()
	add_child(_amb)

# ---------- ukládání ----------
func nacti() -> void:
	if not FileAccess.file_exists(ULOZENI):
		return
	var f := FileAccess.open(ULOZENI, FileAccess.READ)
	if f == null:
		return
	var obsah = JSON.parse_string(f.get_as_text())
	if typeof(obsah) == TYPE_DICTIONARY:
		for k in obsah.keys():
			data[k] = obsah[k]

func uloz() -> void:
	var f := FileAccess.open(ULOZENI, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func den_hotovo(n: int) -> bool:
	return data["dny"].has(str(n)) and data["dny"][str(n)].get("hotovo", false)

func den_hvezdy(n: int) -> int:
	if data["dny"].has(str(n)):
		return int(data["dny"][str(n)].get("hvezdy", 0))
	return 0

func zapis_den(n: int, hvezdy: int) -> int:
	## vrátí kolik hvězd navíc se připsalo (počítá se nejlepší výsledek)
	var stare := den_hvezdy(n)
	var navic: int = max(0, hvezdy - stare)
	data["dny"][str(n)] = {"hotovo": true, "hvezdy": max(stare, hvezdy)}
	data["hvezdy"] = int(data["hvezdy"]) + navic
	uloz()
	return navic

func dnes() -> Dictionary:
	return Time.get_date_dict_from_system()

func den_odemceny(n: int) -> bool:
	if data.get("vse_odemceno", false):
		return DNY.has(n)
	if not DNY.has(n):
		return false
	if n == 1:
		return true
	var d := dnes()
	return int(d["month"]) == 12 and int(d["day"]) >= n

func dni_do(n: int) -> int:
	var d := dnes()
	if int(d["month"]) == 12:
		return max(0, n - int(d["day"]))
	if int(d["month"]) == 11:
		return n + (30 - int(d["day"]))
	return n

# ---------- matematika (úroveň 4. ročníku) ----------
func cislo_text(n: int) -> String:
	## české psaní čísel s mezerou po tisících
	var t := str(abs(n))
	var out := ""
	while t.length() > 3:
		out = " " + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return ("-" if n < 0 else "") + t + out

func priklad() -> Dictionary:
	var druh := randi() % 7
	match druh:
		0, 1:
			var a := randi_range(3, 10)
			var b := randi_range(3, 10)
			return {"text": str(a) + " · " + str(b), "vysledek": a * b, "cteni": str(a) + " krát " + str(b)}
		2:
			var b := randi_range(3, 10)
			var q := randi_range(3, 10)
			return {"text": str(b * q) + " : " + str(b), "vysledek": q, "cteni": str(b * q) + " děleno " + str(b)}
		3:
			var a := randi_range(12, 49)
			var b := randi_range(2, 6)
			return {"text": str(a) + " · " + str(b), "vysledek": a * b, "cteni": str(a) + " krát " + str(b)}
		4:
			var a := randi_range(120, 690)
			var b := randi_range(110, 990 - a)
			return {"text": str(a) + " + " + str(b), "vysledek": a + b, "cteni": str(a) + " plus " + str(b)}
		5:
			var a := randi_range(400, 999)
			var b := randi_range(100, a - 60)
			return {"text": str(a) + " - " + str(b), "vysledek": a - b, "cteni": str(a) + " minus " + str(b)}
		_:
			var n := randi_range(1150, 9849)
			if n % 100 == 50:
				n += 7
			var v := int(round(n / 100.0)) * 100
			return {"text": "zaokrouhli " + cislo_text(n) + " na stovky", "vysledek": v, "cteni": "zaokrouhli " + str(n) + " na stovky"}

func spatna_odpoved(spravne: int) -> int:
	for i in 20:
		var d := randi_range(1, 12) * (1 if randf() < 0.5 else -1)
		if spravne >= 100 and randf() < 0.4:
			d *= 10
		var x := spravne + d
		if x > 0 and x != spravne:
			return x
	return spravne + 7

# ---------- zvuk ----------
func _stream(nazev: String) -> AudioStream:
	if _sfx_cache.has(nazev):
		return _sfx_cache[nazev]
	var s = load("res://audio/" + nazev + ".ogg")
	_sfx_cache[nazev] = s
	return s

func zvuk(nazev: String, vyska: float = 1.0, hlasitost_db: float = 0.0) -> void:
	if float(data["zvuky"]) <= 0.01:
		return
	var s := _stream("sfx_" + nazev) if not nazev.begins_with("fanfara") else _stream(nazev)
	if s == null:
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = s
			p.pitch_scale = vyska
			p.volume_db = hlasitost_db + linear_to_db(float(data["zvuky"]))
			p.play()
			return

func hudba(nazev: String) -> void:
	var s = _stream(nazev)
	if s is AudioStreamOggVorbis:
		s.loop = true
	if _hudba_aktivni.stream == s and _hudba_aktivni.playing:
		return
	var stara := _hudba_aktivni
	var nova := _hudba_b if _hudba_aktivni == _hudba_a else _hudba_a
	nova.stream = s
	nova.volume_db = -40.0
	nova.pitch_scale = 1.0
	nova.play()
	_hudba_aktivni = nova
	var cil := linear_to_db(max(0.001, float(data["hudba"])))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nova, "volume_db", cil, 1.2)
	if stara.playing:
		tw.tween_property(stara, "volume_db", -40.0, 1.0)
		tw.chain().tween_callback(stara.stop)

func hudba_vyska(v: float) -> void:
	_hudba_aktivni.pitch_scale = v

func nastav_hlasitost_hudby(v: float) -> void:
	data["hudba"] = v
	_hudba_aktivni.volume_db = linear_to_db(max(0.001, v))

func ambient(nazev: String, db: float) -> void:
	if nazev == "":
		_amb.stop()
		return
	var s = _stream(nazev)
	if s is AudioStreamOggVorbis:
		s.loop = true
	_amb.stream = s
	_amb.volume_db = db + linear_to_db(max(0.001, float(data["zvuky"])))
	if not _amb.playing:
		_amb.play()

func precti(text: String) -> bool:
	## čtení nahlas přes systémový hlas (Android TTS)
	var hlasy := DisplayServer.tts_get_voices_for_language("cs")
	if hlasy.is_empty():
		return false
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, hlasy[0], 80, 1.0, 0.85)
	return true

# ---------- vzhled ----------
func styl(barva: Color, radius: int = 26, okraj: int = 4, stin: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = barva
	s.set_corner_radius_all(radius)
	s.set_border_width_all(okraj)
	s.border_color = INK
	s.shadow_color = INK
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, stin)
	if stin > 0:
		s.shadow_size = 1
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func tlacitko(text: String, barva: Color, velikost: int = 30, sirka: float = 0.0, barva_textu: Color = INK) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font_nadpis)
	b.add_theme_font_size_override("font_size", velikost)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, barva_textu)
	b.add_theme_stylebox_override("normal", styl(barva))
	b.add_theme_stylebox_override("hover", styl(barva.lightened(0.08)))
	var p := styl(barva.darkened(0.08), 26, 4, 0)
	p.content_margin_top = 14
	p.content_margin_bottom = 2
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(sirka, velikost * 1.9)
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(func(): zvuk("klik", randf_range(0.95, 1.08), -4.0))
	return b

func popisek(text: String, velikost: int = 24, barva: Color = INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else font_text)
	l.add_theme_font_size_override("font_size", velikost)
	l.add_theme_color_override("font_color", barva)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func obrys(l: Label, barva: Color, sila: int) -> Label:
	l.add_theme_color_override("font_outline_color", barva)
	l.add_theme_constant_override("outline_size", sila)
	return l
