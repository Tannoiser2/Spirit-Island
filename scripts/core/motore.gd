class_name Motore
extends RefCounted
## Primitivi del gioco e azioni degli Invasori. Ogni cambiamento passa da `applica()`,
## che registra l'evento (LOG / replay) e lo segnala alla vista.
## Con `simula = true` lavora su una copia dello stato in silenzio (valutazioni della IA).

signal evento_applicato(e: Evento)

const ORDINE_UCCISIONE := ["citta", "villaggio", "esploratore"]

var stato := Stato.new()
var registro: Array = []
var simula := false
var giocatori: int = 1


func copia_per_simulazione() -> Motore:
	var m := Motore.new()
	m.stato = stato.clona()
	m.simula = true
	m.giocatori = giocatori
	return m


# ---------------------------------------------------------------- primitivi

func applica(e: Evento) -> void:
	var d := e.dati
	match e.tipo:
		Evento.Tipo.AGGIUNGI:
			stato.pezzi[d["id"]] = {"id": d["id"], "tipo": d["tipo"], "terra": d["terra"],
				"danno": 0, "spirito": d.get("spirito", "")}
		Evento.Tipo.RIMUOVI, Evento.Tipo.DISTRUGGI:
			stato.pezzi.erase(d["id"])
			# il Flagello tolto dall'isola torna sulla carta Flagello
			if d.get("tipo", "") == "flagello" and stato.fase != "preparazione":
				stato.flagello_carta += 1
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
			stato.spiriti[d["spirito"]]["energia"] = int(d["totale"])
	if simula:
		return
	registro.append(e.a_dizionario())
	evento_applicato.emit(e)


func messaggio(testo: String, extra: Dictionary = {}) -> void:
	var d := extra.duplicate()
	d["testo"] = testo
	applica(Evento.new(Evento.Tipo.MESSAGGIO, d))


func fase(nome: String, extra: Dictionary = {}) -> void:
	stato.fase = nome
	var d := extra.duplicate()
	d["nome"] = nome
	applica(Evento.new(Evento.Tipo.FASE, d))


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
	if not stato.pezzi.has(id):
		return
	var da: String = stato.pezzi[id]["terra"]
	var tipo: String = stato.pezzi[id]["tipo"]
	applica(Evento.new(Evento.Tipo.SPOSTA, {"id": id, "da": da, "verso": verso, "tipo": tipo}))
	# Insurrezione dei Dahan: ogni Dahan che cambia terra fa 1 Danno dove arriva
	if tipo == "dahan" and stato.scenario == "insurrezione" and stato.fase != "preparazione" and da != verso:
		if stato.ha_invasori(verso):
			effetto("incursione_dahan", verso)
			danneggia_invasori(verso, 1, "incursione")
	# Voce del Tuono: la Presenza può accompagnare i Dahan
	if tipo == "dahan":
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "alleato_dei_dahan") and stato.presenza_di(sid, da) > 0 and stato.presenza_di(sid, verso) == 0:
				for p in stato.pezzi_in(da, "presenza"):
					if p["spirito"] == sid:
						applica(Evento.new(Evento.Tipo.SPOSTA, {"id": p["id"], "da": da, "verso": verso, "tipo": "presenza"}))
						break


func rimuovi(id: int) -> void:
	if not stato.pezzi.has(id):
		return
	var p: Dictionary = stato.pezzi[id]
	applica(Evento.new(Evento.Tipo.RIMUOVI, {"id": id, "tipo": p["tipo"], "terra": p["terra"]}))


func distruggi(id: int, causa: String = "") -> void:
	if not stato.pezzi.has(id):
		return
	var p: Dictionary = stato.pezzi[id]
	var tipo: String = p["tipo"]
	var terra: String = p["terra"]
	applica(Evento.new(Evento.Tipo.DISTRUGGI, {"id": id, "tipo": tipo, "terra": terra, "causa": causa}))
	if tipo == "villaggio":
		aggiungi_paura(1)
	elif tipo == "citta":
		aggiungi_paura(2)
	# Vendetta dei Morti: ogni Villaggio, Città o Dahan distrutto nella terra fa 1 Danno
	if tipo in ["villaggio", "citta", "dahan"] and "vendetta" in stato.salta.get(terra, []):
		var dove := terra
		if not stato.ha_invasori(terra) and "vendetta_adiacenti" in stato.salta.get(terra, []):
			for a in stato.terre[terra]["adiacenti"]:
				if not stato.e_oceano(a) and stato.ha_invasori(a):
					dove = a
					break
		if stato.ha_invasori(dove):
			danneggia_invasori(dove, 1, "vendetta")
	# Insurrezione dei Dahan: risposta militare
	if stato.scenario == "insurrezione" and tipo in ["villaggio", "citta"]:
		var dove := _terra_piu_vicina_con(terra, "dahan")
		if dove != "":
			aggiungi("villaggio" if tipo == "citta" else "esploratore", dove, terra)
	elif tipo == "presenza":
		stato.spiriti[p["spirito"]]["presenza_distrutta"] += 1


func effetto(nome: String, terra: String, elementi: Array = []) -> void:
	applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": nome, "terra": terra, "elementi": elementi}))


func aggiungi_paura(n: int) -> void:
	if n <= 0:
		return
	var totale := stato.paura + n
	while totale >= stato.paura_per_carta:
		totale -= stato.paura_per_carta
		if not stato.mazzo_paura.is_empty():
			stato.paura_da_risolvere.append(stato.mazzo_paura.pop_front())
			stato.carte_paura_guadagnate = stato.paura_da_risolvere.size()
			if not simula:
				messaggio("carta_paura_guadagnata")
		elif stato.scenario != "rituali":
			stato.vittoria = "paura"
	applica(Evento.new(Evento.Tipo.PAURA, {"quantita": n, "totale": totale}))


func difendi(terra: String, valore: int) -> void:
	if valore > 0:
		applica(Evento.new(Evento.Tipo.DIFESA, {"terra": terra, "valore": valore}))


func energia(spirito: String, n: int) -> void:
	var totale := maxi(0, int(stato.spiriti[spirito]["energia"]) + n)
	applica(Evento.new(Evento.Tipo.ENERGIA, {"spirito": spirito, "quantita": n, "totale": totale}))


## Danno agli Invasori di una terra, assegnato per distruggere il più possibile.
## Restituisce il numero di Invasori distrutti.
func danneggia_invasori(terra: String, quantita: int, causa: String = "", tipi: Array = Stato.INVASORI) -> int:
	if quantita <= 0:
		return 0
	var resto := quantita
	var distrutti := 0
	applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": quantita, "causa": causa}))
	for tipo in ORDINE_UCCISIONE:
		if not tipo in tipi:
			continue
		for p in stato.pezzi_in(terra, tipo):
			var serve := stato.salute_residua(p)
			if serve <= resto:
				resto -= serve
				distruggi(p["id"], causa)
				distrutti += 1
	if resto > 0:
		for tipo in ["esploratore", "villaggio", "citta"]:
			if not tipo in tipi:
				continue
			for p in stato.pezzi_in(terra, tipo):
				if resto <= 0:
					return distrutti
				var colpo := mini(resto, stato.salute_residua(p) - 1)
				if colpo > 0:
					resto -= colpo
					applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": colpo, "bersaglio_id": p["id"]}))
	return distrutti


## Danno ai Dahan (li distrugge quando la salute finisce).
func danneggia_dahan(terra: String, quantita: int, causa: String) -> int:
	var resto := quantita
	var morti := 0
	for p in stato.pezzi_in(terra, "dahan"):
		var serve := stato.salute_residua(p)
		if serve <= resto:
			resto -= serve
			distruggi(p["id"], causa)
			morti += 1
	return morti


## Declassa: Città -> Villaggio, Villaggio -> Esploratore (stesso posto, danno azzerato).
func declassa(id: int) -> void:
	if not stato.pezzi.has(id):
		return
	var p: Dictionary = stato.pezzi[id]
	var nuovo := {"citta": "villaggio", "villaggio": "esploratore"}.get(p["tipo"], "")
	if nuovo == "":
		return
	var terra: String = p["terra"]
	rimuovi(id)
	aggiungi(nuovo, terra, terra)


func sostituisci(id: int, con: String, quanti: int = 1) -> void:
	if not stato.pezzi.has(id):
		return
	var terra: String = stato.pezzi[id]["terra"]
	rimuovi(id)
	for i in quanti:
		aggiungi(con, terra, terra)


# ---------------------------------------------------------------- Invasori

## Terra più vicina (anche la stessa) che contiene un pezzo del tipo dato.
func _terra_piu_vicina_con(da: String, tipo: String) -> String:
	var visti := {da: true}
	var giro := [da]
	while not giro.is_empty():
		var candidati: Array = giro.filter(func(k): return not stato.e_oceano(k) and stato.conta(k, tipo) > 0)
		if not candidati.is_empty():
			candidati.sort()
			return candidati[0]
		var prossimo: Array = []
		for k in giro:
			for a in stato.terre[k]["adiacenti"]:
				if not visti.has(a):
					visti[a] = true
					prossimo.append(a)
		giro = prossimo
	return ""


## Esplorazione; restituisce le terre in cui sono entrati Esploratori.
func esplora(terreni: Array) -> Array:
	fase("esplora", {"terreni": terreni})
	var fonti := {}
	for terreno in terreni:
		for terra in stato.terre_di_terreno(terreno):
			if stato.salta_azione(terra, "esplora"):
				continue
			var f := _fonte_esplorazione(terra)
			if f != "":
				fonti[terra] = f
	var chiavi := fonti.keys()
	chiavi.sort()
	var plance_extra := {}
	for terra in chiavi:
		aggiungi("esploratore", terra, fonti[terra])
		# Blitz: una volta per plancia, un Esploratore in più
		var isola: String = stato.terre[terra]["isola"]
		if stato.scenario == "blitz" and not plance_extra.has(isola):
			plance_extra[isola] = true
			aggiungi("esploratore", terra, fonti[terra])
	return chiavi


func costruisci(terreni: Array, nome_fase := "costruisci") -> void:
	fase(nome_fase, {"terreni": terreni})
	for terreno in terreni:
		for terra in stato.terre_di_terreno(terreno):
			if not stato.ha_invasori(terra):
				# Inghilterra 1: i servi a contratto si guadagnano la terra
				if not (stato.avv("inghilterra", 1) and _edifici_adiacenti(terra) >= 2):
					continue
			costruisci_terra(terra)


func _edifici_adiacenti(terra: String) -> int:
	var n := 0
	for a in stato.terre[terra]["adiacenti"]:
		n += stato.conta_tipi(a, ["villaggio", "citta"])
	return n


## Una Costruzione in una terra (rispetta i salti delle carte Paura e dei Poteri).
func costruisci_terra(terra: String) -> void:
	if stato.salta_azione(terra, "costruisci"):
		return
	var citta := stato.conta(terra, "villaggio") > stato.conta(terra, "citta")
	if citta and stato.salta_azione(terra, "costruisci_citta"):
		return
	if _soffoca_col_verde(terra):
		return
	aggiungi("citta" if citta else "villaggio", terra)


func devasta(terreni: Array) -> void:
	fase("devasta", {"terreni": terreni})
	for terreno in terreni:
		for terra in stato.terre_di_terreno(terreno):
			devasta_terra(terra)


func devasta_terra(terra: String) -> void:
	var invasori := stato.invasori_in(terra)
	if invasori.is_empty() or stato.salta_azione(terra, "devasta"):
		return
	if _soffoca_col_verde(terra):
		return
	var danno := 0
	for p in invasori:
		danno += stato.danno_di(p["tipo"])
	var difesa := int(stato.difese.get(terra, 0))
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "vitalita_della_terra") and stato.e_luogo_sacro(sid, terra):
			difesa += 3
	danno = maxi(0, danno - difesa)
	var dahan_simultanei: bool = "dahan_simultanei" in stato.salta.get(terra, [])
	var dahan_prima := stato.conta(terra, "dahan")
	if danno > 0:
		applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": danno, "causa": "devastazione"}))
		if danno >= 2:
			aggiungi_flagello(terra)
			# Svezia 5: corsa alle miniere
			if stato.avv("svezia", 5) and stato.sconfitta == "":
				for a in stato.terre[terra]["adiacenti"]:
					if not stato.e_oceano(a) and stato.conta_tipi(a, ["villaggio", "citta"]) == 0:
						aggiungi("villaggio", a, terra)
						break
		# Svezia 1: estrazione intensiva, un Flagello in più (senza cascate né Presenze distrutte)
		if danno >= 6 and stato.avv("svezia", 1) and stato.sconfitta == "":
			aggiungi_flagello(terra, false, false)
		if not "dahan_protetti" in stato.salta.get(terra, []):
			var morti := danneggia_dahan(terra, danno, "devastazione")
			_giurato_ai_dahan(terra, morti)
	var superstiti := dahan_prima if dahan_simultanei else stato.conta(terra, "dahan")
	if superstiti > 0 and stato.ha_invasori(terra):
		effetto("contrattacco_dahan", terra)
		danneggia_invasori(terra, superstiti * 2, "dahan")


func _soffoca_col_verde(terra: String) -> bool:
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "soffoca_col_verde") and stato.e_luogo_sacro(sid, terra):
			var s: Dictionary = stato.spiriti[sid]
			if s.get("soffoca_attivo", true) and stato.presenza_di(sid, terra) > 0:
				for p in stato.pezzi_in(terra, "presenza"):
					if p["spirito"] == sid:
						effetto("soffoca_col_verde", terra, ["pianta"])
						distruggi(p["id"], "soffoca_col_verde")
						return true
	return false


func _giurato_ai_dahan(terra: String, morti: int) -> void:
	if morti <= 0:
		return
	for sid in stato.ordine_spiriti:
		if not stato._ha_regola(sid, "giurato_ai_dahan"):
			continue
		for i in morti:
			for k in stato.entro([terra], 1):
				var fatto := false
				for p in stato.pezzi_in(k, "presenza"):
					if p["spirito"] == sid:
						distruggi(p["id"], "giurato_ai_dahan")
						fatto = true
						break
				if fatto:
					break


func fine_turno() -> void:
	stato.difese.clear()
	stato.salta.clear()
	stato.salute_extra_dahan.clear()
	for p in stato.pezzi.values():
		p["danno"] = 0
	stato.turno += 1


# ---------------------------------------------------------------- Flagello

func aggiungi_flagello(terra: String, a_cascata: bool = true, distrugge_presenza: bool = true) -> void:
	if "blocca_flagello" in stato.salta.get(terra, []):
		return
	var gia_flagellata := stato.conta(terra, "flagello") > 0
	var rimasti := stato.flagello_carta - 1
	applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": rimasti}))
	aggiungi("flagello", terra)
	var visti := {}
	for p in stato.pezzi_in(terra, "presenza"):
		if distrugge_presenza and not visti.has(p["spirito"]):
			visti[p["spirito"]] = true
			distruggi(p["id"], "flagello")
	# se lo spazio Flagello si svuota, gli Spiriti perdono
	if rimasti <= 0 and stato.sconfitta == "":
		stato.sconfitta = "flagello"
	if gia_flagellata and a_cascata and stato.sconfitta == "":
		var dest := _destinazione_cascata(terra)
		if dest != "":
			effetto("cascata_flagello", terra)
			aggiungi_flagello(dest, true)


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
