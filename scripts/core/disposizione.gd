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


static func trasformazioni(n: int) -> Array:
	var r: Array = [Transform2D.IDENTITY]
	if n >= 2:
		r.append(Transform2D(Vector2(-1, 0), Vector2(0, -1), CENTRO * 2.0 + SCARTO_2))
	if n >= 3:
		r.append(Transform2D(Vector2(-1, 0), Vector2(0, -1), CENTRO * 2.0 + SCARTO_3))
	if n >= 4:
		r.append(Transform2D(Vector2(1, 0), Vector2(0, 1), SCARTO_4))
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
	if lettere.size() < 2:
		return
	var xfs := trasformazioni(lettere.size())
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
			if p.distance_to(q) < TOLLERANZA:
				contatti += 1
				if contatti >= 3:
					return true
				break
	return false
