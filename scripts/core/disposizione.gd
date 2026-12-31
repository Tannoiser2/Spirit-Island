class_name Disposizione
extends RefCounted
## Disposizione delle plance sul tavolo (coordinate normalizzate sulla larghezza della plancia)
## e terre confinanti tra plance diverse, calcolate dalla geometria.
## 1 giocatore: una plancia. 2 giocatori: la seconda ruotata di 180 gradi e incastrata
## lungo il lato interno, come nella disposizione ufficiale. 3 e 4 giocatori: le altre plance
## si incastrano sopra la coppia, sfalsate, con il loro Oceano sempre verso l'esterno
## (posizioni trovate con la geometria dei contorni: terre a contatto, mai l'Oceano).

const CENTRO := Vector2(0.4643, 0.3333)
const SCARTO_2 := Vector2(0.74, 0.01)
const SCARTO_3 := Vector2(0.41, -0.57)    # terza plancia: ruotata come la seconda
const SCARTO_4 := Vector2(-0.32, -0.59)   # quarta plancia: come la prima
const TOLLERANZA := 0.009
## «Il Grande Fiume»: plance una sotto l'altra, con l'Oceano (il fiume) tutto a ovest.
const PASSO_FIUME := 0.586
static var modo := ""
## Mappa tematica: plance per numero di giocatori, nell'ordine del regolamento
## (1: Nordest; 2: Ovest ed Est; 3: più Nordest; 4: più Nordovest; con Jagged Earth Sudest e Sudovest).
const TEMATICHE := {1: ["Q"], 2: ["O", "X"], 3: ["O", "X", "Q"], 4: ["O", "X", "P", "Q"], 5: ["O", "X", "P", "Q", "V"], 6: ["O", "X", "P", "Q", "V", "U"]}


static func tematica(lettere: Array) -> bool:
	return not lettere.is_empty() and Dati.isole.has(lettere[0]) and bool(Dati.isole[lettere[0]].get("tematica", false))


static func trasformazioni(n: int, lettere: Array = []) -> Array:
	if tematica(lettere):
		# plance tematiche: ognuna al suo posto fisso, senza rotazioni
		var t: Array = []
		for l in lettere:
			var p: Array = Dati.isole[l]["posizione"]
			t.append(Transform2D(Vector2(1, 0), Vector2(0, 1), Vector2(p[0], p[1])))
		return t
	var r: Array = [Transform2D.IDENTITY]
	if modo == "fiume":
		for i in range(1, n):
			r.append(Transform2D(Vector2(1, 0), Vector2(0, 1), Vector2(0, PASSO_FIUME * i)))
		return r
	if n >= 2:
		r.append(Transform2D(Vector2(-1, 0), Vector2(0, -1), CENTRO * 2.0 + SCARTO_2))
	if n >= 3:
		r.append(Transform2D(Vector2(-1, 0), Vector2(0, -1), CENTRO * 2.0 + SCARTO_3))
	if n >= 4:
		r.append(Transform2D(Vector2(1, 0), Vector2(0, 1), SCARTO_4))
	# Jagged Earth, 5 e 6 giocatori: simmetriche della terza e della quarta rispetto al centro della coppia,
	# cioè incastrate sotto la coppia con l'Oceano verso l'esterno
	if n >= 5:
		r.append(Transform2D(Vector2(1, 0), Vector2(0, 1), SCARTO_2 - SCARTO_3))
	if n >= 6:
		r.append(Transform2D(Vector2(-1, 0), Vector2(0, -1), CENTRO * 2.0 + SCARTO_2 - SCARTO_4))
	return r


static func poligono(dati_isole: Dictionary, lettera: String, n: int, xf: Transform2D) -> PackedVector2Array:
	for t in dati_isole[lettera]["terre"]:
		if int(t["n"]) == n:
			var p := PackedVector2Array()
			for v in t["poligono"]:
				p.append(xf * Vector2(v[0], v[1]))
			return p
	return PackedVector2Array()


## Aggiunge allo stato le adiacenze tra terre di plance diverse.
static func collega(st: Stato, dati_isole: Dictionary, lettere: Array) -> void:
	var xfs := trasformazioni(lettere.size(), lettere)
	# posizione di ogni terra sul tavolo e terre sul bordo est della loro plancia
	for i in lettere.size():
		for t in dati_isole[lettere[i]]["terre"]:
			var k := "%s%d" % [lettere[i], int(t["n"])]
			if not st.terre.has(k):
				continue
			var c: Vector2 = xfs[i] * Vector2(t["cuore"][0], t["cuore"][1])
			st.terre[k]["pos"] = [c.x, c.y]
			var max_x := 0.0
			for v in t["poligono"]:
				max_x = maxf(max_x, float(v[0]))
			st.terre[k]["est"] = t["terreno"] != "oceano" and max_x > 0.95
	if lettere.size() < 2:
		return
	if tematica(lettere):
		# confini tra plance tematiche già noti dai dati (le terre sconfinano sulle plance vicine)
		for l in lettere:
			for t in dati_isole[l]["terre"]:
				var k := "%s%d" % [l, int(t["n"])]
				for e in t.get("esterne", []):
					if st.terre.has(e) and not e in st.terre[k]["adiacenti"]:
						st.terre[k]["adiacenti"].append(e)
						if not k in st.terre[e]["adiacenti"]:
							st.terre[e]["adiacenti"].append(k)
		return
	var poli := {}
	for i in lettere.size():
		for t in dati_isole[lettere[i]]["terre"]:
			if t["terreno"] == "oceano":
				continue
			poli["%s%d" % [lettere[i], int(t["n"])]] = poligono(dati_isole, lettere[i], int(t["n"]), xfs[i])
	var chiavi := poli.keys()
	for a in chiavi.size():
		for b in range(a + 1, chiavi.size()):
			var ka: String = chiavi[a]
			var kb: String = chiavi[b]
			if ka.substr(0, 1) == kb.substr(0, 1):
				continue
			if _vicini(poli[ka], poli[kb]):
				if not kb in st.terre[ka]["adiacenti"]:
					st.terre[ka]["adiacenti"].append(kb)
				if not ka in st.terre[kb]["adiacenti"]:
					st.terre[kb]["adiacenti"].append(ka)


static func _vicini(pa: PackedVector2Array, pb: PackedVector2Array) -> bool:
	var contatti := 0
	for p in pa:
		for i in pb.size():
			var q := Geometry2D.get_closest_point_to_segment(p, pb[i], pb[(i + 1) % pb.size()])
			if p.distance_to(q) < (TOLLERANZA * 1.8 if modo == "fiume" else TOLLERANZA):
				contatti += 1
				if contatti >= 3:
					return true
				break
	return false
