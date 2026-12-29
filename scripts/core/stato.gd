class_name Stato
extends RefCounted
## Stato puro della partita (nessun nodo grafico).

const SALUTE := {"esploratore": 1, "villaggio": 2, "citta": 3, "dahan": 2}
const DANNO_INFLITTO := {"esploratore": 1, "villaggio": 2, "citta": 3}
const INVASORI := ["esploratore", "villaggio", "citta"]

## chiave "A3" -> {chiave, isola, n, terreno, costiera, adiacenti:Array[String]}
var terre: Dictionary = {}
## id -> {id, tipo, terra, danno, spirito}
var pezzi: Dictionary = {}
var prossimo_id: int = 1

var paura: int = 0
var paura_per_carta: int = 4
var carte_paura_guadagnate: int = 0
var flagello_carta: int = 2
var isola_flagellata: bool = false
var difese: Dictionary = {}
var energia: Dictionary = {}
var turno: int = 1
var sconfitta: String = ""


func carica_isole(dati_isole: Dictionary, lettere: Array) -> void:
	terre.clear()
	for lettera in lettere:
		var isola: Dictionary = dati_isole[lettera]
		for t in isola["terre"]:
			var chiave := "%s%d" % [lettera, int(t["n"])]
			var adiacenti: Array[String] = []
			for a in t["adiacenti"]:
				adiacenti.append("%s%d" % [lettera, int(a)])
			terre[chiave] = {
				"chiave": chiave, "isola": lettera, "n": int(t["n"]),
				"terreno": t["terreno"], "costiera": bool(t["costiera"]),
				"adiacenti": adiacenti,
			}


func e_oceano(chiave: String) -> bool:
	return terre[chiave]["terreno"] == "oceano"


func pezzi_in(terra: String, tipo: String = "") -> Array:
	var r: Array = []
	for p in pezzi.values():
		if p["terra"] == terra and (tipo == "" or p["tipo"] == tipo):
			r.append(p)
	r.sort_custom(func(a, b): return a["id"] < b["id"])
	return r


func conta(terra: String, tipo: String) -> int:
	return pezzi_in(terra, tipo).size()


func invasori_in(terra: String) -> Array:
	var r: Array = []
	for t in INVASORI:
		r.append_array(pezzi_in(terra, t))
	return r


func terre_di_terreno(terreno: String) -> Array:
	var r: Array = []
	for k in terre.keys():
		if terre[k]["terreno"] == terreno:
			r.append(k)
	r.sort()
	return r


func salute_residua(p: Dictionary) -> int:
	return int(SALUTE.get(p["tipo"], 1)) - int(p.get("danno", 0))
