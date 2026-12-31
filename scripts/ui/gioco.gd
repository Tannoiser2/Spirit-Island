extends Node3D
## Schermata di gioco: menu dei posti, tavolo 3D, plancia dello Spirito, mano di carte,
## scelte del giocatore umano, fine partita con LOG scaricabile.

signal scelta_fatta(valore)

const COL_TESTO := Color(0.97, 0.92, 0.8)
const COL_ORO := Color(0.86, 0.66, 0.32)
const COL_FONDO := Color(0.1, 0.085, 0.06, 0.9)
const TIPI_POSTO := ["Umano", "IA principiante", "IA esperta", "IA maestra", "Nessuno"]

var partita: Partita
var tavolo: Tavolo
var camera: CameraTocco
var tema: Theme
var font_titolo: Font
var ui: CanvasLayer
var radice: Control

# interfaccia di gioco
var lbl_fase: Label
var lbl_paura: Label
var lbl_flagello: Label
var slot_inv: Dictionary = {}       # nome -> TextureRect
var lbl_spirito: Label
var plancia: TextureRect
var dischi: Control
var lbl_energia: Label
var box_elementi: HBoxContainer
var box_innati: VBoxContainer
var box_azioni: HBoxContainer
var lbl_prompt: Label
var box_mano: HBoxContainer
var lbl_info_mano: Label
var lbl_registro: Label
var banner: Label
var copertura: Control             # finestra delle scelte (carte da pescare, opzioni)
var menu: Control

# stato dell'interazione umana
var modo := ""
var spirito_vista := ""
var terre_valide: Array = []
var origini_valide: Array = []
var origine_scelta := ""
var selezione: Array = []
var poteri_disp: Array = []
var _premuto := Vector2.INF
var registro_righe: Array = []
var fase_vista := "preparazione"
var anteprima: TextureRect
var plancia_grande: Control


func _ready() -> void:
	randomize()
	Dati.carica()
	_crea_tema()
	_crea_ambiente()
	ui = CanvasLayer.new()
	add_child(ui)
	radice = Control.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.theme = tema
	ui.add_child(radice)
	_mostra_menu()


# ---------------------------------------------------------------- tema e ambiente

func _crea_tema() -> void:
	tema = Theme.new()
	var corpo: FontFile = load("res://assets/font/Philosopher-Regular.ttf")
	font_titolo = load("res://assets/font/Cinzel.ttf")
	tema.default_font = corpo
	tema.default_font_size = 22
	tema.set_color("font_color", "Label", COL_TESTO)
	tema.set_color("font_color", "Button", COL_TESTO)
	tema.set_color("font_hover_color", "Button", Color(1, 0.95, 0.75))
	tema.set_color("font_pressed_color", "Button", Color(1, 0.9, 0.6))
	tema.set_color("font_disabled_color", "Button", Color(0.6, 0.55, 0.45))
	for stato_b in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color(0.22, 0.16, 0.09, 0.95), "hover": Color(0.32, 0.23, 0.12, 0.95),
			"pressed": Color(0.42, 0.3, 0.14, 0.95), "disabled": Color(0.16, 0.13, 0.1, 0.8),
			"focus": Color(0, 0, 0, 0)}[stato_b]
		sb.border_color = COL_ORO if stato_b != "disabled" else Color(0.4, 0.33, 0.22)
		sb.set_border_width_all(2 if stato_b != "focus" else 0)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		tema.set_stylebox(stato_b, "Button", sb)
	var pannello := StyleBoxFlat.new()
	pannello.bg_color = COL_FONDO
	pannello.border_color = COL_ORO
	pannello.set_border_width_all(2)
	pannello.set_corner_radius_all(14)
	pannello.content_margin_left = 14
	pannello.content_margin_right = 14
	pannello.content_margin_top = 10
	pannello.content_margin_bottom = 10
	tema.set_stylebox("panel", "PanelContainer", pannello)
	tema.set_color("font_color", "LineEdit", COL_TESTO)
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0.06, 0.05, 0.04, 0.9)
	le.border_color = COL_ORO
	le.set_border_width_all(1)
	le.set_corner_radius_all(8)
	le.content_margin_left = 10
	tema.set_stylebox("normal", "LineEdit", le)
	tema.set_stylebox("normal", "OptionButton", tema.get_stylebox("normal", "Button"))
	tema.set_stylebox("hover", "OptionButton", tema.get_stylebox("hover", "Button"))
	tema.set_stylebox("pressed", "OptionButton", tema.get_stylebox("pressed", "Button"))
	tema.set_color("font_color", "OptionButton", COL_TESTO)
	tema.set_color("font_color", "PopupMenu", COL_TESTO)
	var pm := StyleBoxFlat.new()
	pm.bg_color = Color(0.12, 0.09, 0.06, 0.98)
	pm.border_color = COL_ORO
	pm.set_border_width_all(2)
	tema.set_stylebox("panel", "PopupMenu", pm)
	tema.set_font_size("font_size", "PopupMenu", 22)


func _crea_ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.32, 0.5, 0.66)
	ps.sky_horizon_color = Color(0.72, 0.78, 0.8)
	ps.ground_horizon_color = Color(0.55, 0.6, 0.6)
	ps.ground_bottom_color = Color(0.15, 0.22, 0.28)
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
	if Terreno.mobile():
		# su iPad: ombre più leggere (mappa più piccola) e niente MSAA, per restare fluidi
		sole.directional_shadow_max_distance = 40.0
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	sole.rotation_degrees = Vector3(-52, -35, 0)
	add_child(sole)
	camera = CameraTocco.new()
	camera.current = true
	camera.fov = 45
	add_child(camera)
	camera.inquadra(Vector3(0, 0, 0.3), 12.5)
	tavolo = Tavolo.new()
	tavolo.name = "Tavolo"
	var isola := Isola3D.new()
	isola.name = "Isola"
	tavolo.add_child(isola)
	var pz := Node3D.new()
	pz.name = "Pezzi"
	tavolo.add_child(pz)
	add_child(tavolo)
	tavolo.fase_annunciata.connect(_annuncia_fase)


func _etichetta(testo: String, dim := 22, titolo := false, colore := COL_TESTO) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", dim)
	if titolo:
		l.add_theme_font_override("font", font_titolo)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _bottone(testo: String, azione: Callable, larghezza := 0) -> Button:
	var b := Button.new()
	b.text = testo
	b.custom_minimum_size = Vector2(larghezza, 52)
	b.pressed.connect(azione)
	return b


# ---------------------------------------------------------------- menu dei posti

var _posti: Array = []
var _galleria: Control
const COMPLESSITA := {
	"river_surges_in_sunlight": "bassa", "lightning_s_swift_strike": "bassa",
	"shadows_flicker_like_flame": "bassa", "vital_strength_of_the_earth": "bassa",
	"a_spread_of_rampant_green": "media", "thunderspeaker": "media",
	"bringer_of_dreams_and_nightmares": "alta", "ocean_s_hungry_grasp": "alta",
}
const COMPLESSITA_ESP := {"keeper_of_the_forbidden_wilds": "media", "sharp_fangs_behind_the_leaves": "media",
	"heart_of_the_wildfire": "alta", "serpent_slumbering_beneath_the_island": "alta", "downpour_drenches_the_world": "alta",
	"finder_of_paths_unseen": "molto alta", "volcano_looming_high": "media", "stone_s_unyielding_defiance": "media", "lure_of_the_deep_wilderness": "media", "grinning_trickster_stirs_up_trouble": "media", "shroud_of_silent_mist": "alta", "vengeance_as_a_burning_plague": "alta", "many_minds_move_as_one": "alta", "fractured_days_split_the_sky": "molto alta", "shifting_memory_of_ages": "alta", "starlight_seeks_its_form": "molto alta",
	"devouring_teeth_lurk_underfoot": "bassa", "eyes_watch_from_the_trees": "bassa", "fathomless_mud_of_the_swamp": "bassa", "rising_heat_of_stone_and_sand": "bassa", "sun_bright_whirlwind": "bassa",
	"hearth_vigil": "media", "towering_roots_of_the_jungle": "media",
	"ember_eyed_behemoth": "bassa", "relentless_gaze_of_the_sun": "media",
	"wandering_voice_keens_delirium": "media",
	"breath_of_darkness_down_your_spine": "alta", "dances_up_earthquakes": "alta", "wounded_waters_bleeding": "alta"}
## Spiriti delle espansioni, per espansione.
const SPIRITI_ESP := {"bc": ["keeper_of_the_forbidden_wilds", "sharp_fangs_behind_the_leaves"],
	"ff": ["heart_of_the_wildfire", "serpent_slumbering_beneath_the_island", "downpour_drenches_the_world", "finder_of_paths_unseen"],
	"je": ["volcano_looming_high", "stone_s_unyielding_defiance", "lure_of_the_deep_wilderness", "grinning_trickster_stirs_up_trouble", "shroud_of_silent_mist", "vengeance_as_a_burning_plague", "many_minds_move_as_one", "fractured_days_split_the_sky", "shifting_memory_of_ages", "starlight_seeks_its_form"],
	"hz": ["devouring_teeth_lurk_underfoot", "eyes_watch_from_the_trees", "fathomless_mud_of_the_swamp", "rising_heat_of_stone_and_sand", "sun_bright_whirlwind"],
	"ni": ["hearth_vigil", "towering_roots_of_the_jungle", "ember_eyed_behemoth", "relentless_gaze_of_the_sun", "wandering_voice_keens_delirium", "breath_of_darkness_down_your_spine", "dances_up_earthquakes", "wounded_waters_bleeding"]}


func _ritratto(sid: String) -> Texture2D:
	return load("res://assets/spiriti/%s/ritratto.webp" % sid)


func _cornice(bordo: Color, fondo := Color(0.11, 0.09, 0.06, 0.94), spessore := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.border_color = bordo
	sb.set_border_width_all(spessore)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	for lato in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + lato, 12)
	return sb


func _mostra_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.add_child(menu)
	# sfondo a tema: gli Spiriti sfumati nella penombra
	var velo := TextureRect.new()
	velo.texture = load("res://assets/ui/sfondi/menu.jpg")
	velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(velo)
	var dim := get_viewport().get_visible_rect().size
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(clamp(dim.y * 0.014, 6, 14)))
	c.add_child(v)
	var titolo := _etichetta("Spirit Island", int(clamp(dim.y * 0.065, 36, 66)), true, Color(1, 0.86, 0.55))
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titolo.add_theme_constant_override("outline_size", 8)
	v.add_child(titolo)
	# due pagine, scelte con due grandi linguette: niente menu a discesa, tutto per immagini
	var schede := HBoxContainer.new()
	schede.alignment = BoxContainer.ALIGNMENT_CENTER
	schede.add_theme_constant_override("separation", 14)
	v.add_child(schede)
	_tab_btn.clear()
	for i in 2:
		var b := Button.new()
		b.text = ["1.  Spiriti e giocatori", "2.  Espansioni e sfida"][i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(clamp(dim.x * 0.3, 260, 420), 50)
		b.add_theme_font_override("font", font_titolo)
		b.add_theme_font_size_override("font_size", 23)
		b.pressed.connect(_mostra_pagina_menu.bind(i))
		schede.add_child(b)
		_tab_btn.append(b)
	var corpo := Control.new()
	corpo.custom_minimum_size = Vector2(min(dim.x - 40, 1500), _altezza_corpo_menu(dim))
	v.add_child(corpo)
	_pagine = [_pagina_giocatori(dim), _pagina_sfida(dim)]
	for pg in _pagine:
		pg.set_anchors_preset(Control.PRESET_FULL_RECT)
		corpo.add_child(pg)
	lbl_sfida = _etichetta("", 19, false, Color(0.95, 0.88, 0.7))
	lbl_sfida.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sfida.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sfida.custom_minimum_size = Vector2(min(dim.x - 80, 1100), 0)
	v.add_child(lbl_sfida)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	var inizia := _bottone("Inizia la partita", _avvia_partita, 320)
	inizia.add_theme_font_override("font", font_titolo)
	inizia.add_theme_font_size_override("font_size", 26)
	h.add_child(inizia)
	var tut := _bottone("Tutorial", _avvia_tutorial, 190)
	tut.add_theme_font_override("font", font_titolo)
	tut.add_theme_font_size_override("font_size", 22)
	h.add_child(tut)
	var reg := _bottone("Regolamento", _apri_regolamento, 220)
	reg.add_theme_font_override("font", font_titolo)
	reg.add_theme_font_size_override("font_size", 22)
	h.add_child(reg)
	v.add_child(h)
	_espansioni_cambiate()
	_aggiorna_sfida()
	_mostra_pagina_menu(0)


func _altezza_corpo_menu(dim: Vector2) -> float:
	return clamp(dim.y - 290, 400, 780)


func _mostra_pagina_menu(i: int) -> void:
	_pagina_menu = i
	for j in _pagine.size():
		_pagine[j].visible = j == i
		_tab_btn[j].set_pressed_no_signal(j == i)


## Tessera cliccabile con immagine (o solo testo) e nome sotto; il bordo d'oro dice se è scelta.
func _tessera(img: Texture2D, testo: String, sotto: String, w: float, h: float, azione: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(azione)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var testo_alto := 36.0 if sotto == "" else 42.0
	if img:
		var tr := TextureRect.new()
		tr.texture = img
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tr.custom_minimum_size = Vector2(w - 12, maxf(10, h - testo_alto - 14))
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tr)
	var l := _etichetta(testo, 15 if img else 16, true, COL_TESTO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w - 12, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not img:
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	if sotto != "":
		var l2 := _etichetta(sotto, 13, false, Color(0.85, 0.78, 0.62))
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.custom_minimum_size = Vector2(w - 12, 0)
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l2)
	_segna_tessera(b, false)
	return b


func _segna_tessera(b: Button, scelta: bool, spenta := false) -> void:
	var sb := _cornice(COL_ORO if scelta else Color(0.36, 0.3, 0.22), Color(0.2, 0.14, 0.07, 0.96) if scelta else Color(0.1, 0.08, 0.055, 0.92), 4 if scelta else 2)
	sb.shadow_size = 3
	for lato in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + lato, 4)
	for stato_b in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(stato_b, sb)
	b.modulate = Color(0.5, 0.5, 0.5) if spenta else (Color.WHITE if scelta else Color(0.86, 0.84, 0.8))


## Pulsanti a scelta singola (al posto dei menu a discesa).
func _scelte(etichette: Array, scelta: int, azione: Callable, w: float, h := 40.0, dim_font := 16) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 4)
	for k in etichette.size():
		var b := Button.new()
		b.text = etichette[k]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = k == scelta
		b.custom_minimum_size = Vector2(w, h)
		b.add_theme_font_size_override("font_size", dim_font)
		b.clip_text = false
		_stile_stretto(b)
		b.pressed.connect(azione.bind(k))
		r.add_child(b)
	return r


## Pulsante con margini interni piccoli (per le scelte strette) e lo stato premuto in oro.
func _stile_stretto(b: Button) -> void:
	for stato_b in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = tema.get_stylebox(stato_b, "Button").duplicate()
		sb.content_margin_left = 3
		sb.content_margin_right = 3
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		if stato_b == "pressed":
			sb.bg_color = Color(0.55, 0.38, 0.13, 0.98)
			sb.border_color = Color(1.0, 0.85, 0.5)
			sb.set_border_width_all(3)
		b.add_theme_stylebox_override(stato_b, sb)
	b.add_theme_color_override("font_pressed_color", Color(1, 0.97, 0.85))


func _pagina_giocatori(dim: Vector2) -> Control:
	var pg := CenterContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pg.add_child(v)
	var sotto := _etichetta("Gli Spiriti dell'isola si risvegliano. Tocca un ritratto per cambiare Spirito, e sotto scegli chi lo guida.", 19, false, Color(0.9, 0.85, 0.72))
	sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sotto)
	# misure dei posti calcolate sullo schermo: tutto in una pagina, senza scorrere
	var lw: float = clamp((dim.x - 120) / 4.0 - 18, 200, 300)
	var lh: float = clamp(_altezza_corpo_menu(dim) - 320, 110, lw * 0.95)
	_misure_posti = [lw, lh]
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(riga)
	_riga_posti = riga
	var ordine := ["river_surges_in_sunlight", "lightning_s_swift_strike", "vital_strength_of_the_earth", "shadows_flicker_like_flame", "thunderspeaker", "ocean_s_hungry_grasp"]
	_posti.clear()
	# 6 posti: il quinto e il sesto compaiono solo con Jagged Earth (fino a 6 giocatori)
	for i in 6:
		var po := {"sid": ordine[i], "tipo_i": 0 if i == 0 else 4, "forza": 2, "aspetto": ""}
		var carta := PanelContainer.new()
		carta.custom_minimum_size = Vector2(lw, 0)
		riga.add_child(carta)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		carta.add_child(cv)
		var testa := _etichetta("Posto %d" % (i + 1), 19, true, COL_ORO)
		testa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(testa)
		# il ritratto è il comando: si tocca per scegliere lo Spirito
		var rit := TextureButton.new()
		rit.ignore_texture_size = true
		rit.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		rit.custom_minimum_size = Vector2(lw - 24, lh)
		rit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		rit.pressed.connect(_apri_galleria.bind(i))
		cv.add_child(rit)
		# fascia scura in fondo al ritratto con l'invito a cambiarlo, leggibile su qualsiasi disegno
		var cambia := ColorRect.new()
		cambia.color = Color(0.05, 0.04, 0.03, 0.72)
		cambia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rit.add_child(cambia)
		cambia.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		cambia.offset_top = -28
		var lc := _etichetta("Tocca per cambiare Spirito", 15, false, Color(0.95, 0.88, 0.7))
		lc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cambia.add_child(lc)
		lc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var nome_sp := _etichetta("", 18, true, COL_TESTO)
		nome_sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome_sp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome_sp.custom_minimum_size = Vector2(lw - 24, 48)
		nome_sp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cv.add_child(nome_sp)
		# Aspetto: un pulsante che apre le carte degli Aspetti dello Spirito
		var asp := Button.new()
		asp.custom_minimum_size = Vector2(lw - 24, 40)
		asp.add_theme_font_size_override("font_size", 16)
		asp.clip_text = true
		asp.pressed.connect(_apri_aspetti.bind(i))
		cv.add_child(asp)
		var nome := LineEdit.new()
		nome.text = "Giocatore %d" % (i + 1)
		nome.alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.custom_minimum_size = Vector2(lw - 24, 42)
		nome.add_theme_font_size_override("font_size", 18)
		cv.add_child(nome)
		var bw: float = (lw - 32) / 3.0
		var tipo := _scelte(["Umano", "IA", "Nessuno"], 0, _scegli_tipo.bind(i), bw, 40, 16)
		cv.add_child(tipo)
		var forza := _scelte(["Facile", "Esperta", "Maestra"], 1, _scegli_forza.bind(i), bw, 34, 14)
		cv.add_child(forza)
		po.merge({"carta": carta, "ritratto": rit, "nome_sp": nome_sp, "nome": nome, "tipo": tipo, "forza_riga": forza, "cambia": cambia, "invito": lc, "asp": asp})
		carta.visible = i < 4
		_posti.append(po)
	var nota := _etichetta("Da 1 a 4 Spiriti (6 con Jagged Earth), una plancia ciascuno. Con Jagged Earth e Nature Incarnate ogni Spirito può avere un Aspetto.", 16, false, Color(0.85, 0.8, 0.68))
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size = Vector2(min(dim.x - 80, 1000), 0)
	v.add_child(nota)
	return pg


func _scegli_tipo(k: int, i: int) -> void:
	var po: Dictionary = _posti[i]
	po["tipo_i"] = [0, int(po["forza"]), 4][k]
	_posto_cambiato(i)


func _scegli_forza(k: int, i: int) -> void:
	var po: Dictionary = _posti[i]
	po["forza"] = k + 1
	if int(po["tipo_i"]) in [1, 2, 3]:
		po["tipo_i"] = k + 1
	_aggiorna_posto(i)


## Imposta il tipo del posto (0 Umano, 1-3 IA, 4 Nessuno), come faceva il vecchio menu.
func _imposta_tipo(i: int, t: int) -> void:
	_posti[i]["tipo_i"] = t
	if t in [1, 2, 3]:
		_posti[i]["forza"] = t
	_aggiorna_posto(i)


const ESP_MENU := [["bc", "Branch & Claw", "keeper_of_the_forbidden_wilds", "Bestie, Malattia, Discordia, Eventi"],
	["ff", "Feather & Flame", "heart_of_the_wildfire", "4 Spiriti, Scozia"],
	["je", "Jagged Earth", "volcano_looming_high", "10 Spiriti, 6 giocatori, Aspetti"],
	["hz", "Horizons", "sun_bright_whirlwind", "5 Spiriti semplici"],
	["ni", "Nature Incarnate", "ember_eyed_behemoth", "8 Spiriti, Incarna, Aspetti"]]


func _pagina_sfida(dim: Vector2) -> Control:
	var pg := CenterContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	pg.add_child(v)
	var larg: float = min(dim.x - 60, 1500)
	var alt := _altezza_corpo_menu(dim)
	# Espansioni: una tessera illustrata per ciascuna, si accende toccandola
	v.add_child(_titoletto("Espansioni (tocca per aggiungerle)"))
	var re := HBoxContainer.new()
	re.alignment = BoxContainer.ALIGNMENT_CENTER
	re.add_theme_constant_override("separation", 10)
	v.add_child(re)
	var we: float = clamp((larg - 7 * 10) / 7.0, 112, 220)
	var he: float = clamp(alt * 0.25, 96, 190)
	_tiles_esp.clear()
	for e in ESP_MENU:
		var b := _tessera(_ritratto(e[2]), e[1], e[3], we, he, _commuta_espansione.bind(e[0]))
		re.add_child(b)
		_tiles_esp[e[0]] = b
	_tile_eventi = _tessera(null, "Eventi", "con B&C, JE o NI", we * 0.8, he, func():
		_eventi_on = not _eventi_on
		_espansioni_cambiate())
	re.add_child(_tile_eventi)
	_tile_tematica = _tessera(load("res://assets/ui/menu/tematica.jpg"), "Isola tematica", "difficoltà +3 (+1 con B&C)", we, he, func():
		_tematica = not _tematica
		if _tematica and _scen in SCENARI_NO_TEMATICA:
			_scen = ""
		_espansioni_cambiate())
	re.add_child(_tile_tematica)
	# Avversario: le bandiere
	v.add_child(_titoletto("Avversario"))
	var ra := HBoxContainer.new()
	ra.alignment = BoxContainer.ALIGNMENT_CENTER
	ra.add_theme_constant_override("separation", 6)
	v.add_child(ra)
	var wa: float = clamp((larg - 9 * 6) / 9.0, 86, 160)
	var ha: float = clamp(alt * 0.21, 86, 150)
	_tiles_avv.clear()
	for k in NOMI_AVVERSARI:
		var img: Texture2D = load("res://assets/ui/menu/avv_%s.jpg" % k) if k != "" else null
		var b2 := _tessera(img, NOMI_AVVERSARI[k], "", wa, ha, func():
			_avv = k
			_aggiorna_sfida())
		ra.add_child(b2)
		_tiles_avv[k] = b2
	# livello: sette pulsanti, con la difficoltà
	var rl := HBoxContainer.new()
	rl.alignment = BoxContainer.ALIGNMENT_CENTER
	rl.add_theme_constant_override("separation", 6)
	v.add_child(rl)
	rl.add_child(_etichetta("Livello (difficoltà)", 17, true, COL_ORO))
	_btn_liv.clear()
	for i in 7:
		var b3 := Button.new()
		b3.toggle_mode = true
		b3.focus_mode = Control.FOCUS_NONE
		b3.custom_minimum_size = Vector2(clamp(larg / 12.0, 70, 110), 40)
		b3.add_theme_font_size_override("font_size", 17)
		b3.pressed.connect(func():
			_liv = i
			_aggiorna_sfida())
		rl.add_child(b3)
		_btn_liv.append(b3)
	# Scenario: tessere di pergamena con nome e difficoltà
	v.add_child(_titoletto("Scenario"))
	var gs := GridContainer.new()
	var n_sc := NOMI_SCENARI.size()
	gs.columns = ceili(n_sc / 2.0)
	gs.add_theme_constant_override("h_separation", 6)
	gs.add_theme_constant_override("v_separation", 6)
	var gc := CenterContainer.new()
	gc.add_child(gs)
	v.add_child(gc)
	var ws: float = clamp((larg - gs.columns * 6) / float(gs.columns), 96, 200)
	var hs: float = clamp(alt * 0.14, 62, 84)
	_tiles_scen.clear()
	for k in NOMI_SCENARI:
		var sotto := "" if k == "" else "Difficoltà %d" % int(DIFF_SCEN[k])
		var b4 := _tessera(null, NOMI_SCENARI[k], sotto, ws, hs, func():
			_scen = k
			_aggiorna_sfida())
		gs.add_child(b4)
		_tiles_scen[k] = b4
	var rb := HBoxContainer.new()
	rb.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(rb)
	b_scheda = _bottone("Leggi le schede di Avversario e Scenario", func(): _apri_schede_menu(), 380)
	rb.add_child(b_scheda)
	return pg


func _titoletto(t: String) -> Label:
	var l := _etichetta(t, 19, true, COL_ORO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _commuta_espansione(esp: String) -> void:
	if esp in _esp_attive:
		_esp_attive.erase(esp)
	else:
		_esp_attive.append(esp)
	_espansioni_cambiate()


var _pagina_menu := 0
var _riga_posti: HBoxContainer
var _pagine: Array = []
var _tab_btn: Array = []
var _esp_attive: Array = []
var _eventi_on := true
var _tematica := false
var _tile_tematica: Button
## Scenari che cambiano la disposizione delle plance: non si giocano sulla mappa tematica.
const SCENARI_NO_TEMATICA := ["fiume", "invocazione"]
var _avv := ""
var _liv := 0
var _scen := ""
var _tiles_esp := {}
var _tiles_avv := {}
var _tiles_scen := {}
var _tile_eventi: Button
var _btn_liv: Array = []
var b_scheda: Button
var lbl_sfida: Label


## Mappa tematica: difficoltà +3, ma +1 con Branch & Claw (regolamento di Branch & Claw).
func _diff_tematica() -> int:
	return 1 if "bc" in _esp_attive else 3


func _avv_scelto() -> String:
	return _avv


func _scen_scelto() -> String:
	return _scen


## Livelli dell'Avversario scelto, difficoltà complessiva e riepilogo della partita.
func _aggiorna_sfida() -> void:
	var av := _avv
	for k in _tiles_avv:
		_segna_tessera(_tiles_avv[k], k == av)
	for k in _tiles_scen:
		var no_tem: bool = _tematica and k in SCENARI_NO_TEMATICA
		_segna_tessera(_tiles_scen[k], k == _scen, no_tem)
		_tiles_scen[k].disabled = no_tem
	if _tile_tematica:
		_segna_tessera(_tile_tematica, _tematica)
	for i in _btn_liv.size():
		var b: Button = _btn_liv[i]
		b.disabled = av == ""
		b.text = ("%d" % i) if av == "" else ("%d  (%d)" % [i, int(DIFF_AVV[av][i])])
		b.set_pressed_no_signal(av != "" and i == _liv)
	var diff: int = (DIFF_AVV[av][_liv] if av != "" else 0) + int(DIFF_SCEN[_scen]) + (_diff_tematica() if _tematica else 0)
	if b_scheda:
		b_scheda.disabled = av == "" and _scen == ""
	if lbl_sfida == null:
		return
	var parti: Array = []
	parti.append("Avversario: " + ("nessuno" if av == "" else "%s, livello %d" % [NOMI_AVVERSARI[av], _liv]))
	parti.append("Scenario: " + ("nessuno" if _scen == "" else NOMI_SCENARI[_scen]))
	if _tematica:
		parti.append("Isola tematica")
	if av != "" or _scen != "" or _tematica:
		parti.append("Difficoltà %d" % diff)
	var nomi_esp: Array = []
	for e in ESP_MENU:
		if e[0] in _esp_attive:
			nomi_esp.append(e[1])
	parti.append("Espansioni: " + (", ".join(nomi_esp) if not nomi_esp.is_empty() else "nessuna"))
	lbl_sfida.text = "   ·   ".join(parti)


func _apri_schede_menu() -> void:
	var av := _avv_scelto()
	var sc := _scen_scelto()
	var lista: Array = []
	for x in [av, sc]:
		if x != "":
			lista.append(x)
	if sc == "dimenticati":
		lista.append("dimenticati_reliquie")
	if lista.size() > 1:
		# più schede: si mostra la prima, coi pulsanti per passare alle altre
		_apri_schede_lista(lista)
	elif lista.size() == 1:
		_apri_schede(lista[0])


func _espansioni_scelte() -> Array:
	var r: Array = []
	for e in ESP_MENU:
		if e[0] in _esp_attive:
			r.append(e[0])
	return r


## Spiriti scelgibili: quelli del base più quelli delle espansioni attive.
func _spiriti_disponibili() -> Array:
	var r: Array = COMPLESSITA.keys()
	for esp in _espansioni_scelte():
		r += SPIRITI_ESP.get(esp, [])
	return r


var _misure_posti: Array = [240.0, 200.0]


## Con Jagged Earth i posti diventano 6: si stringono perché stiano tutti in una riga, senza scorrere.
func _ridimensiona_posti() -> void:
	if _posti.size() < 6:
		return
	var sei: bool = "je" in _esp_attive
	var dim := get_viewport().get_visible_rect().size
	var lw: float = _misure_posti[0]
	var lh: float = _misure_posti[1]
	if sei:
		lw = clamp((dim.x - 50) / 6.0 - 10, 130, 300)
		lh = min(lh, max(110.0, lw * 0.9))
	var stretto := lw < 200
	for i in _posti.size():
		var po: Dictionary = _posti[i]
		var vis := sei or i < 4
		po["carta"].visible = vis
		if not vis:
			po["tipo_i"] = 4
		po["carta"].custom_minimum_size = Vector2(lw, 0)
		po["ritratto"].custom_minimum_size = Vector2(lw - 16, lh)
		po["nome_sp"].custom_minimum_size = Vector2(lw - 16, 48)
		po["nome_sp"].add_theme_font_size_override("font_size", 14 if stretto else 18)
		po["nome"].custom_minimum_size = Vector2(lw - 16, 42)
		po["nome"].add_theme_font_size_override("font_size", 14 if stretto else 18)
		po["asp"].custom_minimum_size = Vector2(lw - 16, 40)
		po["asp"].add_theme_font_size_override("font_size", 13 if stretto else 16)
		var bw: float = (lw - 24) / 3.0
		var et_t: Array = ["Umano", "IA", "Vuoto"] if stretto else ["Umano", "IA", "Nessuno"]
		var et_f: Array = ["Base", "Media", "Forte"] if stretto else ["Facile", "Esperta", "Maestra"]
		var bts: Array = po["tipo"].get_children()
		for k in bts.size():
			bts[k].text = et_t[k]
			bts[k].custom_minimum_size = Vector2(bw, 40)
			bts[k].add_theme_font_size_override("font_size", 12 if stretto else 16)
		var bfs: Array = po["forza_riga"].get_children()
		for k in bfs.size():
			bfs[k].text = et_f[k]
			bfs[k].custom_minimum_size = Vector2(bw, 34)
			bfs[k].add_theme_font_size_override("font_size", 12 if stretto else 14)
		po["invito"].text = "Tocca per cambiare" if stretto else "Tocca per cambiare Spirito"
		po["invito"].add_theme_font_size_override("font_size", 15 if lw >= 200 else 12)
		# la carta torna stretta: senza questo il contenitore resterebbe largo come prima
		po["carta"].size = Vector2.ZERO


func _espansioni_cambiate() -> void:
	for k in _tiles_esp:
		_segna_tessera(_tiles_esp[k], k in _esp_attive)
	var eventi_ok: bool = "bc" in _esp_attive or "je" in _esp_attive or "ni" in _esp_attive
	if _tile_eventi:
		_segna_tessera(_tile_eventi, _eventi_on and eventi_ok, not eventi_ok)
		_tile_eventi.disabled = not eventi_ok
	# un posto con uno Spirito di un'espansione tolta torna a uno del base libero
	var ok := _spiriti_disponibili()
	_ridimensiona_posti()
	for i in _posti.size():
		if not _posti[i]["sid"] in ok:
			for sid in ok:
				if _chi_ha(sid, i) < 0 and not _posti.any(func(po): return po["sid"] == sid):
					_posti[i]["sid"] = sid
					_posti[i]["aspetto"] = ""
					break
		if _posti[i]["aspetto"] != "" and not _posti[i]["aspetto"] in Dati.aspetti_di(_posti[i]["sid"], _esp_attive):
			_posti[i]["aspetto"] = ""
		_aggiorna_posto(i)
	_aggiorna_sfida()


func _attivo(i: int) -> bool:
	return int(_posti[i]["tipo_i"]) != 4


## Chi siede al posto i è cambiato: se ora è attivo e il suo Spirito è già preso, gliene tocca uno libero.
func _posto_cambiato(i: int) -> void:
	if _attivo(i):
		for j in _posti.size():
			if j != i and _attivo(j) and _posti[j]["sid"] == _posti[i]["sid"]:
				for sid in _spiriti_disponibili():
					if _chi_ha(sid, i) < 0:
						_scambia_spirito(i, sid)
						break
				break
	_aggiorna_posto(i)


## Indice del posto attivo (diverso da escluso) che ha già quello Spirito, -1 se nessuno.
func _chi_ha(sid: String, escluso: int) -> int:
	for j in _posti.size():
		if j != escluso and _attivo(j) and _posti[j]["sid"] == sid:
			return j
	return -1


## Dà lo Spirito al posto i; un posto vuoto che lo teneva prende quello lasciato.
func _scambia_spirito(i: int, sid: String) -> void:
	for j in _posti.size():
		if j != i and _posti[j]["sid"] == sid:
			_posti[j]["sid"] = _posti[i]["sid"]
			_posti[j]["aspetto"] = ""
			_aggiorna_posto(j)
	if _posti[i]["sid"] != sid:
		_posti[i]["aspetto"] = ""
	_posti[i]["sid"] = sid
	_aggiorna_posto(i)


func _aggiorna_posto(i: int) -> void:
	var po: Dictionary = _posti[i]
	var sp: Dictionary = Dati.spiriti[po["sid"]]
	var col := Color(sp["colore"])
	var attivo := _attivo(i)
	po["ritratto"].texture_normal = _ritratto(po["sid"])
	po["ritratto"].modulate = Color.WHITE if attivo else Color(0.35, 0.35, 0.35)
	po["ritratto"].disabled = not attivo
	po["cambia"].visible = attivo
	po["nome_sp"].text = sp["nome"] if attivo else "Posto vuoto"
	po["nome_sp"].add_theme_color_override("font_color", COL_TESTO if attivo else Color(0.6, 0.56, 0.48))
	po["nome"].editable = attivo
	po["nome"].modulate = Color.WHITE if attivo else Color(1, 1, 1, 0.45)
	var t := int(po["tipo_i"])
	var kt := 0 if t == 0 else (2 if t == 4 else 1)
	var bt: Array = po["tipo"].get_children()
	for k in bt.size():
		bt[k].set_pressed_no_signal(k == kt)
	po["forza_riga"].visible = t in [1, 2, 3]
	var bf: Array = po["forza_riga"].get_children()
	for k in bf.size():
		bf[k].set_pressed_no_signal(k + 1 == int(po["forza"]))
	var asp_disp := Dati.aspetti_di(po["sid"], _esp_attive)
	po["asp"].visible = attivo and not asp_disp.is_empty()
	po["asp"].text = "Aspetto: " + (Dati.aspetti[po["aspetto"]]["nome"] if po["aspetto"] != "" else "base") + "  (%d)" % asp_disp.size()
	var cor := _cornice(col.lerp(COL_ORO, 0.25) if attivo else Color(0.3, 0.27, 0.22), Color(0.11, 0.09, 0.06, 0.94), 4 if attivo else 2)
	for lato in ["left", "right", "top", "bottom"]:
		cor.set("content_margin_" + lato, 7)
	po["carta"].add_theme_stylebox_override("panel", cor)


var _finestra_aspetti: Control


## Carte degli Aspetti dello Spirito del posto i: a sinistra i nomi, a destra la carta grande da toccare.
func _apri_aspetti(i: int) -> void:
	if _finestra_aspetti:
		_finestra_aspetti.queue_free()
	var po: Dictionary = _posti[i]
	var sid: String = po["sid"]
	var dim := get_viewport().get_visible_rect().size
	_finestra_aspetti = Control.new()
	_finestra_aspetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(_finestra_aspetti)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.75)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_finestra_aspetti.queue_free())
	_finestra_aspetti.add_child(velo)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finestra_aspetti.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _cornice(COL_ORO, Color(0.1, 0.08, 0.055, 0.97), 3))
	c.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var sx := VBoxContainer.new()
	sx.add_theme_constant_override("separation", 8)
	h.add_child(sx)
	var t := _etichetta("Aspetti di\n" + Dati.spiriti[sid]["nome"], 22, true, Color(1, 0.86, 0.55))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(260, 0)
	sx.add_child(t)
	var hc: float = clamp(dim.y - 140, 300, 900)
	var anteprima := TextureButton.new()
	anteprima.ignore_texture_size = true
	anteprima.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT
	anteprima.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var spiega := _etichetta("", 16, false, Color(0.88, 0.82, 0.68))
	spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spiega.custom_minimum_size = Vector2(260, 0)
	var scelta_ora := [String(po["aspetto"])]
	var voci: Array = [""] + Dati.aspetti_di(sid, _esp_attive)
	var bottoni: Array = []
	var mostra := func(aid: String):
		scelta_ora[0] = aid
		if aid == "":
			anteprima.texture_normal = load(Dati.spiriti[sid]["plancia"])
			anteprima.custom_minimum_size = Vector2(min(dim.x - 380, hc * 1.5), min(hc, (dim.x - 380) / 1.5))
			spiega.text = "Lo Spirito come sulla sua plancia, senza cambiamenti."
		else:
			var a: Dictionary = Dati.aspetti[aid]
			anteprima.texture_normal = load("res://assets/aspetti_it/%s.jpg" % aid)
			anteprima.custom_minimum_size = Vector2(hc * 742.0 / 1039.0, hc)
			var comp: String = {"+": "Complessità più alta", "-": "Complessità più bassa", "=": "Complessità invariata"}[a["complessita"]]
			spiega.text = comp + (". " + a["nota"] if a.get("nota", "") != "" else ".")
		for b in bottoni:
			_segna_tessera(b, b.get_meta("aid") == aid)
	for aid in voci:
		var nome_v: String = "Base (nessun Aspetto)" if aid == "" else Dati.aspetti[aid]["nome"]
		var b := _tessera(null, nome_v, "", 260, 46, func(): mostra.call(aid))
		b.set_meta("aid", aid)
		sx.add_child(b)
		bottoni.append(b)
	sx.add_child(spiega)
	var conferma := func():
		po["aspetto"] = scelta_ora[0]
		_aggiorna_posto(i)
		_finestra_aspetti.queue_free()
	var usa := _bottone("Usa questo", conferma, 260)
	usa.add_theme_font_override("font", font_titolo)
	usa.add_theme_font_size_override("font_size", 22)
	sx.add_child(usa)
	sx.add_child(_bottone("Annulla", func(): _finestra_aspetti.queue_free(), 260))
	# la carta stessa è il comando: toccandola si sceglie
	anteprima.pressed.connect(conferma)
	h.add_child(anteprima)
	mostra.call(String(po["aspetto"]))


## Galleria degli Spiriti per il posto i: quelli già scelti da altri posti non si possono prendere.
var _gal_filtro := ""   # "" = tutti, altrimenti "base" o la sigla di un'espansione
const NOMI_FILTRO := {"": "Tutti", "base": "Gioco base", "bc": "Branch & Claw", "ff": "Feather & Flame", "je": "Jagged Earth", "hz": "Horizons", "ni": "Nature Incarnate"}
const COL_COMPLESSITA := {"bassa": Color(0.45, 0.75, 0.4), "media": Color(0.9, 0.75, 0.3), "alta": Color(0.9, 0.45, 0.3), "molto alta": Color(0.8, 0.3, 0.6)}


func _espansione_di(sid: String) -> String:
	for e in SPIRITI_ESP:
		if sid in SPIRITI_ESP[e]:
			return e
	return "base"


## Galleria degli Spiriti: schede per espansione e griglia calcolata perché tutti i ritratti
## stiano nello schermo (niente scorrimento); si tocca il ritratto per scegliere.
func _apri_galleria(i: int, filtro = null) -> void:
	if _galleria:
		_galleria.queue_free()
	var dim := get_viewport().get_visible_rect().size
	var tutti: Array = []
	for x in _spiriti_disponibili():
		if not x in tutti:
			tutti.append(x)
	var gruppi: Array = [""]
	for e in ["base", "bc", "ff", "je", "hz", "ni"]:
		if tutti.any(func(x): return _espansione_di(x) == e):
			gruppi.append(e)
	if filtro != null:
		_gal_filtro = filtro
	if not _gal_filtro in gruppi:
		_gal_filtro = ""
	var ids: Array = tutti.filter(func(x): return _gal_filtro == "" or _espansione_di(x) == _gal_filtro)
	_galleria = Control.new()
	_galleria.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(_galleria)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.78)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_galleria.add_child(velo)
	var marg := MarginContainer.new()
	marg.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		marg.add_theme_constant_override("margin_" + lato, 14)
	_galleria.add_child(marg)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _cornice(COL_ORO, Color(0.1, 0.08, 0.055, 0.98), 3))
	marg.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	# intestazione: titolo e Annulla sulla stessa riga
	var testa := HBoxContainer.new()
	v.add_child(testa)
	var t := _etichetta("Scegli lo Spirito di %s" % _posti[i]["nome"].text, 24, true, Color(1, 0.86, 0.55))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(t)
	testa.add_child(_bottone("Annulla", func(): _galleria.queue_free(), 150))
	# schede: tutti o una sola espansione
	var schede := HBoxContainer.new()
	schede.alignment = BoxContainer.ALIGNMENT_CENTER
	schede.add_theme_constant_override("separation", 6)
	v.add_child(schede)
	var wsch: float = clamp((dim.x - 60) / float(gruppi.size()) - 6, 90, 200)
	for gr in gruppi:
		var n_gr: int = tutti.filter(func(x): return gr == "" or _espansione_di(x) == gr).size()
		var bt := Button.new()
		bt.text = "%s (%d)" % [NOMI_FILTRO[gr], n_gr]
		bt.custom_minimum_size = Vector2(wsch, 40)
		bt.add_theme_font_size_override("font_size", 15 if wsch >= 150 else 12)
		bt.focus_mode = Control.FOCUS_NONE
		bt.toggle_mode = true
		bt.set_pressed_no_signal(gr == _gal_filtro)
		bt.pressed.connect(_apri_galleria.bind(i, gr))
		schede.add_child(bt)
	# griglia: la più grande che fa stare tutti i ritratti
	var lw: float = dim.x - 70
	var lh: float = dim.y - 28 - 20 - 50 - 40 - 20
	var sep := 8.0
	var best_c := 3
	var best_w := 0.0
	for cols in range(3, 13):
		var cw: float = (lw - (cols - 1) * sep) / cols
		var righe: int = ceili(ids.size() / float(cols))
		var ch: float = cw * 0.68 + clampf(cw / 11.0, 11, 16) * 2.6 + 10.0
		if righe * ch + (righe - 1) * sep <= lh and cw > best_w:
			best_w = cw
			best_c = cols
	if best_w == 0.0:
		best_c = 12
		best_w = (lw - 11 * sep) / 12.0
	best_w = minf(best_w, 230.0)
	var g := GridContainer.new()
	g.columns = best_c
	g.add_theme_constant_override("h_separation", int(sep))
	g.add_theme_constant_override("v_separation", int(sep))
	var gc := CenterContainer.new()
	gc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gc.add_child(g)
	v.add_child(gc)
	var fn: int = int(clamp(best_w / 11.0, 11, 16))
	for sid in ids:
		var sp: Dictionary = Dati.spiriti[sid]
		var chi := _chi_ha(sid, i)
		var scelto: bool = sid == _posti[i]["sid"]
		var cella := PanelContainer.new()
		var bordo := Color(sp["colore"]) if chi < 0 else Color(0.3, 0.28, 0.24)
		var sb := _cornice(COL_ORO if scelto else bordo, Color(0.13, 0.1, 0.07, 1), 4 if scelto else 2)
		sb.set_content_margin_all(3)
		cella.add_theme_stylebox_override("panel", sb)
		g.add_child(cella)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		cella.add_child(cv)
		var b := TextureButton.new()
		b.texture_normal = _ritratto(sid)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		b.custom_minimum_size = Vector2(best_w - 10, best_w * 0.68 - 6)
		if chi >= 0:
			b.modulate = Color(0.3, 0.3, 0.3)
			b.disabled = true
		else:
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.pressed.connect(func():
				_scambia_spirito(i, sid)
				_galleria.queue_free())
		cv.add_child(b)
		# complessità: striscia colorata con la parola, sul fondo del ritratto
		var cpx: String = COMPLESSITA.get(sid, COMPLESSITA_ESP.get(sid, "media"))
		var fascia := ColorRect.new()
		fascia.color = Color(COL_COMPLESSITA.get(cpx, COL_ORO), 0.9) if chi < 0 else Color(0.25, 0.22, 0.2, 0.9)
		fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fascia)
		fascia.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		fascia.offset_top = -(fn + 8)
		var lf := _etichetta(("Scelto da " + _posti[chi]["nome"].text) if chi >= 0 else cpx.capitalize(), fn - 1, true, Color(0.08, 0.06, 0.04) if chi < 0 else Color(0.85, 0.6, 0.5))
		lf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fascia.add_child(lf)
		lf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var n := _etichetta(sp["nome"], fn, true, COL_TESTO if chi < 0 else Color(0.55, 0.52, 0.45))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(best_w - 10, fn * 2.6)
		n.max_lines_visible = 2
		cv.add_child(n)


# ---------------------------------------------------------------- tutorial

signal tut_continua
var tutorial := false
var tut_passi: Dictionary = {}
var tut_visti: Dictionary = {}
var tut_box: PanelContainer
var tut_titolo: Label
var tut_testo: RichTextLabel
var tut_avanti: Button
var ia_tut: Ia
var pannello_vd: VBoxContainer


## Partita guidata: il Fiume, isola A, preparazione sempre uguale.
func _avvia_tutorial() -> void:
	tutorial = true
	tut_passi = JSON.parse_string(FileAccess.get_file_as_string("res://dati/tutorial.json"))["passi"]
	ia_tut = Ia.new(3)
	_imposta_tipo(0, 0)
	_scambia_spirito(0, "river_surges_in_sunlight")
	_posti[0]["aspetto"] = ""
	_imposta_tipo(1, 4)
	_avvia_partita()
	tavolo.gancio = _tut_fase


func _crea_tut_box() -> void:
	tut_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.86, 0.68, 0.97)
	sb.border_color = Color(0.55, 0.36, 0.16)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	tut_box.add_theme_stylebox_override("panel", sb)
	# nel pannello dello Spirito, sotto i comandi: non copre la mappa né le finestre di scelta
	pannello_vd.add_child(tut_box)
	pannello_vd.move_child(tut_box, box_azioni.get_index() + 1)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	tut_box.add_child(v)
	tut_titolo = Label.new()
	tut_titolo.add_theme_font_override("font", font_titolo)
	tut_titolo.add_theme_font_size_override("font_size", 21)
	tut_titolo.add_theme_color_override("font_color", Color(0.35, 0.18, 0.06))
	tut_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_titolo.custom_minimum_size = Vector2(360, 0)
	v.add_child(tut_titolo)
	tut_testo = RichTextLabel.new()
	tut_testo.bbcode_enabled = true
	tut_testo.fit_content = true
	tut_testo.scroll_active = false
	tut_testo.custom_minimum_size = Vector2(360, 0)
	tut_testo.add_theme_font_override("normal_font", load("res://assets/font/Philosopher-Regular.ttf"))
	tut_testo.add_theme_font_override("bold_font", load("res://assets/font/Philosopher-Bold.ttf"))
	tut_testo.add_theme_font_size_override("normal_font_size", 17)
	tut_testo.add_theme_font_size_override("bold_font_size", 17)
	tut_testo.add_theme_color_override("default_color", Color(0.17, 0.11, 0.06))
	v.add_child(tut_testo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	tut_avanti = _bottone("Ho capito", func(): tut_continua.emit(), 160)
	h.add_child(tut_avanti)
	h.add_child(_bottone("Basta consigli", _chiudi_tutorial, 190))


func _chiudi_tutorial() -> void:
	tutorial = false
	tavolo.gancio = Callable()
	if tut_box:
		tut_box.visible = false
	tut_continua.emit()


## Mostra il passo (la prima volta) e l'eventuale consiglio; con attendi aspetta «Ho capito».
func _tut(chiave: String, consiglio := "", attendi := false) -> void:
	if not tutorial:
		return
	if tut_box == null:
		_crea_tut_box()
	var testo := ""
	var titolo := ""
	if tut_passi.has(chiave) and not tut_visti.has(chiave):
		tut_visti[chiave] = true
		titolo = tut_passi[chiave]["titolo"]
		testo = tut_passi[chiave]["testo"]
	if testo == "" and consiglio == "":
		tut_box.visible = false
		return
	if consiglio != "":
		testo += ("\n\n" if testo != "" else "") + "[color=#7a3d0c][b]Consiglio dell'IA:[/b][/color] " + consiglio
	if titolo == "":
		titolo = "Consiglio"
	var re := RegEx.new()
	re.compile("\\*\\*(.+?)\\*\\*")
	tut_titolo.text = titolo
	tut_testo.text = re.sub(testo, "[b]$1[/b]", true)
	tut_box.visible = true
	lbl_registro.visible = false
	tut_avanti.visible = attendi
	if attendi:
		await tut_continua
		if tut_box:
			tut_box.visible = false
			lbl_registro.visible = true


func _tut_fase(nome: String) -> void:
	if not tutorial:
		return
	if nome == "crescita" and partita.s().turno == 2 and not tut_visti.has("turno2"):
		await _tut("turno2", "", true)
	if nome in ["invasori", "esplora", "costruisci", "devasta", "paura", "tempo", "flagello"] and not tut_visti.has(nome):
		await _tut(nome, "", true)


func _nome_carta(cid: String) -> String:
	return Dati.poteri[cid]["nome"] if Dati.poteri.has(cid) else cid


var b_vista: Button
var _becc_3d := 0.0


func _cambia_vista() -> void:
	var v2d := not tavolo.isola.vista_2d
	await attendi_animazioni()
	if v2d:
		_becc_3d = camera.beccheggio
	tavolo.cambia_vista(v2d)
	camera.imposta_ortogonale(v2d)
	if not v2d:
		camera.beccheggio = _becc_3d
		camera._aggiorna()
	b_vista.text = "Vista 3D" if v2d else "Vista 2D"
	aggiorna_hud()


func _img_invasore(id: String) -> String:
	var it := "res://assets/carte_it/invasori/%s.jpg" % id
	return it if ResourceLoader.exists(it) else "res://assets/carte/invasori/%s.jpg" % id


const NOMI_FLAGELLO := {
	"downward_spiral": "Spirale Discendente", "memory_fades_to_dust": "La Memoria Svanisce in Polvere",
	"back_against_the_wall": "Spalle al Muro", "promising_farmlands": "Terre Promettenti",
	"disintegrating_ecosystem": "Ecosistema in Disfacimento", "aid_from_lesser_spirits": "Aiuto dagli Spiriti Minori",
	"erosion_of_will": "Erosione della Volontà", "a_pall_upon_the_land": "Un Velo Funebre sulla Terra",
	"all_things_weaken": "Tutto si Indebolisce", "invaders_find_the_land_to_their_liking": "Agli Invasori Piace questa Terra",
	"power_corrodes_the_spirit": "Il Potere Corrode lo Spirito", "strong_earth_shatters_slowly": "La Terra Forte si Spezza Piano",
	"thriving_communities": "Comunità Fiorenti", "unnatural_proliferation": "Proliferazione Innaturale",
	"untended_land_crumbles": "La Terra Abbandonata si Sgretola",
	"attenuated_essence": "Essenza Attenuata", "blight_corrodes_the_spirit": "Il Flagello Corrode lo Spirito",
	"burn_brightest_before_the_end": "Brillare più Forte prima della Fine", "intensifying_exploitation": "Sfruttamento Crescente",
	"shattered_fragments_of_power": "Frammenti di Potere in Frantumi", "slow_dissolution_of_will": "Lenta Dissoluzione della Volontà",
	"the_border_of_life_and_death": "Il Confine tra la Vita e la Morte", "thriving_crops": "Raccolti Rigogliosi",
}
## Cosa succede quando l'Isola diventa Flagellata (carta Flagello girata).
const TESTI_FLAGELLO := {
	"downward_spiral": "All'inizio di ogni fase degli Invasori ogni Spirito distrugge 1 sua Presenza.",
	"memory_fades_to_dust": "All'inizio di ogni fase degli Invasori ogni Spirito Dimentica un Potere oppure distrugge 1 sua Presenza.",
	"back_against_the_wall": "Con le spalle al muro gli Spiriti reagiscono: ogni turno +1 Energia e +1 carta giocabile.",
	"promising_farmlands": "Subito, su ogni plancia: 1 Villaggio e 1 Città in una terra interna senza Villaggi né Città.",
	"disintegrating_ecosystem": "Subito, su ogni plancia: distruggi 1 Bestia, poi aggiungi 1 Flagello in una terra con Villaggi o Città.",
	"aid_from_lesser_spirits": "Gli Spiriti Minori accorrono: ogni Spirito riceve un Potere Minore che può usare ogni turno senza costo.",
	"erosion_of_will": "Subito: 2 Paura per giocatore; ogni Spirito distrugge 1 Presenza e perde 1 Energia.",
	"a_pall_upon_the_land": "Subito, su ogni plancia: distruggi 1 Presenza e rimuovi 1 Città.",
	"all_things_weaken": "Dal prossimo turno Invasori e Dahan hanno -1 Salute (minimo 1).",
	"invaders_find_the_land_to_their_liking": "L'isola è ancora sana, per ora: servono più segnalini Paura per ogni carta. Quando finisce il Flagello arriva un'altra carta, già girata.",
	"power_corrodes_the_spirit": "All'inizio di ogni fase degli Invasori chi ha 3 o più Poteri in gioco, o uno da 4 o più Energia, distrugge 1 Presenza.",
	"strong_earth_shatters_slowly": "L'isola è ancora sana, per ora: ogni giocatore aggiunge 1 Flagello accanto al Flagello. Quando finisce arriva un'altra carta, già girata.",
	"thriving_communities": "Subito, su ogni plancia: in 4 terre un Villaggio diventa Città o un Esploratore diventa Villaggio.",
	"unnatural_proliferation": "Subito: ogni Spirito aggiunge 1 Presenza; su ogni plancia 1 Dahan e 2 Città.",
	"untended_land_crumbles": "All'inizio di ogni fase degli Invasori, su ogni plancia, 1 Flagello accanto al Flagello (a meno che uno Spirito paghi 3 Energia).",
	"attenuated_essence": "A ogni fase degli Invasori ogni Spirito con almeno 5 Presenze sull'isola ne distrugge 1.",
	"blight_corrodes_the_spirit": "A ogni fase degli Invasori, su ogni plancia, si distrugge 1 Presenza in una terra con Flagello.",
	"burn_brightest_before_the_end": "Subito: ogni Spirito aggiunge 1 Presenza in una sua terra.",
	"intensifying_exploitation": "Dal prossimo turno, nelle Devastazioni gli Invasori fanno +2 Danni per terra.",
	"shattered_fragments_of_power": "Subito: si pescano Poteri Maggiori (uno per Spirito più due); ogni Spirito ne prende uno e guadagna 2 Energia.",
	"slow_dissolution_of_will": "A ogni fase degli Invasori ogni Spirito sostituisce 1 sua Presenza con un segnalino Terre Selvagge.",
	"the_border_of_life_and_death": "L'isola è ancora sana, per ora: subito e a ogni fase degli Invasori chi ha almeno 2 Presenze ne distrugge 1 (e può scartare un Potere per 1 Energia). Quando finisce arriva un'altra carta, già girata.",
	"thriving_crops": "L'isola è ancora sana, per ora: subito, su ogni plancia, si Costruisce in 3 terre. Quando finisce arriva un'altra carta, già girata.",
}
const NOMI_AVVERSARI := {"": "Nessuno", "prussia": "Brandeburgo-Prussia", "inghilterra": "Inghilterra", "svezia": "Svezia",
	"francia": "Francia", "scozia": "Scozia", "asburgo": "Asburgo (allevatori)", "russia": "Russia",
	"miniere": "Asburgo (miniere)"}
const NOMI_SCENARI := {"": "Nessuno", "blitz": "Blitz", "cuore_isola": "Proteggere il cuore dell'isola",
	"rituali": "Rituali del Terrore", "insurrezione": "Insurrezione dei Dahan", "coste": "Custodire le Coste",
	"fiamma": "Rituali della Fiamma Distruttrice", "dimenticati": "Poteri Dimenticati", "seconda_ondata": "Seconda Ondata",
	"invocazione": "Invocazione Elementale", "furto": "Furto Spregevole", "fiume": "Il Grande Fiume",
	"diversita": "Una Varietà di Spiriti", "terreni": "Terreni Diversi", "destino": "Il Destino si Compie"}
## Difficoltà dei livelli degli Avversari (0 = solo l'Escalation).
const DIFF_AVV := {"prussia": [1, 2, 4, 6, 7, 9, 10], "inghilterra": [1, 3, 4, 6, 7, 9, 11], "svezia": [1, 2, 3, 5, 6, 7, 8],
	"francia": [2, 3, 5, 7, 8, 9, 10], "scozia": [1, 3, 4, 6, 7, 8, 10], "asburgo": [2, 3, 5, 6, 8, 9, 10], "russia": [1, 3, 4, 6, 7, 9, 11],
	"miniere": [2, 3, 4, 5, 7, 9, 10]}
const DIFF_SCEN := {"": 0, "blitz": 0, "cuore_isola": 0, "rituali": 3, "insurrezione": 4, "coste": 2, "fiamma": 3, "dimenticati": 1, "seconda_ondata": 0, "invocazione": 1, "furto": 2, "fiume": 3, "diversita": 0, "terreni": 2, "destino": -1}


## Schede in italiano di Avversario e Scenario, grandi a tutto schermo.
func _apri_schede(solo := "") -> void:
	var schede: Array = []
	if solo != "":
		schede = [solo]
	elif partita:
		for x in [partita.avversario, partita.scenario]:
			if x != "":
				schede.append(x)
		if partita.scenario == "dimenticati":
			schede.append("dimenticati_reliquie")
	_apri_schede_lista(schede)


func _apri_schede_lista(schede: Array) -> void:
	if schede.is_empty():
		return
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.add_child(c)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.78)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(velo)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 20
	v.offset_right = -20
	v.offset_top = 20
	v.offset_bottom = -20
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	var img := TextureRect.new()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img.texture = load("res://assets/schede_it/%s.jpg" % schede[0])
	v.add_child(img)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if schede.size() > 1:
		for id in schede:
			var nome: String = NOMI_AVVERSARI.get(id, NOMI_SCENARI.get(id, "Le reliquie" if id == "dimenticati_reliquie" else id))
			h.add_child(_bottone(nome, func(): img.texture = load("res://assets/schede_it/%s.jpg" % id), 260))
	h.add_child(_bottone("Chiudi", func(): c.queue_free(), 180))


func _apri_regolamento() -> void:
	var r := Regolamento.new(font_titolo)
	radice.add_child(r)


const FILE_ONDATA := "user://seconda_ondata.json"


func salva_ondata() -> void:
	var f := FileAccess.open(FILE_ONDATA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(partita.dati_seconda_ondata()))


func carica_ondata() -> Dictionary:
	if not FileAccess.file_exists(FILE_ONDATA):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE_ONDATA))
	return d if d is Dictionary else {}


## Avviso nel menu (sopra a tutto, si chiude toccando).
func _avviso_menu(testo: String) -> void:
	var c := _finestra("Seconda Ondata")
	var l := _etichetta(testo, 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	c.get_meta("corpo").add_child(l)
	var b := _bottone("Chiudi", func(): c.queue_free(), 200)
	c.get_meta("corpo").add_child(b)
	c.offset_right = 0


func _avvia_partita() -> void:
	var spiriti: Array = []
	var tipi: Array = []
	var nomi: Array = []
	var aspetti := {}
	for po in _posti:
		var t: int = int(po["tipo_i"])
		if t == 4 or not po["carta"].visible:
			continue
		var sid: String = po["sid"]
		if sid in spiriti:
			continue
		spiriti.append(sid)
		tipi.append(t)
		nomi.append(po["nome"].text)
		if po["aspetto"] != "":
			aspetti[sid] = po["aspetto"]
	if spiriti.is_empty():
		return
	var ondata := {}
	if not tutorial and _scen_scelto() == "seconda_ondata":
		ondata = carica_ondata()
		if ondata.is_empty():
			_avviso_menu("Per la Seconda Ondata serve una partita salvata: alla fine di una partita premi «Salva per la Seconda Ondata».")
			return
		if ondata["lettere"].size() != spiriti.size():
			_avviso_menu("La prima partita era con %d Spiriti: per la Seconda Ondata ne servono altrettanti (scegline di nuovi)." % ondata["lettere"].size())
			return
	menu.queue_free()
	var lettere := ["A", "B", "C", "D"]
	# Jagged Earth: anche le plance E e F
	if not tutorial and "je" in _espansioni_scelte():
		lettere += ["E", "F"]
	lettere.shuffle()
	lettere = lettere.slice(0, spiriti.size())
	if _tematica and not tutorial:
		lettere = Disposizione.TEMATICHE[spiriti.size()].duplicate()
	if not ondata.is_empty():
		lettere = ondata["lettere"].duplicate()
	if tutorial:
		lettere = ["A"]
		seed(7)
	partita = Partita.new()
	tavolo.istantaneo = true
	partita.m.evento_applicato.connect(tavolo.accoda)
	# Il Grande Fiume: le plance stanno una sotto l'altra (va deciso prima di costruire il tavolo)
	Disposizione.modo = "fiume" if (not tutorial and _scen_scelto() == "fiume") else ""
	Pezzi3D.nazione = "" if tutorial else _avv_scelto()
	tavolo.prepara(Dati.isole, lettere)
	var opzioni := {}
	if not tutorial:
		opzioni = {"avversario": _avv_scelto(), "livello": _liv, "scenario": _scen_scelto(), "espansioni": _espansioni_scelte(), "eventi": _eventi_on, "aspetti": aspetti}
		if not ondata.is_empty():
			opzioni["ondata"] = ondata
			opzioni["espansioni"] = ondata.get("espansioni", opzioni["espansioni"])
	partita.prepara(spiriti, lettere, 7 if tutorial else -1, opzioni)
	tavolo.istantaneo = false
	partita.m.evento_applicato.connect(_su_evento)
	tavolo.coda_vuota.connect(aggiorna_hud)
	partita.finita.connect(_fine_partita)
	for i in spiriti.size():
		var sid: String = spiriti[i]
		partita.decisori[sid] = Decisori.Umano.new(self) if tipi[i] == 0 else Decisori.IaVisibile.new(self, tipi[i])
		partita.s().spiriti[sid]["nome_giocatore"] = nomi[i]
	spirito_vista = spiriti[0]
	for i in spiriti.size():
		if tipi[i] == 0:
			spirito_vista = spiriti[i]
			break
	var dim: Vector2 = tavolo.isola.dimensioni
	camera.limiti_xz = Rect2(-dim.x * 0.7, -dim.y * 0.8, dim.x * 1.4, dim.y * 1.6)
	camera.distanza_max = maxf(30.0, dim.x * 1.9)
	var vp := get_viewport().get_visible_rect().size
	var fattore := clampf(1.6 / (vp.x / vp.y), 1.0, 1.5)
	# 5 o 6 plance (Jagged Earth): un po' più lontano, perché si vedano tutte
	if partita.lettere.size() >= 5:
		fattore *= 1.15
	camera.inquadra(Vector3(dim.x * 0.24, 0, dim.y * 0.22), maxf(13.0, dim.x * 1.15) * fattore)
	_crea_hud()
	aggiorna_hud()
	partita.gioca()


# ---------------------------------------------------------------- HUD

func _crea_hud() -> void:
	# barra in alto
	var alto := PanelContainer.new()
	alto.set_anchors_preset(Control.PRESET_TOP_WIDE)
	alto.offset_left = 10
	alto.offset_right = -440
	alto.offset_top = 8
	radice.add_child(alto)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	alto.add_child(h)
	lbl_fase = _etichetta("", 26, true)
	lbl_fase.custom_minimum_size = Vector2(230, 0)
	lbl_fase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lbl_fase)
	for nome in ["Immigrazione", "Devasta", "Costruisci", "Esplora"]:
		var v := VBoxContainer.new()
		v.name = nome
		v.add_theme_constant_override("separation", 2)
		var l := _etichetta(nome, 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(60, 84)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		v.add_child(tr)
		h.add_child(v)
		slot_inv[nome] = tr
	var v2 := VBoxContainer.new()
	v2.custom_minimum_size = Vector2(230, 0)
	lbl_paura = _etichetta("", 20)
	lbl_flagello = _etichetta("", 20)
	v2.add_child(lbl_paura)
	v2.add_child(lbl_flagello)
	h.add_child(v2)
	b_vista = _bottone("Vista 2D", _cambia_vista, 130)
	b_vista.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b_vista)
	var b_reg := _bottone("Regole", _apri_regolamento, 110)
	b_reg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b_reg)
	if partita.avversario != "" or partita.scenario != "":
		var b_sch := _bottone("Schede", func(): _apri_schede(), 110)
		b_sch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b_sch)

	# pannello dello Spirito (destra)
	var destra := PanelContainer.new()
	destra.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	destra.offset_left = -430
	destra.offset_right = -8
	destra.offset_top = 8
	destra.offset_bottom = -8
	radice.add_child(destra)
	var vd := VBoxContainer.new()
	vd.add_theme_constant_override("separation", 8)
	destra.add_child(vd)
	lbl_spirito = _etichetta("", 24, true, Color(1, 0.88, 0.6))
	lbl_spirito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_spirito.custom_minimum_size = Vector2(400, 0)
	vd.add_child(lbl_spirito)
	plancia = TextureRect.new()
	plancia.custom_minimum_size = Vector2(400, 266)
	plancia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plancia.stretch_mode = TextureRect.STRETCH_SCALE
	vd.add_child(plancia)
	plancia.mouse_filter = Control.MOUSE_FILTER_STOP
	plancia.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and modo != "presenza":
			_apri_plancia())
	dischi = Control.new()
	dischi.set_anchors_preset(Control.PRESET_FULL_RECT)
	dischi.mouse_filter = Control.MOUSE_FILTER_PASS
	plancia.add_child(dischi)
	var he := HBoxContainer.new()
	he.add_theme_constant_override("separation", 10)
	lbl_energia = _etichetta("", 24, true)
	lbl_energia.custom_minimum_size = Vector2(150, 0)
	he.add_child(lbl_energia)
	box_elementi = HBoxContainer.new()
	box_elementi.add_theme_constant_override("separation", 2)
	he.add_child(box_elementi)
	vd.add_child(he)
	box_innati = VBoxContainer.new()
	box_innati.add_theme_constant_override("separation", 6)
	vd.add_child(box_innati)
	lbl_prompt = _etichetta("", 22)
	lbl_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_prompt.custom_minimum_size = Vector2(400, 60)
	vd.add_child(lbl_prompt)
	box_azioni = HBoxContainer.new()
	box_azioni.add_theme_constant_override("separation", 8)
	vd.add_child(box_azioni)
	pannello_vd = vd
	var spazio := Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vd.add_child(spazio)
	lbl_registro = _etichetta("", 17, false, Color(0.9, 0.85, 0.72))
	lbl_registro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_registro.custom_minimum_size = Vector2(400, 110)
	vd.add_child(lbl_registro)
	var hv := HBoxContainer.new()
	hv.add_child(_etichetta("Velocità", 18))
	var sl := HSlider.new()
	sl.min_value = 0.5
	sl.max_value = 3.0
	sl.step = 0.25
	sl.value = 1.0
	sl.custom_minimum_size = Vector2(250, 40)
	sl.value_changed.connect(func(x): tavolo.velocita = x)
	hv.add_child(sl)
	vd.add_child(hv)

	# mano (in basso)
	var basso := VBoxContainer.new()
	basso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	basso.offset_left = 10
	basso.offset_right = -440
	basso.offset_top = -262
	basso.offset_bottom = -6
	basso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(basso)
	lbl_info_mano = _etichetta("", 19)
	basso.add_child(lbl_info_mano)
	box_mano = HBoxContainer.new()
	box_mano.add_theme_constant_override("separation", 8)
	box_mano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	basso.add_child(box_mano)

	banner = _etichetta("", 46, true, Color(0.98, 0.92, 0.75))
	banner.add_theme_constant_override("outline_size", 10)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 130
	banner.offset_left = -600
	banner.offset_right = 160
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(banner)


func aggiorna_hud() -> void:
	if partita == null or lbl_fase == null:
		return
	var st := partita.s()
	lbl_fase.text = "Turno %d - %s" % [st.turno, Descrizioni.FASI.get(fase_vista, fase_vista)]
	lbl_paura.text = "Paura %d / %d   Terrore %s" % [st.paura, st.paura_per_carta, ["I", "II", "III"][st.livello_terrore() - 1]]
	if st.scenario == "rituali":
		lbl_paura.text += "   Rituali %d / 3" % st.rituali
	var lato := "Isola Flagellata" if st.isola_flagellata else "Isola Sana"
	lbl_flagello.text = "%s: Flagello %d   Carte Paura %d" % [lato, maxi(0, st.flagello_carta), st.paura_da_risolvere.size()]
	slot_inv["Immigrazione"].get_parent().visible = st.riquadro_immigrazione
	for coppia in [["Immigrazione", st.alta_immigrazione], ["Devasta", st.slot_devasta], ["Costruisci", st.slot_costruisci], ["Esplora", st.slot_esplora]]:
		var tr: TextureRect = slot_inv[coppia[0]]
		tr.texture = load(_img_invasore(coppia[1])) if coppia[1] != "" else null
	_aggiorna_spirito()
	_aggiorna_mano()


func _aggiorna_spirito() -> void:
	var st := partita.s()
	var sid := spirito_vista
	var dati: Dictionary = Dati.spiriti[sid]
	var sp: Dictionary = st.spiriti[sid]
	lbl_spirito.text = "%s  -  %s" % [sp.get("nome_giocatore", ""), dati["nome"]]
	if dati.has("aspetto"):
		lbl_spirito.text += "  (Aspetto: %s, tocca la plancia)" % Dati.aspetti[dati["aspetto"]]["nome"]
	plancia.texture = load(dati["plancia"])
	for c in dischi.get_children():
		c.queue_free()
	var slot: Dictionary = _slot_plancia(sid)
	var w := plancia.custom_minimum_size.x
	var hh := plancia.custom_minimum_size.y
	# dischi ancora sulla plancia: [origine, posizione in frazioni, cliccabile]
	var voci: Array = []
	if slot.has("nodi"):
		# Cercatore: traccia a rete, i nodi scoperti restano vuoti
		var riv := st.nodi_rivelati(sid)
		for k in slot["nodi"]:
			if not k in riv:
				voci.append([k, slot["nodi"][k], modo == "presenza" and k in origini_valide])
	else:
		for traccia in ["energia", "giocate"]:
			var rivelate := int(sp["rivelate_%s" % traccia])
			var lista: Array = slot[traccia]
			for i in range(rivelate + 1, lista.size()):
				voci.append([traccia, lista[i], modo == "presenza" and i == rivelate + 1 and traccia in origini_valide])
		# Nature Incarnate: la casella Bonus
		if slot.has("bonus") and not sp.get("bonus_rivelato", false):
			voci.append(["bonus", slot["bonus"], modo == "presenza" and "bonus" in origini_valide])
		# Luce delle Stelle: tracce di Crescita c0..c3
		for ci in sp.get("rivelate_c", []).size():
			var nome_c := "c%d" % ci
			if not slot.has(nome_c):
				continue
			var riv_c := int(sp["rivelate_c"][ci])
			var lista_c: Array = slot[nome_c]
			for i in range(riv_c, lista_c.size()):
				voci.append([nome_c, lista_c[i], modo == "presenza" and i == riv_c and nome_c in origini_valide])
	for v in voci:
		var origine: String = v[0]
		var b := TextureButton.new()
		b.texture_normal = _tex_presenza(Pezzi3D.COLORI_SPIRITO.get(sid, Color.WHITE))
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		var r := 30.0
		b.size = Vector2(r, r)
		b.position = Vector2(v[1][0] * w - r / 2, v[1][1] * hh - r / 2)
		b.disabled = not v[2]
		dischi.add_child(b)
		if v[2]:
			b.pressed.connect(func(): _scegli_origine(origine))
			var anello := Panel.new()
			var sbr := StyleBoxFlat.new()
			sbr.bg_color = Color(0, 0, 0, 0)
			sbr.border_color = Color(1.0, 0.85, 0.3) if origine_scelta != origine else Color(0.4, 1.0, 0.4)
			sbr.set_border_width_all(4)
			sbr.set_corner_radius_all(30)
			anello.add_theme_stylebox_override("panel", sbr)
			anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
			anello.size = Vector2(r + 12, r + 12)
			anello.position = b.position - Vector2(6, 6)
			dischi.add_child(anello)
	lbl_energia.text = "Energia %d" % int(sp["energia"])
	if st._ha_regola(sid, "frammenti_di_tempo"):
		lbl_energia.text += "   Tempo %d" % int(sp.get("tempo", 0))
	if st._ha_regola(sid, "terrore_terra"):
		lbl_energia.text += "   Oscurità: %d" % st.buio.size()
	if sp.has("segni_guarigione"):
		lbl_energia.text += "   Guarigione: Acqua %d, Animale %d" % [int(sp["segni_guarigione"]["acqua"]), int(sp["segni_guarigione"]["animale"])]
		for gid in sp.get("guarigioni", []):
			lbl_energia.text += " - " + Partita.GUARIGIONI[gid]
	if not sp.get("imminenti", []).is_empty():
		var parti_i: Array = []
		for x in sp["imminenti"]:
			parti_i.append("%d/%d" % [int(x["e"]), int(Dati.poteri[x["c"]]["costo"])])
		lbl_energia.text += "   Imminenti: " + " ".join(parti_i)
	if st._ha_regola(sid, "intuizioni_del_mondo"):
		var nomi := {"sole": "Sole", "luna": "Luna", "fuoco": "Fuoco", "aria": "Aria", "acqua": "Acqua", "terra": "Terra", "pianta": "Pianta", "animale": "Animale"}
		var parti: Array = []
		for e in sp.get("preparati", {}):
			if int(sp["preparati"][e]) > 0:
				parti.append("%s %d" % [nomi.get(e, e), int(sp["preparati"][e])])
		if not parti.is_empty():
			lbl_energia.text += "   Preparati: " + ", ".join(parti)
	for c in box_elementi.get_children():
		c.queue_free()
	var el := st.elementi(sid)
	for e in Stato.ELEMENTI:
		if int(el[e]) > 0:
			var tr := TextureRect.new()
			tr.texture = load("res://assets/ui/elementi/%s.png" % e)
			tr.custom_minimum_size = Vector2(30, 30)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			box_elementi.add_child(tr)
			box_elementi.add_child(_etichetta(str(el[e]), 18))
	if int(el["qualsiasi"]) > 0:
		box_elementi.add_child(_etichetta("+%d jolly" % int(el["qualsiasi"]), 16))
	for c in box_innati.get_children():
		c.queue_free()
	var innati: Array = dati["innati"]
	for i in innati.size():
		var inn: Dictionary = innati[i]
		if not Effetti.innato_attivo(st, sid, inn):
			continue
		var lv := Effetti.livello_innato(st, sid, inn)
		var voce = _voce_innato(i)
		var b := _bottone("%s  (livello %d)" % [inn.get("nome", inn["nome_en"]), lv], func(): _usa_voce(_voce_innato(i)), 400)
		# un nome lungo non deve allargare il pannello oltre lo schermo
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = inn.get("nome", inn["nome_en"])
		b.disabled = voce == null
		box_innati.add_child(b)


func _apri_plancia() -> void:
	if plancia_grande:
		plancia_grande.queue_free()
		plancia_grande = null
		return
	# plancia grande; con un Aspetto, accanto le sue carte (in italiano)
	plancia_grande = HBoxContainer.new()
	plancia_grande.add_theme_constant_override("separation", 12)
	plancia_grande.set_anchors_preset(Control.PRESET_FULL_RECT)
	plancia_grande.offset_left = 20
	plancia_grande.offset_top = 20
	plancia_grande.offset_right = -450
	plancia_grande.offset_bottom = -20
	plancia_grande.mouse_filter = Control.MOUSE_FILTER_STOP
	plancia_grande.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_apri_plancia())
	radice.add_child(plancia_grande)
	var tr := TextureRect.new()
	tr.texture = plancia.texture
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plancia_grande.add_child(tr)
	var aid: String = String(Dati.spiriti[spirito_vista].get("aspetto", ""))
	if aid != "":
		var dv := get_viewport().get_visible_rect().size
		var cw: float = minf((dv.y - 40) * 742.0 / 1039.0, (dv.x - 482) * 0.4)
		var ca := TextureRect.new()
		ca.texture = load("res://assets/aspetti_it/%s.jpg" % aid)
		ca.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ca.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ca.custom_minimum_size = Vector2(cw, cw * 1039.0 / 742.0)
		ca.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plancia_grande.add_child(ca)


func _slot_plancia(sid: String) -> Dictionary:
	if not has_meta("slot_plance"):
		set_meta("slot_plance", JSON.parse_string(FileAccess.get_file_as_string("res://dati/plance_slot.json")))
	return get_meta("slot_plance")[sid]


var _cache_presenza: Dictionary = {}


func _tex_presenza(col: Color) -> Texture2D:
	var k := col.to_html()
	if _cache_presenza.has(k):
		return _cache_presenza[k]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d < 30:
				var c := col.darkened(0.25) if d > 24 else col.lightened(0.15 * (1.0 - d / 24.0))
				if d > 28:
					c = Color(1, 1, 1)
				img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	_cache_presenza[k] = t
	return t


func _aggiorna_mano() -> void:
	var st := partita.s()
	var sp: Dictionary = st.spiriti[spirito_vista]
	for c in box_mano.get_children():
		c.queue_free()
	# Seconda Ondata: dalla fase III le carte degli Spiriti di prima stanno davanti, pronte da usare
	var aiuti: Array = st.assistenza if Eventi.fase_invasori(st) >= 3 else []
	var carte: Array = aiuti + sp["giocate"] + sp["mano"]
	# larghezza disponibile accanto al pannello dello Spirito: cornice (8) + spazio (8) per carta, separatore 26
	var n_carte := maxf(1, carte.size())
	var largh := clampf((get_viewport().get_visible_rect().size.x - 460 - 26 - n_carte * 16) / n_carte, 64, 165)
	var n_giocate: int = aiuti.size() + sp["giocate"].size()
	for idx in carte.size():
		var cid: String = carte[idx]
		if idx == n_giocate and n_giocate > 0:
			var sep := VSeparator.new()
			sep.custom_minimum_size = Vector2(18, 0)
			box_mano.add_child(sep)
		var giocata: bool = cid in sp["giocate"] or cid in aiuti
		var usata: bool = cid in sp["usati"]
		var cornice := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.set_corner_radius_all(10)
		sb.set_border_width_all(4)
		sb.border_color = Color(0, 0, 0, 0)
		var evidenzia := false
		if modo == "carte" and cid in selezione:
			sb.border_color = Color(1.0, 0.82, 0.3)
			evidenzia = true
		elif modo == "potere" and _voce_carta(cid) != null:
			sb.border_color = Color(1.0, 0.55, 0.2)
			evidenzia = true
		elif giocata and not usata:
			sb.border_color = Color(0.85, 0.75, 0.5, 0.7)
		cornice.add_theme_stylebox_override("panel", sb)
		var b := TextureButton.new()
		b.texture_normal = load(Dati.poteri[cid]["immagine"])
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(largh, largh * 1.4)
		if giocata and usata:
			b.modulate = Color(0.5, 0.5, 0.5)
		elif evidenzia:
			b.modulate = Color(1.08, 1.06, 0.98)
		b.pressed.connect(func(): _tocca_carta(cid))
		b.mouse_entered.connect(func(): _mostra_anteprima(cid))
		b.mouse_exited.connect(func(): _mostra_anteprima(""))
		b.button_down.connect(func(): _premi_carta(cid))
		cornice.add_child(b)
		box_mano.add_child(cornice)
	var testo := "In mano %d   Giocate %d   Scarti %d" % [sp["mano"].size(), sp["giocate"].size(), sp["scarti"].size()]
	if modo == "carte":
		var costo := 0
		for c in selezione:
			costo += st.costo_carta(c)
		testo = "Scelte %d / %d   Costo %d / %d Energia" % [selezione.size(), st.giocate_per_turno(spirito_vista), costo, int(sp["energia"])]
	lbl_info_mano.text = testo


var _premuta := ""


## Anteprima grande della carta (passaggio del mouse; sul tocco tenendo premuto).
func _mostra_anteprima(cid: String) -> void:
	if anteprima == null:
		anteprima = TextureRect.new()
		anteprima.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		anteprima.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		anteprima.mouse_filter = Control.MOUSE_FILTER_IGNORE
		anteprima.size = Vector2(360, 504)
		radice.add_child(anteprima)
	if cid == "":
		anteprima.visible = false
		return
	anteprima.texture = load(Dati.poteri[cid]["immagine"])
	var vp := get_viewport().get_visible_rect().size
	anteprima.position = Vector2(20, vp.y - 270 - 504 - 10)
	anteprima.visible = true


## La carta Paura guadagnata compare grande sopra la mappa, poi sfuma mentre partono i suoi effetti.
var pannello_evento: PanelContainer = null
var _tween_evento: Tween = null


## Carta Evento di Branch & Claw: riquadro a tema con le parti risolte (titolo e testo in italiano).
func _mostra_evento(titolo: String, testo: String) -> void:
	if radice == null:
		return
	if pannello_evento == null or not is_instance_valid(pannello_evento):
		pannello_evento = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.10, 0.06, 0.92)
		sb.border_color = Color(0.85, 0.68, 0.32, 0.95)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 12
		sb.content_margin_bottom = 12
		pannello_evento.add_theme_stylebox_override("panel", sb)
		pannello_evento.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pannello_evento.add_child(vb)
		radice.add_child(pannello_evento)
	var vp := get_viewport().get_visible_rect().size
	var larghezza := clampf(vp.x - 440 - 80, 320.0, 560.0)
	var corpo: VBoxContainer = pannello_evento.get_child(0)
	var t := Label.new()
	t.text = titolo
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(larghezza, 0)
	corpo.add_child(t)
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(larghezza, 0)
	corpo.add_child(l)
	pannello_evento.size = Vector2.ZERO
	pannello_evento.position = Vector2(maxf(20.0, (vp.x - 440 - larghezza - 36) / 2), 110)
	pannello_evento.modulate.a = 1.0
	if _tween_evento and _tween_evento.is_valid():
		_tween_evento.kill()
	var v := maxf(0.2, tavolo.velocita)
	_tween_evento = create_tween()
	_tween_evento.tween_interval(6.0 / v)
	_tween_evento.tween_property(pannello_evento, "modulate:a", 0.0, 0.6 / v)
	_tween_evento.tween_callback(func():
		if is_instance_valid(pannello_evento):
			pannello_evento.queue_free()
		pannello_evento = null)


func _mostra_carta_paura(id: String, livello := 1) -> void:
	var img := ""
	for c in Dati.paura:
		if c["id"] == id:
			img = c["immagine"]
	if img == "":
		return
	var tr := TextureRect.new()
	tr.texture = load(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := get_viewport().get_visible_rect().size
	var h := minf(vp.y * 0.62, 560.0)
	tr.size = Vector2(h / 1.4, h)
	tr.pivot_offset = tr.size / 2
	tr.position = Vector2((vp.x - 440 - tr.size.x) / 2, (vp.y - tr.size.y) / 2 - 30)
	tr.modulate.a = 0.0
	tr.scale = Vector2(0.7, 0.7)
	# cornice dorata sul livello di Terrore in vigore (zone della carta, in pixel su 896)
	var zone := [[196, 356], [452, 614], [704, 856]]
	var z: Array = zone[clampi(livello - 1, 0, 2)]
	var cornice := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.85, 0.4, 0.10)
	sb.border_color = Color(1.0, 0.8, 0.3, 0.95)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(8)
	cornice.add_theme_stylebox_override("panel", sb)
	cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := h / 896.0
	cornice.position = Vector2(30 * k, z[0] * k)
	cornice.size = Vector2(580 * k, (z[1] - z[0]) * k)
	tr.add_child(cornice)
	radice.add_child(tr)
	var v := maxf(0.2, tavolo.velocita)
	var tw := create_tween()
	tw.tween_property(tr, "modulate:a", 1.0, 0.3 / v)
	tw.parallel().tween_property(tr, "scale", Vector2.ONE, 0.3 / v).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.1 / v)
	tw.tween_property(tr, "modulate:a", 0.0, 0.4 / v)
	tw.tween_callback(tr.queue_free)


func _premi_carta(cid: String) -> void:
	_premuta = cid
	await get_tree().create_timer(0.45).timeout
	if _premuta == cid and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_mostra_anteprima(cid)
		while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			await get_tree().process_frame
		_mostra_anteprima("")
	_premuta = ""


func _voce_carta(cid: String):
	for v in poteri_disp:
		if v["tipo"] == "carta" and v["id"] == cid:
			return v
	return null


func _voce_innato(i: int):
	if modo != "potere":
		return null
	for v in poteri_disp:
		if v["tipo"] == "innato" and int(v["indice"]) == i:
			return v
	return null


# ---------------------------------------------------------------- eventi e messaggi

func _su_evento(e: Evento) -> void:
	if e.tipo != Evento.Tipo.MESSAGGIO:
		return
	var d := e.dati
	var testo := ""
	match d["testo"]:
		"carta_giocata": testo = "Giocata: %s" % Dati.poteri[d["carta"]]["nome"]
		"carta_imminente": testo = "Resa imminente: %s" % Dati.poteri[d["carta"]]["nome"]
		"carta_guadagnata": testo = "Nuovo Potere: %s" % Dati.poteri[d["carta"]]["nome"]
		"carta_destino": testo = "Destino: %s" % Dati.poteri[d["carta"]]["nome"]
		"carta_dimenticata": testo = "Potere dimenticato: %s" % Dati.poteri[d["carta"]]["nome"]
		"isola_flagellata":
			testo = "L'Isola è Flagellata: %s" % NOMI_FLAGELLO.get(d["carta"], "")
			_mostra_evento("L'Isola è Flagellata: " + NOMI_FLAGELLO.get(d["carta"], ""), TESTI_FLAGELLO.get(d["carta"], ""))
		"evento":
			_mostra_evento(d["titolo"], d.get("corpo", ""))
			testo = "Evento: %s" % d["titolo"]
		"potere_usato":
			var nome: String = d["potere"]
			if Dati.poteri.has(nome):
				nome = Dati.poteri[nome]["nome"]
			else:
				nome = Dati.spiriti[d["spirito"]]["innati"][int(nome.split("_")[1])].get("nome", "")
			testo = "%s su %s" % [nome, _nome_bersaglio(d["bersaglio"])]
		"carta_paura_guadagnata": testo = "Hai guadagnato una carta Paura"
		"paura_rivelata": testo = "Prossima carta Paura: %s" % _nome_paura(d["carta"])
		"reliquia":
			var lato := "dagli Spiriti" if d["lato"] == "spiriti" else "dagli Invasori"
			testo = "Trovata %s in %s" % [Reliquie.NOMI[int(d["numero"])].to_lower(), _nome_bersaglio(d["terra"])]
			_mostra_evento("Reliquia trovata %s: %s" % [lato, Reliquie.NOMI[int(d["numero"])]], Reliquie.EFFETTI[int(d["numero"])][d["lato"]])
		"vediamo": testo = "Vediamo Cosa Succede: esce %s" % Dati.poteri[d["carta"]]["nome"]
		"crescita_sbloccata": testo = "%s sblocca una nuova scelta di Crescita" % Dati.spiriti[d["spirito"]]["nome_breve"]
		"migrazione": testo = "Il Grande Fiume: i Villaggi migrano verso l'interno"
		"ladro_fugge": testo = "Un Ladro fugge per mare da %s%s" % [_nome_bersaglio(d["terra"]), (": il mazzo Invasori accelera di %d" % int(d["valore"])) if int(d["valore"]) > 0 else ""]
		"elemento_spigolo": testo = "Segnalino %s tra %s" % [String(d["elemento"]).capitalize(), d["terre"]]
		"responsabilita": testo = "Responsabilità verso i Morti: il Cercatore perde una Presenza"
		"vie_aperte": testo = "Aprire le Vie: %s e %s ora sono adiacenti" % [_nome_bersaglio(d["a"]), _nome_bersaglio(d["b"])]
		"carta_ripetuta": testo = "Pioggia di Potere: %s si può usare di nuovo" % Dati.poteri[d["carta"]]["nome"]
		"presenza_assorbita":
			testo = "%s assorbe una Presenza di %s: ora può averne %d sull'isola" % [Dati.spiriti[d["spirito"]]["nome"], Dati.spiriti[d["da"]]["nome"], int(d["limite"])]
		"reliquia_vuota": testo = "In %s non c'era nulla" % _nome_bersaglio(d["terra"])
		"fiamma": testo = "Rituale della Fiamma Distruttrice in %s" % _nome_bersaglio(d["terra"])
		"protezione": testo = "Disegno di Protezione in %s" % _nome_bersaglio(d["terra"])
		"rituale_celebrato": testo = "Rituale del Terrore in %s (%d / 3)" % [d["terra"], int(d["rituali"])]
		"recupero_carte": testo = "Carte recuperate in mano"
		"nessun_bersaglio": testo = "Nessun bersaglio valido"
		"effetto_non_automatizzato": testo = "Parte da completare a mano: %s" % d["parte"]
	if testo != "":
		registro_righe.append(testo)
		registro_righe = registro_righe.slice(-5)
		if lbl_registro:
			lbl_registro.text = "\n".join(registro_righe)


func _nome_paura(id: String) -> String:
	for c in Dati.paura:
		if c["id"] == id:
			return c["nome"]
	return id


func _nome_bersaglio(b: String) -> String:
	if Dati.spiriti.has(b):
		return Dati.spiriti[b]["nome_breve"]
	if partita.s().terre.has(b):
		return "%s (%s)" % [b, Descrizioni.TERRENI.get(partita.s().terre[b]["terreno"], "")]
	return b


func _annuncia_fase(nome: String, _terreno: String, dati: Dictionary = {}) -> void:
	if banner == null:
		return
	var testo: String = Descrizioni.FASI.get(nome, nome)
	if nome == "paura" and dati.has("carta"):
		testo += " - Livello di Terrore %s" % ["I", "II", "III"][clampi(int(dati.get("livello", 1)) - 1, 0, 2)]
		_mostra_carta_paura(dati["carta"], int(dati.get("livello", 1)))
	if nome in ["esplora", "costruisci", "devasta"]:
		var slot := {"esplora": partita.s().slot_esplora, "costruisci": partita.s().slot_costruisci, "devasta": partita.s().slot_devasta}
		var terreni: Array = []
		for ev in partita.m.registro.slice(-60):
			if ev["tipo"] == "FASE" and ev["dati"].get("nome", "") == nome:
				terreni = ev["dati"].get("terreni", [])
		if not terreni.is_empty():
			testo += " - " + "/".join(terreni.map(func(x): return Descrizioni.TERRENI.get(x, x)))
	if not nome in ["esplora", "costruisci", "devasta", "paura"]:
		fase_vista = nome
	elif nome == "paura":
		fase_vista = "invasori"
	else:
		fase_vista = nome
	banner.text = testo
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.8)
	tw.tween_property(banner, "modulate:a", 0.0, 0.35)
	aggiorna_hud()


func attendi_animazioni() -> void:
	while tavolo._in_corso or not tavolo._coda.is_empty():
		await tavolo.coda_vuota
	aggiorna_hud()


# ---------------------------------------------------------------- scelte del giocatore

func _prepara_scelta(sid: String, nuovo_modo: String, testo: String) -> void:
	spirito_vista = sid
	modo = nuovo_modo
	lbl_prompt.text = testo
	for c in box_azioni.get_children():
		c.queue_free()
	aggiorna_hud()


func _chiudi_scelta() -> void:
	modo = ""
	terre_valide = []
	origini_valide = []
	origine_scelta = ""
	poteri_disp = []
	lbl_prompt.text = ""
	tavolo.isola.togli_evidenza()
	for c in box_azioni.get_children():
		c.queue_free()
	if copertura:
		copertura.queue_free()
		copertura = null
	aggiorna_hud()


func _rispondi(valore) -> void:
	_chiudi_scelta()
	scelta_fatta.emit(valore)


func chiedi_crescita(sid: String, opzioni: Array) -> int:
	var consiglio_i := -1
	if tutorial:
		if not tut_visti.has("intro"):
			await _tut("intro", "", true)
			await _tut("mappa", "", true)
		consiglio_i = ia_tut.scegli_crescita(partita, sid, opzioni)
	_prepara_scelta(sid, "crescita", "Crescita: scegli un'opzione")
	var sempre: Array = Dati.spiriti[sid].get("crescita_sempre", [])
	if not sempre.is_empty():
		lbl_prompt.text += "\nSempre: " + Descrizioni.crescita(sempre).replace("\n", ", ")
	copertura = _finestra("Crescita")
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	copertura.get_meta("corpo").add_child(riga)
	for i in opzioni.size():
		var b := _bottone(Descrizioni.crescita(opzioni[i]), func(): _rispondi(i), 250)
		b.custom_minimum_size = Vector2(250, 150)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if i == consiglio_i:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.32, 0.22, 0.1, 0.95)
			sb.border_color = Color(1.0, 0.8, 0.3)
			sb.set_border_width_all(4)
			sb.set_corner_radius_all(8)
			b.add_theme_stylebox_override("normal", sb)
		riga.add_child(b)
	if consiglio_i >= 0:
		_tut("crescita", "l'opzione bordata d'oro: %s." % Descrizioni.crescita(opzioni[consiglio_i]).replace("\n", ", "))
	var r = await scelta_fatta
	_tut_nascondi()
	return r


func _tut_nascondi() -> void:
	if tut_box and not tut_avanti.visible:
		tut_box.visible = false
		lbl_registro.visible = true


func chiedi_presenza(sid: String, origini: Array, terre: Array) -> Array:
	_prepara_scelta(sid, "presenza", "")
	origini_valide = origini
	terre_valide = terre
	origine_scelta = origini[0] if origini.size() == 1 else ""
	if "distrutta" in origini:
		box_azioni.add_child(_bottone("Presenza distrutta", func(): _scegli_origine("distrutta"), 240))
	_testo_presenza()
	tavolo.isola.evidenzia(terre)
	aggiorna_hud()
	if tutorial:
		var c: Array = ia_tut.scegli_presenza(partita, sid, origini, terre)
		if c.size() == 2:
			var tr := {"energia": "dalla traccia dell'Energia", "giocate": "dalla traccia delle carte", "distrutta": "fra le Presenze distrutte"}
			_tut("presenza", "prendi il disco %s e mettilo in %s." % [tr.get(c[0], c[0]), _nome_bersaglio(c[1])])
	var r = await scelta_fatta
	_tut_nascondi()
	return r


func _testo_presenza() -> void:
	if origine_scelta == "":
		lbl_prompt.text = "Aggiungi Presenza: tocca il disco luminoso sulla traccia da cui prenderla"
	else:
		lbl_prompt.text = "Aggiungi Presenza: tocca una terra illuminata sull'isola"


func _scegli_origine(o: String) -> void:
	origine_scelta = o
	_testo_presenza()
	_aggiorna_spirito()


func chiedi_tipo_carta(sid: String) -> String:
	_prepara_scelta(sid, "tipo", "Guadagna un Potere: Minore o Maggiore?")
	box_azioni.add_child(_bottone("Minore", func(): _rispondi("minore"), 160))
	box_azioni.add_child(_bottone("Maggiore", func(): _rispondi("maggiore"), 160))
	return await scelta_fatta


func chiedi_carta(sid: String, carte: Array, titolo: String) -> String:
	_prepara_scelta(sid, "pesca", titolo)
	copertura = _finestra(titolo)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	copertura.get_meta("corpo").add_child(riga)
	var largh := clampf(1100.0 / maxf(1, carte.size()) - 14, 150, 260)
	for c in carte:
		var b := TextureButton.new()
		b.texture_normal = load(Dati.poteri[c]["immagine"])
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(largh, largh * 1.4)
		b.pressed.connect(func(): _rispondi(c))
		riga.add_child(b)
	return await scelta_fatta


func chiedi_carte_da_giocare(sid: String) -> Array:
	selezione = []
	_prepara_scelta(sid, "carte", "Scegli le carte Potere da giocare in questo turno (tocca le carte), poi conferma")
	box_azioni.add_child(_bottone("Gioca le carte scelte", func(): _rispondi(selezione.duplicate()), 300))
	if tutorial:
		var cs: Array = ia_tut.scegli_carte_da_giocare(partita, sid)
		var nomi: Array = cs.map(func(c): return _nome_carta(c))
		_tut("carte", ("gioca " + ", ".join(nomi) + ".") if not nomi.is_empty() else "in questo turno conviene non giocare carte.")
	var r = await scelta_fatta
	_tut_nascondi()
	return r


func chiedi_potere(sid: String, disp: Array):
	poteri_disp = disp
	var fase_nome := "Veloci" if partita.s().fase == "veloci" else "Lenti"
	_prepara_scelta(sid, "potere", "Poteri %s: tocca una carta giocata o un Potere Innato da usare" % fase_nome)
	poteri_disp = disp
	box_azioni.add_child(_bottone("Fine dei Poteri %s" % fase_nome, func(): _rispondi(null), 320))
	aggiorna_hud()
	if tutorial:
		var v = ia_tut.scegli_potere(partita, sid, disp)
		var cons := "premi Fine dei Poteri %s." % fase_nome
		if v != null:
			var pot: Dictionary = partita.dati_potere(sid, v)
			cons = "usa %s." % pot.get("nome", pot.get("nome_en", ""))
		_tut("veloci" if fase_nome == "Veloci" else "lenti", cons)
	var r = await scelta_fatta
	_tut_nascondi()
	return r


func chiedi_bersaglio(sid: String, voce: Dictionary, bersagli: Array) -> String:
	var pot: Dictionary = partita.dati_potere(sid, voce)
	var nome: String = pot.get("nome", pot.get("nome_en", ""))
	if pot.get("gittata") == null:
		_prepara_scelta(sid, "bersaglio_spirito", "%s: scegli lo Spirito bersaglio" % nome)
		for b in bersagli:
			box_azioni.add_child(_bottone(Dati.spiriti[b]["nome_breve"], func(): _rispondi(b), 190))
	else:
		_prepara_scelta(sid, "bersaglio_terra", "%s: tocca la terra bersaglio illuminata" % nome)
		terre_valide = bersagli
		tavolo.isola.evidenzia(bersagli, Color(1.0, 0.6, 0.25))
	if tutorial:
		var b: String = ia_tut.scegli_bersaglio(partita, sid, voce, bersagli)
		_tut("bersaglio", "%s." % _nome_bersaglio(b))
	var r = await scelta_fatta
	_tut_nascondi()
	return r


func chiedi_terra(sid: String, terre: Array, testo: String) -> String:
	_prepara_scelta(sid, "terra_scelta", testo)
	terre_valide = terre
	tavolo.isola.evidenzia(terre, Color(0.55, 0.9, 1.0))
	_tut("terra_scelta")
	var r = await scelta_fatta
	_tut_nascondi()
	return r


## Scelta fra alcune frasi (es. celebrare o no il Rituale del Terrore).
func chiedi_tra_testi(sid: String, titolo: String, testi: Array) -> int:
	_prepara_scelta(sid, "opzione", titolo)
	copertura = _finestra(titolo)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	copertura.get_meta("corpo").add_child(riga)
	var lungo := testi.any(func(x): return String(x).length() > 90)
	var w := 380 if lungo else 240
	# tre scelte lunghe (Eventi di Jagged Earth): più strette, perché stiano nello schermo
	var vpw := get_viewport().get_visible_rect().size.x
	w = int(mini(w, int((vpw - 380) / testi.size()) - 12))
	for i in testi.size():
		var b := _bottone(testi[i], func(): _rispondi(i), w)
		b.custom_minimum_size = Vector2(w, 90)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		riga.add_child(b)
	return await scelta_fatta


func chiedi_opzione(sid: String, pot: Dictionary, n: int) -> int:
	_prepara_scelta(sid, "opzione", "%s: scegli un'opzione" % pot.get("nome", pot.get("nome_en", "")))
	var testi: Array = []
	for op in pot.get("effetti", []):
		if op["op"] == "scelta":
			for o in op["opzioni"]:
				testi.append(Descrizioni.operazioni(o))
			break
		elif op.get("facoltativo", false):
			testi = [Descrizioni.operazioni(op["eff"]), Descrizioni.operazioni(op.get("altrimenti", []))]
			break
	copertura = _finestra("Scegli")
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	copertura.get_meta("corpo").add_child(riga)
	for i in n:
		var t: String = testi[i] if i < testi.size() and testi[i] != "" else "Opzione %d" % (i + 1)
		var b := _bottone(t, func(): _rispondi(i), 300)
		b.custom_minimum_size = Vector2(300, 110)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		riga.add_child(b)
	return await scelta_fatta


## Finestra centrale (senza barre di scorrimento) per le scelte.
func _finestra(titolo: String) -> Control:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_right = -440
	radice.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := _etichetta(titolo, 30, true, Color(1, 0.88, 0.6))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	c.set_meta("corpo", v)
	return c


func _tocca_carta(cid: String) -> void:
	var st := partita.s()
	var sp: Dictionary = st.spiriti[spirito_vista]
	if modo == "carte" and cid in sp["mano"]:
		if cid in selezione:
			selezione.erase(cid)
		else:
			var costo := st.costo_carta(cid)
			for c in selezione:
				costo += st.costo_carta(c)
			if selezione.size() < st.giocate_per_turno(spirito_vista) and costo <= int(sp["energia"]):
				selezione.append(cid)
		_aggiorna_mano()
	elif modo == "potere":
		var v = _voce_carta(cid)
		if v != null:
			_usa_voce(v)


func _usa_voce(v) -> void:
	if v == null or modo != "potere":
		return
	_rispondi(v)


func _unhandled_input(ev: InputEvent) -> void:
	if not modo in ["presenza", "bersaglio_terra"]:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_premuto = ev.position
		elif _premuto != Vector2.INF and ev.position.distance_to(_premuto) < 14:
			_premuto = Vector2.INF
			_tocca_terra(tavolo.isola.terra_sotto(camera, ev.position))


func _tocca_terra(k: String) -> void:
	if k == "" or not k in terre_valide:
		return
	if modo == "presenza":
		if origine_scelta == "":
			lbl_prompt.text = "Prima tocca il disco sulla traccia da cui prendere la Presenza"
			return
		_rispondi([origine_scelta, k])
	elif modo == "bersaglio_terra" or modo == "terra_scelta":
		_rispondi(k)


# ---------------------------------------------------------------- fine partita

func _fine_partita(esito: String, motivo: String) -> void:
	await attendi_animazioni()
	var c := _finestra("Vittoria!" if esito == "vittoria" else "Sconfitta")
	c.offset_right = 0
	var v: VBoxContainer = c.get_meta("corpo")
	var l := _etichetta(Descrizioni.ESITI.get(motivo, motivo), 24)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(_etichetta("Turni giocati: %d" % partita.s().turno, 22))
	# pulsanti su due colonne: stanno anche negli schermi stretti (iPad in verticale)
	var h := GridContainer.new()
	h.columns = 2
	h.add_theme_constant_override("h_separation", 14)
	h.add_theme_constant_override("v_separation", 12)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.add_child(_bottone("Rivedi la partita", func(): _replay(c, esito, motivo), 340))
	h.add_child(_bottone("Scarica il LOG della partita", _scarica_log, 340))
	var b_ondata := _bottone("Salva per la Seconda Ondata", func(): pass, 340)
	b_ondata.pressed.connect(func():
		salva_ondata()
		b_ondata.text = "Salvata per la Seconda Ondata"
		b_ondata.disabled = true)
	h.add_child(b_ondata)
	h.add_child(_bottone("Nuova partita", func(): get_tree().reload_current_scene(), 340))
	v.add_child(h)


## Replay continuo di tutta la partita sulla mappa; a fine replay torna la schermata finale.
func _replay(finestra: Control, esito: String, motivo: String) -> void:
	finestra.queue_free()
	# replay a schermo intero: si nasconde tutta l'interfaccia (carte, pannelli, riquadri)
	# e resta solo il pulsante per interromperlo
	var nascosti: Array = []
	for c in radice.get_children():
		if c is CanvasItem and c.visible:
			c.visible = false
			nascosti.append(c)
	# senza pannelli l'isola va al centro dello schermo e un po' più vicina
	var cam_prima := [camera.bersaglio, camera.distanza]
	var dim: Vector2 = tavolo.isola.dimensioni
	var vp := get_viewport().get_visible_rect().size
	var fattore := clampf(1.6 / (vp.x / vp.y), 1.0, 1.5)
	if partita.lettere.size() >= 5:
		fattore *= 1.15
	camera.inquadra(Vector3(0, 0, dim.y * 0.05), maxf(11.0, dim.x * 0.95) * fattore)
	var barra := PanelContainer.new()
	barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barra.offset_top = -80
	barra.offset_bottom = -20
	barra.offset_left = -160
	barra.offset_right = 160
	var b := _bottone("Interrompi il replay", func(): tavolo.ferma_replay(), 300)
	barra.add_child(b)
	radice.add_child(barra)
	await tavolo.avvia_replay(2.5)
	barra.queue_free()
	for c in nascosti:
		if is_instance_valid(c):
			c.visible = true
	camera.inquadra(cam_prima[0], cam_prima[1])
	_fine_partita(esito, motivo)


func _scarica_log() -> void:
	var testo := partita.esporta_log()
	var nome := "spirit_island_log_%s.json" % Time.get_datetime_string_from_system().replace(":", "-")
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(testo.to_utf8_buffer(), nome, "application/json")
	else:
		var percorso := "user://%s" % nome
		var f := FileAccess.open(percorso, FileAccess.WRITE)
		f.store_string(testo)
		f.close()
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(percorso))
