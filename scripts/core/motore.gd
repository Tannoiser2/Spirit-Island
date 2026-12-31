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
## Rituali della Fiamma Distruttrice: chi paga l'Immunità degli Invasori nel contesto attuale
## (lo Spirito che usa il Potere; "" = effetti non degli Spiriti) e terre già pagate.
var pagante := ""
var _immunita_pagata := {}
var elementi_contesto: Array = []       # elementi del Potere in corso (reliquie 1)
var _contesto_extra := {}
var paura_generata := 0                 # Paura totale generata nella partita (Presagio)


func copia_per_simulazione() -> Motore:
	var m := Motore.new()
	m.stato = stato.clona()
	m.simula = true
	m.giocatori = giocatori
	m.pagante = pagante
	m._immunita_pagata = _immunita_pagata.duplicate()
	m.elementi_contesto = elementi_contesto.duplicate()
	m._contesto_extra = _contesto_extra.duplicate()
	return m


## Nuovo contesto per l'Immunità degli Invasori (un Potere, una Devastazione, un Evento, una carta Paura).
func nuovo_contesto(chi: String = "", elementi: Array = []) -> void:
	pagante = chi
	elementi_contesto = elementi
	_immunita_pagata.clear()
	_contesto_extra.clear()


## Paga una volta per Potere il prezzo di una reliquia degli Invasori (1 Energia): vero se si può procedere.
func paga_reliquia(chiave: String) -> bool:
	if _contesto_extra.has(chiave):
		return bool(_contesto_extra[chiave])
	var ok := pagante != "" and stato.spiriti.has(pagante) and int(stato.spiriti[pagante]["energia"]) >= 1
	if ok:
		energia(pagante, -1)
	_contesto_extra[chiave] = ok
	return ok


## Immunità degli Invasori (scenario Fiamma Distruttrice): si possono danneggiare o distruggere
## solo entro 1 da un segnale di Fiamma, oppure se uno Spirito paga 2 Energia (una volta per terra
## e per contesto). Il gioco paga da solo quando può: chi usa il Potere, o lo Spirito con più Energia.
func invasori_vulnerabili(terra: String) -> bool:
	if stato.protetta_da_incarna(terra):
		return false
	# Poteri Dimenticati, reliquia 1 degli Invasori: il Fuoco non ferisce senza 1 Energia in più
	if stato.scenario == "dimenticati" and pagante != "" and "fuoco" in elementi_contesto and Reliquie.attiva(stato, 1, "invasori"):
		if not paga_reliquia("fuoco"):
			return false
	if stato.scenario != "fiamma" or _immunita_pagata.has(terra):
		return true
	var fiamme: Array = stato.terre_di_gioco().filter(func(k): return stato.conta(k, "fiamma") > 0)
	if terra in stato.entro(fiamme, 1):
		return true
	var chi := pagante
	if chi == "":
		for sid in stato.ordine_spiriti:
			if chi == "" or int(stato.spiriti[sid]["energia"]) > int(stato.spiriti[chi]["energia"]):
				chi = sid
	if chi != "" and stato.spiriti.has(chi) and int(stato.spiriti[chi]["energia"]) >= 2:
		energia(chi, -2)
		_immunita_pagata[terra] = true
		effetto("immunita_pagata", terra, ["fuoco"])
		return true
	effetto("immunita", terra, ["terra"])
	return false



# ---------------------------------------------------------------- primitivi

func applica(e: Evento) -> void:
	var d := e.dati
	match e.tipo:
		Evento.Tipo.AGGIUNGI:
			stato.pezzi[d["id"]] = {"id": d["id"], "tipo": d["tipo"], "terra": d["terra"],
				"danno": 0, "spirito": d.get("spirito", "")}
			for k in ["valore", "spigolo", "pos", "elemento"]:
				if d.has(k):
					stato.pezzi[d["id"]][k] = d[k]
		Evento.Tipo.RIMUOVI, Evento.Tipo.DISTRUGGI:
			stato.pezzi.erase(d["id"])
			# il Flagello tolto dall'isola torna sulla carta Flagello
			if d.get("tipo", "") == "flagello" and stato.fase != "preparazione" and not d.get("scatola", false):
				if stato.avv("francia", 5):
					# Francia 5, ecosistema lento a guarire: il Flagello aspetta sulla scheda dell'avversario
					stato.flagello_francia += 1
					if stato.flagello_francia >= 3 * stato.ordine_spiriti.size():
						stato.flagello_carta += stato.flagello_francia
						stato.flagello_francia = 0
				else:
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
		Evento.Tipo.EFFETTO:
			# la Discordia è l'unico segnalino che sta su un pezzo: si aggiunge e si toglie con questi effetti
			if d.get("nome", "") == "isola_flagellata":
				stato.isola_flagellata = true
			if d.get("nome", "") == "terra_sommersa":
				Aspetti.applica_sommersa(stato, d["terra"])
			if d.get("nome", "") in ["discordia", "discordia_usata"] and stato.pezzi.has(d.get("id", -1)):
				var p: Dictionary = stato.pezzi[d["id"]]
				p["discordia"] = maxi(0, int(p.get("discordia", 0)) + (1 if d["nome"] == "discordia" else -1))
	if not simula:
		registro.append(e.a_dizionario())
		evento_applicato.emit(e)
	# Poteri Dimenticati: chi arriva può far perquisire la terra
	if stato.scenario == "dimenticati" and (e.tipo == Evento.Tipo.AGGIUNGI or e.tipo == Evento.Tipo.SPOSTA):
		Reliquie.controlla(self, d["terra"] if e.tipo == Evento.Tipo.AGGIUNGI else d["verso"])


func messaggio(testo: String, extra: Dictionary = {}) -> void:
	var d := extra.duplicate()
	d["testo"] = testo
	applica(Evento.new(Evento.Tipo.MESSAGGIO, d))


func fase(nome: String, extra: Dictionary = {}) -> void:
	stato.fase = nome
	var d := extra.duplicate()
	d["nome"] = nome
	applica(Evento.new(Evento.Tipo.FASE, d))


func aggiungi(tipo: String, terra: String, da: String = "", spirito: String = "", extra: Dictionary = {}) -> int:
	var id := stato.prossimo_id
	stato.prossimo_id += 1
	var d := {"id": id, "tipo": tipo, "terra": terra}
	d.merge(extra)
	if da != "":
		d["da"] = da
	if spirito != "":
		d["spirito"] = spirito
	var senza_edifici := stato.scenario == "dimenticati" and tipo in ["villaggio", "citta"] and stato.terre.has(terra) and stato.conta_tipi(terra, ["villaggio", "citta"]) == 0
	applica(Evento.new(Evento.Tipo.AGGIUNGI, d))
	# Poteri Dimenticati, reliquia 5 degli Invasori: il primo edificio in Giungla o Palude porta Flagello
	if senza_edifici and stato.terre[terra]["terreno"] in ["giungla", "palude"] and Reliquie.attiva(stato, 5, "invasori") and stato.fase != "preparazione":
		aggiungi_flagello(terra)
	if tipo == "presenza" and spirito != "":
		_terreno_proibito(spirito, terra)
		_presenza_ardente(spirito, terra)
	# Chiamata alla Guardia: ogni Invasore che arriva qui subisce 1 Danno
	if tipo in Stato.INVASORI and stato.fase != "preparazione":
		_arrivo_sorvegliato(id, terra)
	# Nebbie Confondenti: ogni Invasore aggiunto qui in questo turno viene subito Spinto via
	if tipo in Stato.INVASORI and "nebbie" in stato.salta.get(terra, []) and stato.fase != "preparazione":
		var vie: Array = stato.terre[terra]["adiacenti"].filter(func(a): return not stato.e_oceano(a))
		if not vie.is_empty():
			vie.sort_custom(func(x, y): return stato.invasori_in(x).size() < stato.invasori_in(y).size())
			sposta(id, vie[0])
	_sentiero(id, terra)
	_acque_guarite(tipo, terra)
	if tipo in ["vitalita", "incarna"]:
		_controlla_potenziamento()
	if tipo == "incarna" and stato.fase != "preparazione":
		_tumulto(spirito, terra)
	return id


## Soffio di Tenebra: Rapisce un pezzo, che va nell'Oscurità Senza Fine.
func rapisci(id: int) -> void:
	if not stato.pezzi.has(id):
		return
	var p: Dictionary = stato.pezzi[id]
	effetto("buio", p["terra"], ["luna"])
	stato.buio.append(p["tipo"])
	rimuovi(id)


## Soffio di Tenebra: n pezzi Fuggono dall'Oscurità nelle terre con la Presenza o l'Incarna dello Spirito.
func fuggono(sid: String, n: int) -> void:
	for i in mini(n, stato.buio.size()):
		var dest: Array = stato.terre_con_presenza(sid).filter(func(k): return not stato.e_oceano(k))
		if stato.incarna_di(sid) != "" and not stato.incarna_di(sid) in dest:
			dest.append(stato.incarna_di(sid))
		if dest.is_empty():
			stato.sconfitta = "buio"
			return
		# dove i Dahan possono contrattaccare, lontano dai Luoghi Sacri deboli
		dest.sort_custom(func(a, b): return stato.conta(a, "dahan") * 2 + (3 if a == stato.incarna_di(sid) else 0) > stato.conta(b, "dahan") * 2 + (3 if b == stato.incarna_di(sid) else 0))
		var t: String = stato.buio.pop_front()
		aggiungi(t, dest[0], dest[0])


## Acque Ferite, carte Guarigione Acque Tumultuose e Acque Serene: effetti quando i suoi Poteri portano pezzi in una terra.
func _acque_guarite(tipo: String, terra: String) -> void:
	if pagante == "" or not stato.spiriti.has(pagante) or stato.fase in ["preparazione", "crescita"]:
		return
	var g: Array = stato.spiriti[pagante].get("guarigioni", [])
	if g.is_empty() or not stato.terre.has(terra):
		return
	if "roiling_waters" in g:
		if tipo == "bestia":
			danneggia_invasori(terra, 1, "potere")
		elif tipo == "dahan" and not _contesto_extra.has("tumulto_dahan"):
			_contesto_extra["tumulto_dahan"] = true
			danneggia_invasori(terra, 1, "potere")
	if "serene_waters" in g and stato.presenza_di(pagante, terra) > 0:
		if (tipo in Stato.INVASORI or tipo == "dahan") and not _contesto_extra.has("sereno_" + tipo):
			_contesto_extra["sereno_" + tipo] = true
			var ed := stato.pezzi_in(terra, "citta") + stato.pezzi_in(terra, "villaggio")
			if not ed.is_empty():
				declassa(ed[0]["id"])


## Voce Errante, Diffondere Tumulto e Delirio: l'Incarna che arriva fra gli Invasori porta 1 Discordia.
func _tumulto(sid: String, terra: String) -> void:
	if sid == "" or not stato._ha_regola(sid, "tumulto_delirio") or not stato.ha_invasori(terra):
		return
	var l := stato.invasori_in(terra)
	l.sort_custom(func(a, b): return stato.discordia_di(a) < stato.discordia_di(b) or (stato.discordia_di(a) == stato.discordia_di(b) and stato.danno_di(a["tipo"]) > stato.danno_di(b["tipo"])))
	applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia", "terra": terra, "id": l[0]["id"], "elementi": ["aria"]}))


## Radici Torreggianti: l'Incarna si potenzia la prima volta che è in una terra con 3 o più Vitalità.
func _controlla_potenziamento() -> void:
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "albero_cuore") and not stato.spiriti[sid].get("incarna_potenziata", false):
			var k := stato.incarna_di(sid)
			if k != "" and stato.conta(k, "vitalita") >= 3:
				stato.spiriti[sid]["incarna_potenziata"] = true
				effetto("vitalita", k, ["pianta"])


## Patto dei Sentieri che Scorrono: gli Invasori che arrivano in una terra segnata
## vengono Spostati direttamente nella terra con più Dahan (scelta automatica).
var _in_sentiero := false
func _sentiero(id: int, terra: String) -> void:
	if _in_sentiero or stato.sentieri.is_empty() or not terra in stato.sentieri or stato.fase == "preparazione":
		return
	if not stato.pezzi.has(id) or not stato.pezzi[id]["tipo"] in Stato.INVASORI:
		return
	var dest := ""
	for k in stato.terre_di_gioco():
		if k in stato.sentieri or stato.e_oceano(k):
			continue
		if dest == "" or stato.conta(k, "dahan") > stato.conta(dest, "dahan"):
			dest = k
	if dest == "" or stato.conta(dest, "dahan") < 2:
		return
	_in_sentiero = true
	effetto("sentieri", terra, ["aria", "acqua"])
	sposta(id, dest)
	_in_sentiero = false


func sposta(id: int, verso: String) -> void:
	if not stato.pezzi.has(id):
		return
	var da: String = stato.pezzi[id]["terra"]
	var tipo: String = stato.pezzi[id]["tipo"]
	# Vulcano, Casa sulla Montagna: la sua Presenza va solo nelle Montagne
	if tipo == "presenza" and stato._ha_regola(String(stato.pezzi[id].get("spirito", "")), "casa_montana") and stato.terre[verso]["terreno"] != "montagna":
		return
	if tipo == "presenza" and stato._ha_regola(String(stato.pezzi[id].get("spirito", "")), "casa_cuore_isola") and stato.terre[verso]["costiera"]:
		return
	# Solidità Ostinata: i Dahan della terra non si spostano
	if tipo == "dahan" and "dahan_fermi" in stato.salta.get(da, []):
		return
	# Tana: nella terra della Tana nessuno si muove
	if da != verso and tipo in ["esploratore", "villaggio", "citta", "dahan", "bestia", "presenza"]:
		for sid_t in stato.ordine_spiriti:
			if stato._ha_regola(sid_t, "tana") and stato.incarna_di(sid_t) == da:
				return
	# terra Isolata: niente entra e niente esce (tranne la Presenza)
	if da != verso and tipo != "presenza" and (stato.isolata(da) or stato.isolata(verso)):
		return
	applica(Evento.new(Evento.Tipo.SPOSTA, {"id": id, "da": da, "verso": verso, "tipo": tipo}))
	if da != verso and (tipo in Stato.INVASORI or tipo == "dahan"):
		# Sabbie Mobili: chi vi entra viene distrutto
		if "sabbie_mobili" in stato.salta.get(verso, []):
			effetto("sabbie_mobili", verso, ["terra"])
			distruggi(id, "sabbie_mobili")
			return
		if tipo in Stato.INVASORI:
			_arrivo_sorvegliato(id, verso)
			if not stato.pezzi.has(id):
				return
	# Insurrezione dei Dahan: ogni Dahan che cambia terra fa 1 Danno dove arriva
	if tipo == "dahan" and stato.scenario == "insurrezione" and stato.fase != "preparazione" and da != verso:
		if stato.ha_invasori(verso):
			effetto("incursione_dahan", verso)
			danneggia_invasori(verso, 1, "incursione")
	if tipo == "presenza" and da != verso:
		_presenza_ardente(String(stato.pezzi[id].get("spirito", "")), verso)
	if da != verso:
		_sentiero(id, verso)
		_acque_guarite(tipo, verso)
	if tipo == "incarna" and da != verso and stato.pezzi.has(id):
		_tumulto(String(stato.pezzi[id].get("spirito", "")), verso)
	# Veglia del Focolare, Guardiano Fedele: quando l'ultimo Dahan lascia una sua terra minacciata, la Presenza lo segue
	if tipo == "dahan" and da != verso and stato.conta(da, "dahan") == 0 and not stato.e_oceano(verso):
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "guardiano_fedele") and stato.presenza_di(sid, da) > 0 and stato.ha_invasori(da):
				for pz in stato.pezzi_in(da, "presenza"):
					if pz["spirito"] == sid:
						applica(Evento.new(Evento.Tipo.SPOSTA, {"id": pz["id"], "da": da, "verso": verso, "tipo": "presenza"}))
	# Zanne Affilate: la Presenza si muove con le Bestie
	if tipo == "bestia":
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "alleato_delle_bestie") and stato.presenza_di(sid, da) > 0 and not stato.e_oceano(verso):
				for p in stato.pezzi_in(da, "presenza"):
					if p["spirito"] == sid:
						applica(Evento.new(Evento.Tipo.SPOSTA, {"id": p["id"], "da": da, "verso": verso, "tipo": "presenza"}))
						break
	# Guerriero: l'Incarna accompagna i Dahan e fa 1 Danno dove arriva (una volta per Azione)
	if tipo == "dahan" and da != verso:
		for sid_g in stato.ordine_spiriti:
			if stato._ha_regola(sid_g, "guerriero") and stato.incarna_di(sid_g) == da and pagante == sid_g and not _contesto_extra.has("guerriero"):
				_contesto_extra["guerriero"] = true
				for pz in stato.pezzi_in(da, "incarna"):
					if pz["spirito"] == sid_g:
						applica(Evento.new(Evento.Tipo.SPOSTA, {"id": pz["id"], "da": da, "verso": verso, "tipo": "incarna"}))
				if stato.ha_invasori(verso):
					effetto("contrattacco_dahan", verso)
					danneggia_invasori(verso, 1, "guerriero")
	# Voce del Tuono: la Presenza può accompagnare i Dahan
	if tipo == "dahan":
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "alleato_dei_dahan") and stato.presenza_di(sid, da) > 0 and stato.presenza_di(sid, verso) == 0:
				for p in stato.pezzi_in(da, "presenza"):
					if p["spirito"] == sid:
						applica(Evento.new(Evento.Tipo.SPOSTA, {"id": p["id"], "da": da, "verso": verso, "tipo": "presenza"}))
						break


## Cuore dell'Incendio, Presenza Ardente: dove arriva la sua Presenza, 1 Danno per Fuoco visibile sulle
## tracce, con 2 o più Fuochi anche 1 Flagello; le Bestie fuggono.
func _arrivo_sorvegliato(id: int, terra: String) -> void:
	# Vegliare sulle Nuove Incursioni: una volta in questo turno, chi arriva subisce 1 Danno per Dahan
	if stato.fase in ["invasori", "esplora", "costruisci", "devasta"] and "veglia" in stato.salta.get(terra, []) and stato.pezzi.has(id):
		var forza := stato.conta(terra, "dahan")
		if forza > 0:
			effetto("contrattacco_dahan", terra)
			if stato.salute_residua(stato.pezzi[id]) <= forza:
				distruggi(id, "dahan")
			else:
				applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": forza, "bersaglio_id": id}))
			stato.salta[terra].erase("veglia")
	if not "guardia" in stato.salta.get(terra, []) or not stato.pezzi.has(id):
		return
	var p: Dictionary = stato.pezzi[id]
	if stato.salute_residua(p) <= 1:
		distruggi(id, "guardia")
	else:
		applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": 1, "bersaglio_id": id}))


func _presenza_ardente(sid: String, terra: String) -> void:
	if not stato._ha_regola(sid, "presenza_ardente") or stato.fase == "preparazione" or stato.e_oceano(terra):
		return
	var fuochi := int(stato.elementi_tracce(sid).get("fuoco", 0))
	var vecchio := pagante
	var vecchi_el := elementi_contesto
	nuovo_contesto(sid, ["fuoco"])
	effetto("fuoco", terra, ["fuoco"])
	if fuochi > 0 and stato.ha_invasori(terra):
		danneggia_invasori(terra, fuochi, "presenza_ardente")
	if fuochi >= 2 and stato.sconfitta == "":
		aggiungi_flagello(terra)
	var vie: Array = stato.terre[terra]["adiacenti"].filter(func(a): return not stato.e_oceano(a))
	if not vie.is_empty():
		var i := 0
		for p in stato.pezzi_in(terra, "bestia"):
			sposta(p["id"], vie[i % vie.size()])
			i += 1
	pagante = vecchio
	elementi_contesto = vecchi_el


## Custode delle Terre Selvagge: quando nasce un suo Luogo Sacro, i Dahan se ne vanno.
func _terreno_proibito(sid: String, terra: String) -> void:
	if not stato._ha_regola(sid, "terreno_proibito") or stato.e_oceano(terra) or stato.fase == "preparazione":
		return
	if stato.presenza_di(sid, terra) != 2:
		return
	var vie: Array = stato.terre[terra]["adiacenti"].filter(func(a): return not stato.e_oceano(a) and not stato.e_luogo_sacro(sid, a))
	if vie.is_empty():
		return
	# vanno dove ci sono più Invasori: lì combattono
	vie.sort_custom(func(a, b): return stato.invasori_in(a).size() > stato.invasori_in(b).size())
	var i := 0
	for p in stato.pezzi_in(terra, "dahan"):
		sposta(p["id"], vie[i % vie.size()])
		i += 1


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
	if tipo in Stato.INVASORI and not invasori_vulnerabili(terra):
		return
	if tipo in ["dahan", "bestia"] and stato.protetta_da_incarna(terra):
		return
	# Aspetti: Trasformare Invece di Consumare, Ombre Spaventose Sfuggono alla Distruzione
	if Aspetti.trasforma(self, id) or Aspetti.ombre_sfuggono(self, id):
		return
	# Cercatore: si segna che una sua azione ha distrutto Dahan o Invasori
	if (tipo in Stato.INVASORI or tipo == "dahan") and pagante != "" and stato.spiriti.has(pagante) and stato._ha_regola(pagante, "responsabilita_verso_i_morti"):
		stato.spiriti[pagante]["morti_azione"] = true
	# Forme Fluide e Silenziose: la Presenza che verrebbe distrutta qui viene invece Spinta
	if tipo == "presenza" and "presenza_sfuggente" in stato.salta.get(terra, []):
		var vie: Array = stato.terre[terra]["adiacenti"].filter(func(a): return not stato.e_oceano(a))
		if not vie.is_empty():
			sposta(id, vie[0])
			if stato.pezzi.has(id) and stato.pezzi[id]["terra"] != terra:
				return
	# Russia 2: la prima volta in ogni Azione un Esploratore che verrebbe distrutto viene invece Spinto (1 Paura)
	if tipo == "esploratore" and stato.avv("russia", 2) and not _contesto_extra.has("russia_spinto") and stato.fase != "preparazione":
		_contesto_extra["russia_spinto"] = true
		var vie2: Array = stato.terre[terra]["adiacenti"].filter(func(a): return not stato.e_oceano(a))
		if not vie2.is_empty():
			sposta(id, vie2[0])
			aggiungi_paura(1)
			return
	applica(Evento.new(Evento.Tipo.DISTRUGGI, {"id": id, "tipo": tipo, "terra": terra, "causa": causa}))
	var senza_paura: bool = stato.mod_turno.get("edifici_senza_paura", false)
	if tipo == "villaggio" and not senza_paura:
		aggiungi_paura(1)
	elif tipo == "citta" and not senza_paura:
		aggiungi_paura(2)
	# Popolazione Intraprendente (Evento): dopo un'Azione che distrugge Villaggi/Città, 1 Villaggio accanto
	if tipo in ["villaggio", "citta"] and stato.mod_turno.get("popolo_intraprendente", false) and not _contesto_extra.has("popolo"):
		_contesto_extra["popolo"] = true
		var vic: Array = stato.terre[terra]["adiacenti"].filter(func(a): return not stato.e_oceano(a))
		if not vic.is_empty():
			aggiungi("villaggio", vic[0], terra)
	# Il Sangue Attira i Predatori: dopo la prossima distruzione di Invasori qui arriva una Bestia che attacca
	if tipo in Stato.INVASORI and "predatori" in stato.salta.get(terra, []):
		stato.salta[terra].erase("predatori")
		aggiungi("bestia", terra, terra)
		if stato.ha_invasori(terra):
			danneggia_invasori(terra, mini(3, stato.conta(terra, "bestia")), "predatori")
	# Presagi di Disastro: la prossima volta che un Invasore viene distrutto qui, 1 Paura
	if tipo in Stato.INVASORI and "presagi" in stato.salta.get(terra, []):
		stato.salta[terra].erase("presagi")
		aggiungi_paura(1)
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
		# Follia, Uno Sguardo nel Vuoto delle Ombre: 1 Paura per Presenza distrutta tra gli Invasori
		if stato._ha_regola(p["spirito"], "follia") and stato.ha_invasori(terra) and stato.fase != "preparazione":
			aggiungi_paura(1)
		# Vendetta, Pestilenza Persistente: la Presenza distrutta non da uno Spirito lascia una Malattia
		if stato._ha_regola(p["spirito"], "pestilenza_persistente") and stato.fase != "preparazione" and not (pagante != "" and stato.spiriti.has(pagante)):
			aggiungi("malattia", terra, terra)
		# Vulcano, Crollo in un'Esplosione di Lava e Vapore: 1 Danno agli Invasori e ai Dahan della terra
		if stato._ha_regola(p["spirito"], "crollo_lava") and stato.fase != "preparazione":
			effetto("eruzione", terra, ["fuoco"])
			if stato.ha_invasori(terra):
				danneggia_invasori(terra, 1, "crollo")
			danneggia_dahan(terra, 1, "crollo")


func effetto(nome: String, terra: String, elementi: Array = []) -> void:
	applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": nome, "terra": terra, "elementi": elementi}))


func aggiungi_paura(n: int) -> void:
	paura_generata += maxi(0, n)
	if n <= 0:
		return
	var totale := stato.paura + n
	while totale >= stato.paura_per_carta:
		totale -= stato.paura_per_carta
		if not stato.mazzo_paura.is_empty():
			stato.paura_da_risolvere.append(stato.mazzo_paura.pop_front())
			# Custodire le Coste: finito il mazzo Paura si rimescola (non si vince per Paura)
			if stato.mazzo_paura.is_empty() and stato.scenario == "coste":
				stato.mazzo_paura = stato.paura_usate.duplicate()
				stato.mazzo_paura.shuffle()
				stato.paura_usate.clear()
			stato.carte_paura_guadagnate = stato.paura_da_risolvere.size()
			# Russia 5: alla terza e alla settima carta Paura gli Invasori costruiscono con una carta in più
			stato.carte_paura_totali += 1
			if stato.avv("russia", 5) and stato.carte_paura_totali in [3, 7]:
				stato.mod_persistenti["russia_costruisci"] = stato.mod_persistenti.get("russia_costruisci", []) + [2 if stato.carte_paura_totali == 3 else 3]
			if not simula:
				messaggio("carta_paura_guadagnata")
		elif stato.scenario != "rituali" and stato.scenario != "coste":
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
	if not invasori_vulnerabili(terra):
		return 0
	# Furia della Fiamma: +1 Danno con ogni Potere dello Spirito bersaglio, una volta per Potere
	if pagante != "" and stato.spiriti.has(pagante) and int(stato.spiriti[pagante].get("furia", 0)) > 0 and not _contesto_extra.has("furia"):
		_contesto_extra["furia"] = true
		quantita += 1
	# Denti Divoratori, Aggressività Territoriale: +1 Danno con ogni Potere che infligge Danni
	if pagante != "" and stato.spiriti.has(pagante) and stato._ha_regola(pagante, "aggressivita_territoriale") and not _contesto_extra.has("aggressione"):
		_contesto_extra["aggressione"] = true
		quantita += 1
	# Dono della Forza Furiosa: una volta in questo turno +3 Danni con un Potere
	if pagante != "" and stato.spiriti.has(pagante) and int(stato.spiriti[pagante].get("furia_una", 0)) > 0 and not _contesto_extra.has("furia_una"):
		_contesto_extra["furia_una"] = true
		quantita += int(stato.spiriti[pagante]["furia_una"])
		stato.spiriti[pagante]["furia_una"] = 0
	# reliquia 1 degli Spiriti: i Poteri col Fuoco fanno 1 Danno in più (una volta per Potere)
	if stato.scenario == "dimenticati" and pagante != "" and "fuoco" in elementi_contesto and Reliquie.attiva(stato, 1, "spiriti") and not _contesto_extra.has("fuoco_bonus"):
		_contesto_extra["fuoco_bonus"] = true
		quantita += 1
	quantita += stato.conta(terra, "terre_aride")
	if pagante != "" and stato.spiriti.has(pagante):
		var spa: Dictionary = stato.spiriti[pagante]
		# Possanza: +1 Danno con ogni Potere che infligge Danni in questo turno
		if int(spa.get("danno_extra_turno", 0)) > 0 and not _contesto_extra.has("possanza"):
			_contesto_extra["possanza"] = true
			quantita += int(spa["danno_extra_turno"])
		# Intensità: un segnalino Fuoco preparato dà +1 Danno (una volta per Azione)
		if stato._ha_regola(pagante, "intensifica") and causa == "potere" and int(spa.get("preparati", {}).get("fuoco", 0)) > 0 and not _contesto_extra.has("int_fuoco"):
			_contesto_extra["int_fuoco"] = true
			spa["preparati"]["fuoco"] = int(spa["preparati"]["fuoco"]) - 1
			quantita += 1
		# Ostilità Dilagante: i suoi Selvaggi contano come Terre Aride
		if stato._ha_regola(pagante, "ostilita"):
			quantita += stato.conta(terra, "selvaggio")
	# Vendetta per la Corruzione della Terra: per le sue azioni il Flagello conta come Terre Aride
	if pagante != "" and stato.spiriti.has(pagante) and stato._ha_regola(pagante, "vendetta_per_la_corruzione"):
		quantita += stato.conta(terra, "flagello")
	# Stabilirsi in Terreni di Caccia: la Presenza conta come Terre Aride
	for sid in stato.ordine_spiriti:
		if stato.mod_turno.get("caccia_" + sid, false):
			quantita += stato.presenza_di(sid, terra)
	# Furto Spregevole: per le azioni dei giocatori i Ladri contano come Esploratori con 1 Salute;
	# si catturano solo senza Villaggi/Città e con 2+ Dahan (prima o dopo l'azione), altrimenti sfuggono
	var ladri: Array = stato.pezzi_in(terra, "ladro") if pagante != "" and "esploratore" in tipi else []
	if not ladri.is_empty() and ScenariFF.catturabili(stato, terra):
		while quantita > 0 and not ladri.is_empty():
			ScenariFF.cattura(self, ladri.pop_front())
			quantita -= 1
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
					break
				var colpo := mini(resto, stato.salute_residua(p) - 1)
				if colpo > 0:
					resto -= colpo
					applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": colpo, "bersaglio_id": p["id"]}))
	# Danno avanzato sui Ladri rimasti: catturati se ora si può, altrimenti sfuggono
	ladri = ladri.filter(func(x): return stato.pezzi.has(x["id"]))
	while resto > 0 and not ladri.is_empty():
		if ScenariFF.catturabili(stato, terra):
			ScenariFF.cattura(self, ladri.pop_front())
		else:
			ScenariFF.sfugge(self, ladri.pop_front())
		resto -= 1
	return distrutti


## Danno ai Dahan (li distrugge quando la salute finisce).
func danneggia_dahan(terra: String, quantita: int, causa: String, esclusi: int = 0) -> int:
	if stato.protetta_da_incarna(terra):
		return 0
	# Sguardo del Sole, Natura Armoniosa: i suoi Poteri non danneggiano i Dahan
	if pagante != "" and stato.mod_turno.get("armonia_acqua_" + pagante, false) and causa == "potere":
		return 0
	if causa in ["evento", "flagello"]:
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "fortificare_focolare") and stato.presenza_di(sid, terra) > 0:
				return 0
	if "dahan_fermi" in stato.salta.get(terra, []):
		return 0
	if quantita > 0:
		quantita += stato.conta(terra, "terre_aride")
	var resto := quantita
	var morti := 0
	for p in stato.pezzi_in(terra, "dahan").slice(esclusi):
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


## Migliora 1 Esploratore (in Villaggio) o, se non ce ne sono, 1 Villaggio (in Città).
func migliora_in(terra: String, solo_esploratori := false) -> void:
	var l := stato.pezzi_in(terra, "esploratore")
	if not l.is_empty():
		sostituisci(l[0]["id"], "villaggio")
		return
	l = stato.pezzi_in(terra, "villaggio")
	if not l.is_empty() and not solo_esploratori:
		sostituisci(l[0]["id"], "citta")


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
			# Esplorazione Lontana (Evento): la fonte può essere a distanza 2
			if f == "" and stato.mod_turno.get("esplora_distanza", false) and not stato.isolata(terra):
				for a in stato.terre[terra]["adiacenti"]:
					if not stato.e_oceano(a) and not stato.isolata(a) and _fonte_esplorazione(a) != "":
						f = a
						break
			if f != "" and stato.conta(terra, "selvaggio") > 0 and not stato.mod_turno.get("ignora_selvaggio", false):
				# le Terre Selvagge fermano l'Esplorazione e se ne va un segnalino
				effetto("selvaggio_ferma", terra, ["pianta"])
				rimuovi(stato.pezzi_in(terra, "selvaggio")[0]["id"])
				continue
			if f != "":
				fonti[terra] = f
	var chiavi := fonti.keys()
	chiavi.sort()
	var plance_extra := {}
	var plance_villaggio := {}
	var senza_edifici := {}
	for terra in chiavi:
		senza_edifici[terra] = stato.conta_tipi(terra, ["villaggio", "citta"]) == 0
	for terra in chiavi:
		var isola: String = stato.terre[terra]["isola"]
		# Terre Promettenti (Evento): una volta per plancia un Villaggio invece di un Esploratore
		if stato.mod_turno.get("esplora_villaggio", false) and not plance_villaggio.has(isola):
			plance_villaggio[isola] = true
			aggiungi("villaggio", terra, fonti[terra])
		elif stato.avv("scozia", 1) and stato.fase != "preparazione" and stato.terre[terra]["costiera"] \
				and (not stato.mod_turno.get("esplora_costiera", false) or int(plance_villaggio.get(isola + "#scozia", 0)) < 2):
			# Scozia 1, porto commerciale: sulle coste arriva un Villaggio invece di un Esploratore
			plance_villaggio[isola + "#scozia"] = int(plance_villaggio.get(isola + "#scozia", 0)) + 1
			aggiungi("villaggio", terra, fonti[terra])
		else:
			aggiungi("esploratore", terra, fonti[terra])
		# Terreni Diversi: le Montagne possono nascondere l'oro
		if stato.scenario == "terreni" and stato.terre[terra]["terreno"] == "montagna":
			aggiungi("esploratore", terra, fonti[terra])
		# Furto Spregevole: nelle terre 6+ arriva anche un Ladro
		ScenariFF.furto_arrivo(self, terra)
		# Francia 1, esploratori di frontiera: 1 Esploratore in più dove non c'erano Villaggi né Città
		if stato.avv("francia", 1) and stato.fase != "preparazione" and senza_edifici[terra]:
			aggiungi("esploratore", terra, fonti[terra])
		# Ondata di Ricognizione (Evento): un Esploratore in più in ogni terra Esplorata
		for i in int(stato.mod_turno.get("esplora_extra", 0)):
			aggiungi("esploratore", terra, fonti[terra])
		# Eventi di Jagged Earth: la Frontiera Chiama, i Cartografi
		if stato.mod_turno.get("esplora_frontiera", false) and senza_edifici[terra]:
			aggiungi("esploratore", terra, fonti[terra])
		if isola in stato.mod_turno.get("esplora_extra_isole", []):
			aggiungi("esploratore", terra, fonti[terra])
		# Poteri Dimenticati, reliquia 3 degli Invasori: dove esplorano una Palude, costruiscono subito
		if stato.scenario == "dimenticati" and stato.terre[terra]["terreno"] == "palude" and Reliquie.attiva(stato, 3, "invasori"):
			costruisci_terra(terra)
		# Custodire le Coste, ondata della fase III: anche 1 Villaggio
		if stato.scenario == "coste" and stato.mod_turno.get("esplora_fase", 0) >= 3:
			aggiungi("villaggio", terra, fonti[terra])
		# Blitz: una volta per plancia, un Esploratore in più
		if stato.scenario == "blitz" and not plance_extra.has(isola):
			plance_extra[isola] = true
			aggiungi("esploratore", terra, fonti[terra])
	return chiavi


func costruisci(terreni: Array, nome_fase := "costruisci") -> void:
	fase(nome_fase, {"terreni": terreni})
	for terreno in terreni:
		for terra in stato.terre_di_terreno(terreno):
			# Scozia 3: sulle coste si costruisce anche senza Invasori, accanto a una Città
			var mappa: bool = stato.avv("scozia", 3) and stato.terre[terra]["costiera"] and stato.terre[terra]["adiacenti"].any(func(a): return stato.conta(a, "citta") > 0)
			if not stato.ha_invasori(terra) and not _deserti_uniti(terra, false) and not mappa:
				# Inghilterra 1: i servi a contratto si guadagnano la terra
				if not (stato.avv("inghilterra", 1) and _edifici_adiacenti(terra) >= 2):
					continue
			# Asburgo minerario 1, Estrazione Incessante: nelle terre Miniera la carta Costruzione fa Devastare
			if stato.avv("miniere", 1) and nome_fase == "costruisci" and stato.terra_miniera(terra):
				devasta_terra(terra)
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
	# Radici Torreggianti: all'Incarna potenziata si salta ogni Costruzione
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "albero_cuore") and stato.spiriti[sid].get("incarna_potenziata", false) and stato.incarna_di(sid) == terra:
			effetto("vitalita", terra, ["pianta"])
			return
	var citta := stato.conta(terra, "villaggio") > stato.conta(terra, "citta")
	if citta and stato.salta_azione(terra, "costruisci_citta"):
		return
	if _soffoca_col_verde(terra):
		return
	if stato.conta(terra, "malattia") > 0 and not stato.mod_turno.get("malattia_non_ferma", false):
		# la Malattia ferma la Costruzione e se ne va un segnalino
		effetto("malattia_ferma", terra, ["animale"])
		rimuovi(stato.pezzi_in(terra, "malattia")[0]["id"])
		return
	# Fango della Palude, Nessuna Fondamenta Solida: nei suoi Luoghi Sacri si costruisce solo un Esploratore
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "nessuna_fondamenta_solida") and stato.e_luogo_sacro(sid, terra):
			aggiungi("esploratore", terra)
			return
	# Terreni Diversi: le Paludi fertili costruiscono due volte, le Giungle con una Città nuova prendono Flagello
	if stato.scenario == "terreni" and not _contesto_extra.has("palude_" + terra):
		if stato.terre[terra]["terreno"] == "palude":
			_contesto_extra["palude_" + terra] = true
			_costruisci_semplice(terra, citta)
			citta = stato.conta(terra, "villaggio") > stato.conta(terra, "citta")
		elif stato.terre[terra]["terreno"] == "giungla" and citta:
			aggiungi("citta", terra)
			aggiungi_flagello(terra)
			return
	# Asburgo 2: nelle terre Interne invece di 1 Città si costruiscono 2 Villaggi
	if citta and stato.avv("asburgo", 2) and not stato.terre[terra]["costiera"]:
		aggiungi("villaggio", terra)
		aggiungi("villaggio", terra)
		return
	aggiungi("citta" if citta else "villaggio", terra)
	# Francia 2, lavoro degli schiavi: dove ci sono 2 o più Esploratori, tutti tranne 1 diventano Villaggi
	if stato.avv("francia", 2) and stato.conta(terra, "esploratore") >= 2:
		var esp: Array = stato.pezzi_in(terra, "esploratore")
		for i in range(1, esp.size()):
			sostituisci(esp[i]["id"], "villaggio")
	# Francia 4, commercio triangolare: una Città costiera porta 1 Villaggio nella terra adiacente con meno Villaggi
	if citta and stato.avv("francia", 4) and stato.terre[terra]["costiera"]:
		var dest := ""
		for a in stato.terre[terra]["adiacenti"]:
			if not stato.e_oceano(a) and (dest == "" or stato.conta(a, "villaggio") < stato.conta(dest, "villaggio")):
				dest = a
		if dest != "":
			aggiungi("villaggio", dest, terra)


func _costruisci_semplice(terra: String, citta: bool) -> void:
	aggiungi("citta" if citta else "villaggio", terra)


func devasta(terreni: Array) -> void:
	fase("devasta", {"terreni": terreni})
	var fatte := {}
	for terreno in terreni:
		for terra in stato.terre_di_terreno(terreno):
			fatte[terra] = true
			devasta_terra(terra)
	# Russia 3: rivalità fra cacciatori, devastano anche le terre con 3 o più Esploratori
	if stato.avv("russia", 3):
		for terra in stato.terre_di_gioco():
			if not fatte.has(terra) and stato.conta(terra, "esploratore") >= 3:
				devasta_terra(terra)


func devasta_terra(terra: String) -> void:
	nuovo_contesto("")
	var invasori := stato.invasori_in(terra)
	if invasori.is_empty() or stato.salta_azione(terra, "devasta"):
		return
	# Nessun Coraggio senza Numeri (Evento): si Devasta solo con più Invasori del Livello di Terrore
	if invasori.size() < int(stato.mod_turno.get("devasta_min_invasori", 0)):
		return
	# Richiamo al Commercio: la prima Devastazione diventa una Costruzione
	if "devasta_diventa_costruzione" in stato.salta.get(terra, []):
		stato.salta[terra].erase("devasta_diventa_costruzione")
		costruisci_terra(terra)
		return
	if _soffoca_col_verde(terra):
		return
	# Asburgo minerario 1: nelle terre Miniera la Malattia ferma la Devastazione come una Costruzione
	if stato.avv("miniere", 1) and stato.terra_miniera(terra) and stato.conta(terra, "malattia") > 0 and not stato.mod_turno.get("malattia_non_ferma", false):
		effetto("malattia_ferma", terra, ["animale"])
		rimuovi(stato.pezzi_in(terra, "malattia")[0]["id"])
		return
	# Avvertire del Conflitto Imminente: alcuni Dahan colpiscono prima degli Invasori
	var primi := mini(stato.conta(terra, "dahan"), int(stato.salta.get(terra + "#dahan_prima", 0)))
	if primi > 0:
		effetto("contrattacco_dahan", terra)
		danneggia_invasori(terra, 2 * primi, "dahan")
		invasori = stato.invasori_in(terra)
		if invasori.is_empty():
			return
	var danno := 0
	# Richiamo delle Terre Selvagge, Incantare gli Esploratori: fino a 2 Esploratori per Presenza non devastano
	var incantati := 0
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "incanta_esploratori"):
			incantati += 2 * stato.presenza_di(sid, terra)
	# Tana: 6 Esploratori nella terra della Tana non devastano
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "tana") and stato.incarna_di(sid) == terra:
			incantati += 6
	var meno_d: int = stato.salta.get(terra, []).count("meno_danno")
	var inerti := int(stato.salta.get(terra + "#inerti", 0))
	# Furia Terrificante: alcuni Invasori (i più forti) non partecipano alla Devastazione
	var fuori_d := int(stato.salta.get(terra + "#fuori", 0))
	if fuori_d > 0:
		invasori = invasori.duplicate()
		invasori.sort_custom(func(a, b): return stato.danno_di(a["tipo"]) > stato.danno_di(b["tipo"]))
		invasori = invasori.slice(fuori_d)
	# Esalare Confusione e Delirio: gli Invasori con Discordia non partecipano (e non la consumano)
	if int(stato.salta.get(terra + "#discordia_fuori", 0)) > 0:
		invasori = invasori.filter(func(x): return stato.discordia_di(x) == 0)
	for p in invasori:
		# Un Velo Inquietante: fino a 3 Invasori danneggiati non devastano
		if inerti > 0 and int(p.get("danno", 0)) > 0:
			inerti -= 1
			continue
		if p["tipo"] == "esploratore" and incantati > 0:
			incantati -= 1
			continue
		# chi ha la Discordia non infligge Danno, e perde 1 Discordia
		if stato.discordia_di(p) > 0:
			applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia_usata", "terra": terra, "id": p["id"]}))
			continue
		var d_p := maxi(0, stato.danno_di(p["tipo"]) - meno_d)
		# Distratti dai Problemi Locali (Paura): -1 Danno per ogni Danno subito
		if stato.mod_turno.get("meno_per_danno_subito", false):
			d_p = maxi(0, d_p - int(p.get("danno", 0)))
		# Russia 1: i cacciatori fanno +1 Danno
		if p["tipo"] == "esploratore" and stato.avv("russia", 1):
			d_p += 1
		# Comunità allo Sbando (Paura): Città e Villaggi fanno meno Danno
		if p["tipo"] == "citta":
			d_p = maxi(0, d_p - int(stato.mod_turno.get("meno_danno_citta", 0)))
		elif p["tipo"] == "villaggio":
			d_p = maxi(0, d_p - int(stato.mod_turno.get("meno_danno_villaggio", 0)))
		danno += d_p
	danno += int(stato.salta.get(terra + "#danno_extra", 0))
	# Eventi di Branch & Claw: Invasori più aggressivi
	if danno > 0:
		danno += int(stato.mod_turno.get("devasta_extra", 0))
		if stato.conta(terra, "presenza") > 0:
			danno += int(stato.mod_turno.get("devasta_presenza", 0))
		if invasori.size() >= 3:
			danno += int(stato.mod_turno.get("devasta_affollata", 0))
		danno += stato.conta(terra, "citta") * int(stato.mod_persistenti.get("citta_extra", 0))
		# Eventi di Jagged Earth: +1 Danno nelle terre con Villaggi/Città (di certe plance, o senza Discordia)
		var ee: Dictionary = stato.mod_turno.get("devasta_edifici_extra", {})
		if not ee.is_empty() and stato.conta_tipi(terra, ["villaggio", "citta"]) > 0 and str(stato.terre[terra]["isola"]) in ee.get("isole", []):
			if not ee.get("senza_discordia", false) or stato.conta_discordia(terra) == 0:
				danno += 1
		danno += stato.conta(terra, "villaggio") * int(stato.mod_persistenti.get("villaggi_extra", 0))
	# Asburgo 6: mandrie lontane, +2 Danni se una terra adiacente ha Villaggi
	if danno > 0 and stato.avv("asburgo", 6) and stato.terre[terra]["adiacenti"].any(func(a): return stato.conta(a, "villaggio") > 0):
		danno += 2
	# Eventi di Nature Incarnate
	var solo_terra := 0
	if danno > 0:
		var lett := str(stato.terre[terra]["isola"])
		var acc: Dictionary = stato.mod_turno.get("devasta_plancia_extra", {})
		if acc.has(lett):
			solo_terra = int(acc[lett])
			danno += solo_terra
			acc.erase(lett)
		if stato.mod_turno.has("caccia_diffusa") and stato.conta_tipi(terra, ["villaggio", "citta"]) > 0 and not lett in stato.mod_turno["caccia_diffusa"]:
			stato.mod_turno["caccia_diffusa"].append(lett)
			if stato.conta(terra, "bestia") > 0:
				distruggi(stato.pezzi_in(terra, "bestia")[0]["id"], "evento")
			else:
				danno += 2
		if stato.mod_turno.get("raccolto_finale", false):
			danno += 3 * stato.conta(terra, "citta")
		if stato.mod_turno.get("forza_commercio", false) and stato.conta(terra, "dahan") == 0 and stato.conta_tipi(terra, ["villaggio", "citta"]) > 0:
			danno += 1
	# Sfruttamento Crescente (carta Flagello): +2 Danni per terra
	if danno > 0 and stato.sfruttamento_turno >= 0 and stato.turno >= stato.sfruttamento_turno:
		danno += 2
	# reliquia 4 degli Spiriti: nella prossima Devastazione normale 3 Danni in meno per terra
	if stato.mod_turno.get("devasta_meno3", false):
		danno = maxi(0, danno - 3)
	var difesa := int(stato.difese.get(terra, 0))
	# Custodire le Coste: ogni Disegno di Protezione dà Difesa 3
	difesa += 3 * stato.conta(terra, "protezione")
	# Difesa Astuta (Evento): Difesa 1 per ogni Dahan
	if stato.mod_turno.get("difesa_dahan", false):
		difesa += stato.conta(terra, "dahan")
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "vitalita_della_terra") and stato.e_luogo_sacro(sid, terra):
			difesa += 3
		# Viaggio: le terre del Fiume con 4+ Dahan hanno Difesa 1
		if stato._ha_regola(sid, "popolo_del_fiume") and stato.presenza_di(sid, terra) > 0 and stato.conta(terra, "dahan") >= 4:
			difesa += 1
	# Eventi di Jagged Earth: difese dei Dahan
	if stato.conta(terra, "dahan") > 0:
		difesa += int(stato.mod_turno.get("difesa_se_dahan", 0))
		difesa += stato.conta(terra, "dahan") * int(stato.mod_persistenti.get("dahan_difesa", 0))
		if stato.conta(terra, "presenza") > 0:
			difesa += int(stato.mod_turno.get("difesa_dahan_presenza", 0))
	if stato.conta(terra, "dahan") > 0:
		if stato.mod_turno.get("forza_commercio", false):
			difesa += 2
		if stato.mod_turno.get("rete_sostegno", false):
			difesa += 1
			for a in stato.terre[terra]["adiacenti"]:
				difesa += stato.conta(a, "dahan")
	difesa = maxi(0, difesa - int(stato.mod_turno.get("difesa_spiriti_meno", 0)))
	difesa += int(stato.mod_turno.get("difesa_tutte", 0))
	danno = maxi(0, danno - difesa)
	# Strumenti della Loro Rovina (soglia): gli Invasori colpiscono quelli delle terre vicine
	if "rivolta" in stato.salta.get(terra, []):
		var vicina := ""
		for a in stato.terre[terra]["adiacenti"]:
			if not stato.e_oceano(a) and stato.ha_invasori(a) and (vicina == "" or stato.invasori_in(a).size() > stato.invasori_in(vicina).size()):
				vicina = a
		if vicina != "" and danno > 0:
			effetto("discordia", vicina, ["fuoco"])
			danneggia_invasori(vicina, danno, "discordia")
		return
	var dahan_simultanei: bool = "dahan_simultanei" in stato.salta.get(terra, [])
	# Palude Ribollente: 1 Dahan non partecipa alla Devastazione (non subisce Danni e non contrattacca)
	var fuori: int = mini(stato.conta(terra, "dahan"), stato.salta.get(terra, []).count("dahan_fuori"))
	if stato.conta_discordia(terra) > 0:
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "tumulto_delirio") and stato.incarna_di(sid) != "" and terra in stato.entro([stato.incarna_di(sid)], 1):
				fuori = stato.conta(terra, "dahan")
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "tana") and stato.incarna_di(sid) == terra:
			fuori = mini(stato.conta(terra, "dahan"), fuori + 3)
	var dahan_prima := stato.conta(terra, "dahan") - fuori
	if danno > 0:
		applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": danno, "causa": "devastazione"}))
		# Tutto si Indebolisce (carta Flagello): la terra prende Flagello già con 1 Danno
		var soglia_fl := 1 if stato.turno_indebolimento >= 0 and stato.turno >= stato.turno_indebolimento else 2
		# Resilienza: nei Luoghi Sacri della Terra servono 8 Danni in più per il Flagello
		for sid in stato.ordine_spiriti:
			if stato._ha_regola(sid, "resilienza") and stato.e_luogo_sacro(sid, terra):
				soglia_fl += 8
		# Eventi di Jagged Earth: Suolo Impoverito, Generosità della Terra Esaurita
		if stato.mod_turno.get("flagello_1_edifici", false) and stato.conta_tipi(terra, ["villaggio", "citta"]) > 0:
			soglia_fl = 1
		if stato.mod_turno.get("flagello_1_senza_presenza", false) and stato.conta(terra, "presenza") == 0:
			soglia_fl = 1
		if danno >= soglia_fl:
			# Asburgo minerario 1, Avidità Premiata: invece della cascata si migliora 1 Esploratore/Villaggio
			if stato.avv("miniere", 1) and stato.conta(terra, "flagello") > 0:
				aggiungi_flagello(terra, false)
				migliora_in(terra)
			else:
				aggiungi_flagello(terra)
			stato.mod_turno["flagello_devasta_" + str(stato.terre[terra]["isola"])] = true
			# Spogliare la Terra (Evento): dopo il Flagello se ne vanno 1 Esploratore e 1 Villaggio
			if stato.mod_turno.get("spoglia", false):
				for t2 in ["esploratore", "villaggio"]:
					var l2 := stato.pezzi_in(terra, t2)
					if not l2.is_empty():
						rimuovi(l2[0]["id"])
			# Asburgo: danno irreparabile, il Flagello di una Devastazione da 8+ Danni si conta
			if stato.avversario == "asburgo" and danno >= 8:
				stato.danni_irreparabili += 1
			# Russia 1: dove la Devastazione aggiunge Flagello, i cacciatori distruggono 1 Bestia
			if stato.avv("russia", 1) and stato.conta(terra, "bestia") > 0:
				distruggi(stato.pezzi_in(terra, "bestia")[0]["id"], "russia")
				stato.bestie_scheda += 1
			# Scozia 5: scarichi in mare, 1 Flagello anche nell'Oceano della plancia
			if stato.avv("scozia", 5) and stato.terre[terra]["costiera"] and stato.sconfitta == "":
				var oceano := "%s0" % stato.terre[terra]["isola"]
				if stato.terre.has(oceano):
					aggiungi_flagello(oceano, false, false)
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
			# Intimoriti dai Dahan (Paura): -6 Danni ai Dahan per terra
			var morti := danneggia_dahan(terra, maxi(0, danno - solo_terra - int(stato.mod_turno.get("meno_danno_dahan", 0))), "devastazione", fuori)
			_giurato_ai_dahan(terra, morti)
	# Pietra, Che si Spezzino da Soli contro la Pietra: dopo il Danno degli Invasori, 2 Danni (e metà del loro Danno)
	var spezza := int(stato.salta.get(terra + "#spezzarsi", 0))
	if spezza > 0 and danno > 0 and stato.ha_invasori(terra):
		effetto("spezzarsi", terra, ["terra"])
		danneggia_invasori(terra, 2 + (danno / 2 if spezza >= 2 else 0), "pietra")
	if stato.mod_turno.get("raccolto_finale", false):
		var ed := stato.pezzi_in(terra, "villaggio") + stato.pezzi_in(terra, "citta")
		if not ed.is_empty():
			rimuovi(ed[0]["id"])
	var superstiti := dahan_prima if dahan_simultanei else maxi(0, stato.conta(terra, "dahan") - fuori)
	superstiti = maxi(0, superstiti - primi)
	if superstiti > 0 and stato.ha_invasori(terra):
		effetto("contrattacco_dahan", terra)
		# Pioggia e Fango: il contrattacco dei Dahan fa meno Danno
		var contro := maxi(0, superstiti * maxi(0, 2 - meno_d) - int(stato.mod_turno.get("meno_contrattacco_" + terra, 0)))
		if contro > 0:
			danneggia_invasori(terra, contro, "dahan")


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
	stato.salute_meno_discordia = false
	var guariscono: bool = not stato.mod_turno.get("non_guariscono", false)
	stato.mod_turno.clear()
	stato.difese.clear()
	stato.salta.clear()
	stato.salute_extra_dahan.clear()
	# Coltre di Nebbia: nelle sue terre Invasori e Dahan non guariscono
	var senza_guarigione := {}
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "morte_lenta_silenziosa"):
			for k in stato.terre_con_presenza(sid):
				senza_guarigione[k] = true
	for p in stato.pezzi.values():
		if senza_guarigione.has(p["terra"]) and (p["tipo"] in Stato.INVASORI or p["tipo"] == "dahan"):
			continue
		if guariscono or not p["tipo"] in Stato.INVASORI:
			p["danno"] = 0
	stato.turno += 1
	ScenariFF.furto_fine_turno(stato)


# ---------------------------------------------------------------- Flagello

func aggiungi_flagello(terra: String, a_cascata: bool = true, distrugge_presenza: bool = true) -> void:
	if "blocca_flagello" in stato.salta.get(terra, []):
		return
	# Nature Incarnate, Vitalità: il Flagello non arriva, si toglie invece 1 Vitalità
	if stato.conta(terra, "vitalita") > 0:
		rimuovi(stato.pezzi_in(terra, "vitalita")[0]["id"])
		return
	var gia_flagellata := stato.conta(terra, "flagello") > 0
	# Terreni Diversi, sabbie fragili: nei Deserti il Flagello si propaga sempre
	if stato.scenario == "terreni" and stato.fase != "preparazione" and stato.terre[terra]["terreno"] == "deserto":
		gia_flagellata = true
	var dalla_scatola := false
	# Il Sacrificio Compra Tempo (Evento): i prossimi X Flagelli vengono dalla scatola
	if int(stato.mod_turno.get("flagello_dalla_scatola", 0)) > 0:
		stato.mod_turno["flagello_dalla_scatola"] = int(stato.mod_turno["flagello_dalla_scatola"]) - 1
		dalla_scatola = true
	# Pietra, Baluardo di Volontà: pagando Energia il Flagello nelle sue terre viene dalla scatola
	for sid in stato.ordine_spiriti:
		var costo := int(stato.mod_turno.get("baluardo_" + sid, 0))
		if costo > 0 and stato.presenza_di(sid, terra) > 0 and int(stato.spiriti[sid]["energia"]) >= costo \
				and stato.flagello_carta <= 3 * stato.ordine_spiriti.size():
			energia(sid, -costo)
			dalla_scatola = true
			break
	# Pietra, Dono della Resistenza della Roccia: se il Flagello non supera la sua Presenza, niente cascata né Presenze distrutte
	for sid in stato.ordine_spiriti:
		if stato._ha_regola(sid, "resistenza_roccia") and stato.presenza_di(sid, terra) > 0 and stato.conta(terra, "flagello") + 1 <= stato.presenza_di(sid, terra):
			a_cascata = false
			distrugge_presenza = false
	var rimasti := stato.flagello_carta - (0 if dalla_scatola else 1)
	applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": rimasti}))
	# carta Flagello: quando l'Isola Sana si svuota si gira e la riserva si riempie
	if rimasti <= 0 and stato.carta_flagello != "" and not stato.isola_flagellata:
		gira_carta_flagello()
		rimasti = stato.flagello_carta
		if stato.sconfitta != "":
			return
	aggiungi("flagello", terra)
	# Custodire le Coste: il Flagello cancella i Disegni di Protezione della terra
	for pz in stato.pezzi_in(terra, "protezione"):
		distruggi(pz["id"], "flagello")
	var visti := {}
	for p in stato.pezzi_in(terra, "presenza"):
		# Cuore dell'Incendio, Natura Distruttiva: il Flagello degli Spiriti non distrugge la sua Presenza
		if pagante != "" and stato._ha_regola(p["spirito"], "natura_distruttiva"):
			continue
		# Veglia del Focolare, Radicata nella Comunità: coi Dahan presenti la Presenza resta
		if stato._ha_regola(p["spirito"], "radicata_nella_comunita") and stato.conta(terra, "dahan") > 0:
			continue
		if distrugge_presenza and not visti.has(p["spirito"]):
			visti[p["spirito"]] = true
			distruggi(p["id"], "flagello")
	# se lo spazio Flagello si svuota, gli Spiriti perdono (Isola Ancora Sana: arriva una carta già girata)
	if rimasti <= 0 and stato.sconfitta == "":
		if Stato.CARTE_FLAGELLO.get(stato.carta_flagello, {}).get("sana", false):
			_nuova_carta_flagello()
			rimasti = stato.flagello_carta
		if rimasti <= 0:
			stato.sconfitta = "flagello"
	if gia_flagellata and a_cascata and stato.sconfitta == "" and not "no_cascata" in stato.salta.get(terra, []):
		var dest := _destinazione_cascata(terra)
		if dest != "":
			effetto("cascata_flagello", terra)
			aggiungi_flagello(dest, true)


## La carta Flagello passa sul lato «Isola Flagellata»: riserva nuova ed effetti immediati.
func gira_carta_flagello() -> void:
	var id := stato.carta_flagello
	var info: Dictionary = Stato.CARTE_FLAGELLO.get(id, {"n": 5})
	var n_gioc := stato.ordine_spiriti.size()
	applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "isola_flagellata", "carta": id, "terra": ""}))
	var riempi: int = int(info["n"]) * n_gioc
	if stato.flagello_dopo_giro >= 0:
		# Seconda Ondata: si usa il Flagello avanzato dalla prima partita, non quello stampato
		riempi = stato.flagello_dopo_giro
	applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": maxi(0, stato.flagello_carta) + riempi}))
	messaggio("isola_flagellata", {"carta": id})
	var plance := {}
	for k in stato.terre_di_gioco():
		plance[stato.terre[k]["isola"]] = true
	match id:
		"promising_farmlands":
			# su ogni plancia: 1 Villaggio e 1 Città in una terra interna senza Villaggi né Città
			for lettera in plance:
				for k in stato.terre_di_gioco():
					if stato.terre[k]["isola"] == lettera and not stato.terre[k]["costiera"] and stato.conta_tipi(k, ["villaggio", "citta"]) == 0:
						aggiungi("villaggio", k)
						aggiungi("citta", k)
						break
		"disintegrating_ecosystem":
			# su ogni plancia: distruggi 1 Bestia, poi 1 Flagello in una terra con Villaggio o Città
			for lettera in plance:
				for k in stato.terre_di_gioco():
					if stato.terre[k]["isola"] == lettera and stato.conta(k, "bestia") > 0:
						distruggi(stato.pezzi_in(k, "bestia")[0]["id"], "flagello")
						break
				var dest := ""
				for k in stato.terre_di_gioco():
					if stato.terre[k]["isola"] == lettera and stato.conta_tipi(k, ["villaggio", "citta"]) > 0:
						if dest == "" or stato.conta(k, "flagello") < stato.conta(dest, "flagello"):
							dest = k
				if dest != "" and stato.sconfitta == "":
					aggiungi_flagello(dest)
		"erosion_of_will":
			aggiungi_paura(2 * n_gioc)
			for sid in stato.ordine_spiriti:
				distruggi_una_presenza(sid)
				if int(stato.spiriti[sid]["energia"]) > 0:
					energia(sid, -1)
		"a_pall_upon_the_land":
			# su ogni plancia: distruggi 1 Presenza e rimuovi 1 Città
			for lettera in plance:
				var tolta := false
				for k in stato.terre_di_gioco():
					if stato.terre[k]["isola"] != lettera:
						continue
					if not tolta and stato.conta(k, "presenza") > 0:
						var pr: Array = stato.pezzi_in(k, "presenza")
						distruggi(pr[0]["id"], "flagello")
						tolta = true
				for k in stato.terre_di_gioco():
					if stato.terre[k]["isola"] == lettera and stato.conta(k, "citta") > 0:
						rimuovi(stato.pezzi_in(k, "citta")[0]["id"])
						break
		# ---- Jagged Earth
		"all_things_weaken":
			stato.turno_indebolimento = stato.turno + 1
		"invaders_find_the_land_to_their_liking":
			var per: float = [1.0, 1.5, 2.0][clampi(stato.livello_terrore() - 1, 0, 2)]
			stato.paura_per_carta += int(floor(per * n_gioc))
		"strong_earth_shatters_slowly":
			for i in n_gioc:
				var cand: Array = stato.terre_di_gioco().filter(func(k): return stato.conta(k, "flagello") == 0 and stato.terre[k]["adiacenti"].any(func(a): return stato.conta(a, "flagello") > 0))
				cand.sort_custom(func(a, b): return stato.conta(a, "presenza") < stato.conta(b, "presenza"))
				if not cand.is_empty() and stato.sconfitta == "":
					aggiungi_flagello(cand[0])
		"thriving_communities":
			for lettera in plance:
				var k4 := 0
				for k in stato.terre_di_gioco():
					if k4 >= 4 or stato.terre[k]["isola"] != lettera:
						continue
					if stato.conta(k, "villaggio") > 0:
						sostituisci(stato.pezzi_in(k, "villaggio")[0]["id"], "citta")
						k4 += 1
					elif stato.conta(k, "esploratore") > 0:
						sostituisci(stato.pezzi_in(k, "esploratore")[0]["id"], "villaggio")
						k4 += 1
		"unnatural_proliferation":
			for sid in stato.ordine_spiriti:
				var mie: Array = stato.terre_con_presenza(sid)
				if not mie.is_empty():
					aggiungi("presenza", mie[0], "", sid)
			for lettera in plance:
				var terre_p: Array = stato.terre_di_gioco().filter(func(k): return stato.terre[k]["isola"] == lettera)
				for k in terre_p:
					if stato.conta(k, "dahan") > 0:
						aggiungi("dahan", k)
						break
				var con_ed: Array = terre_p.filter(func(k): return stato.conta_tipi(k, ["villaggio", "citta"]) > 0)
				con_ed.sort_custom(func(a, b): return stato.conta_tipi(a, ["villaggio", "citta"]) < stato.conta_tipi(b, ["villaggio", "citta"]))
				if not con_ed.is_empty():
					aggiungi("citta", con_ed[0])
					aggiungi("citta", con_ed[0])
		# ---- Nature Incarnate
		"burn_brightest_before_the_end":
			for sid in stato.ordine_spiriti:
				var mie: Array = stato.terre_con_presenza(sid)
				if mie.is_empty():
					continue
				mie.sort_custom(func(a, b): return stato.invasori_in(a).size() > stato.invasori_in(b).size())
				aggiungi("presenza", mie[0], "", sid)
		"intensifying_exploitation":
			stato.sfruttamento_turno = stato.turno + 1
		"shattered_fragments_of_power":
			var pescate: Array = []
			for i in n_gioc + 2:
				if stato.mazzo_maggiori.is_empty():
					stato.mazzo_maggiori.append_array(stato.scarti_maggiori)
					stato.scarti_maggiori.clear()
					stato.mazzo_maggiori.shuffle()
				if stato.mazzo_maggiori.is_empty():
					break
				pescate.append(stato.mazzo_maggiori.pop_front())
			for sid in stato.ordine_spiriti:
				energia(sid, 2)
				if pescate.is_empty():
					continue
				var en := int(stato.spiriti[sid]["energia"])
				var scelta: String = pescate[0]
				for c in pescate:
					var cc := int(Dati.poteri[c]["costo"])
					if cc <= en + 2 and (cc > int(Dati.poteri[scelta]["costo"]) or int(Dati.poteri[scelta]["costo"]) > en + 2):
						scelta = c
				pescate.erase(scelta)
				stato.spiriti[sid]["mano"].append(scelta)
				messaggio("carta_guadagnata", {"spirito": sid, "carta": scelta})
			stato.scarti_maggiori.append_array(pescate)
		"slow_dissolution_of_will":
			for sid in stato.ordine_spiriti:
				stato.spiriti[sid]["dissoluzione"] = "selvaggio"
		"the_border_of_life_and_death":
			confine_vita_morte()
		"thriving_crops":
			for lettera in plance:
				var cand: Array = stato.terre_di_gioco().filter(func(k): return stato.terre[k]["isola"] == lettera and not stato.e_oceano(k))
				cand.sort_custom(func(a, b): return stato.conta(a, "presenza") + stato.conta(a, "dahan") < stato.conta(b, "presenza") + stato.conta(b, "dahan"))
				for k in cand.slice(0, 3):
					costruisci_terra(k)
		"aid_from_lesser_spirits":
			# 1 Potere Minore per giocatore più uno: uno a ogni Spirito, si usa ogni turno senza costo
			for sid in stato.ordine_spiriti:
				if stato.mazzo_minori.is_empty():
					stato.mazzo_minori.append_array(stato.scarti_minori)
					stato.scarti_minori.clear()
				if stato.mazzo_minori.is_empty():
					break
				var c: String = stato.mazzo_minori.pop_front()
				var sp: Dictionary = stato.spiriti[sid]
				if not sp.has("aiuti"):
					sp["aiuti"] = []
				sp["aiuti"].append(c)
				messaggio("carta_guadagnata", {"spirito": sid, "carta": c})
			if not stato.mazzo_minori.is_empty():
				stato.scarti_minori.append(stato.mazzo_minori.pop_front())


## Il Confine tra la Vita e la Morte: chi ha 2+ Presenze ne distrugge 1 e può scartare un Potere per 1 Energia.
func confine_vita_morte() -> void:
	for sid in stato.ordine_spiriti:
		if stato.presenze_sull_isola(sid) >= 2:
			distruggi_una_presenza(sid)
			var sp: Dictionary = stato.spiriti[sid]
			if sp["mano"].size() > 4:
				var piu_povera: String = sp["mano"][0]
				for c in sp["mano"]:
					if int(Dati.poteri[c]["costo"]) < int(Dati.poteri[piu_povera]["costo"]):
						piu_povera = c
				sp["mano"].erase(piu_povera)
				sp["scarti"].append(piu_povera)
				energia(sid, 1)


## Isola Ancora Sana finita: si pesca un'altra carta Flagello, che entra già girata.
func _nuova_carta_flagello() -> void:
	var altre: Array = []
	for c2 in Stato.CARTE_FLAGELLO:
		var inf2: Dictionary = Stato.CARTE_FLAGELLO[c2]
		if c2 != stato.carta_flagello and not inf2.get("sana", false) and (inf2["esp"] == "" or inf2["esp"] in stato.espansioni):
			altre.append(c2)
	if altre.is_empty():
		return
	stato.carta_flagello = altre[randi() % altre.size()]
	gira_carta_flagello()


## Distrugge una Presenza dello Spirito nella terra dove ne ha di più (scelta automatica).
func distruggi_una_presenza(sid: String, terra: String = "") -> void:
	var migliore := terra
	if migliore == "":
		for k in stato.terre_con_presenza(sid):
			if migliore == "" or _presenze(sid, k) > _presenze(sid, migliore):
				migliore = k
	if migliore == "":
		return
	for p in stato.pezzi_in(migliore, "presenza"):
		if p["spirito"] == sid:
			distruggi(p["id"], "flagello")
			return


func _presenze(sid: String, k: String) -> int:
	var n := 0
	for p in stato.pezzi_in(k, "presenza"):
		if p["spirito"] == sid:
			n += 1
	return n


func _destinazione_cascata(terra: String) -> String:
	var migliore := ""
	for a in stato.terre[terra]["adiacenti"]:
		if stato.e_oceano(a):
			continue
		if migliore == "" or stato.conta(a, "flagello") < stato.conta(migliore, "flagello"):
			migliore = a
	return migliore


## Reliquia 2 degli Invasori: gli Invasori in un Deserto contano come presenti in tutti i Deserti.
func _deserti_uniti(terra: String, edifici: bool) -> bool:
	if stato.scenario != "dimenticati" or stato.terre[terra]["terreno"] != "deserto" or not Reliquie.attiva(stato, 2, "invasori"):
		return false
	for k in stato.terre_di_gioco():
		if k != terra and stato.terre[k]["terreno"] == "deserto":
			if (edifici and stato.conta_tipi(k, ["villaggio", "citta"]) > 0) or (not edifici and stato.ha_invasori(k)):
				return true
	return false


func _fonte_esplorazione(terra: String) -> String:
	if stato.e_oceano(terra):
		return ""
	if _deserti_uniti(terra, true):
		return terra
	var no_malattia: bool = stato.salta_prossima.get("malattia_non_fonte", false)
	if stato.conta(terra, "villaggio") + stato.conta(terra, "citta") > 0 and not (no_malattia and stato.conta(terra, "malattia") > 0):
		return terra
	# una terra Isolata non è adiacente a niente
	if stato.isolata(terra):
		return ""
	for a in stato.terre[terra]["adiacenti"]:
		if not stato.e_oceano(a) and not stato.isolata(a) and stato.conta(a, "villaggio") + stato.conta(a, "citta") > 0 and not (no_malattia and stato.conta(a, "malattia") > 0):
			return a
	if stato.terre[terra]["costiera"]:
		return "%s0" % stato.terre[terra]["isola"]
	return ""
