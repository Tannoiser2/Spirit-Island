class_name Terreno
extends RefCounted
## Rilievo realistico delle terre: montagne con picchi rocciosi, giungle collinose e fitte di alberi,
## paludi con pozze d'acqua e canneti, deserti a dune. Le prime caselle di ogni terra restano piane
## («piazzole») per Città, Villaggi, Dahan e Presenze. Verso il mare il terreno scende in spiaggia.

const LIVELLO_BORDO := 0.09
const QUOTA_PIAZZOLA := {"montagna": 0.15, "giungla": 0.12, "palude": 0.085, "deserto": 0.11}
const PIAZZOLE := 8
const LIVELLO_POZZE := 0.064

const SHADER := preload("res://scripts/vista/terreno.gdshader")
const SHADER_ACQUA := preload("res://scripts/vista/acqua.gdshader")
const ALBERI := ["res://assets/modelli/natura/albero_a.glb", "res://assets/modelli/natura/albero_b.glb"]

static var _rumore: FastNoiseLite
static var _rumore2: FastNoiseLite
static var _tex: NoiseTexture2D
static var _tex_fine: NoiseTexture2D
static var _mesh_alberi: Array = []
static var _mesh_canne: Mesh
static var _mesh_roccia: Mesh
static var _mesh_cespuglio: Mesh


static func _prepara() -> void:
	if _rumore != null:
		return
	_rumore = FastNoiseLite.new()
	_rumore.seed = 7
	_rumore.frequency = 0.9
	_rumore.fractal_octaves = 4
	_rumore2 = FastNoiseLite.new()
	_rumore2.seed = 31
	_rumore2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rumore2.frequency = 1.6
	_rumore2.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_rumore2.fractal_octaves = 4
	_tex = NoiseTexture2D.new()
	_tex.seamless = true
	_tex.width = 512
	_tex.height = 512
	var nl := FastNoiseLite.new()
	nl.frequency = 0.012
	nl.fractal_octaves = 5
	_tex.noise = nl
	_tex_fine = NoiseTexture2D.new()
	_tex_fine.seamless = true
	_tex_fine.width = 256
	_tex_fine.height = 256
	var nf := FastNoiseLite.new()
	nf.frequency = 0.06
	nf.fractal_octaves = 3
	_tex_fine.noise = nf


# ---------------------------------------------------------------- quota

## Distanza dal contorno della terra.
static func _d_bordo(p: Vector2, poli: PackedVector2Array) -> float:
	var m := INF
	var n := poli.size()
	for i in n:
		var c := Geometry2D.get_closest_point_to_segment(p, poli[i], poli[(i + 1) % n])
		m = minf(m, p.distance_squared_to(c))
	return sqrt(m)


static func _d_segmenti(p: Vector2, seg: Array) -> float:
	var m := INF
	for s in seg:
		var c := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		m = minf(m, p.distance_squared_to(c))
	return sqrt(m)


## Quota del terreno nel punto p della terra t.
static func altezza(t: Dictionary, p: Vector2) -> float:
	_prepara()
	var tipo: String = t["terreno"]
	var db := _d_bordo(p, t["poligono"])
	var e := smoothstep(0.02, 0.4, db)
	var n := _rumore.get_noise_2dv(p)
	var hi := 0.0
	match tipo:
		"montagna":
			# massiccio che cresce verso l'interno della terra, con creste e picchi ben visibili
			var r := clampf(_rumore2.get_noise_2dv(p * 0.55) * 0.5 + 0.5, 0.0, 1.0)
			var cresta := 1.0 - absf(_rumore2.get_noise_2dv(p * 1.6 + Vector2(7.3, 2.1)))
			var massa := smoothstep(0.06, 0.55, db)
			hi = 0.14 + massa * (0.34 + 0.55 * pow(r, 1.3) + 0.26 * pow(cresta, 2.2)) + n * 0.05
		"giungla":
			hi = 0.115 + n * 0.045
		"palude":
			hi = 0.06 + n * 0.035
		_:
			hi = 0.10 + 0.03 * sin(p.dot(Vector2(3.1, 1.7)) * 3.0 + n * 4.0) + n * 0.015
	var lb := LIVELLO_BORDO + 0.003 * float(int(t.get("indice", 0)) % 4)
	var h := lerpf(lb, hi, e)
	if not t["coste"].is_empty():
		var dc := _d_segmenti(p, t["coste"])
		h = lerpf(-0.05, h, smoothstep(0.0, 0.32, dc))
	# piazzole piane per i pezzi
	var hp: float = QUOTA_PIAZZOLA.get(tipo, 0.1)
	var w := 0.0
	var piaz: Array = t["piazzole"]
	for i in piaz.size():
		# le prime tre sono i posti di Città e Villaggi: piazzole più larghe
		var r0 := 0.3 if i < 3 else 0.17
		w = maxf(w, 1.0 - smoothstep(r0, r0 + 0.13, p.distance_to(piaz[i])))
	return lerpf(h, hp, w)


# ---------------------------------------------------------------- mesh

static func costruisci_mesh(t: Dictionary) -> ArrayMesh:
	_prepara()
	var poli: PackedVector2Array = t.get("poligono_mesh", t["poligono"])
	var punti := PackedVector2Array()
	var n := poli.size()
	# contorno infittito
	for i in n:
		var a := poli[i]
		var b := poli[(i + 1) % n]
		var passi := maxi(1, int(a.distance_to(b) / 0.04))
		for k in passi:
			punti.append(a.lerp(b, float(k) / passi))
	# griglia interna
	var bb := Rect2(poli[0], Vector2.ZERO)
	for v in poli:
		bb = bb.expand(v)
	var passo := 0.05
	var y := bb.position.y + passo * 0.5
	var riga := 0
	while y < bb.end.y:
		var x := bb.position.x + passo * (0.5 if riga % 2 == 0 else 1.0)
		while x < bb.end.x:
			var q := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(q, poli) and _d_bordo(q, poli) > 0.022:
				punti.append(q)
			x += passo
		y += passo * 0.866
		riga += 1
	var tri := Geometry2D.triangulate_delaunay(punti)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in punti:
		var db := _d_bordo(p, t["poligono"]) if Geometry2D.is_point_in_polygon(p, t["poligono"]) else 0.0
		st.set_color(Color(1.0 - smoothstep(0.0, 0.03, db), 0, 0))
		st.add_vertex(Vector3(p.x, altezza(t, p), p.y))
	for i in range(0, tri.size(), 3):
		var c := (punti[tri[i]] + punti[tri[i + 1]] + punti[tri[i + 2]]) / 3.0
		if not Geometry2D.is_point_in_polygon(c, poli):
			continue
		# orientamento verso l'alto
		var a := punti[tri[i]]
		var b := punti[tri[i + 1]]
		var d := punti[tri[i + 2]]
		if (b - a).cross(d - a) < 0:
			st.add_index(tri[i])
			st.add_index(tri[i + 2])
			st.add_index(tri[i + 1])
		else:
			st.add_index(tri[i])
			st.add_index(tri[i + 1])
			st.add_index(tri[i + 2])
	st.generate_normals()
	return st.commit()


static func materiale(tipo: String) -> ShaderMaterial:
	_prepara()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tipo", {"montagna": 0, "giungla": 1, "palude": 2, "deserto": 3}.get(tipo, 1))
	m.set_shader_parameter("rumore", _tex)
	m.set_shader_parameter("rumore_fine", _tex_fine)
	return m


# ---------------------------------------------------------------- vegetazione e rocce

static func _carica_mesh(percorso: String) -> Mesh:
	var sc: PackedScene = load(percorso)
	var n := sc.instantiate()
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = mi.mesh.duplicate()
	# la base del modello a quota 0 e altezza 1
	var aabb := mesh.get_aabb()
	var st := SurfaceTool.new()
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		st.create_from(mesh, s)
		var arr := st.commit_to_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var k := 1.0 / maxf(0.001, aabb.size.y)
		for i in v.size():
			var q: Vector3 = v[i]
			v[i] = Vector3((q.x - aabb.get_center().x) * k, (q.y - aabb.position.y) * k, (q.z - aabb.get_center().z) * k)
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := mesh.surface_get_material(s)
		if mat == null:
			mat = mi.get_active_material(s)
		out.surface_set_material(s, mat)
	n.free()
	return out


static func _prepara_mesh_natura() -> void:
	if not _mesh_alberi.is_empty():
		return
	for a in ALBERI:
		_mesh_alberi.append(_carica_mesh(a))
	_mesh_canne = _crea_canne()
	_mesh_roccia = _crea_roccia()
	_mesh_cespuglio = _crea_cespuglio()


## Ciuffo di canne palustri: lame sottili inclinate.
static func _crea_canne() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf() * 0.25
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var alto := base + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.7, 1.0), rng.randf_range(-0.2, 0.2))
		var lato := Vector3(cos(a + 1.57), 0, sin(a + 1.57)) * 0.035
		var col := Color(0.42, 0.48, 0.2).lerp(Color(0.6, 0.55, 0.3), rng.randf())
		st.set_color(col)
		for v in [base - lato, base + lato, alto, base + lato, base - lato, alto]:
			st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m


## Roccia: sfera bitorzoluta e appiattita.
static func _crea_roccia() -> Mesh:
	var sf := SphereMesh.new()
	sf.radius = 0.5
	sf.height = 1.0
	sf.radial_segments = 10
	sf.rings = 6
	var st := SurfaceTool.new()
	st.create_from(sf, 0)
	var arr := st.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nl := FastNoiseLite.new()
	nl.frequency = 2.2
	for i in v.size():
		var q: Vector3 = v[i]
		var k := 1.0 + nl.get_noise_3dv(q * 1.7) * 0.45
		v[i] = Vector3(q.x * k, maxf(0.0, q.y + 0.15) * k * 0.7, q.z * k)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = null
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		st2.add_vertex(v[i])
	st2.generate_normals()
	var m := st2.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.4, 0.37)
	mat.roughness = 1.0
	m.surface_set_material(0, mat)
	return m


static func _crea_cespuglio() -> Mesh:
	var sf := SphereMesh.new()
	sf.radius = 0.5
	sf.height = 0.7
	sf.radial_segments = 8
	sf.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.38, 0.2)
	mat.roughness = 1.0
	sf.material = mat
	return sf


static func _multi(mesh: Mesh, trasf: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = trasf.size()
	for i in trasf.size():
		mm.set_instance_transform(i, trasf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi


## Punti sparsi nella terra, lontani dai bordi e dalle piazzole.
## Su iPad e telefoni meno vegetazione: stessa resa, metà degli oggetti da disegnare.
static func mobile() -> bool:
	return OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile")


static func fattore_densita() -> float:
	return 0.55 if mobile() else 1.0


static func _punti(t: Dictionary, densita: float, rng: RandomNumberGenerator, filtro: Callable = Callable()) -> Array:
	var poli: PackedVector2Array = t["poligono"]
	var bb := Rect2(poli[0], Vector2.ZERO)
	for v in poli:
		bb = bb.expand(v)
	var quanti := int(bb.get_area() * densita * fattore_densita())
	var r: Array = []
	for i in quanti:
		var q := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		# lontano dai confini: fra due foreste resta un corridoio dove si vede la linea
		if not Geometry2D.is_point_in_polygon(q, poli) or _d_bordo(q, poli) < 0.11:
			continue
		var libero := true
		var piaz: Array = t["piazzole"]
		for j in piaz.size():
			if q.distance_to(piaz[j]) < (0.42 if j < 3 else 0.25):
				libero = false
				break
		if not libero:
			continue
		var h := altezza(t, q)
		if h < 0.03:
			continue
		if filtro.is_valid() and not filtro.call(q, h):
			continue
		r.append(Vector3(q.x, h, q.y))
	return r


static func _tr(p: Vector3, scala: float, rng: RandomNumberGenerator, piatto := 1.0) -> Transform3D:
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(scala, scala * piatto, scala))
	return Transform3D(b, p - Vector3(0, 0.01, 0))


static func vegetazione(t: Dictionary, seme: int) -> Node3D:
	_prepara_mesh_natura()
	var radice := Node3D.new()
	radice.name = "Vegetazione"
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var alberi: Array = [[], []]
	var rocce: Array = []
	var canne: Array = []
	var cespugli: Array = []
	match t["terreno"]:
		"giungla":
			for p in _punti(t, 95.0, rng):
				alberi[rng.randi() % 2].append(_tr(p, rng.randf_range(0.2, 0.32), rng))
			for p in _punti(t, 40.0, rng):
				cespugli.append(_tr(p, rng.randf_range(0.05, 0.09), rng))
		"palude":
			for p in _punti(t, 160.0, rng, func(_q, h): return h > LIVELLO_POZZE - 0.01):
				canne.append(_tr(p, rng.randf_range(0.06, 0.11), rng))
			for p in _punti(t, 6.0, rng, func(_q, h): return h > LIVELLO_POZZE + 0.005):
				alberi[1].append(_tr(p, rng.randf_range(0.18, 0.26), rng))
		"montagna":
			for p in _punti(t, 22.0, rng, func(_q, h): return h < 0.24):
				alberi[0].append(_tr(p, rng.randf_range(0.16, 0.24), rng))
			for p in _punti(t, 30.0, rng):
				rocce.append(_tr(p, rng.randf_range(0.04, 0.1), rng))
		_:
			for p in _punti(t, 10.0, rng):
				rocce.append(_tr(p, rng.randf_range(0.03, 0.07), rng))
			for p in _punti(t, 10.0, rng):
				cespugli.append(_tr(p, rng.randf_range(0.04, 0.07), rng, 0.8))
	for i in 2:
		if not alberi[i].is_empty():
			var mmi := _multi(_mesh_alberi[i], alberi[i])
			var mat: Material = _mesh_alberi[i].surface_get_material(0)
			if mat is StandardMaterial3D:
				var m2: StandardMaterial3D = mat.duplicate()
				m2.albedo_color = Color(0.62, 0.72, 0.55) if i == 1 else Color(0.78, 0.85, 0.72)
				m2.roughness = 0.95
				mmi.material_override = m2
			radice.add_child(mmi)
	if not rocce.is_empty():
		radice.add_child(_multi(_mesh_roccia, rocce))
	if not canne.is_empty():
		radice.add_child(_multi(_mesh_canne, canne))
	if not cespugli.is_empty():
		radice.add_child(_multi(_mesh_cespuglio, cespugli))
	return radice


## Pozze d'acqua della palude: un velo d'acqua alla quota delle conche.
static func pozze(t: Dictionary) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poli: PackedVector2Array = t["poligono"]
	for parte in Geometry2D.decompose_polygon_in_convex(poli):
		for k in Geometry2D.triangulate_polygon(parte):
			st.add_vertex(Vector3(parte[k].x, LIVELLO_POZZE, parte[k].y))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_ACQUA
	sm.set_shader_parameter("inondazione", false)
	sm.set_shader_parameter("scala_onde", 3.0)
	sm.set_shader_parameter("schiuma_mare", 0.0)
	sm.set_shader_parameter("colore_profondo", Color(0.12, 0.2, 0.16, 0.9))
	sm.set_shader_parameter("colore_chiaro", Color(0.3, 0.38, 0.3, 0.85))
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
