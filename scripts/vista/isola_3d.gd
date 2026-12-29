class_name Isola3D
extends Node3D
## Costruisce le terre in 3D dalle plance originali: ogni terra è un rilievo
## estruso dal suo contorno, con la grafica della plancia come texture.

const LARGHEZZA := 10.0
const ALTEZZE := {"montagna": 0.42, "giungla": 0.2, "palude": 0.1, "deserto": 0.14, "oceano": 0.02}
const SHADER_ACQUA := preload("res://scripts/vista/acqua.gdshader")

var terre: Dictionary = {}     # chiave -> {mesh, materiale, poligono(PackedVector2Array), altezza, cuore, slot}


func costruisci(dati_isole: Dictionary, lettere: Array, posizionamenti: Array = []) -> void:
	for c in get_children():
		c.queue_free()
	terre.clear()
	for i in lettere.size():
		var lettera: String = lettere[i]
		var xf: Transform2D = posizionamenti[i] if i < posizionamenti.size() else Transform2D.IDENTITY
		_costruisci_plancia(lettera, dati_isole[lettera], xf)


func _costruisci_plancia(lettera: String, isola: Dictionary, xf: Transform2D) -> void:
	var prop: float = isola["proporzioni"]
	var tex: Texture2D = load("res://assets/isole/isola_%s.webp" % lettera.to_lower())
	for t in isola["terre"]:
		var chiave := "%s%d" % [lettera, int(t["n"])]
		var poli := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in t["poligono"]:
			uv.append(Vector2(p[0], p[1] / prop))
			poli.append(xf * Vector2((p[0] - 0.5) * LARGHEZZA, (p[1] - prop * 0.5) * LARGHEZZA))
		var h: float = ALTEZZE.get(t["terreno"], 0.1)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.roughness = 0.92
		mat.emission_enabled = true
		mat.emission = Color.BLACK
		var mi := MeshInstance3D.new()
		mi.name = chiave
		mi.mesh = _mesh_terra(poli, uv, h)
		mi.material_override = mat
		add_child(mi)
		var cuore: Vector2 = xf * Vector2((t["cuore"][0] - 0.5) * LARGHEZZA, (t["cuore"][1] - prop * 0.5) * LARGHEZZA)
		terre[chiave] = {"mesh": mi, "materiale": mat, "poligono": poli, "uv": uv, "altezza": h,
			"cuore": cuore, "slot": _calcola_slot(poli, cuore), "terreno": t["terreno"]}


func _mesh_terra(poli: PackedVector2Array, uv: PackedVector2Array, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(poli)
	if idx.is_empty():
		# contorno difficile: si scompone in parti convesse
		for parte in Geometry2D.decompose_polygon_in_convex(poli):
			var sub := Geometry2D.triangulate_polygon(parte)
			for k in sub:
				var v: Vector2 = parte[k]
				st.set_uv(_uv_vicino(poli, uv, v))
				st.add_vertex(Vector3(v.x, h, v.y))
	else:
		for k in idx:
			st.set_uv(uv[k])
			st.add_vertex(Vector3(poli[k].x, h, poli[k].y))
	# pareti laterali (terra scura del bordo)
	var n := poli.size()
	for i in n:
		var a := poli[i]
		var b := poli[(i + 1) % n]
		var ua := uv[i]
		var ub := uv[(i + 1) % n]
		for v in [[a, h, ua], [b, 0.0, ub], [a, 0.0, ua], [a, h, ua], [b, h, ub], [b, 0.0, ub]]:
			st.set_uv(v[2])
			st.add_vertex(Vector3(v[0].x, v[1], v[0].y))
	st.generate_normals()
	return st.commit()


func _uv_vicino(poli: PackedVector2Array, uv: PackedVector2Array, v: Vector2) -> Vector2:
	for i in poli.size():
		if poli[i].is_equal_approx(v):
			return uv[i]
	return uv[0]


func _calcola_slot(poli: PackedVector2Array, cuore: Vector2) -> Array:
	var bb := Rect2(poli[0], Vector2.ZERO)
	for p in poli:
		bb = bb.expand(p)
	var passo := 0.36
	var punti: Array = []
	var y := bb.position.y + passo * 0.5
	var riga := 0
	while y < bb.end.y:
		var x := bb.position.x + passo * (0.5 if riga % 2 == 0 else 1.0)
		while x < bb.end.x:
			var q := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(q, poli) and _distanza_bordo(q, poli) > 0.17:
				punti.append(q)
			x += passo
		y += passo * 0.87
		riga += 1
	punti.sort_custom(func(a, b): return a.distance_squared_to(cuore) < b.distance_squared_to(cuore))
	if punti.is_empty():
		punti.append(cuore)
	return punti


func _distanza_bordo(q: Vector2, poli: PackedVector2Array) -> float:
	var m := INF
	for i in poli.size():
		var c := Geometry2D.get_closest_point_to_segment(q, poli[i], poli[(i + 1) % poli.size()])
		m = minf(m, q.distance_to(c))
	return m


func posizione_slot(chiave: String, i: int) -> Vector3:
	var t: Dictionary = terre[chiave]
	var s: Array = t["slot"]
	var p: Vector2 = s[i % s.size()]
	var extra := float(i / s.size()) * 0.12
	return Vector3(p.x, t["altezza"] + extra, p.y)


func centro(chiave: String) -> Vector3:
	var t: Dictionary = terre[chiave]
	return Vector3(t["cuore"].x, t["altezza"], t["cuore"].y)


## Bagliore temporaneo della terra (danno, bersaglio, selezione).
func lampeggia(chiave: String, colore: Color, durata := 0.6) -> Tween:
	var mat: StandardMaterial3D = terre[chiave]["materiale"]
	var tw := create_tween()
	tw.tween_property(mat, "emission", colore, durata * 0.35)
	tw.tween_property(mat, "emission", Color.BLACK, durata * 0.65)
	return tw


## Inondazione: l'acqua entra dalla costa (o dal punto indicato), copre la terra e si ritira.
func inonda(chiave: String, origine: Vector2, durata := 2.4) -> Tween:
	var t: Dictionary = terre[chiave]
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_superficie(t["poligono"], t["altezza"] + 0.06)
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_ACQUA
	sm.set_shader_parameter("inondazione", true)
	sm.set_shader_parameter("origine", origine)
	var r := 0.0
	for p in t["poligono"]:
		r = maxf(r, origine.distance_to(p))
	sm.set_shader_parameter("raggio_max", r)
	sm.set_shader_parameter("progresso", 0.0)
	mi.material_override = sm
	add_child(mi)
	var tw := create_tween()
	tw.tween_method(func(v): sm.set_shader_parameter("progresso", v), 0.0, 1.0, durata * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(durata * 0.25)
	tw.tween_method(func(v): sm.set_shader_parameter("progresso", v), 1.0, 0.0, durata * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
	return tw


func _mesh_superficie(poli: PackedVector2Array, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(poli)
	if idx.is_empty():
		for parte in Geometry2D.decompose_polygon_in_convex(poli):
			for k in Geometry2D.triangulate_polygon(parte):
				st.add_vertex(Vector3(parte[k].x, h, parte[k].y))
	else:
		for k in idx:
			st.add_vertex(Vector3(poli[k].x, h, poli[k].y))
	st.generate_normals()
	return st.commit()


## Punto della costa della terra più vicino all'Oceano della stessa plancia.
func punto_costa(chiave: String) -> Vector2:
	var lettera := chiave.substr(0, 1)
	var oceano := "%s0" % lettera
	if not terre.has(oceano):
		return terre[chiave]["cuore"]
	var co: Vector2 = terre[oceano]["cuore"]
	var migliore: Vector2 = terre[chiave]["cuore"]
	var dm := INF
	for p in terre[chiave]["poligono"]:
		var d: float = p.distance_squared_to(co)
		if d < dm:
			dm = d
			migliore = p
	return migliore
