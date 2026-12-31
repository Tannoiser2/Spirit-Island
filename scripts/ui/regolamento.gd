class_name Regolamento
extends Control
## Regolamento illustrato: una pagina per schermata, immagine e testo affiancati,
## niente barre di scorrimento (il testo si rimpicciolisce finché sta nella pagina).

signal chiuso

const COL_TESTO := Color(0.97, 0.92, 0.8)
const COL_ORO := Color(0.86, 0.66, 0.32)

var pagine: Array = []
var capitoli: Array = []
var indice := 0
var _indice_box: Control
var _titolo: Label
var _img: TextureRect
var _testo: RichTextLabel
var _num: Label
var _indietro: Button
var _avanti: Button
var _corpo: BoxContainer
var _font_titolo: Font


func _init(font_titolo: Font) -> void:
	_font_titolo = font_titolo


func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/regolamento.json"))
	pagine = d["pagine"]
	capitoli = d.get("capitoli", [])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.05, 0.06, 0.97)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, 24)
	add_child(m)
	var p := PanelContainer.new()
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	_titolo = Label.new()
	_titolo.add_theme_font_override("font", _font_titolo)
	_titolo.add_theme_font_size_override("font_size", 34)
	_titolo.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titolo)
	_corpo = HBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 22)
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_corpo)
	_img = TextureRect.new()
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_img.size_flags_stretch_ratio = 1.1
	# toccando l'illustrazione la si vede a tutto schermo
	_img.mouse_filter = Control.MOUSE_FILTER_STOP
	_img.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_img.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_ingrandisci())
	_corpo.add_child(_img)
	_testo = RichTextLabel.new()
	_testo.bbcode_enabled = true
	_testo.scroll_active = false
	_testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_testo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_testo.custom_minimum_size = Vector2(360, 200)
	_testo.add_theme_font_override("normal_font", load("res://assets/font/Philosopher-Regular.ttf"))
	_testo.add_theme_font_override("bold_font", load("res://assets/font/Philosopher-Bold.ttf"))
	_testo.add_theme_color_override("default_color", COL_TESTO)
	_corpo.add_child(_testo)
	var barra := HBoxContainer.new()
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 18)
	v.add_child(barra)
	barra.add_child(_bottone("Indice", _mostra_indice))
	_indietro = _bottone("Indietro", func(): vai(indice - 1))
	barra.add_child(_indietro)
	_num = Label.new()
	_num.custom_minimum_size = Vector2(250, 0)
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.add_theme_font_size_override("font_size", 20)
	barra.add_child(_num)
	_avanti = _bottone("Avanti", func(): vai(indice + 1))
	barra.add_child(_avanti)
	barra.add_child(_bottone("Chiudi", func(): chiuso.emit(); queue_free()))
	get_viewport().size_changed.connect(_impagina)
	vai(0)


## Indice dei capitoli: una griglia di pulsanti sopra la pagina, tocca per saltare al capitolo.
func _mostra_indice() -> void:
	if is_instance_valid(_indice_box):
		_indice_box.queue_free()
		return
	# velo scuro su tutta la pagina, con il riquadro dell'indice al centro
	var velo := ColorRect.new()
	velo.color = Color(0.02, 0.03, 0.04, 0.88)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(velo)
	_indice_box = velo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(centro)
	var pan := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.08, 0.05)
	sb.border_color = COL_ORO
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(22)
	pan.add_theme_stylebox_override("panel", sb)
	centro.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	var t := Label.new()
	t.text = "Indice"
	t.add_theme_font_override("font", _font_titolo)
	t.add_theme_font_size_override("font_size", 32)
	t.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var g := GridContainer.new()
	g.columns = 1 if get_viewport_rect().size.x < 760 else 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for c in capitoli:
		var pag: int = int(c["pagina"])
		var b := _bottone("%s  (pag. %d)" % [c["titolo"], pag + 1], func(): _indice_box.queue_free(); vai(pag))
		b.custom_minimum_size = Vector2(330, 54)
		g.add_child(b)
	var chiudi := _bottone("Torna alla pagina", func(): _indice_box.queue_free())
	chiudi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(chiudi)


## Illustrazione a tutto schermo; si chiude toccando.
func _ingrandisci() -> void:
	var velo := ColorRect.new()
	velo.color = Color(0.02, 0.02, 0.03, 0.96)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(velo)
	var tr := TextureRect.new()
	tr.texture = _img.texture
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 12
	tr.offset_top = 12
	tr.offset_right = -12
	tr.offset_bottom = -44
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.add_child(tr)
	var l := Label.new()
	l.text = "Tocca per tornare alla pagina"
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", COL_ORO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -38
	velo.add_child(l)
	velo.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			velo.queue_free())


func _bottone(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(170, 52)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(f)
	return b


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed:
		if ev.keycode == KEY_RIGHT:
			vai(indice + 1)
		elif ev.keycode == KEY_LEFT:
			vai(indice - 1)
		elif ev.keycode == KEY_ESCAPE:
			chiuso.emit()
			queue_free()


func vai(i: int) -> void:
	indice = clampi(i, 0, pagine.size() - 1)
	var pg: Dictionary = pagine[indice]
	_titolo.text = pg["titolo"]
	_img.texture = load(pg["immagine"])
	var t: String = pg["testo"]
	var re := RegEx.new()
	re.compile("\\*\\*(.+?)\\*\\*")
	_testo.text = re.sub(t, "[b]$1[/b]", true)
	_num.text = "%s · %d di %d" % [pg.get("capitolo", ""), indice + 1, pagine.size()] if pg.has("capitolo") else "Pagina %d di %d" % [indice + 1, pagine.size()]
	_indietro.disabled = indice == 0
	_avanti.disabled = indice == pagine.size() - 1
	_impagina()


## Immagine sopra il testo sugli schermi stretti; testo grande quanto possibile senza scorrere.
func _impagina() -> void:
	var vp := get_viewport_rect().size
	var verticale := vp.x < vp.y * 1.15
	if verticale and _corpo is HBoxContainer or not verticale and _corpo is VBoxContainer:
		var nuovo: BoxContainer = VBoxContainer.new() if verticale else HBoxContainer.new()
		nuovo.add_theme_constant_override("separation", 22)
		nuovo.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var genitore := _corpo.get_parent()
		var pos := _corpo.get_index()
		for c in [_img, _testo]:
			_corpo.remove_child(c)
			nuovo.add_child(c)
		genitore.remove_child(_corpo)
		_corpo.queue_free()
		genitore.add_child(nuovo)
		genitore.move_child(nuovo, pos)
		_corpo = nuovo
	_adatta_testo()


func _adatta_testo() -> void:
	for dim in range(30, 13, -1):
		_testo.add_theme_font_size_override("normal_font_size", dim)
		_testo.add_theme_font_size_override("bold_font_size", dim)
		await get_tree().process_frame
		if not is_instance_valid(_testo):
			return
		if _testo.get_content_height() <= _testo.size.y:
			return
