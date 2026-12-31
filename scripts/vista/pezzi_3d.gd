class_name Pezzi3D
extends RefCounted
## Miniature provvisorie costruite in codice (saranno sostituite dai modelli Meshy).
## Sono pensate per essere riconoscibili a colpo d'occhio, non "funghetti".
## Nessuna miniatura ruota verso la camera: restano ferme sul tavolo.

const COLORI_SPIRITO := {
	"volcano_looming_high": Color(0.85, 0.32, 0.12),
	"stone_s_unyielding_defiance": Color(0.62, 0.6, 0.56),
	"lure_of_the_deep_wilderness": Color(0.55, 0.72, 0.2),
	"grinning_trickster_stirs_up_trouble": Color(0.82, 0.62, 0.3),
	"shroud_of_silent_mist": Color(0.7, 0.86, 0.88),
	"vengeance_as_a_burning_plague": Color(0.88, 0.3, 0.16),
	"many_minds_move_as_one": Color(0.35, 0.35, 0.45),
	"fractured_days_split_the_sky": Color(0.3, 0.5, 0.9),
	"shifting_memory_of_ages": Color(0.7, 0.52, 0.32),
	"starlight_seeks_its_form": Color(0.6, 0.5, 0.95),
	"devouring_teeth_lurk_underfoot": Color(0.85, 0.62, 0.25),
	"eyes_watch_from_the_trees": Color(0.33, 0.55, 0.28),
	"fathomless_mud_of_the_swamp": Color(0.45, 0.34, 0.22),
	"rising_heat_of_stone_and_sand": Color(0.9, 0.4, 0.15),
	"sun_bright_whirlwind": Color(0.92, 0.85, 0.35),
	"hearth_vigil": Color(0.78, 0.45, 0.8),
	"towering_roots_of_the_jungle": Color(0.45, 0.36, 0.7),
	"ember_eyed_behemoth": Color(0.85, 0.48, 0.2),
	"relentless_gaze_of_the_sun": Color(0.98, 0.78, 0.25),
	"wandering_voice_keens_delirium": Color(0.6, 0.4, 0.78),
	"breath_of_darkness_down_your_spine": Color(0.32, 0.3, 0.45),
	"dances_up_earthquakes": Color(0.7, 0.28, 0.38),
	"wounded_waters_bleeding": Color(0.3, 0.62, 0.62),
	"keeper_of_the_forbidden_wilds": Color(0.45, 0.62, 0.2),
	"sharp_fangs_behind_the_leaves": Color(0.78, 0.12, 0.14),
	"river_surges_in_sunlight": Color(0.25, 0.65, 0.95),
	"lightning_s_swift_strike": Color(0.95, 0.85, 0.25),
	"shadows_flicker_like_flame": Color(0.55, 0.3, 0.75),
	"vital_strength_of_the_earth": Color(0.55, 0.4, 0.25),
	"thunderspeaker": Color(0.9, 0.45, 0.2),
	"a_spread_of_rampant_green": Color(0.3, 0.75, 0.3),
	"bringer_of_dreams_and_nightmares": Color(0.85, 0.5, 0.8),
	"ocean_s_hungry_grasp": Color(0.15, 0.4, 0.75),
	# Feather & Flame
	"heart_of_the_wildfire": Color(0.92, 0.32, 0.08),
	"serpent_slumbering_beneath_the_island": Color(0.82, 0.36, 0.55),
	"downpour_drenches_the_world": Color(0.35, 0.72, 0.85),
	"finder_of_paths_unseen": Color(0.42, 0.5, 0.9),
}

static var _materiali: Dictionary = {}


static func _mat(nome: String, colore: Color, ruvido := 0.8, metallo := 0.0, emissione := Color.BLACK) -> StandardMaterial3D:
	var chiave := "%s_%s" % [nome, colore.to_html()]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvido
	m.metallic = metallo
	if emissione != Color.BLACK:
		m.emission_enabled = true
		m.emission = emissione
		m.emission_energy_multiplier = 0.6
	_materiali[chiave] = m
	return m


static func _parte(radice: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scala
	radice.add_child(mi)
	return mi


## Miniature Meshy (GLB) a tema con la grafica del gioco: altezza o ingombro in unità del tavolo.
const MODELLI := {
	"esploratore": ["res://assets/modelli/esploratore_rig.glb", 0.42, "altezza"],
	# cinque Dahan diversi (anziana, giovane, uomo robusto, ragazzo, uomo con le trecce): uno a caso
	"dahan": [["res://assets/modelli/dahan_rig_1.glb", "res://assets/modelli/dahan_rig_2.glb", "res://assets/modelli/dahan_rig_3.glb",
		"res://assets/modelli/dahan_rig_4.glb", "res://assets/modelli/dahan_rig_5.glb"], 0.44, "altezza"],
	"villaggio": ["res://assets/modelli/villaggio.glb", 0.64, "larghezza"],
	"citta": ["res://assets/modelli/citta.glb", 0.95, "larghezza"],
	"presenza": ["res://assets/modelli/presenza.glb", 0.27, "larghezza"],
	"flagello": ["res://assets/modelli/flagello.glb", 0.36, "larghezza"],
	"nave": ["res://assets/modelli/nave.glb", 0.9, "larghezza"],
	# segnalini di Branch & Claw
	"bestia": ["res://assets/modelli/bestia.glb", 0.34, "larghezza"],
	"selvaggio": ["res://assets/modelli/selvaggio.glb", 0.32, "larghezza"],
	"malattia": ["res://assets/modelli/malattia.glb", 0.28, "larghezza"],
	"terre_aride": ["res://assets/modelli/terre_aride.glb", 0.3, "larghezza"],
}
## proporzioni dei Dahan: il ragazzo e l'anziana un po' più bassi
const ALTEZZA_VARIANTE := {"dahan_rig_1.glb": 0.93, "dahan_rig_4.glb": 0.86}
const ANIMAZIONI := ["camminata", "attacco", "morte", "riposo"]
static var _scene: Dictionary = {}
static var _librerie: Dictionary = {}
static var usa_modelli := true


## Vista 2D: gettoni piatti con l'icona delle carte al posto delle miniature.
static var vista_2d := false
const ICONE_2D := {"esploratore": "esp", "villaggio": "vil", "citta": "cit", "dahan": "dah", "flagello": "fla", "presenza": "pre",
	"bestia": "bes", "malattia": "mal", "selvaggio": "sel", "terre_aride": "ari"}
const FONDO_2D := {"esploratore": Color(0.86, 0.8, 0.66), "villaggio": Color(0.86, 0.8, 0.66), "citta": Color(0.86, 0.8, 0.66),
	"dahan": Color(0.78, 0.62, 0.42), "flagello": Color(0.42, 0.3, 0.45),
	"bestia": Color(0.95, 0.62, 0.55), "malattia": Color(0.92, 0.86, 0.4), "selvaggio": Color(0.35, 0.55, 0.3), "terre_aride": Color(0.45, 0.35, 0.28)}
const RAGGIO_2D := {"esploratore": 0.1, "villaggio": 0.12, "citta": 0.14, "dahan": 0.11, "flagello": 0.11, "presenza": 0.11,
	"bestia": 0.1, "malattia": 0.1, "selvaggio": 0.1, "terre_aride": 0.1}
## le icone dei segnalini sono già colorate: niente tinta scura sopra
const ICONE_A_COLORI := ["bestia", "malattia", "selvaggio", "terre_aride"]


static func crea(tipo: String, spirito: String = "") -> Node3D:
	var n := _crea(tipo, spirito)
	n.set_meta("tipo", tipo)
	n.set_meta("spirito", spirito)
	return n


static func _crea(tipo: String, spirito: String = "") -> Node3D:
	if vista_2d and ICONE_2D.has(tipo):
		return _gettone(tipo, spirito)
	if usa_modelli and MODELLI.has(tipo):
		var m := _da_modello(tipo, spirito)
		if m:
			return m
	return _procedurale(tipo, spirito)


## Nazione dell'Avversario della partita ("" = nessuno): sceglie la miniatura degli Esploratori.
static var nazione := ""


static func _da_modello(tipo: String, spirito: String) -> Node3D:
	var info: Array = MODELLI[tipo]
	var percorso: String = info[0][randi() % info[0].size()] if info[0] is Array else info[0]
	# gli Esploratori vestono secondo la nazione dell'Avversario (stesso scheletro, stesse animazioni)
	if tipo == "esploratore":
		var p_naz := "res://assets/modelli/esploratore_%s.glb" % (nazione if nazione != "" else "base")
		if ResourceLoader.exists(p_naz):
			percorso = p_naz
	if not _scene.has(percorso):
		_scene[percorso] = load(percorso) if ResourceLoader.exists(percorso) else null
	var sc: PackedScene = _scene[percorso]
	if sc == null:
		return null
	var modello: Node3D = sc.instantiate()
	# misura e normalizza: base appoggiata al tavolo, centrata
	if tipo in ["esploratore", "dahan"]:
		# personaggi riggati da Meshy: alti 1,7 m con i piedi nell'origine
		modello.scale = Vector3.ONE * float(info[1]) / 1.7 * float(ALTEZZA_VARIANTE.get(percorso.get_file(), 1.0))
		if percorso.ends_with("dahan_rig.glb"):
			# il modello del Dahan ha una basetta tonda alta 6 cm legata ai piedi: la tolgo
			_senza_basetta(modello, 0.064 / 1.7)
			modello.position.y = -0.062 * modello.scale.y
	else:
		var bb := _ingombro(modello, Transform3D.IDENTITY)
		var misura: float = bb.size.y if info[2] == "altezza" else maxf(bb.size.x, bb.size.z)
		var k: float = float(info[1]) / maxf(0.0001, misura)
		modello.scale = Vector3.ONE * k
		modello.position = Vector3(-bb.get_center().x * k, -bb.position.y * k, -bb.get_center().z * k)
	var n := Node3D.new()
	n.name = tipo
	n.add_child(modello)
	if tipo == "presenza":
		_tinta(modello, COLORI_SPIRITO.get(spirito, Color(0.8, 0.9, 1.0)))
	var ap: AnimationPlayer = null
	var lista := modello.find_children("*", "AnimationPlayer", true, false)
	if not lista.is_empty() and tipo in ["esploratore", "dahan"]:
		ap = lista[0]
		ap.add_animation_library("si", _libreria(tipo))
		n.set_meta("animazioni", ap)
	n.rotation.y = randf() * TAU
	return n


static var _maglie_tagliate := {}


## Toglie i triangoli che stanno tutti sotto la quota, data come frazione dell'altezza della maglia.
static func _senza_basetta(modello: Node, frazione: float) -> void:
	for mi in modello.find_children("*", "MeshInstance3D", true, false):
		var orig: Mesh = mi.mesh
		if orig == null:
			continue
		if not _maglie_tagliate.has(orig):
			var nuova := ArrayMesh.new()
			for si in orig.get_surface_count():
				var arr: Array = orig.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bb := orig.get_aabb()
				var quota := bb.position.y + frazione * bb.size.y
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				if idx.is_empty():
					idx = PackedInt32Array(range(v.size()))
				var tenuti := PackedInt32Array()
				for t in range(0, idx.size(), 3):
					var a := v[idx[t]].y
					var b := v[idx[t + 1]].y
					var c := v[idx[t + 2]].y
					if maxf(a, maxf(b, c)) >= quota:
						tenuti.append(idx[t])
						tenuti.append(idx[t + 1])
						tenuti.append(idx[t + 2])
				arr[Mesh.ARRAY_INDEX] = tenuti
				var fl := 0
				var w = arr[Mesh.ARRAY_WEIGHTS]
				if w != null and w.size() == v.size() * 8:
					fl = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
				nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
				nuova.surface_set_material(si, orig.surface_get_material(si))
			_maglie_tagliate[orig] = nuova
		mi.mesh = _maglie_tagliate[orig]


static func _libreria(tipo: String) -> AnimationLibrary:
	if not _librerie.has(tipo):
		var lib := AnimationLibrary.new()
		for nome in ANIMAZIONI:
			var percorso := "res://assets/modelli/anim/%s_%s.res" % [tipo, nome]
			if ResourceLoader.exists(percorso):
				var a: Animation = load(percorso)
				if nome in ["camminata", "riposo"]:
					a.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation(nome, a)
		_librerie[tipo] = lib
	return _librerie[tipo]


## Avvia un'animazione della miniatura (se ne ha); restituisce la durata.
static func _gettone(tipo: String, spirito: String) -> Node3D:
	var n := Node3D.new()
	n.name = tipo
	var r: float = RAGGIO_2D.get(tipo, 0.1)
	var disco := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = r
	cil.bottom_radius = r
	cil.height = 0.025
	cil.radial_segments = 24
	disco.mesh = cil
	var m := StandardMaterial3D.new()
	m.albedo_color = COLORI_SPIRITO.get(spirito, Color(0.8, 0.9, 1.0)) if tipo == "presenza" else FONDO_2D.get(tipo, Color.WHITE)
	m.roughness = 0.8
	disco.material_override = m
	disco.position.y = 0.0125
	n.add_child(disco)
	var ic := Sprite3D.new()
	ic.texture = load("res://assets/ui/icone/%s.png" % ICONE_2D[tipo])
	ic.rotation = Vector3(-PI / 2, 0, 0)
	ic.pixel_size = r * 1.45 / maxf(ic.texture.get_width(), ic.texture.get_height())
	ic.position.y = 0.027
	ic.modulate = Color.WHITE if tipo in ICONE_A_COLORI else (Color(0.95, 0.93, 0.88) if tipo in ["flagello", "presenza"] else Color(0.12, 0.08, 0.05))
	ic.shaded = false
	ic.double_sided = false
	n.add_child(ic)
	return n


static func anima(n: Node3D, nome: String, velocita := 1.0) -> float:
	if n == null or not n.has_meta("animazioni"):
		return 0.0
	var ap: AnimationPlayer = n.get_meta("animazioni")
	if not ap.has_animation("si/" + nome):
		return 0.0
	ap.speed_scale = 1.0
	ap.play("si/" + nome, 0.15, velocita)
	if nome == "attacco" and ap.has_animation("si/riposo"):
		ap.queue("si/riposo")
	return ap.get_animation("si/" + nome).length / maxf(0.01, velocita)


## A riposo: respira e sposta il peso in piedi (animazione «Idle» di Meshy, in ciclo),
## ognuno sfasato e con un ritmo appena diverso, così non si muovono all'unisono.
static func ferma(n: Node3D) -> void:
	if n and n.has_meta("animazioni") and n.is_inside_tree():
		var ap: AnimationPlayer = n.get_meta("animazioni")
		ap.speed_scale = 1.0
		if ap.has_animation("si/riposo"):
			ap.play("si/riposo", 0.25, randf_range(0.85, 1.1))
			ap.seek(randf() * ap.get_animation("si/riposo").length, false)
		elif ap.has_animation("si/camminata"):
			ap.play("si/camminata")
			ap.seek(0.25, true)
			ap.pause()


static func _ingombro(nodo: Node, xf: Transform3D) -> AABB:
	var risultato := AABB()
	var primo := true
	var t := xf
	if nodo is Node3D:
		t = xf * (nodo as Node3D).transform
	if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh:
		var a: AABB = t * (nodo as MeshInstance3D).mesh.get_aabb()
		risultato = a
		primo = false
	for c in nodo.get_children():
		var b := _ingombro(c, t)
		if b.size == Vector3.ZERO:
			continue
		risultato = b if primo else risultato.merge(b)
		primo = false
	return risultato


static func _tinta(nodo: Node, colore: Color) -> void:
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for i in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var copia: StandardMaterial3D = mat.duplicate()
				copia.albedo_color = colore.lightened(0.1)
				copia.emission_enabled = true
				copia.emission = colore * 0.35
				m.set_surface_override_material(i, copia)


static func _procedurale(tipo: String, spirito: String = "") -> Node3D:
	var n := Node3D.new()
	n.name = tipo
	match tipo:
		"esploratore": _esploratore(n)
		"villaggio": _villaggio(n)
		"citta": _citta(n)
		"dahan": _dahan(n)
		"flagello": _flagello(n)
		"presenza": _presenza(n, COLORI_SPIRITO.get(spirito, Color(0.8, 0.9, 1.0)))
		"bestia": _bestia(n)
		"selvaggio": _selvaggio(n)
		"malattia": _malattia(n)
		"terre_aride": _terre_aride(n)
		"vitalita": _vitalita(n)
		"scossa": _scossa(n)
		"abisso": _abisso(n)
		"ricrescita": _ricrescita(n)
		"incarna": _incarna(n, COLORI_SPIRITO.get(spirito, Color(0.8, 0.9, 1.0)))
		"protezione": _protezione(n)
		"fiamma": _fiamma(n)
		"reliquia": _reliquia(n)
		"ladro": _ladro(n)
		"elemento": _elemento(n, spirito)
		_:
			_parte(n, BoxMesh.new(), _mat("ignoto", Color.MAGENTA), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE * 0.2)
	n.rotation.y = randf() * TAU
	return n


# Esploratore: coloniale con giubba rossa, cappello a tesa e bastone.
static func _esploratore(n: Node3D) -> void:
	var giubba := _mat("giubba", Color(0.62, 0.16, 0.14))
	var pelle := _mat("pelle_c", Color(0.93, 0.78, 0.65))
	var scuro := _mat("cuoio", Color(0.22, 0.15, 0.1))
	var corpo := CapsuleMesh.new(); corpo.radius = 0.055; corpo.height = 0.2
	_parte(n, corpo, giubba, Vector3(0, 0.13, 0))
	var gamba := CylinderMesh.new(); gamba.top_radius = 0.022; gamba.bottom_radius = 0.022; gamba.height = 0.08
	_parte(n, gamba, scuro, Vector3(0.025, 0.04, 0))
	_parte(n, gamba, scuro, Vector3(-0.025, 0.04, 0))
	var testa := SphereMesh.new(); testa.radius = 0.04; testa.height = 0.08
	_parte(n, testa, pelle, Vector3(0, 0.27, 0))
	var tesa := CylinderMesh.new(); tesa.top_radius = 0.075; tesa.bottom_radius = 0.075; tesa.height = 0.01
	_parte(n, tesa, scuro, Vector3(0, 0.3, 0))
	var coppa := CylinderMesh.new(); coppa.top_radius = 0.035; coppa.bottom_radius = 0.042; coppa.height = 0.05
	_parte(n, coppa, scuro, Vector3(0, 0.33, 0))
	var bastone := CylinderMesh.new(); bastone.top_radius = 0.008; bastone.bottom_radius = 0.008; bastone.height = 0.34
	_parte(n, bastone, scuro, Vector3(0.08, 0.17, 0), Vector3(0, 0, 0.12))


# Villaggio: casa coloniale con tetto a spioventi e comignolo.
static func _villaggio(n: Node3D) -> void:
	var muro := _mat("muro", Color(0.86, 0.8, 0.68))
	var tetto := _mat("tetto", Color(0.55, 0.18, 0.12))
	var legno := _mat("legno", Color(0.35, 0.22, 0.12))
	var base := BoxMesh.new(); base.size = Vector3(0.26, 0.16, 0.2)
	_parte(n, base, muro, Vector3(0, 0.08, 0))
	var falda := PrismMesh.new(); falda.size = Vector3(0.3, 0.13, 0.24)
	_parte(n, falda, tetto, Vector3(0, 0.225, 0))
	var porta := BoxMesh.new(); porta.size = Vector3(0.06, 0.09, 0.01)
	_parte(n, porta, legno, Vector3(0, 0.045, 0.101))
	var camino := BoxMesh.new(); camino.size = Vector3(0.04, 0.09, 0.04)
	_parte(n, camino, legno, Vector3(0.08, 0.27, 0))


# Città: mura con due torri merlate e bandiera.
static func _citta(n: Node3D) -> void:
	var pietra := _mat("pietra", Color(0.7, 0.68, 0.64))
	var tetto := _mat("tetto_c", Color(0.25, 0.3, 0.45))
	var bandiera := _mat("bandiera", Color(0.75, 0.15, 0.15))
	var mura := BoxMesh.new(); mura.size = Vector3(0.36, 0.14, 0.18)
	_parte(n, mura, pietra, Vector3(0, 0.07, 0))
	for x in [-0.15, 0.15]:
		var torre := CylinderMesh.new(); torre.top_radius = 0.065; torre.bottom_radius = 0.07; torre.height = 0.32
		_parte(n, torre, pietra, Vector3(x, 0.16, 0))
		var cono := CylinderMesh.new(); cono.top_radius = 0.0; cono.bottom_radius = 0.085; cono.height = 0.13
		_parte(n, cono, tetto, Vector3(x, 0.385, 0))
	var asta := CylinderMesh.new(); asta.top_radius = 0.006; asta.bottom_radius = 0.006; asta.height = 0.14
	_parte(n, asta, pietra, Vector3(0.15, 0.5, 0))
	var drappo := BoxMesh.new(); drappo.size = Vector3(0.08, 0.05, 0.006)
	_parte(n, drappo, bandiera, Vector3(0.19, 0.545, 0))


# Dahan: guerriero isolano con lancia e piume.
static func _dahan(n: Node3D) -> void:
	var pelle := _mat("pelle_d", Color(0.55, 0.33, 0.2))
	var stoffa := _mat("perizoma", Color(0.85, 0.6, 0.2))
	var piuma := _mat("piuma", Color(0.2, 0.55, 0.45))
	var legno := _mat("lancia", Color(0.4, 0.27, 0.14))
	var punta := _mat("punta", Color(0.8, 0.8, 0.75), 0.4, 0.3)
	var corpo := CapsuleMesh.new(); corpo.radius = 0.06; corpo.height = 0.24
	_parte(n, corpo, pelle, Vector3(0, 0.15, 0))
	var vita := CylinderMesh.new(); vita.top_radius = 0.065; vita.bottom_radius = 0.075; vita.height = 0.06
	_parte(n, vita, stoffa, Vector3(0, 0.08, 0))
	var testa := SphereMesh.new(); testa.radius = 0.045; testa.height = 0.09
	_parte(n, testa, pelle, Vector3(0, 0.31, 0))
	for i in 3:
		var p := PrismMesh.new(); p.size = Vector3(0.025, 0.09, 0.01)
		_parte(n, p, piuma, Vector3(-0.025 + i * 0.025, 0.38, -0.02), Vector3(0, 0, (i - 1) * 0.35))
	var asta := CylinderMesh.new(); asta.top_radius = 0.008; asta.bottom_radius = 0.008; asta.height = 0.46
	_parte(n, asta, legno, Vector3(0.09, 0.23, 0))
	var lama := CylinderMesh.new(); lama.top_radius = 0.0; lama.bottom_radius = 0.022; lama.height = 0.07
	_parte(n, lama, punta, Vector3(0.09, 0.49, 0))


# Flagello: cristalli scuri e contorti che spaccano il terreno.
static func _flagello(n: Node3D) -> void:
	var cristallo := _mat("flagello", Color(0.22, 0.08, 0.2), 0.35, 0.1, Color(0.35, 0.05, 0.3))
	var crepa := _mat("crepa", Color(0.08, 0.05, 0.06))
	var disco := CylinderMesh.new(); disco.top_radius = 0.17; disco.bottom_radius = 0.19; disco.height = 0.02
	_parte(n, disco, crepa, Vector3(0, 0.01, 0))
	var angoli := [0.0, 2.1, 4.2, 1.0, 3.3]
	for i in angoli.size():
		var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.045; c.height = 0.18 + 0.06 * (i % 3)
		c.radial_segments = 5
		var a: float = angoli[i]
		var r := 0.0 if i == 0 else 0.09
		_parte(n, c, cristallo, Vector3(cos(a) * r, c.height * 0.45, sin(a) * r), Vector3(sin(a) * 0.35, a, cos(a) * 0.35))


# Bestia: pantera nera della giungla che si acquatta, con strisce rosse e occhi accesi.
static func _bestia(n: Node3D) -> void:
	var pelo := _mat("pantera", Color(0.08, 0.075, 0.09), 0.55)
	var striscia := _mat("striscia", Color(0.62, 0.08, 0.07), 0.6)
	var occhio := _mat("occhio_b", Color(1.0, 0.85, 0.3), 0.3, 0.0, Color(1.0, 0.7, 0.1))
	var corpo := CapsuleMesh.new(); corpo.radius = 0.06; corpo.height = 0.3
	_parte(n, corpo, pelo, Vector3(0, 0.12, 0), Vector3(0, 0, PI / 2))
	var spalle := SphereMesh.new(); spalle.radius = 0.07; spalle.height = 0.13
	_parte(n, spalle, pelo, Vector3(0.09, 0.14, 0))
	for x in [-0.06, 0.04]:
		var fascia := TorusMesh.new(); fascia.inner_radius = 0.058; fascia.outer_radius = 0.066
		_parte(n, fascia, striscia, Vector3(x, 0.12, 0), Vector3(0, 0, PI / 2))
	var testa := SphereMesh.new(); testa.radius = 0.05; testa.height = 0.09
	_parte(n, testa, pelo, Vector3(0.18, 0.16, 0), Vector3.ZERO, Vector3(1.25, 1, 1))
	var muso := SphereMesh.new(); muso.radius = 0.028; muso.height = 0.05
	_parte(n, muso, pelo, Vector3(0.23, 0.145, 0))
	for z in [-0.022, 0.022]:
		var o := SphereMesh.new(); o.radius = 0.009; o.height = 0.018
		_parte(n, o, occhio, Vector3(0.222, 0.172, z))
		var orecchio := CylinderMesh.new(); orecchio.top_radius = 0.0; orecchio.bottom_radius = 0.016; orecchio.height = 0.035
		_parte(n, orecchio, pelo, Vector3(0.17, 0.21, z * 1.4), Vector3(z * 8.0, 0, -0.3))
	var zampa := CylinderMesh.new(); zampa.top_radius = 0.02; zampa.bottom_radius = 0.016; zampa.height = 0.1
	for p in [Vector3(0.11, 0.05, 0.035), Vector3(0.11, 0.05, -0.035), Vector3(-0.1, 0.05, 0.035), Vector3(-0.1, 0.05, -0.035)]:
		_parte(n, zampa, pelo, p)
	# coda che si alza a uncino
	var coda := CylinderMesh.new(); coda.top_radius = 0.009; coda.bottom_radius = 0.016; coda.height = 0.13
	_parte(n, coda, pelo, Vector3(-0.2, 0.15, 0), Vector3(0, 0, 0.9))
	_parte(n, coda, pelo, Vector3(-0.26, 0.23, 0), Vector3(0, 0, -0.2), Vector3(0.8, 0.7, 0.8))


# Terre Selvagge: un intrico di rovi, felci e radici attorcigliate.
static func _selvaggio(n: Node3D) -> void:
	var foglia := _mat("felce", Color(0.16, 0.42, 0.14), 0.75)
	var chiara := _mat("felce_c", Color(0.3, 0.58, 0.2), 0.7, 0.0, Color(0.05, 0.18, 0.02))
	var legno := _mat("radice", Color(0.28, 0.18, 0.1), 0.85)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 7:
		var a := float(i) / 7.0 * TAU
		var f := CylinderMesh.new(); f.top_radius = 0.0; f.bottom_radius = 0.05; f.height = 0.22 + rng.randf() * 0.08
		f.radial_segments = 4
		_parte(n, f, foglia if i % 2 == 0 else chiara, Vector3(cos(a) * 0.07, f.height * 0.45, sin(a) * 0.07), Vector3(sin(a) * 0.5, a, cos(a) * 0.5), Vector3(1, 1, 0.3))
	for i in 4:
		var a := float(i) / 4.0 * TAU + 0.4
		var r := TorusMesh.new(); r.inner_radius = 0.05; r.outer_radius = 0.065
		_parte(n, r, legno, Vector3(cos(a) * 0.06, 0.04, sin(a) * 0.06), Vector3(PI / 2, a, 0.4), Vector3(1, 1, 0.6))
	var cuore := SphereMesh.new(); cuore.radius = 0.07; cuore.height = 0.1
	_parte(n, cuore, foglia, Vector3(0, 0.06, 0))


# Disegno di Protezione (Custodire le Coste): cerchio di pietre con una spirale azzurra tenue.
static func _protezione(n: Node3D) -> void:
	var pietra := _mat("pietra_pr", Color(0.52, 0.5, 0.46), 0.9)
	var runa := _mat("runa_pr", Color(0.34, 0.55, 0.6), 0.7, 0.0, Color(0.02, 0.06, 0.07))
	var base := CylinderMesh.new(); base.top_radius = 0.15; base.bottom_radius = 0.16; base.height = 0.025
	_parte(n, base, pietra, Vector3(0, 0.012, 0))
	for i in 3:
		var r := TorusMesh.new(); r.inner_radius = 0.035 + i * 0.035; r.outer_radius = r.inner_radius + 0.012
		_parte(n, r, runa, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	for i in 5:
		var a := float(i) / 5.0 * TAU
		var m := CylinderMesh.new(); m.top_radius = 0.012; m.bottom_radius = 0.022; m.height = 0.11
		m.radial_segments = 5
		_parte(n, m, pietra, Vector3(cos(a) * 0.15, 0.055, sin(a) * 0.15), Vector3(0.08, a, 0.05))


# Ladro (Furto Spregevole): figura incappucciata con mantello scuro e un sacco del bottino in spalla.
static func _ladro(n: Node3D) -> void:
	var manto := _mat("manto_la", Color(0.16, 0.15, 0.18), 0.95)
	var sacco := _mat("sacco_la", Color(0.55, 0.43, 0.26), 0.95)
	var pelle := _mat("pelle_la", Color(0.78, 0.62, 0.5))
	var corpo := CylinderMesh.new(); corpo.top_radius = 0.035; corpo.bottom_radius = 0.075; corpo.height = 0.24
	_parte(n, corpo, manto, Vector3(0, 0.12, 0))
	var viso := SphereMesh.new(); viso.radius = 0.034; viso.height = 0.068
	_parte(n, viso, pelle, Vector3(0, 0.27, 0.012))
	var cappuccio := CylinderMesh.new(); cappuccio.top_radius = 0.0; cappuccio.bottom_radius = 0.05; cappuccio.height = 0.12
	_parte(n, cappuccio, manto, Vector3(0, 0.3, -0.01), Vector3(-0.15, 0, 0))
	var bottino := SphereMesh.new(); bottino.radius = 0.05; bottino.height = 0.09
	_parte(n, bottino, sacco, Vector3(-0.05, 0.22, -0.06))


# Segnalino Elemento (Invocazione Elementale): disco di pietra con l'icona dell'elemento, steso sul terreno.
static func _elemento(n: Node3D, elemento: String) -> void:
	var pietra := _mat("pietra_el", Color(0.42, 0.38, 0.32), 0.9)
	var disco := CylinderMesh.new(); disco.top_radius = 0.19; disco.bottom_radius = 0.2; disco.height = 0.035
	disco.radial_segments = 24
	_parte(n, disco, pietra, Vector3(0, 0.015, 0))
	var percorso := "res://assets/ui/elementi/%s.png" % elemento
	if ResourceLoader.exists(percorso):
		var ic := Sprite3D.new()
		ic.texture = load(percorso)
		ic.rotation = Vector3(-PI / 2, 0, 0)
		ic.pixel_size = 0.32 / maxf(ic.texture.get_width(), ic.texture.get_height())
		ic.position.y = 0.037
		ic.shaded = false
		n.add_child(ic)


# Segnalino di Poteri Dimenticati: tavoletta d'osso coperta, con un segno inciso, ancora da scoprire.
static func _reliquia(n: Node3D) -> void:
	var osso := _mat("osso_re", Color(0.72, 0.66, 0.54), 0.85)
	var segno := _mat("segno_re", Color(0.36, 0.24, 0.16), 0.9)
	var t := CylinderMesh.new(); t.top_radius = 0.1; t.bottom_radius = 0.11; t.height = 0.035
	t.radial_segments = 7
	_parte(n, t, osso, Vector3(0, 0.018, 0))
	var r := TorusMesh.new(); r.inner_radius = 0.035; r.outer_radius = 0.05
	_parte(n, r, segno, Vector3(0, 0.037, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	var c := SphereMesh.new(); c.radius = 0.016; c.height = 0.016
	_parte(n, c, segno, Vector3(0, 0.038, 0))


# Segnale di Fiamma (Fiamma Distruttrice): braciere di pietra con una fiamma che non si spegne.
static func _fiamma(n: Node3D) -> void:
	var pietra := _mat("pietra_fi", Color(0.3, 0.27, 0.25), 0.95)
	var brace := _mat("brace_fi", Color(0.32, 0.1, 0.04), 0.8, 0.0, Color(0.12, 0.03, 0.0))
	var coppa := CylinderMesh.new(); coppa.top_radius = 0.12; coppa.bottom_radius = 0.07; coppa.height = 0.08
	_parte(n, coppa, pietra, Vector3(0, 0.04, 0))
	var b := CylinderMesh.new(); b.top_radius = 0.1; b.bottom_radius = 0.1; b.height = 0.01
	_parte(n, b, brace, Vector3(0, 0.082, 0))
	# fiamma viva: due quad incrociati col fuoco animato, fermi sul tavolo
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/vista/fiamma_fissa.gdshader")
	sm.set_shader_parameter("rumore", Terreno._tex if Terreno._tex else _rumore_fiamma())
	sm.set_shader_parameter("seme", randf() * 10.0)
	for i in 2:
		var q := QuadMesh.new(); q.size = Vector2(0.2, 0.28)
		var mi := _parte(n, q, sm, Vector3(0, 0.085 + 0.14, 0), Vector3(0, i * PI / 2, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _rumore_f: NoiseTexture2D


static func _rumore_fiamma() -> NoiseTexture2D:
	if _rumore_f == null:
		_rumore_f = NoiseTexture2D.new()
		_rumore_f.noise = FastNoiseLite.new()
		_rumore_f.seamless = true
	return _rumore_f


# Malattia: funghi marci viola e giallo-verdi che rilasciano spore.
static func _malattia(n: Node3D) -> void:
	var gambo := _mat("gambo", Color(0.78, 0.74, 0.55), 0.8)
	var cappello := _mat("cappello_m", Color(0.42, 0.16, 0.45), 0.5, 0.0, Color(0.16, 0.02, 0.18))
	var macchia := _mat("macchia_m", Color(0.72, 0.8, 0.22), 0.5, 0.0, Color(0.3, 0.38, 0.02))
	var pos := [Vector3(0, 0, 0), Vector3(0.07, 0, 0.04), Vector3(-0.06, 0, 0.05), Vector3(0.01, 0, -0.07)]
	var alti := [0.17, 0.11, 0.09, 0.12]
	for i in pos.size():
		var h: float = alti[i]
		var g := CylinderMesh.new(); g.top_radius = 0.012; g.bottom_radius = 0.02; g.height = h
		_parte(n, g, gambo, pos[i] + Vector3(0, h * 0.5, 0))
		var c := SphereMesh.new(); c.radius = 0.045 + h * 0.15; c.height = c.radius
		c.is_hemisphere = true
		_parte(n, c, cappello if i % 2 == 0 else macchia, pos[i] + Vector3(0, h, 0))
	var base := SphereMesh.new(); base.radius = 0.1; base.height = 0.05
	_parte(n, base, _mat("muffa", Color(0.3, 0.28, 0.12), 0.9), Vector3(0, 0.01, 0))


# Terre Aride: terreno bruciato e spaccato con rocce scure aguzze.
static func _terre_aride(n: Node3D) -> void:
	var roccia := _mat("roccia_a", Color(0.18, 0.15, 0.14), 0.95)
	var brace := _mat("brace_a", Color(0.5, 0.18, 0.06), 0.6, 0.0, Color(0.5, 0.12, 0.02))
	var disco := CylinderMesh.new(); disco.top_radius = 0.15; disco.bottom_radius = 0.17; disco.height = 0.02
	_parte(n, disco, _mat("terra_bruciata", Color(0.28, 0.2, 0.15), 1.0), Vector3(0, 0.01, 0))
	for i in 5:
		var a := float(i) * 1.3
		var r := 0.0 if i == 0 else 0.09
		var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.04; c.height = 0.1 + 0.04 * (i % 3)
		c.radial_segments = 4
		_parte(n, c, roccia, Vector3(cos(a) * r, c.height * 0.45, sin(a) * r), Vector3(sin(a) * 0.3, a, cos(a) * 0.3))
	for i in 3:
		var a := float(i) * 2.1 + 0.5
		var crepa := BoxMesh.new(); crepa.size = Vector3(0.12, 0.004, 0.01)
		_parte(n, crepa, brace, Vector3(cos(a) * 0.06, 0.022, sin(a) * 0.06), Vector3(0, a, 0))


# Incarna (Nature Incarnate): una figura alta del colore dello Spirito, su una base a disco, con un'aura chiara.
static func _incarna(n: Node3D, colore: Color) -> void:
	var corpo := _mat("incarna_" + colore.to_html(), colore, 0.5, 0.0, colore * 0.25)
	var chiaro := _mat("incarna_aura_" + colore.to_html(), colore.lightened(0.45), 0.4, 0.0, colore.lightened(0.3) * 0.35)
	var base := CylinderMesh.new(); base.top_radius = 0.12; base.bottom_radius = 0.14; base.height = 0.03
	_parte(n, base, chiaro, Vector3(0, 0.015, 0))
	var tronco := CylinderMesh.new(); tronco.top_radius = 0.045; tronco.bottom_radius = 0.085; tronco.height = 0.26
	_parte(n, tronco, corpo, Vector3(0, 0.16, 0))
	var testa := SphereMesh.new(); testa.radius = 0.07; testa.height = 0.14
	_parte(n, testa, corpo, Vector3(0, 0.33, 0))
	var anello := TorusMesh.new(); anello.inner_radius = 0.075; anello.outer_radius = 0.095
	_parte(n, anello, chiaro, Vector3(0, 0.33, 0), Vector3(PI / 2.4, 0, 0))


# Scossa (Nature Incarnate): un disco di roccia spaccata con crepe incandescenti.
static func _scossa(n: Node3D) -> void:
	var roccia := _mat("scossa_r", Color(0.4, 0.3, 0.26), 0.95)
	var brace := _mat("scossa_b", Color(0.85, 0.35, 0.12), 0.6, 0.0, Color(0.6, 0.2, 0.05))
	for i in 3:
		var a := float(i) * TAU / 3.0
		var pezzo := CylinderMesh.new(); pezzo.top_radius = 0.07; pezzo.bottom_radius = 0.08; pezzo.height = 0.05; pezzo.radial_segments = 5
		_parte(n, pezzo, roccia, Vector3(cos(a) * 0.055, 0.025 + 0.01 * i, sin(a) * 0.055), Vector3(0.15 * i, a, 0.1))
	var crepa := CylinderMesh.new(); crepa.top_radius = 0.03; crepa.bottom_radius = 0.03; crepa.height = 0.03
	_parte(n, crepa, brace, Vector3(0, 0.035, 0))


# Vitalità (Nature Incarnate): un germoglio verde brillante su un disco di muschio.
static func _vitalita(n: Node3D) -> void:
	var muschio := _mat("muschio_v", Color(0.22, 0.42, 0.18), 0.95)
	var foglia := _mat("foglia_v", Color(0.42, 0.78, 0.3), 0.7, 0.0, Color(0.06, 0.16, 0.03))
	var gambo := _mat("gambo_v", Color(0.3, 0.55, 0.2), 0.8)
	var disco := CylinderMesh.new(); disco.top_radius = 0.13; disco.bottom_radius = 0.15; disco.height = 0.025
	_parte(n, disco, muschio, Vector3(0, 0.012, 0))
	var g := CylinderMesh.new(); g.top_radius = 0.008; g.bottom_radius = 0.014; g.height = 0.16
	_parte(n, g, gambo, Vector3(0, 0.1, 0))
	for i in 3:
		var a := float(i) * TAU / 3.0
		var f := SphereMesh.new(); f.radius = 0.05; f.height = 0.1
		_parte(n, f, foglia, Vector3(cos(a) * 0.045, 0.14 + 0.025 * i, sin(a) * 0.045), Vector3(0.0, -a, 0.9), Vector3(1.0, 0.25, 0.55))
	var cima := SphereMesh.new(); cima.radius = 0.025; cima.height = 0.05
	_parte(n, cima, foglia, Vector3(0, 0.2, 0))


# Abisso (aspetto Abissi): un gorgo d'acqua scura che scava la terra.
static func _abisso(n: Node3D) -> void:
	var fondo := _mat("abisso_f", Color(0.04, 0.12, 0.22), 0.25, 0.1)
	var onda := _mat("abisso_o", Color(0.22, 0.48, 0.66), 0.2, 0.05, Color(0.03, 0.1, 0.16))
	var disco := CylinderMesh.new(); disco.top_radius = 0.14; disco.bottom_radius = 0.15; disco.height = 0.02
	_parte(n, disco, fondo, Vector3(0, 0.01, 0))
	for i in 3:
		var t := TorusMesh.new(); t.inner_radius = 0.035 + 0.035 * i; t.outer_radius = 0.05 + 0.035 * i
		_parte(n, t, onda, Vector3(0, 0.024 + 0.006 * (2 - i), 0), Vector3.ZERO, Vector3(1.0, 0.35, 1.0))


# Ricrescita (aspetto Ricrescita): un ceppo da cui spuntano germogli.
static func _ricrescita(n: Node3D) -> void:
	var legno := _mat("ceppo_r", Color(0.4, 0.26, 0.14), 0.9)
	var foglia := _mat("foglia_r", Color(0.35, 0.68, 0.22), 0.7, 0.0, Color(0.04, 0.12, 0.02))
	var c := CylinderMesh.new(); c.top_radius = 0.07; c.bottom_radius = 0.09; c.height = 0.07
	_parte(n, c, legno, Vector3(0, 0.035, 0))
	for i in 4:
		var a := float(i) * TAU / 4.0 + 0.3
		var f := SphereMesh.new(); f.radius = 0.035; f.height = 0.07
		_parte(n, f, foglia, Vector3(cos(a) * 0.04, 0.1, sin(a) * 0.04), Vector3(0.0, -a, 0.7), Vector3(1.0, 0.3, 0.6))


# Discordia: un pugno rosso sollevato su un'asta, sopra l'Invasore che ne ha.
static func segno_discordia() -> Node3D:
	var n := Node3D.new()
	n.name = "discordia"
	var asta := CylinderMesh.new(); asta.top_radius = 0.006; asta.bottom_radius = 0.006; asta.height = 0.16
	_parte(n, asta, _mat("asta", Color(0.3, 0.2, 0.12)), Vector3(0, 0.08, 0))
	var drappo := BoxMesh.new(); drappo.size = Vector3(0.09, 0.06, 0.006)
	_parte(n, drappo, _mat("drappo", Color(0.75, 0.1, 0.08), 0.6, 0.0, Color(0.25, 0.02, 0.0)), Vector3(0.047, 0.13, 0))
	return n


# Presenza: anello di luce con gemma nel colore dello Spirito.
static func _presenza(n: Node3D, colore: Color) -> void:
	var m := _mat("presenza", colore.darkened(0.15), 0.3, 0.2, colore * 0.6)
	var anello := TorusMesh.new(); anello.inner_radius = 0.07; anello.outer_radius = 0.12
	_parte(n, anello, m, Vector3(0, 0.03, 0))
	var gemma := SphereMesh.new(); gemma.radius = 0.055; gemma.height = 0.11
	_parte(n, gemma, _mat("gemma", colore.lightened(0.2), 0.15, 0.0, colore), Vector3(0, 0.07, 0))
