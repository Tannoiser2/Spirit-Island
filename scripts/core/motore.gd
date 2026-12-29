class_name Motore
extends RefCounted
## Motore delle regole del gioco base. Ogni cambiamento passa da `applica()`
## che registra l'evento (LOG / replay) e lo segnala alla vista.

signal evento_applicato(e: Evento)

const ORDINE_UCCISIONE := ["citta", "villaggio", "esploratore"]

var stato := Stato.new()
var registro: Array = []          # eventi in forma di dizionario (LOG scaricabile)
var giocatori: int = 1


func avvia(dati_isole: Dictionary, lettere: Array) -> void:
	giocatori = lettere.size()
	stato = Stato.new()
	stato.carica_isole(dati_isole, lettere)
	stato.paura_per_carta = 4 * giocatori
	stato.flagello_carta = 2 * giocatori + 1
	registro.clear()
	for lettera in lettere:
		for t in dati_isole[lettera]["terre"]:
			var chiave := "%s%d" % [lettera, int(t["n"])]
			for pezzo in t["preparazione"]:
				if pezzo.begins_with("bc_"):
					continue
				if pezzo == "flagello":
					_aggiungi_flagello_da_scatola(chiave)
				else:
					aggiungi(pezzo, chiave)


# ---------------------------------------------------------------- primitivi

func applica(e: Evento) -> void:
	var d := e.dati
	match e.tipo:
		Evento.Tipo.AGGIUNGI:
			stato.pezzi[d["id"]] = {"id": d["id"], "tipo": d["tipo"], "terra": d["terra"],
				"danno": 0, "spirito": d.get("spirito", "")}
		Evento.Tipo.RIMUOVI, Evento.Tipo.DISTRUGGI:
			stato.pezzi.erase(d["id"])
		Evento.Tipo.SPOSTA:
			stato.pezzi[d["id"]]["terra"] = d["verso"]
		Evento.Tipo.DANNO:
			if d.has("bersaglio_id") and stato.pezzi.has(d["bersaglio_id"]):
				stato.pezzi[d["bersaglio_id"]]["danno"] += int(d["quantita"])
		Evento.Tipo.DIFESA:
			stato.difese[d["terra"]] = int(stato.difese.get(d["terra"], 0)) + int(d["valore"])
		Evento.Tipo.PAURA:
			stato.paura = int(d["totale"])
		Evento.Tipo.FLAGELLO:
			stato.flagello_carta = int(d["carta_rimasti"])
		Evento.Tipo.ENERGIA:
			stato.energia[d["spirito"]] = int(d["totale"])
	registro.append(e.a_dizionario())
	evento_applicato.emit(e)


func aggiungi(tipo: String, terra: String, da: String = "", spirito: String = "") -> int:
	var id := stato.prossimo_id
	stato.prossimo_id += 1
	var d := {"id": id, "tipo": tipo, "terra": terra}
	if da != "":
		d["da"] = da
	if spirito != "":
		d["spirito"] = spirito
	applica(Evento.new(Evento.Tipo.AGGIUNGI, d))
	return id


func sposta(id: int, verso: String) -> void:
	var da: String = stato.pezzi[id]["terra"]
	applica(Evento.new(Evento.Tipo.SPOSTA, {"id": id, "da": da, "verso": verso}))


func distruggi(id: int, causa: String = "") -> void:
	if not stato.pezzi.has(id):
		return
	var tipo: String = stato.pezzi[id]["tipo"]
	var terra: String = stato.pezzi[id]["terra"]
	applica(Evento.new(Evento.Tipo.DISTRUGGI, {"id": id, "tipo": tipo, "terra": terra, "causa": causa}))
	if tipo == "villaggio":
		aggiungi_paura(1)
	elif tipo == "citta":
		aggiungi_paura(2)


func effetto(nome: String, terra: String, elementi: Array = []) -> void:
	applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": nome, "terra": terra, "elementi": elementi}))


func aggiungi_paura(n: int) -> void:
	var totale := stato.paura + n
	while totale >= stato.paura_per_carta:
		totale -= stato.paura_per_carta
		stato.carte_paura_guadagnate += 1
	applica(Evento.new(Evento.Tipo.PAURA, {"quantita": n, "totale": totale}))


func difendi(terra: String, valore: int) -> void:
	applica(Evento.new(Evento.Tipo.DIFESA, {"terra": terra, "valore": valore}))


## Danno agli Invasori di una terra, assegnato per distruggere il più possibile
## (prima le Città, poi i Villaggi, poi gli Esploratori).
func danneggia_invasori(terra: String, quantita: int, causa: String = "") -> void:
	var resto := quantita
	applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": quantita, "causa": causa}))
	for tipo in ORDINE_UCCISIONE:
		for p in stato.pezzi_in(terra, tipo):
			var serve := stato.salute_residua(p)
			if serve <= resto:
				resto -= serve
				distruggi(p["id"], causa)
	if resto > 0:
		for tipo in ["esploratore", "villaggio", "citta"]:
			for p in stato.pezzi_in(terra, tipo):
				if resto <= 0:
					return
				var colpo := mini(resto, stato.salute_residua(p) - 1)
				if colpo > 0:
					resto -= colpo
					applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": colpo, "bersaglio_id": p["id"]}))


# ---------------------------------------------------------------- Invasori

func esplora(terreno: String) -> void:
	applica(Evento.new(Evento.Tipo.FASE, {"nome": "esplora", "terreno": terreno}))
	for terra in stato.terre_di_terreno(terreno):
		var fonte := _fonte_esplorazione(terra)
		if fonte != "":
			aggiungi("esploratore", terra, fonte)


func costruisci(terreno: String) -> void:
	applica(Evento.new(Evento.Tipo.FASE, {"nome": "costruisci", "terreno": terreno}))
	for terra in stato.terre_di_terreno(terreno):
		if stato.invasori_in(terra).is_empty():
			continue
		if stato.conta(terra, "villaggio") > stato.conta(terra, "citta"):
			aggiungi("citta", terra)
		else:
			aggiungi("villaggio", terra)


func devasta(terreno: String) -> void:
	applica(Evento.new(Evento.Tipo.FASE, {"nome": "devasta", "terreno": terreno}))
	for terra in stato.terre_di_terreno(terreno):
		var invasori := stato.invasori_in(terra)
		if invasori.is_empty():
			continue
		var danno := 0
		for p in invasori:
			danno += int(Stato.DANNO_INFLITTO[p["tipo"]])
		danno = maxi(0, danno - int(stato.difese.get(terra, 0)))
		if danno <= 0:
			continue
		applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": danno, "causa": "devastazione"}))
		if danno >= 2:
			aggiungi_flagello(terra)
		# danno ai Dahan
		var resto := danno
		for p in stato.pezzi_in(terra, "dahan"):
			var serve := stato.salute_residua(p)
			if serve <= resto:
				resto -= serve
				distruggi(p["id"], "devastazione")
		# i Dahan superstiti contrattaccano
		var superstiti := stato.conta(terra, "dahan")
		if superstiti > 0:
			effetto("contrattacco_dahan", terra)
			danneggia_invasori(terra, superstiti * 2, "dahan")


func fine_turno() -> void:
	stato.difese.clear()
	for p in stato.pezzi.values():
		p["danno"] = 0
	stato.turno += 1


# ---------------------------------------------------------------- Flagello

func aggiungi_flagello(terra: String, a_cascata: bool = true) -> void:
	var gia_flagellata := stato.conta(terra, "flagello") > 0
	var rimasti := stato.flagello_carta - 1
	applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": rimasti}))
	aggiungi("flagello", terra)
	# il Flagello distrugge una Presenza di ogni Spirito presente
	var visti := {}
	for p in stato.pezzi_in(terra, "presenza"):
		if not visti.has(p["spirito"]):
			visti[p["spirito"]] = true
			distruggi(p["id"], "flagello")
	if rimasti <= 0 and stato.sconfitta == "":
		if not stato.isola_flagellata:
			stato.isola_flagellata = true
			applica(Evento.new(Evento.Tipo.MESSAGGIO, {"testo": "isola_flagellata"}))
		else:
			stato.sconfitta = "flagello"
	if gia_flagellata and a_cascata:
		var dest := _destinazione_cascata(terra)
		if dest != "":
			effetto("cascata_flagello", terra)
			aggiungi_flagello(dest, true)


func _aggiungi_flagello_da_scatola(terra: String) -> void:
	aggiungi("flagello", terra)


func _destinazione_cascata(terra: String) -> String:
	var migliore := ""
	for a in stato.terre[terra]["adiacenti"]:
		if stato.e_oceano(a):
			continue
		if migliore == "" or stato.conta(a, "flagello") < stato.conta(migliore, "flagello"):
			migliore = a
	return migliore


func _fonte_esplorazione(terra: String) -> String:
	if stato.e_oceano(terra):
		return ""
	if stato.conta(terra, "villaggio") + stato.conta(terra, "citta") > 0:
		return terra
	for a in stato.terre[terra]["adiacenti"]:
		if not stato.e_oceano(a) and stato.conta(a, "villaggio") + stato.conta(a, "citta") > 0:
			return a
	if stato.terre[terra]["costiera"]:
		return "%s0" % stato.terre[terra]["isola"]
	return ""
