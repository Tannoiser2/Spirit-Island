class_name Isola3D
extends Node3D
## Costruisce le terre in 3D dai contorni delle plance originali: ogni terra ha un rilievo
## realistico secondo il suo tipo (Terreno), con vegetazione, rocce, pozze e il suo numero.

const LARGHEZZA := 10.0
const ALTEZZE := {"montagna": 0.42, "giungla": 0.2, "palude": 0.1, "deserto": 0.14, "oceano": 0.02}
const SHADER_ACQUA := preload("res://scripts/vista/acqua.gdshader")

var vista_2d := false
const QUOTA_2D := 0.012
var terre: Dictionary = {}     # chiave -> {mesh, materiale, poligono(PackedVector2Array), altezza, cuore, slot}


func costruisci(dati_isole: Dictionary, lettere: Array) -> void:
	for c in get_children():
		c.queue_free()
	terre.clear()
	var xfs := Disposizione.trasformazioni(lettere.size(), lettere)
	# centro dell'isola intera (tutte le plance)
	var bb := Rect2()
	var primo := true
	for i in lettere.size():
		for t in dati_isole[lettere[i]]["terre"]:
			for v in t["poligono"]:
				var q: Vector2 = xfs[i] * Vector2(v[0], v[1])
				if primo:
					bb = Rect2(q, Vector2.ZERO)
					primo = false
				else:
					bb = bb.expand(q)
	centro_norm = bb.get_center()
	dimensioni = bb.size * LARGHEZZA
	for i in lettere.size():
		_costruisci_plancia(lettere[i], dati_isole[lettere[i]], xfs[i])
	_trova_coste()
	for chiave in terre:
		_costruisci_terra(chiave)
	if lettere.size() > 1:
		_riempi_giunture()


var centro_norm := Vector2(0.5, 0.33)
var dimensioni := Vector2(10, 6.7)


## Maschera della costa per il mare: R = vicinanza alla costa (sfumata), G = terra.
## Restituisce {texture, origine (Vector2), dimensioni (Vector2)} in coordinate del mondo.
func maschera_costa() -> Dictionary:
	var bb := Rect2()
	var primo := true
	for k in terre:
		if terre[k]["terreno"] == "oceano":
			continue
		for v in terre[k]["poligono"]:
			if primo:
				bb = Rect2(v, Vector2.ZERO)
				primo = false
			else:
				bb = bb.expand(v)
	bb = bb.grow(2.0)
	var w := 320
	var h := maxi(32, int(w * bb.size.y / bb.size.x))
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var poligoni: Array = []
	for k in terre:
		if terre[k]["terreno"] != "oceano":
			var r := Rect2(terre[k]["poligono"][0], Vector2.ZERO)
			for v in terre[k]["poligono"]:
				r = r.expand(v)
			poligoni.append([r, terre[k]["poligono"]])
	for y in h:
		for x in w:
			var q := bb.position + Vector2((x + 0.5) / w * bb.size.x, (y + 0.5) / h * bb.size.y)
			var dentro := false
			for pr in poligoni:
				if pr[0].has_point(q) and Geometry2D.is_point_in_polygon(q, pr[1]):
					dentro = true
					break
			if dentro:
				img.set_pixel(x, y, Color(1, 1, 0))
	# sfumatura a due scale: una fascia vicina alla costa e una coda più lunga
	var a := img.duplicate()
	a.resize(w / 10, h / 10, Image.INTERPOLATE_BILINEAR)
	a.resize(w, h, Image.INTERPOLATE_CUBIC)
	var b := img.duplicate()
	b.resize(w / 24, maxi(2, h / 24), Image.INTERPOLATE_BILINEAR)
	b.resize(w, h, Image.INTERPOLATE_CUBIC)
	for y in h:
		for x in w:
			var t := img.get_pixel(x, y).g
			var r := clampf(maxf(a.get_pixel(x, y).r, t) * 0.65 + b.get_pixel(x, y).r * 0.35, 0.0, 1.0)
			img.set_pixel(x, y, Color(r, t, 0))
	return {"texture": ImageTexture.create_from_image(img), "origine": bb.position, "dimensioni": bb.size}


func _mondo(n: Vector2) -> Vector2:
	return (n - centro_norm) * LARGHEZZA


func _costruisci_plancia(lettera: String, isola: Dictionary, xf: Transform2D) -> void:
	var prop: float = isola["proporzioni"]
	for t in isola["terre"]:
		var chiave := "%s%d" % [lettera, int(t["n"])]
		var poli := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in t["poligono"]:
			if isola.has("margine"):
				# plance tematiche: l'immagine copre anche un margine intorno (le terre sconfinano)
				var mg: float = isola["margine"]
				uv.append(Vector2((p[0] + mg) / (1.0 + 2.0 * mg), (p[1] + mg) / (prop + 2.0 * mg)))
			else:
				uv.append(Vector2(p[0], p[1] / prop))
			poli.append(_mondo(xf * Vector2(p[0], p[1])))
		var h: float = Terreno.QUOTA_PIAZZOLA.get(t["terreno"], 0.0)
		var cuore: Vector2 = _mondo(xf * Vector2(t["cuore"][0], t["cuore"][1]))
		if vista_2d:
			h = QUOTA_2D
		terre[chiave] = {"poligono": poli, "uv": uv, "altezza": h, "n": int(t["n"]), "lettera": lettera,
			"cuore": cuore, "slot": _calcola_slot(poli, cuore), "terreno": t["terreno"], "coste": []}


## Lati delle terre che danno sul mare (nessun'altra terra subito oltre).
func _trova_coste() -> void:
	for chiave in terre:
		var t: Dictionary = terre[chiave]
		if t["terreno"] == "oceano":
			continue
		var poli: PackedVector2Array = t["poligono"]
		var orario := Geometry2D.is_polygon_clockwise(poli)
		var n := poli.size()
		for i in n:
			var a := poli[i]
			var b := poli[(i + 1) % n]
			if a.distance_to(b) < 0.001:
				continue
			var dir := (b - a).normalized()
			var fuori := Vector2(dir.y, -dir.x) * (1.0 if orario else -1.0)
			# guarda oltre il lato (anche oltre il solco fra le terre della plancia) in tre punti
			var interno := false
			for f in [0.25, 0.5, 0.75]:
				var m := a.lerp(b, f) + fuori * 0.06
				if Geometry2D.is_point_in_polygon(m, poli):
					m = a.lerp(b, f) - fuori * 0.06
				for altra in terre:
					if altra == chiave or terre[altra]["terreno"] == "oceano":
						continue
					if Geometry2D.is_point_in_polygon(m, terre[altra]["poligono"]):
						interno = true
						break
				if interno:
					break
			if not interno:
				t["coste"].append([a, b])


func _costruisci_terra(chiave: String) -> void:
	var t: Dictionary = terre[chiave]
	var mi := MeshInstance3D.new()
	mi.name = chiave
	add_child(mi)
	t["mesh"] = mi
	if vista_2d:
		# plancia originale stesa sul tavolo
		mi.mesh = _mesh_terra(t["poligono"], t["uv"], QUOTA_2D)
		var mat2 := StandardMaterial3D.new()
		mat2.albedo_texture = load("res://assets/isole/isola_%s.webp" % t["lettera"].to_lower())
		mat2.roughness = 0.9
		mat2.emission_enabled = true
		mat2.emission = Color.BLACK
		mi.material_override = mat2
		t["materiale"] = mat2
		t["slot_h"] = t["slot"].map(func(_q): return QUOTA_2D)
		if t["terreno"] == "oceano":
			var bordo := MeshInstance3D.new()
			bordo.mesh = _mesh_bordo(t, 0.05)
			var mb := StandardMaterial3D.new()
			mb.albedo_color = Color(0.9, 0.97, 1.0, 0.9)
			mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mb.cull_mode = BaseMaterial3D.CULL_DISABLED
			bordo.material_override = mb
			mi.add_child(bordo)
		return
	if t["terreno"] == "oceano":
		t["materiale"] = null
		t["slot_h"] = t["slot"].map(func(_q): return 0.0)
		_segna_oceano(t, mi)
		return
	# il contorno si allarga un poco verso le terre vicine per chiudere il solco della plancia
	t["indice"] = terre.keys().find(chiave)
	var largo := Geometry2D.offset_polygon(t["poligono"], 0.035)
	if not largo.is_empty():
		t["poligono_mesh"] = largo[0]
	var slot: Array = t["slot"]
	t["piazzole"] = slot.slice(0, Terreno.PIAZZOLE)
	# il numero della terra su una piazzola in più, lontana dal centro
	var pos_num: Vector2 = slot[mini(slot.size() - 1, Terreno.PIAZZOLE)] if slot.size() > 1 else t["cuore"] + Vector2(0.2, 0.2)
	if slot.size() <= Terreno.PIAZZOLE:
		pos_num = _punto_libero(t)
	t["piazzole"].append(pos_num)
	mi.mesh = Terreno.costruisci_mesh(t)
	var mat := Terreno.materiale(t["terreno"])
	mi.material_override = mat
	t["materiale"] = mat
	t["slot_h"] = slot.map(func(q): return Terreno.altezza(t, q))
	mi.add_child(Terreno.vegetazione(t, hash(chiave)))
	if t["terreno"] == "palude":
		mi.add_child(Terreno.pozze(t))
	var lab := Label3D.new()
	lab.text = str(t["n"])
	lab.font_size = 96
	lab.pixel_size = 0.0022
	lab.modulate = Color(0.95, 0.9, 0.78)
	lab.outline_modulate = Color(0.18, 0.12, 0.06)
	lab.outline_size = 22
	lab.rotation = Vector3(-PI / 2, 0, 0)
	lab.position = Vector3(pos_num.x, Terreno.altezza(t, pos_num) + 0.012, pos_num.y)
	lab.double_sided = false
	mi.add_child(lab)
	# confine ben visibile anche fra due terre dello stesso tipo: filo chiaro con un orlo scuro
	var conf := MeshInstance3D.new()
	conf.mesh = _mesh_confine(t)
	var mc := StandardMaterial3D.new()
	mc.vertex_color_use_as_albedo = true
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mc.cull_mode = BaseMaterial3D.CULL_DISABLED
	mc.render_priority = 1
	conf.material_override = mc
	conf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(conf)


## Striscia sul terreno lungo il contorno della terra, verso l'interno: chiara sul confine,
## scura subito dentro. Due terre vicine la disegnano entrambe, e il filo chiaro sta al centro.
func _mesh_confine(t: Dictionary) -> ArrayMesh:
	var poli: PackedVector2Array = t["poligono"]
	var n := poli.size()
	var segno := 1.0 if Geometry2D.is_polygon_clockwise(poli) else -1.0
	var fasce := [[0.0, 0.018, Color(0.96, 0.9, 0.7, 0.9)], [0.018, 0.045, Color(0.16, 0.11, 0.06, 0.55)]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := poli[i]
		var b := poli[(i + 1) % n]
		var dir := (b - a).normalized()
		var nor := Vector2(-dir.y, dir.x) * segno
		var passi := maxi(1, int(a.distance_to(b) / 0.05))
		for k in passi:
			var p0 := a.lerp(b, float(k) / passi)
			var p1 := a.lerp(b, float(k + 1) / passi)
			# sulla costa non serve: lì il confine lo fa già il mare
			var m := (p0 + p1) * 0.5
			var sulla_costa := false
			for c in t["coste"]:
				if m.distance_to(Geometry2D.get_closest_point_to_segment(m, c[0], c[1])) < 0.03:
					sulla_costa = true
					break
			if sulla_costa:
				continue
			for f in fasce:
				var q := [p0 + nor * f[0], p1 + nor * f[0], p1 + nor * f[1], p0 + nor * f[1]]
				var v3 := q.map(func(v): return Vector3(v.x, _quota(t, v) + 0.012, v.y))
				st.set_color(f[2])
				for j in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(v3[j])
	return st.commit()


## Fra plance diverse i contorni non combaciano al millimetro: un fondo sotto le terre
## (terra erbosa in 3D, pergamena in 2D) chiude i solchi, senza allargarsi sul mare.
func _riempi_giunture() -> void:
	var g := 0.22
	var unite: Array = []
	for k in terre:
		if terre[k]["terreno"] == "oceano" and not vista_2d:
			continue
		var gonfio := Geometry2D.offset_polygon(terre[k]["poligono"], g)
		if gonfio.is_empty():
			continue
		var p: PackedVector2Array = gonfio[0]
		var cambiato := true
		while cambiato:
			cambiato = false
			for i in unite.size():
				var m := Geometry2D.merge_polygons(unite[i], p)
				var esterni := m.filter(func(x): return not Geometry2D.is_polygon_clockwise(x)) if m.size() > 1 else m
				if esterni.size() == 1:
					p = esterni[0]
					unite.remove_at(i)
					cambiato = true
					break
		unite.append(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.79, 0.62) if vista_2d else Color(0.2, 0.3, 0.12)
	mat.roughness = 1.0
	for u in unite:
		var ristretto := Geometry2D.offset_polygon(u, -g)
		for r in ristretto:
			if Geometry2D.is_polygon_clockwise(r):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh_superficie(r, 0.004 if vista_2d else 0.065)
			mi.material_override = mat
			add_child(mi)


## L'Oceano della plancia è un'area di gioco: acqua più chiara e turchese con un bordo
## di schiuma, così non si confonde con il mare aperto attorno all'isola.
func _segna_oceano(t: Dictionary, mi: MeshInstance3D) -> void:
	var velo := MeshInstance3D.new()
	# sopra le onde del mare e disegnato dopo di lui: si vede da qualsiasi inclinazione
	velo.mesh = _mesh_superficie(t["poligono"], 0.03)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.62, 0.66, 0.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.render_priority = 2
	m.no_depth_test = false
	velo.material_override = m
	velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(velo)
	var bordo := MeshInstance3D.new()
	bordo.mesh = _mesh_bordo(t, 0.05)
	bordo.position.y = 0.01
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.85, 0.95, 0.97, 0.75)
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.render_priority = 3
	mb.cull_mode = BaseMaterial3D.CULL_DISABLED
	bordo.material_override = mb
	mi.add_child(bordo)
	var lab := Label3D.new()
	lab.text = "OCEANO"
	lab.font_size = 72
	lab.pixel_size = 0.0028
	lab.modulate = Color(0.85, 0.95, 0.97, 0.85)
	lab.outline_modulate = Color(0.05, 0.2, 0.28, 0.8)
	lab.outline_size = 16
	lab.rotation = Vector3(-PI / 2, 0, 0)
	lab.position = Vector3(t["cuore"].x, 0.045, t["cuore"].y)
	lab.render_priority = 4
	mi.add_child(lab)


## Punto interno lontano dalle piazzole (terre piccole).
func _punto_libero(t: Dictionary) -> Vector2:
	var poli: PackedVector2Array = t["poligono"]
	var migliore: Vector2 = t["cuore"]
	var best := -1.0
	for i in 60:
		var q: Vector2 = t["cuore"] + Vector2.from_angle(i * 0.7) * (0.1 + i * 0.012)
		if not Geometry2D.is_point_in_polygon(q, poli):
			continue
		var d := _distanza_bordo(q, poli)
		for pz in t["piazzole"]:
			d = minf(d, q.distance_to(pz) * 0.8)
		if d > best:
			best = d
			migliore = q
	return migliore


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
	var passo := 0.42
	var punti: Array = []
	var y := bb.position.y + passo * 0.5
	var riga := 0
	while y < bb.end.y:
		var x := bb.position.x + passo * (0.5 if riga % 2 == 0 else 1.0)
		while x < bb.end.x:
			var q := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(q, poli) and _distanza_bordo(q, poli) > 0.2:
				punti.append(q)
			x += passo
		y += passo * 0.87
		riga += 1
	punti.sort_custom(func(a, b): return a.distance_squared_to(cuore) < b.distance_squared_to(cuore))
	if punti.is_empty():
		punti.append(cuore)
	# i primi posti vanno a Città e Villaggi: li scelgo distanti fra loro, così gli edifici
	# grandi non si sovrappongono; poi il resto in ordine di vicinanza al centro
	var scelti: Array = [punti.pop_front()]
	for _k in 2:
		var migliore := -1
		var lontano := -1
		var dl := -1.0
		for j in punti.size():
			var dm := INF
			for q in scelti:
				dm = minf(dm, punti[j].distance_to(q))
			if dm >= 0.82 and migliore < 0:
				migliore = j
			if dm > dl:
				dl = dm
				lontano = j
		if migliore < 0:
			migliore = lontano
		if migliore < 0:
			break
		scelti.append(punti[migliore])
		punti.remove_at(migliore)
	return scelti + punti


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
	var h: float = t["slot_h"][i % s.size()] if t.has("slot_h") else t["altezza"]
	return Vector3(p.x, h + extra, p.y)


## Punto del tavolo da coordinate normalizzate (spigoli delle terre), appoggiato al terreno più alto lì intorno.
func punto_tavolo(n: Vector2) -> Vector3:
	var w := _mondo(n)
	var h := 0.0
	for k in terre:
		var t: Dictionary = terre[k]
		if t["terreno"] == "oceano":
			continue
		var poli: PackedVector2Array = t["poligono"]
		var vicino := Geometry2D.is_point_in_polygon(w, poli)
		if not vicino:
			for i in poli.size():
				var q := Geometry2D.get_closest_point_to_segment(w, poli[i], poli[(i + 1) % poli.size()])
				if q.distance_to(w) < 0.25:
					vicino = true
					break
		if vicino:
			h = maxf(h, _quota(t, w))
	return Vector3(w.x, h + 0.01, w.y)


func centro(chiave: String) -> Vector3:
	var t: Dictionary = terre[chiave]
	return Vector3(t["cuore"].x, t["altezza"], t["cuore"].y)


## Bagliore temporaneo della terra (danno, bersaglio, selezione).
func lampeggia(chiave: String, colore: Color, durata := 0.6) -> Tween:
	var mat = terre[chiave].get("materiale")
	var tw := create_tween()
	if mat == null:
		tw.tween_interval(durata)
		return tw
	if mat is StandardMaterial3D:
		tw.tween_property(mat, "emission", colore, durata * 0.35)
		tw.tween_property(mat, "emission", Color.BLACK, durata * 0.65)
		return tw
	var c := Vector3(colore.r, colore.g, colore.b)
	tw.tween_method(func(v): mat.set_shader_parameter("bagliore", v), Vector3.ZERO, c, durata * 0.35)
	tw.tween_method(func(v): mat.set_shader_parameter("bagliore", v), c, Vector3.ZERO, durata * 0.65)
	return tw


## Inondazione: l'acqua entra dalla costa (o dal punto indicato), copre la terra e si ritira.
func inonda(chiave: String, origine: Vector2, durata := 2.4) -> Tween:
	var t: Dictionary = terre[chiave]
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_superficie(t["poligono"], t["altezza"] + 0.07)
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_ACQUA
	sm.set_shader_parameter("inondazione", true)
	sm.set_shader_parameter("torbida", 0.3)
	sm.set_shader_parameter("origine", origine)
	var r := 0.0
	for p in t["poligono"]:
		r = maxf(r, origine.distance_to(p))
	sm.set_shader_parameter("raggio_max", r)
	sm.set_shader_parameter("progresso", 0.0)
	mi.material_override = sm
	mi.add_to_group("acque_inondazione")
	add_child(mi)
	mi.position.y = -0.06
	var tw := create_tween()
	tw.tween_property(mi, "position:y", 0.0, durata * 0.45).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v): sm.set_shader_parameter("progresso", v), 0.0, 1.0, durata * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(durata * 0.25)
	tw.tween_method(func(v): sm.set_shader_parameter("progresso", v), 1.0, 0.0, durata * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
	return tw


## Abissi: la terra sprofonda e il mare la copre per sempre (l'acqua sale e resta).
func sommergi(chiave: String, durata := 2.6) -> Tween:
	var t: Dictionary = terre[chiave]
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_superficie(t["poligono"], t["altezza"] + 0.09)
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_ACQUA
	sm.set_shader_parameter("inondazione", true)
	sm.set_shader_parameter("torbida", 0.15)
	var origine := punto_costa(chiave)
	sm.set_shader_parameter("origine", origine)
	var r := 0.0
	for p in t["poligono"]:
		r = maxf(r, origine.distance_to(p))
	sm.set_shader_parameter("raggio_max", r)
	sm.set_shader_parameter("progresso", 0.0)
	mi.material_override = sm
	mi.add_to_group("acque_inondazione")
	add_child(mi)
	mi.position.y = -0.08
	var tw := create_tween()
	tw.tween_property(mi, "position:y", 0.0, maxf(0.01, durata) * 0.6).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v): sm.set_shader_parameter("progresso", v), 0.0, 1.0, maxf(0.01, durata)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tw


func togli_acque() -> void:
	for n in get_tree().get_nodes_in_group("acque_inondazione"):
		n.queue_free()
	for k in terre:
		var mt = terre[k].get("materiale")
		if mt is ShaderMaterial:
			mt.set_shader_parameter("bagliore", Vector3.ZERO)
		elif mt is StandardMaterial3D:
			mt.emission = Color.BLACK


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


## Punto da cui arriva il mare: per le terre costiere il punto della loro costa più vicino
## al centro della terra (l'acqua entra dal mare verso l'interno); per le terre interne
## il punto di costa più vicino di tutta l'isola.
func punto_costa(chiave: String) -> Vector2:
	var t: Dictionary = terre[chiave]
	var c: Vector2 = t["cuore"]
	var segmenti: Array = t.get("coste", [])
	if segmenti.is_empty():
		for k in terre:
			segmenti += terre[k].get("coste", [])
	var migliore := c
	var dm := INF
	for s in segmenti:
		var q := Geometry2D.get_closest_point_to_segment(c, s[0], s[1])
		var d := q.distance_squared_to(c)
		if d < dm:
			dm = d
			migliore = q
	if dm < INF:
		return migliore
	return _punto_costa_oceano(chiave)


func _punto_costa_oceano(chiave: String) -> Vector2:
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


## Terra sotto un punto dello schermo ("" se nessuna).
func terra_sotto(cam: Camera3D, pos: Vector2) -> String:
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	var migliore := ""
	for chiave in terre.keys():
		var t: Dictionary = terre[chiave]
		var h: float = t["altezza"]
		if absf(d.y) < 0.0001:
			continue
		var k := (h - o.y) / d.y
		if k < 0:
			continue
		var p := o + d * k
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), t["poligono"]):
			if migliore == "" or h > terre[migliore]["altezza"]:
				migliore = chiave
	return migliore


var _evidenziate: Dictionary = {}    # chiave -> MeshInstance3D del bordo luminoso
var _mat_bordo: StandardMaterial3D
var _tempo := 0.0


## Evidenzia le terre selezionabili con un bordo luminoso che pulsa (niente sbiancamento).
func evidenzia(chiavi: Array, colore: Color = Color(1.0, 0.8, 0.3)) -> void:
	togli_evidenza()
	_mat_bordo = StandardMaterial3D.new()
	_mat_bordo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_bordo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_bordo.albedo_color = colore
	_mat_bordo.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in chiavi:
		if not terre.has(k):
			continue
		var t: Dictionary = terre[k]
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh_bordo(t, 0.1)
		mi.material_override = _mat_bordo
		add_child(mi)
		_evidenziate[k] = mi


func _mesh_bordo(t: Dictionary, larghezza: float) -> ArrayMesh:
	var poli: PackedVector2Array = t["poligono"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poli.size()
	var segno := 1.0 if Geometry2D.is_polygon_clockwise(poli) else -1.0
	# una striscia stretta verso l'interno per ogni lato del contorno
	for i in n:
		var a := poli[i]
		var b := poli[(i + 1) % n]
		var dir := (b - a).normalized()
		var nor := Vector2(-dir.y, dir.x) * segno * larghezza
		var a2 := a + nor
		var b2 := b + nor
		for v in [a, b, b2, a, b2, a2]:
			st.add_vertex(Vector3(v.x, _quota(t, v) + 0.03, v.y))
	return st.commit()


## Quota del terreno in un punto qualsiasi del mondo (pezzi che camminano da una terra all'altra).
func quota_mondo(p: Vector2) -> float:
	if vista_2d:
		return QUOTA_2D
	for k in terre:
		var t: Dictionary = terre[k]
		if t["terreno"] != "oceano" and Geometry2D.is_point_in_polygon(p, t["poligono"]):
			return _quota(t, p)
	return 0.0


## Quota del terreno in un punto della terra (per pezzi, bordi ed effetti).
func quota(chiave: String, p: Vector2) -> float:
	return _quota(terre[chiave], p)


func _quota(t: Dictionary, p: Vector2) -> float:
	if vista_2d:
		return QUOTA_2D
	if t["terreno"] == "oceano":
		return 0.0
	return maxf(0.005, Terreno.altezza(t, p))


func togli_evidenza() -> void:
	for k in _evidenziate.keys():
		_evidenziate[k].queue_free()
	_evidenziate.clear()


func _process(delta: float) -> void:
	_tempo += delta
	if _mat_bordo and not _evidenziate.is_empty():
		_mat_bordo.albedo_color.a = 0.55 + 0.4 * sin(_tempo * 4.0)
