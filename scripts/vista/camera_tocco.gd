class_name CameraTocco
extends Camera3D
## Camera orbitale per mouse e tocco (iPad).
## Un dito: trascina la mappa. Due dita: pizzico = zoom, rotazione nel verso
## delle dita, spostamento verticale comune = inclinazione.
## Mouse: sinistro trascina, destro ruota/inclina, rotella zoom.
## Quando cambia il numero di dita i riferimenti si azzerano: nessun salto.

@export var bersaglio := Vector3.ZERO
@export var distanza := 13.0
@export var imbardata := 0.0          # rotazione attorno all'asse verticale (radianti)
@export var beccheggio := deg_to_rad(55.0)
@export var distanza_min := 3.0
@export var distanza_max := 30.0
@export var beccheggio_min := deg_to_rad(20.0)
@export var beccheggio_max := deg_to_rad(88.0)
var limiti_xz := Rect2(-12, -10, 24, 20)

var _tocchi: Dictionary = {}          # indice -> posizione
var _rif_distanza := 0.0
var _rif_angolo := 0.0
var _rif_centro := Vector2.ZERO
var _trascina_mouse := false
var _ruota_mouse := false


func _ready() -> void:
	_aggiorna()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
		else:
			_tocchi.erase(ev.index)
		_azzera_riferimenti()
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		_tocchi[ev.index] = ev.position
		if _tocchi.size() == 1:
			_trascina(ev.relative)
		elif _tocchi.size() >= 2:
			_gesto_due_dita()
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		match ev.button_index:
			MOUSE_BUTTON_LEFT: _trascina_mouse = ev.pressed
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE: _ruota_mouse = ev.pressed
			MOUSE_BUTTON_WHEEL_UP: if ev.pressed: _zoom(0.9)
			MOUSE_BUTTON_WHEEL_DOWN: if ev.pressed: _zoom(1.1)
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if _trascina_mouse:
			_trascina(ev.relative)
		elif _ruota_mouse:
			imbardata -= ev.relative.x * 0.008
			beccheggio = clampf(beccheggio + ev.relative.y * 0.006, beccheggio_min, beccheggio_max)
			_aggiorna()
	elif ev is InputEventMagnifyGesture:
		_zoom(1.0 / ev.factor)
	elif ev is InputEventPanGesture:
		_trascina(-ev.delta * 8.0)


func _azzera_riferimenti() -> void:
	if _tocchi.size() >= 2:
		var p := _due_punti()
		_rif_distanza = p[0].distance_to(p[1])
		_rif_angolo = (p[1] - p[0]).angle()
		_rif_centro = (p[0] + p[1]) * 0.5


func _due_punti() -> Array:
	var k := _tocchi.keys()
	k.sort()
	return [_tocchi[k[0]], _tocchi[k[1]]]


func _gesto_due_dita() -> void:
	var p := _due_punti()
	var dist: float = p[0].distance_to(p[1])
	var angolo: float = (p[1] - p[0]).angle()
	var centro: Vector2 = (p[0] + p[1]) * 0.5
	if _rif_distanza > 1.0 and dist > 1.0:
		_zoom(_rif_distanza / dist, false)
	# la mappa gira insieme alle dita
	imbardata += wrapf(angolo - _rif_angolo, -PI, PI)
	# spostamento comune verticale: inclina; orizzontale: trascina
	var dc := centro - _rif_centro
	beccheggio = clampf(beccheggio + dc.y * 0.005, beccheggio_min, beccheggio_max)
	_trascina(Vector2(dc.x, 0.0), false)
	_rif_distanza = dist
	_rif_angolo = angolo
	_rif_centro = centro
	_aggiorna()


func _trascina(rel: Vector2, aggiorna := true) -> void:
	var altezza_vp := maxf(1.0, get_viewport().get_visible_rect().size.y)
	var scala := distanza * 1.1 / altezza_vp
	var destra := Vector3(cos(imbardata), 0, -sin(imbardata))
	var avanti := Vector3(sin(imbardata), 0, cos(imbardata))
	bersaglio -= destra * rel.x * scala
	bersaglio -= avanti * rel.y * scala
	bersaglio.x = clampf(bersaglio.x, limiti_xz.position.x, limiti_xz.end.x)
	bersaglio.z = clampf(bersaglio.z, limiti_xz.position.y, limiti_xz.end.y)
	if aggiorna:
		_aggiorna()


func _zoom(f: float, aggiorna := true) -> void:
	distanza = clampf(distanza * f, distanza_min, distanza_max)
	if aggiorna:
		_aggiorna()


## Vista 2D: proiezione ortogonale dall'alto (si può ancora ruotare e zoomare, non inclinare).
var ortogonale := false


func imposta_ortogonale(v: bool) -> void:
	ortogonale = v
	projection = Camera3D.PROJECTION_ORTHOGONAL if v else Camera3D.PROJECTION_PERSPECTIVE
	_aggiorna()


func _aggiorna() -> void:
	if ortogonale:
		beccheggio = deg_to_rad(89.0)
		size = distanza * 0.8
	var dir := Vector3(sin(imbardata) * cos(beccheggio), sin(beccheggio), cos(imbardata) * cos(beccheggio))
	global_position = bersaglio + dir * distanza
	look_at(bersaglio, Vector3.UP)


func inquadra(centro: Vector3, dist: float) -> void:
	bersaglio = centro
	distanza = dist
	_aggiorna()
