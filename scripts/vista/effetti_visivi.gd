class_name EffettiVisivi
extends Node3D
## Effetti visivi dei Poteri sulla mappa: uno per ogni elemento (fuoco, acqua, aria, terra,
## pianta, animale, sole, luna) e quelli speciali delle carte scenografiche
## (Tsunami, fulmini, tempesta, marea, vortice, incubi, Paura).
## Ogni effetto restituisce la sua durata; la vista aspetta (o no, nel replay continuo).

var isola: Isola3D
var velocita := 1.0


func _t(s: float) -> float:
	return s / maxf(0.05, velocita)


## Esegue l'effetto e restituisce la durata in secondi.
func esegui(nome: String, terra: String, elementi: Array) -> float:
	if not isola.terre.has(terra):
		return 0.0
	match nome:
		"tsunami": return tsunami(terra)
		"fulmine": return fulmine(terra)
		"tempesta": return tempesta(terra)
		"marea", "onda": return onda(terra, nome == "marea")
		"inghiotti", "annega": return vortice(terra)
		"incubo": return luna(terra, true)
		"lava": return lava(terra)
		"paura": return paura(terra)
		"soffoca_col_verde": return pianta(terra)
		"incursione_dahan": return elemento("animale", terra)
		"potere":
			return per_elementi(terra, elementi)
	return per_elementi(terra, elementi)


## L'effetto di un Potere qualunque dipende dai suoi elementi (i primi due insieme).
func per_elementi(terra: String, elementi: Array) -> float:
	var usati: Array = []
	for e in elementi:
		if not e in usati:
			usati.append(e)
	if usati.is_empty():
		usati = ["sole"]
	var d := 0.0
	# combinazioni scenografiche: fuoco e terra = lava, aria con fuoco o acqua = fulmini, acqua e aria = tempesta
	if "fuoco" in usati and "terra" in usati:
		d = maxf(d, lava(terra))
		usati.erase("fuoco")
		usati.erase("terra")
	if "aria" in usati and ("fuoco" in usati or "acqua" in usati):
		d = maxf(d, tempesta(terra) if "acqua" in usati else fulmine(terra))
		get_tree().create_timer(_t(0.5)).timeout.connect(func(): fulmine(terra))
		usati.erase("aria")
	for e in usati.slice(0, 2):
		d = maxf(d, elemento(e, terra))
	return d


func elemento(e: String, terra: String) -> float:
	match e:
		"fuoco": return fuoco(terra)
		"acqua": return acqua(terra)
		"aria": return aria(terra)
		"terra": return terra_trema(terra)
		"pianta": return pianta(terra)
		"animale": return animale(terra)
		"sole": return sole(terra)
		"luna": return luna(terra, false)
	return sole(terra)


# ---------------------------------------------------------------- utilità

func _centro(k: String) -> Vector3:
	return isola.centro(k)


func _punto(k: String, i: int) -> Vector3:
	return isola.posizione_slot(k, i)


func _raggio(k: String) -> float:
	var c: Vector2 = isola.terre[k]["cuore"]
	var r := 0.0
	for p in isola.terre[k]["poligono"]:
		r += c.distance_to(p)
	return r / maxf(1, isola.terre[k]["poligono"].size()) * 0.75


func _mat(colore: Color, additivo := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = colore
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = pos
	return mi


func _particelle(pos: Vector3, estensione: Vector3, quante: int, vita: float, colori: Array, vel: Vector2,
		direzione := Vector3.UP, apertura := 25.0, gravita := Vector3.ZERO, dim := 0.04, durata := 1.2, additivo := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = quante
	p.lifetime = vita
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = estensione
	p.direction = direzione
	p.spread = apertura
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = gravita
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	# particella morbida: quadratino sempre rivolto alla camera con un alone sfumato
	# (solo per fumo, polvere, spruzzi e scintille: le pedine non girano mai verso la camera)
	var quad := QuadMesh.new()
	quad.size = Vector2(dim * 2.6, dim * 2.6)
	var m := _mat(Color.WHITE, additivo)
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _alone()
	quad.material = m
	p.mesh = quad
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_curve = _curva_crescita()
	var g := Gradient.new()
	g.colors = PackedColorArray(colori)
	var offs := PackedFloat32Array()
	for i in colori.size():
		offs.append(float(i) / maxf(1, colori.size() - 1))
	g.offsets = offs
	p.color_ramp = g
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(_t(durata)).timeout.connect(func(): p.emitting = false)
	get_tree().create_timer(_t(durata) + vita + 0.5).timeout.connect(p.queue_free)
	return p


static var _tex_alone: Texture2D
static var _curva: Curve


static func _alone() -> Texture2D:
	if _tex_alone == null:
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gt.gradient = g
		_tex_alone = gt
	return _tex_alone


## Le particelle crescono un poco mentre vivono (fumo e polvere che si allargano).
static func _curva_crescita() -> Curve:
	if _curva == null:
		_curva = Curve.new()
		_curva.add_point(Vector2(0, 0.6))
		_curva.add_point(Vector2(1, 1.4))
	return _curva


func _luce(pos: Vector3, colore: Color, energia: float, durata: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = 0.0
	l.omni_range = 3.0
	add_child(l)
	l.global_position = pos + Vector3(0, 0.8, 0)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", energia, _t(durata * 0.25))
	tw.tween_property(l, "light_energy", 0.0, _t(durata * 0.75))
	tw.tween_callback(l.queue_free)


func _svanisci(n: Node3D, mat: StandardMaterial3D, dentro: float, resta: float, fuori: float, alfa := 0.8) -> void:
	var c := mat.albedo_color
	c.a = 0.0
	mat.albedo_color = c
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", alfa, _t(dentro))
	tw.tween_interval(_t(resta))
	tw.tween_property(mat, "albedo_color:a", 0.0, _t(fuori))
	tw.tween_callback(n.queue_free)


# ---------------------------------------------------------------- elementi

## Fuoco: lingue di fuoco che si alzano qua e là sulla terra (sugli alberi), fumo, braci, bagliore.
func fuoco(k: String) -> float:
	Terreno._prepara()
	var r := _raggio(k)
	var c := _centro(k)
	var durata := 2.2
	for i in 14:
		var q := _punto_a_caso(k)
		var fi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1, 1)
		quad.center_offset = Vector3(0, 0.5, 0)
		fi.mesh = quad
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://scripts/vista/fiamma.gdshader")
		sm.set_shader_parameter("rumore", Terreno._tex)
		sm.set_shader_parameter("seme", randf() * 10.0)
		fi.material_override = sm
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fi)
		fi.position = q
		var dim := randf_range(0.3, 0.55)
		fi.scale = Vector3(dim * 0.6, 0.01, 1)
		var tw := create_tween()
		tw.tween_interval(_t(i * 0.08))
		tw.tween_property(fi, "scale", Vector3(dim * 0.6, dim, 1), _t(0.35)).set_ease(Tween.EASE_OUT)
		tw.tween_interval(_t(durata * 0.55))
		tw.tween_property(fi, "scale", Vector3(dim * 0.4, 0.01, 1), _t(0.5))
		tw.tween_callback(fi.queue_free)
		# fumo grigio che sale e si allarga
		_particelle(q + Vector3(0, dim * 0.8, 0), Vector3(0.03, 0.02, 0.03), 14, 2.2,
			[Color(0.25, 0.23, 0.22, 0.0), Color(0.3, 0.28, 0.27, 0.55), Color(0.45, 0.44, 0.43, 0.0)],
			Vector2(0.15, 0.35), Vector3.UP, 12.0, Vector3(0.05, 0.05, 0), 0.07, durata, false)
	_particelle(c + Vector3(0, 0.08, 0), Vector3(r, 0.05, r), 40, 1.4,
		[Color(1, 0.7, 0.25, 1), Color(0.9, 0.3, 0.05, 0.8), Color(0.2, 0.05, 0.0, 0)],
		Vector2(0.3, 0.9), Vector3.UP, 35.0, Vector3(0, 0.25, 0), 0.012, durata)
	_luce(c, Color(1, 0.48, 0.15), 1.6, _t(durata + 0.6))
	isola.lampeggia(k, Color(0.12, 0.035, 0.0), _t(durata))
	return _t(durata)


## Devastazione degli Invasori: campi e boschi della terra prendono fuoco attorno agli abitati,
## colonne di fumo nero, cenere e un velo bruciato sulla terra. Più Danno, più roghi.
func devastazione(k: String, danno: int) -> float:
	Terreno._prepara()
	var r := _raggio(k)
	var c := _centro(k)
	var durata := 1.6
	var roghi := clampi(2 + danno, 3, 10)
	for i in roghi:
		var q := _punto_a_caso(k)
		var fi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1, 1)
		quad.center_offset = Vector3(0, 0.5, 0)
		fi.mesh = quad
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://scripts/vista/fiamma.gdshader")
		sm.set_shader_parameter("rumore", Terreno._tex)
		sm.set_shader_parameter("seme", randf() * 10.0)
		fi.material_override = sm
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fi)
		fi.position = q
		var dim := randf_range(0.18, 0.32)
		fi.scale = Vector3(dim * 0.6, 0.01, 1)
		var tw := create_tween()
		tw.tween_interval(_t(i * 0.06))
		tw.tween_property(fi, "scale", Vector3(dim * 0.6, dim, 1), _t(0.25)).set_ease(Tween.EASE_OUT)
		tw.tween_interval(_t(durata * 0.5))
		tw.tween_property(fi, "scale", Vector3(dim * 0.3, 0.01, 1), _t(0.4))
		tw.tween_callback(fi.queue_free)
		# fumo nero e denso: si capisce da lontano dove si devasta
		_particelle(q + Vector3(0, dim * 0.7, 0), Vector3(0.03, 0.02, 0.03), 12, 2.4,
			[Color(0.08, 0.07, 0.07, 0.0), Color(0.12, 0.11, 0.1, 0.7), Color(0.3, 0.29, 0.28, 0.0)],
			Vector2(0.18, 0.4), Vector3.UP, 10.0, Vector3(0.06, 0.04, 0), 0.08, durata, false)
	# cenere che ricade
	_particelle(c + Vector3(0, 0.6, 0), Vector3(r, 0.1, r), 30, 1.8,
		[Color(0.35, 0.33, 0.3, 0.0), Color(0.3, 0.28, 0.26, 0.6), Color(0.2, 0.19, 0.18, 0.0)],
		Vector2(0.05, 0.15), Vector3.DOWN, 40.0, Vector3(0, -0.1, 0), 0.015, durata)
	_luce(c, Color(1, 0.4, 0.12), 0.9, _t(durata))
	isola.lampeggia(k, Color(0.28, 0.06, 0.02), _t(durata + 0.4))
	return _t(durata)


## Cantiere: assi e pietre volano attorno all'edificio che sale, con un anello di polvere.
func cantiere(pos: Vector3, citta: bool) -> void:
	var col := [Color(0.62, 0.6, 0.56, 1), Color(0.55, 0.52, 0.48, 0.9), Color(0.4, 0.38, 0.35, 0)] if citta \
		else [Color(0.55, 0.38, 0.2, 1), Color(0.48, 0.32, 0.16, 0.9), Color(0.35, 0.24, 0.12, 0)]
	_particelle(pos + Vector3(0, 0.08, 0), Vector3(0.12, 0.02, 0.12), 16, 0.9, col,
		Vector2(0.35, 0.8), Vector3.UP, 55.0, Vector3(0, -1.6, 0), 0.025, 0.9)
	_particelle(pos + Vector3(0, 0.03, 0), Vector3(0.05, 0.01, 0.05), 22, 1.0,
		[Color(0.78, 0.72, 0.6, 0.0), Color(0.75, 0.7, 0.6, 0.5), Color(0.7, 0.66, 0.58, 0.0)],
		Vector2(0.3, 0.6), Vector3(0, 0.15, 0), 85.0, Vector3.ZERO, 0.06, 1.0, false)


## Lava: la terra si spacca e dalle crepe esce roccia fusa incandescente, con bolle, fumo e bagliore.
func lava(k: String) -> float:
	var durata := 2.6
	_crepe(k, true)
	var c := _centro(k)
	var r := _raggio(k)
	for i in 6:
		var q := _punto_a_caso(k)
		_particelle(q + Vector3(0, 0.02, 0), Vector3(0.05, 0.01, 0.05), 18, 0.8,
			[Color(1.0, 0.85, 0.3, 1), Color(1.0, 0.35, 0.05, 0.9), Color(0.3, 0.05, 0.0, 0)],
			Vector2(0.4, 0.9), Vector3.UP, 30.0, Vector3(0, -2.2, 0), 0.02, durata * 0.8)
		_particelle(q + Vector3(0, 0.1, 0), Vector3(0.04, 0.02, 0.04), 8, 2.0,
			[Color(0.2, 0.18, 0.17, 0.0), Color(0.25, 0.22, 0.2, 0.6), Color(0.4, 0.38, 0.36, 0)],
			Vector2(0.15, 0.3), Vector3.UP, 10.0, Vector3(0.04, 0.05, 0), 0.08, durata, false)
	_luce(c, Color(1.0, 0.35, 0.08), 2.2, _t(durata))
	isola.lampeggia(k, Color(0.22, 0.05, 0.0), _t(durata))
	_scuoti_camera(0.02, 0.5)
	return _t(durata)


## Flagello: la terra si ammala, una nebbia viola scura striscia al suolo e la vegetazione si spegne.
func flagello(k: String) -> float:
	var c := _centro(k)
	var r := _raggio(k)
	_particelle(c + Vector3(0, 0.05, 0), Vector3(r * 0.8, 0.02, r * 0.8), 50, 1.8,
		[Color(0.25, 0.05, 0.3, 0.0), Color(0.3, 0.06, 0.35, 0.65), Color(0.15, 0.02, 0.18, 0)],
		Vector2(0.03, 0.12), Vector3.UP, 80.0, Vector3.ZERO, 0.12, 1.2, false)
	isola.lampeggia(k, Color(0.18, 0.0, 0.2), _t(1.8))
	return _t(1.6)


func _punto_a_caso(k: String) -> Vector3:
	var t: Dictionary = isola.terre[k]
	var poli: PackedVector2Array = t["poligono"]
	var c: Vector2 = t["cuore"]
	for i in 30:
		var q := c + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _raggio(k) * 1.2
		if Geometry2D.is_point_in_polygon(q, poli):
			var h := isola.quota(k, q)
			return Vector3(q.x, h, q.y)
	return _centro(k)


## Acqua: un breve acquazzone con cerchi che si allargano sulle pozze.
func acqua(k: String) -> float:
	pioggia(k, 1.3)
	var c := _centro(k)
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.18
		t.outer_radius = 0.22
		var m := _mat(Color(0.5, 0.8, 1.0, 0.0), false)
		var mi := _mesh(t, m, c + Vector3(0, 0.03, 0))
		mi.scale = Vector3(0.3, 0.2, 0.3)
		var tw := create_tween()
		tw.tween_interval(_t(i * 0.25))
		tw.tween_property(m, "albedo_color:a", 0.8, _t(0.1))
		tw.parallel().tween_property(mi, "scale", Vector3(6, 0.3, 6) * _raggio(k) / 1.0, _t(1.1))
		tw.parallel().tween_property(m, "albedo_color:a", 0.0, _t(1.1)).set_delay(_t(0.3))
		tw.tween_callback(mi.queue_free)
	_particelle(c + Vector3(0, 0.05, 0), Vector3(0.2, 0.02, 0.2), 50, 0.8,
		[Color(0.8, 0.95, 1, 0.9), Color(0.4, 0.7, 1, 0)], Vector2(1.0, 1.8), Vector3.UP, 35.0, Vector3(0, -3.5, 0), 0.035, 0.4)
	return _t(1.4)


## Aria: un vortice di vento che gira sulla terra.
func aria(k: String) -> float:
	var c := _centro(k)
	var perno := Node3D.new()
	add_child(perno)
	perno.position = c
	var r := _raggio(k)
	var mats: Array = []
	for i in 10:
		var cap := CapsuleMesh.new()
		cap.radius = 0.025
		cap.height = 0.45
		var m := _mat(Color(0.92, 0.95, 1.0, 0.0))
		mats.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = cap
		mi.material_override = m
		var a := TAU * i / 10.0
		mi.position = Vector3(cos(a) * r * (0.5 + 0.05 * i), 0.15 + i * 0.06, sin(a) * r * (0.5 + 0.05 * i))
		mi.rotation = Vector3(PI * 0.5, -a, 0)
		perno.add_child(mi)
	var tw := create_tween()
	tw.tween_property(perno, "rotation:y", TAU * 1.5, _t(1.6))
	tw.parallel().tween_property(perno, "position:y", c.y + 0.4, _t(1.6))
	for m in mats:
		var tw2 := create_tween()
		tw2.tween_property(m, "albedo_color:a", 0.6, _t(0.3))
		tw2.tween_interval(_t(0.9))
		tw2.tween_property(m, "albedo_color:a", 0.0, _t(0.4))
	tw.tween_callback(perno.queue_free)
	return _t(1.6)


## Terra: terremoto. La terra sobbalza sempre meno, la camera trema, si aprono crepe,
## si alza la polvere e rotolano sassi.
func terra_trema(k: String) -> float:
	var mi: MeshInstance3D = isola.terre[k]["mesh"]
	var base := mi.position
	var tw := create_tween()
	for i in 16:
		var f := 1.0 - i / 16.0
		tw.tween_property(mi, "position", base + Vector3(randf_range(-0.035, 0.035) * f, randf_range(0.0, 0.05) * f, randf_range(-0.035, 0.035) * f), _t(0.05))
	tw.tween_property(mi, "position", base, _t(0.08))
	var cam := get_viewport().get_camera_3d()
	if cam:
		var tc := create_tween()
		for i in 12:
			var f := 1.0 - i / 12.0
			tc.tween_property(cam, "h_offset", randf_range(-0.05, 0.05) * f, _t(0.05))
			tc.parallel().tween_property(cam, "v_offset", randf_range(-0.04, 0.04) * f, _t(0.05))
		tc.tween_property(cam, "h_offset", 0.0, _t(0.06))
		tc.parallel().tween_property(cam, "v_offset", 0.0, _t(0.06))
	_crepe(k)
	var r := _raggio(k)
	_particelle(_centro(k), Vector3(r, 0.02, r), 60, 1.6, [Color(0.5, 0.42, 0.32, 0.0), Color(0.55, 0.47, 0.36, 0.9), Color(0.6, 0.55, 0.45, 0)],
		Vector2(0.2, 0.5), Vector3.UP, 70.0, Vector3(0, -0.1, 0), 0.1, 0.9, false)
	_particelle(_centro(k), Vector3(r, 0.02, r), 30, 0.9, [Color(0.4, 0.36, 0.3, 1), Color(0.35, 0.3, 0.26, 1)],
		Vector2(0.6, 1.3), Vector3.UP, 35.0, Vector3(0, -4.0, 0), 0.025, 0.5, false)
	return _t(1.3)


## Crepe scure che si aprono nel terreno dal centro della terra.
func _crepe(k: String, fuse := false) -> void:
	var t: Dictionary = isola.terre[k]
	if t.get("materiale") == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.04, 0.03)
	mat.roughness = 1.0
	if fuse:
		mat.albedo_color = Color(0.3, 0.06, 0.0)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.38, 0.06)
		mat.emission_energy_multiplier = 1.6
		var tw := create_tween().set_loops(6)
		tw.tween_property(mat, "emission_energy_multiplier", 0.8, _t(0.2))
		tw.tween_property(mat, "emission_energy_multiplier", 1.8, _t(0.2))
	var c: Vector2 = t["cuore"]
	for ramo in 3:
		var dir := Vector2.from_angle(randf() * TAU)
		var p := c + dir * 0.05
		for seg in 9:
			dir = dir.rotated(randf_range(-0.6, 0.6))
			var q := p + dir * randf_range(0.05, 0.09)
			if not Geometry2D.is_point_in_polygon(q, t["poligono"]):
				break
			var larg := 0.03 * (1.0 - seg / 11.0)
			var nor := Vector2(-dir.y, dir.x) * larg
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v in [p - nor, p + nor, q + nor * 0.5, p - nor, q + nor * 0.5, q - nor * 0.5]:
				st.add_vertex(Vector3(v.x, isola.quota(k, v) + 0.012, v.y))
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)
			mi.visible = false
			var tw := create_tween()
			tw.tween_interval(_t(0.05 * seg + 0.1))
			tw.tween_callback(func(): mi.visible = true)
			tw.tween_interval(_t(2.5))
			tw.tween_callback(mi.queue_free)
			p = q


## Pianta: radici e rampicanti che spuntano e poi si ritirano.
func pianta(k: String) -> float:
	var col := Color(0.3, 0.62, 0.22)
	for i in 9:
		var p := _punto(k, i * 2 + 1)
		var cil := CylinderMesh.new()
		cil.top_radius = 0.0
		cil.bottom_radius = 0.035
		cil.height = randf_range(0.3, 0.55)
		var m := StandardMaterial3D.new()
		m.albedo_color = col.darkened(randf() * 0.3)
		m.roughness = 0.8
		var mi := MeshInstance3D.new()
		mi.mesh = cil
		mi.material_override = m
		add_child(mi)
		mi.position = p + Vector3(0, cil.height * 0.5, 0)
		mi.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		mi.scale = Vector3(1, 0.01, 1)
		var tw := create_tween()
		tw.tween_interval(_t(i * 0.05))
		tw.tween_property(mi, "scale", Vector3.ONE, _t(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(_t(0.6))
		tw.tween_property(mi, "scale", Vector3(1, 0.01, 1), _t(0.35))
		tw.tween_callback(mi.queue_free)
	_particelle(_centro(k), Vector3(_raggio(k), 0.02, _raggio(k)), 25, 1.2, [Color(0.55, 0.85, 0.35, 0.9), Color(0.3, 0.6, 0.2, 0)],
		Vector2(0.2, 0.5), Vector3.UP, 50.0, Vector3.ZERO, 0.03, 0.8, false)
	return _t(1.6)


## Animale: artigliate rosse che squarciano l'aria sopra la terra.
func animale(k: String) -> float:
	var c := _centro(k) + Vector3(0, 0.35, 0)
	for i in 3:
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 0.035, 0.035)
		var m := _mat(Color(1, 0.25, 0.2, 0.0))
		var mi := _mesh(b, m, c + Vector3(0, 0, (i - 1) * 0.14))
		mi.rotation = Vector3(0, 0.4, -0.5)
		mi.scale = Vector3(0.05, 1, 1)
		var tw := create_tween()
		tw.tween_interval(_t(0.08 * i))
		tw.tween_property(m, "albedo_color:a", 0.95, _t(0.05))
		tw.parallel().tween_property(mi, "scale", Vector3.ONE, _t(0.18))
		tw.tween_property(m, "albedo_color:a", 0.0, _t(0.5))
		tw.tween_callback(mi.queue_free)
	_particelle(_centro(k), Vector3(0.3, 0.05, 0.3), 25, 0.6, [Color(0.8, 0.15, 0.1, 0.9), Color(0.4, 0.05, 0.05, 0)],
		Vector2(0.6, 1.2), Vector3.UP, 60.0, Vector3(0, -2.0, 0), 0.03, 0.3, false)
	return _t(0.9)


## Sole: un raggio di luce dorata scende dal cielo.
func sole(k: String) -> float:
	var c := _centro(k)
	var cil := CylinderMesh.new()
	cil.top_radius = 0.25
	cil.bottom_radius = _raggio(k) * 0.8
	cil.height = 5.0
	var m := _mat(Color(1, 0.9, 0.5, 0.0))
	var mi := _mesh(cil, m, c + Vector3(0, 2.5, 0))
	_svanisci(mi, m, 0.25, 0.5, 0.5, 0.2)
	_luce(c, Color(1, 0.9, 0.6), 1.4, _t(1.3))
	_particelle(c, Vector3(_raggio(k), 0.02, _raggio(k)), 30, 1.0, [Color(1, 0.95, 0.6, 0.9), Color(1, 0.8, 0.3, 0)],
		Vector2(0.2, 0.6), Vector3.UP, 20.0, Vector3.ZERO, 0.03, 0.8)
	return _t(1.25)


## Luna: nebbia viola che avvolge la terra (incubi: più scura).
func luna(k: String, incubo: bool) -> float:
	var c := _centro(k)
	var r := _raggio(k)
	var col := Color(0.35, 0.2, 0.5) if incubo else Color(0.7, 0.68, 0.95)
	for i in 6:
		var s := SphereMesh.new()
		s.radius = r * randf_range(0.4, 0.65)
		s.height = s.radius * 0.7
		var m := _mat(Color(col.r, col.g, col.b, 0.0), false)
		var mi := _mesh(s, m, c + Vector3(randf_range(-r, r) * 0.6, 0.12, randf_range(-r, r) * 0.6))
		var tw := create_tween()
		tw.tween_property(mi, "position:x", mi.position.x + randf_range(-0.2, 0.2), _t(1.6))
		_svanisci(mi, m, 0.4, 0.7, 0.5, 0.35 if incubo else 0.25)
	return _t(1.6)


# ---------------------------------------------------------------- carte speciali

## Fulmine: una saetta a zig-zag dal cielo, lampo e polvere bruciata.
func fulmine(k: String) -> float:
	var arrivo := _centro(k) + Vector3(0, 0.1, 0)
	var punti: Array = []
	var cima := arrivo + Vector3(randf_range(-0.6, 0.6), 5.0, randf_range(-0.6, 0.6))
	for i in 9:
		var t := i / 8.0
		var p: Vector3 = cima.lerp(arrivo, t)
		if i > 0 and i < 8:
			p += Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))
		punti.append(p)
	var radice := Node3D.new()
	add_child(radice)
	var m := _mat(Color(0.85, 0.9, 1.0, 1.0))
	for i in punti.size() - 1:
		var a: Vector3 = punti[i]
		var b: Vector3 = punti[i + 1]
		var box := BoxMesh.new()
		box.size = Vector3(0.085, 0.085, a.distance_to(b))
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = m
		radice.add_child(mi)
		mi.position = (a + b) * 0.5
		mi.look_at_from_position(mi.position, b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(m, "albedo_color:a", 1.0, _t(0.04))
		tw.tween_property(m, "albedo_color:a", 0.15, _t(0.07))
	tw.tween_property(m, "albedo_color:a", 0.0, _t(0.2))
	tw.tween_callback(radice.queue_free)
	_luce(arrivo, Color(0.8, 0.85, 1.0), 3.5, _t(0.5))
	_particelle(arrivo, Vector3(0.15, 0.02, 0.15), 40, 0.8, [Color(1, 0.9, 0.6, 1), Color(0.2, 0.2, 0.2, 0)],
		Vector2(0.8, 1.6), Vector3.UP, 60.0, Vector3(0, -3.0, 0), 0.03, 0.3)
	return _t(0.8)


## Tempesta: nuvola scura, pioggia a gocce sottili con spruzzi a terra, lampi.
func tempesta(k: String) -> float:
	var c := _centro(k)
	var r := _raggio(k)
	pioggia(k, 2.2)
	fulmine(k)
	get_tree().create_timer(_t(0.9)).timeout.connect(func(): fulmine(k))
	return _t(2.2)


func pioggia(k: String, durata: float) -> void:
	var c := _centro(k)
	var r := _raggio(k) * 1.3
	# nuvola: dischi scuri sovrapposti in alto
	for i in 5:
		var s := SphereMesh.new()
		s.radius = r * randf_range(0.5, 0.8)
		s.height = s.radius * 0.45
		var m := _mat(Color(0.3, 0.31, 0.34, 0.0), false)
		var mi := _mesh(s, m, c + Vector3(randf_range(-r, r) * 0.5, 1.6 + randf() * 0.15, randf_range(-r, r) * 0.5))
		_svanisci(mi, m, 0.4, durata - 0.6, 0.6, 0.35)
	var p := CPUParticles3D.new()
	p.amount = 420
	p.lifetime = 0.45
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(r, 0.05, r)
	p.direction = Vector3.DOWN
	p.spread = 4.0
	p.initial_velocity_min = 3.2
	p.initial_velocity_max = 3.8
	p.gravity = Vector3.ZERO
	var goccia := BoxMesh.new()
	goccia.size = Vector3(0.004, 0.1, 0.004)
	var mg := _mat(Color(0.75, 0.82, 0.9, 0.45), false)
	goccia.material = mg
	p.mesh = goccia
	add_child(p)
	p.global_position = c + Vector3(0, 1.55, 0)
	p.emitting = true
	get_tree().create_timer(_t(durata)).timeout.connect(func(): p.emitting = false)
	get_tree().create_timer(_t(durata) + 1.0).timeout.connect(p.queue_free)
	# spruzzi a terra
	_particelle(c + Vector3(0, 0.12, 0), Vector3(r * 0.8, 0.01, r * 0.8), 120, 0.25,
		[Color(0.85, 0.9, 0.95, 0.7), Color(0.8, 0.85, 0.9, 0)], Vector2(0.2, 0.4), Vector3.UP, 60.0, Vector3(0, -3.0, 0), 0.008, durata, false)
	isola.lampeggia(k, Color(-0.05, -0.05, -0.04), _t(durata))


## Onda / marea: l'acqua invade la terra dalla costa (Wash Away, Grasping Tide).
func onda(k: String, lenta: bool) -> float:
	var durata := 2.6 if lenta else 1.6
	isola.inonda(k, isola.punto_costa(k), _t(durata))
	return _t(durata)


## Tsunami: un'onda enorme si alza dal mare, avanza arricciandosi, si abbatte sulla terra
## con spruzzi altissimi, la camera trema e l'acqua torbida invade tutto.
func tsunami(k: String) -> float:
	var costa2 := isola.punto_costa(k)
	var costa := Vector3(costa2.x, 0.0, costa2.y)
	var centro := _centro(k)
	var dir := (centro - costa)
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.RIGHT
	var largh := _raggio(k) * 4.0
	var onda_mi := MeshInstance3D.new()
	onda_mi.mesh = _mesh_onda(largh)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.specular = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	onda_mi.material_override = mat
	onda_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var perno := Node3D.new()
	add_child(perno)
	perno.add_child(onda_mi)
	perno.position = costa - dir * 3.2
	perno.look_at(perno.position + dir, Vector3.UP)
	perno.rotate_object_local(Vector3.UP, PI)
	perno.scale = Vector3(1, 0.15, 1)
	var t_arrivo := 1.4
	var tw := create_tween()
	tw.tween_property(perno, "position", costa - dir * 0.15, _t(t_arrivo)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(perno, "scale", Vector3(1, 1.25, 1.2), _t(t_arrivo)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# si abbatte: la cresta cade in avanti e l'onda si appiattisce sulla terra
	tw.tween_property(perno, "position", costa + dir * 0.55, _t(0.55)).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(perno, "scale", Vector3(1.05, 0.12, 1.6), _t(0.55)).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, _t(0.6)).set_delay(_t(0.2))
	tw.tween_callback(perno.queue_free)
	# schiuma sulla cresta mentre avanza
	var schiuma := _particelle(costa - dir * 1.6 + Vector3(0, 0.6, 0), Vector3(largh * 0.4, 0.05, 0.2), 120, 0.7,
		[Color(0.95, 0.97, 1, 0.9), Color(0.85, 0.92, 0.97, 0)], Vector2(0.2, 0.6), Vector3.UP, 50.0, Vector3(0, -1.5, 0), 0.03, t_arrivo, false)
	var tws := create_tween()
	tws.tween_property(schiuma, "position", costa + Vector3(0, 0.75, 0), _t(t_arrivo))
	get_tree().create_timer(_t(t_arrivo + 0.25)).timeout.connect(func():
		# impatto: spruzzi altissimi, camera che trema, inondazione torbida
		_particelle(costa + dir * 0.2 + Vector3(0, 0.25, 0), Vector3(largh * 0.45, 0.08, 0.25), 420, 1.3,
			[Color(0.95, 0.97, 1, 1), Color(0.8, 0.88, 0.94, 0.7), Color(0.7, 0.8, 0.9, 0)], Vector2(1.2, 2.6), Vector3.UP, 38.0, Vector3(0, -2.6, 0), 0.045, 0.35, false)
		_particelle(costa + dir * 0.5 + Vector3(0, 0.1, 0), Vector3(largh * 0.4, 0.04, 0.4), 160, 1.8,
			[Color(0.85, 0.9, 0.95, 0.0), Color(0.85, 0.9, 0.95, 0.55), Color(0.9, 0.93, 0.97, 0)], Vector2(0.15, 0.45), Vector3.UP, 80.0, Vector3.ZERO, 0.12, 0.5, false)
		_scuoti_camera(0.07, 0.6)
		isola.inonda(k, costa2, _t(3.0)))
	return _t(t_arrivo + 2.6)


## Mesh dell'onda: profilo che sale, cresta che si arriccia in avanti, schiuma bianca in cima.
func _mesh_onda(largh: float) -> ArrayMesh:
	var profilo := [Vector2(-2.2, -0.03), Vector2(-1.5, 0.02), Vector2(-0.95, 0.1), Vector2(-0.55, 0.24),
		Vector2(-0.25, 0.42), Vector2(-0.05, 0.6), Vector2(0.08, 0.72), Vector2(0.2, 0.78), Vector2(0.3, 0.74),
		Vector2(0.36, 0.64), Vector2(0.34, 0.54)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 36
	var col_fondo := Color(0.05, 0.22, 0.3, 0.0)
	var col_corpo := Color(0.08, 0.36, 0.44, 0.9)
	var col_vetro := Color(0.25, 0.6, 0.62, 0.82)
	var col_cresta := Color(0.93, 0.96, 0.98, 0.95)
	for i in seg:
		for j in profilo.size() - 1:
			var quad: Array = []
			for di in [0, 1]:
				var u := float(i + di) / seg
				var x := (u - 0.5) * largh
				var var_alt := (0.8 + 0.12 * sin(x * 3.1) + 0.08 * sin(x * 7.3)) * sin(u * PI) ** 0.35
				var bordo_x := smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u)
				for dj in [0, 1]:
					var pr: Vector2 = profilo[j + dj]
					var y := pr.y * var_alt
					var f := float(j + dj) / (profilo.size() - 1)
					var c := col_fondo.lerp(col_corpo, smoothstep(0.0, 0.3, f)).lerp(col_vetro, smoothstep(0.45, 0.65, f) * 0.6).lerp(col_cresta, smoothstep(0.7, 0.9, f))
					c.a *= bordo_x
					quad.append([Vector3(x, y, pr.x * (0.7 + 0.3 * var_alt)), c])
			for q in [quad[0], quad[2], quad[3], quad[0], quad[3], quad[1]]:
				st.set_color(q[1])
				st.add_vertex(q[0])
	st.generate_normals()
	return st.commit()


func _scuoti_camera(forza: float, durata: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var tc := create_tween()
	var n := int(durata / 0.05)
	for i in n:
		var f := 1.0 - float(i) / n
		tc.tween_property(cam, "h_offset", randf_range(-forza, forza) * f, _t(0.05))
		tc.parallel().tween_property(cam, "v_offset", randf_range(-forza, forza) * f * 0.8, _t(0.05))
	tc.tween_property(cam, "h_offset", 0.0, _t(0.05))
	tc.parallel().tween_property(cam, "v_offset", 0.0, _t(0.05))


## Vortice: l'acqua inghiotte i pezzi (Swallow the Land-Dwellers, annegamenti).
func vortice(k: String) -> float:
	var c := _centro(k) + Vector3(0, 0.04, 0)
	var perno := Node3D.new()
	add_child(perno)
	perno.position = c
	for i in 4:
		var t := TorusMesh.new()
		t.inner_radius = 0.1 + i * 0.12
		t.outer_radius = 0.14 + i * 0.12
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = _mat(Color(0.3, 0.6, 0.95, 0.6), false)
		mi.scale = Vector3(1, 0.15, 1)
		perno.add_child(mi)
	var tw := create_tween()
	tw.tween_property(perno, "rotation:y", -TAU * 2, _t(1.5))
	tw.parallel().tween_property(perno, "scale", Vector3(0.2, 1, 0.2), _t(1.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(perno.queue_free)
	return _t(1.5)


## Paura: spettri pallidi che si alzano dagli Invasori della terra.
func paura(k: String) -> float:
	var c := _centro(k)
	_particelle(c, Vector3(_raggio(k) * 0.7, 0.05, _raggio(k) * 0.7), 40, 1.3,
		[Color(0.9, 0.9, 1, 0.0), Color(0.85, 0.85, 1, 0.6), Color(0.6, 0.6, 0.9, 0)],
		Vector2(0.3, 0.7), Vector3.UP, 15.0, Vector3(0, 0.3, 0), 0.06, 0.8)
	return _t(1.2)
