extends Node3D
## Banco prova: isola A del gioco base in 3D, con le fasi degli Invasori
## e i primi effetti animati. Diventerà la schermata di gioco.

const TERRENI := [["montagna", "Montagna"], ["giungla", "Giungla"], ["palude", "Palude"], ["deserto", "Deserto"]]
const NOMI_FASE := {"esplora": "Esplorazione", "costruisci": "Costruzione", "devasta": "Devastazione"}

var motore := Motore.new()
var dati_isole: Dictionary
var lettere := ["A"]
var tavolo: Tavolo
var camera: CameraTocco
var banner: Label
var info: Label
var terreno_scelto := "giungla"


func _ready() -> void:
	randomize()
	dati_isole = JSON.parse_string(FileAccess.get_file_as_string("res://dati/isole_base.json"))["isole"]
	_crea_ambiente()
	tavolo = Tavolo.new()
	tavolo.name = "Tavolo"
	var isola := Isola3D.new()
	isola.name = "Isola"
	tavolo.add_child(isola)
	var pz := Node3D.new()
	pz.name = "Pezzi"
	tavolo.add_child(pz)
	add_child(tavolo)
	tavolo.prepara(dati_isole, lettere)
	motore.evento_applicato.connect(tavolo.accoda)
	motore.evento_applicato.connect(func(_e): _aggiorna_info())
	tavolo.fase_annunciata.connect(_annuncia_fase)
	_crea_interfaccia()
	tavolo.istantaneo = true
	motore.avvia(dati_isole, lettere)
	motore.aggiungi("presenza", "A5", "", "river_surges_in_sunlight")
	motore.aggiungi("presenza", "A5", "", "river_surges_in_sunlight")
	tavolo.istantaneo = false


func _crea_ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.32, 0.5, 0.66)
	ps.sky_horizon_color = Color(0.72, 0.78, 0.8)
	ps.ground_horizon_color = Color(0.55, 0.6, 0.6)
	ps.ground_bottom_color = Color(0.15, 0.22, 0.28)
	ps.sun_angle_max = 20.0
	ps.energy_multiplier = 0.85
	cielo.sky_material = ps
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.94, 0.84)
	sole.light_energy = 0.8
	sole.shadow_enabled = true
	sole.shadow_blur = 2.0
	sole.rotation_degrees = Vector3(-52, -35, 0)
	add_child(sole)
	camera = CameraTocco.new()
	camera.current = true
	camera.fov = 45
	add_child(camera)
	camera.inquadra(Vector3(0, 0, 0.3), 12.5)


func _crea_interfaccia() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var tema := Theme.new()
	tema.default_font_size = 22
	var pannello := PanelContainer.new()
	pannello.theme = tema
	pannello.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pannello.offset_top = -86
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.1, 0.07, 0.82)
	sb.border_color = Color(0.62, 0.45, 0.22)
	sb.border_width_top = 3
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	pannello.add_theme_stylebox_override("panel", sb)
	ui.add_child(pannello)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	pannello.add_child(riga)
	var gruppo := ButtonGroup.new()
	for t in TERRENI:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_group = gruppo
		b.custom_minimum_size = Vector2(120, 56)
		b.button_pressed = t[0] == terreno_scelto
		b.pressed.connect(func(): terreno_scelto = t[0])
		riga.add_child(b)
	riga.add_child(VSeparator.new())
	for azione in [["Esplora", "esplora"], ["Costruisci", "costruisci"], ["Devasta", "devasta"]]:
		var b := Button.new()
		b.text = azione[0]
		b.custom_minimum_size = Vector2(140, 56)
		b.pressed.connect(func(): motore.call(azione[1], terreno_scelto))
		riga.add_child(b)
	riga.add_child(VSeparator.new())
	var inonda := Button.new()
	inonda.text = "Piena improvvisa"
	inonda.custom_minimum_size = Vector2(200, 56)
	inonda.pressed.connect(_prova_piena)
	riga.add_child(inonda)
	var pres := Button.new()
	pres.text = "Sposta Presenza"
	pres.custom_minimum_size = Vector2(190, 56)
	pres.pressed.connect(_prova_sposta)
	riga.add_child(pres)

	banner = Label.new()
	banner.theme = tema
	banner.add_theme_font_size_override("font_size", 46)
	banner.add_theme_color_override("font_color", Color(0.98, 0.92, 0.75))
	banner.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	banner.add_theme_constant_override("outline_size", 10)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 24
	banner.modulate.a = 0.0
	ui.add_child(banner)

	info = Label.new()
	info.theme = tema
	info.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
	info.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
	info.add_theme_constant_override("outline_size", 6)
	info.position = Vector2(20, 16)
	info.custom_minimum_size = Vector2(320, 0)
	ui.add_child(info)
	_aggiorna_info()


func _aggiorna_info() -> void:
	if info:
		info.text = "Paura: %d / %d    Flagello sulla carta: %d" % [motore.stato.paura, motore.stato.paura_per_carta, motore.stato.flagello_carta]


func _annuncia_fase(nome: String, terreno: String) -> void:
	var t := terreno
	for x in TERRENI:
		if x[0] == terreno:
			t = x[1]
	banner.text = "%s  -  %s" % [NOMI_FASE.get(nome, nome), t]
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(0.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)


## Prova della carta "Flash Floods" (Piena improvvisa): 1 Danno, +1 se costiera.
func _prova_piena() -> void:
	var bersaglio := "A2"
	motore.effetto("inondazione", bersaglio, ["sole", "acqua"])
	var danno := 1 + (1 if motore.stato.terre[bersaglio]["costiera"] else 0)
	motore.danneggia_invasori(bersaglio, danno, "Piena improvvisa")


func _prova_sposta() -> void:
	for p in motore.stato.pezzi_in("A5", "presenza"):
		var verso := "A1" if randi() % 2 == 0 else "A8"
		motore.sposta(p["id"], verso)
		return
	for k in ["A1", "A8"]:
		for p in motore.stato.pezzi_in(k, "presenza"):
			motore.sposta(p["id"], "A5")
			return
