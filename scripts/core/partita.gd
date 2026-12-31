class_name Partita
extends RefCounted
## Svolgimento di una partita al gioco base: preparazione, turni, mazzi, Paura,
## vittoria e sconfitta. Le decisioni le prendono i "decisori" (giocatore umano o IA),
## uno per Spirito, chiamati con await.

signal aggiornata
signal finita(esito: String, motivo: String)
signal richiesta_conferma(testo: String)

const FASI := ["crescita", "energia", "carte", "veloci", "invasori", "lenti", "tempo"]

var m := Motore.new()
var decisori: Dictionary = {}      # spirito -> oggetto con i metodi scegli_*
var lettere: Array = ["A"]
var poteri_disponibili: Dictionary = {}   # spirito -> Array di voci {tipo, id, velocita}
var terminata := false
var log_testo: Array = []


func s() -> Stato:
	return m.stato


# ---------------------------------------------------------------- preparazione

## Carte Paura per livello di Avversario (I/II/III).
const PAURA_AVV := {
	"": [[3, 3, 3]],
	"prussia": [[3, 3, 3], [3, 3, 3], [3, 3, 3], [3, 4, 3], [4, 4, 3], [4, 4, 3], [4, 4, 4]],
	"inghilterra": [[3, 3, 3], [3, 4, 3], [4, 4, 3], [4, 5, 4], [4, 5, 5], [4, 5, 5], [4, 5, 4]],
	"svezia": [[3, 3, 3], [3, 3, 3], [3, 4, 3], [3, 4, 3], [3, 4, 4], [4, 4, 4], [4, 4, 5]],
	"francia": [[3, 3, 3], [3, 3, 3], [3, 4, 3], [4, 4, 3], [4, 4, 4], [4, 5, 4], [4, 5, 5]],
	"scozia": [[3, 3, 3], [3, 4, 3], [4, 4, 3], [4, 5, 4], [5, 5, 4], [5, 6, 4], [6, 6, 4]],
	"asburgo": [[3, 3, 3], [3, 4, 3], [4, 5, 2], [4, 5, 3], [4, 5, 3], [4, 6, 3], [5, 6, 3]],
	"miniere": [[3, 3, 3], [3, 3, 3], [3, 3, 4], [3, 4, 4], [4, 4, 4], [4, 5, 4], [4, 5, 4]],
	"russia": [[3, 3, 3], [3, 3, 4], [4, 3, 4], [4, 4, 3], [4, 4, 4], [4, 5, 4], [5, 5, 4]],
}
## Mazzo Invasori della Prussia per livello (fasi in ordine, «-» separa solo per leggibilità).
const MAZZO_PRUSSIA := ["111-2222-33333", "111-2222-33333", "111-3-2222-3333", "11-3-2222-3333",
	"11-3-222-3333", "1-3-222-3333", "3-222-3333"]
var avversario := ""
var livello_avv := 0
var scenario := ""


func prepara(spiriti_scelti: Array, isole: Array, seme: int = -1, opzioni: Dictionary = {}) -> void:
	Dati.carica()
	# Aspetti degli Spiriti: copie modificate dei dati per questa partita
	Dati.applica_aspetti(opzioni.get("aspetti", {}))
	if seme >= 0:
		seed(seme)
	lettere = isole
	m.giocatori = spiriti_scelti.size()
	var st := Stato.new()
	m.stato = st
	avversario = opzioni.get("avversario", "")
	livello_avv = int(opzioni.get("livello", 0)) if avversario != "" else 0
	scenario = opzioni.get("scenario", "")
	# Seconda Ondata: si gioca contro lo stesso Avversario, un livello più su se l'isola era rimasta Sana
	var ondata: Dictionary = opzioni.get("ondata", {})
	if not ondata.is_empty():
		avversario = String(ondata.get("avversario", ""))
		livello_avv = int(ondata.get("livello", 0))
		if avversario != "" and not ondata.get("flagellata", false):
			livello_avv = mini(6, livello_avv + 1)
	st.espansioni = opzioni.get("espansioni", []).duplicate()
	st.avversario = avversario
	st.livello_avv = livello_avv
	st.scenario = scenario
	st.carica_isole(Dati.isole, isole)
	Disposizione.modo = "fiume" if scenario == "fiume" else ""
	Disposizione.collega(st, Dati.isole, isole)
	st.paura_per_carta = 4 * spiriti_scelti.size()
	# carta Flagello a caso, lato «Isola Sana»: 2 per giocatore più 1 (errata ufficiale)
	var carte_fl: Array = []
	for id in Stato.CARTE_FLAGELLO:
		var esp: String = Stato.CARTE_FLAGELLO[id]["esp"]
		if esp == "" or esp in st.espansioni:
			carte_fl.append(id)
	st.carta_flagello = String(opzioni.get("carta_flagello", carte_fl[randi() % carte_fl.size()]))
	st.flagello_carta = 2 * spiriti_scelti.size() + 1
	if not ondata.is_empty():
		st.ondata = int(ondata.get("ondata", 2))
		st.carta_flagello = String(ondata.get("carta_flagello", st.carta_flagello))
		if ondata.get("flagellata", false):
			# la carta torna Sana con 2 Flagelli per plancia; quando si gira si usa il Flagello avanzato
			st.flagello_carta = 2 * isole.size()
			st.flagello_dopo_giro = maxi(0, int(ondata.get("flagello_avanzato", 0)))
		st.assistenza = ondata.get("assistenza", []).duplicate()
	# Senza Eventi (opzione di Jagged Earth): al loro posto si possono Comandare le Bestie in fase II e in fase III
	if ("bc" in st.espansioni or "je" in st.espansioni or "ni" in st.espansioni) and not opzioni.get("eventi", true):
		st.comando_bestie = [2, 3]
	elif "bc" in st.espansioni or "je" in st.espansioni or "ni" in st.espansioni:
		st.mazzo_eventi = (Eventi.mazzo() if "bc" in st.espansioni else []) + (EventiJE.mazzo() if "je" in st.espansioni else []) + (EventiNI.mazzo() if "ni" in st.espansioni else [])
		st.mazzo_eventi.shuffle()
		if st.avv("francia", 2):
			Eventi.inserisci_rivolta(st)
	st.ordine_spiriti = spiriti_scelti.duplicate()
	for sid in spiriti_scelti:
		st.spiriti[sid] = {
			"id": sid, "energia": int(Dati.spiriti[sid].get("energia_iniziale", 0)), "mano": Dati.spiriti[sid]["carte_uniche"].duplicate(),
			"giocate": [], "scarti": [], "dimenticate": [],
			"rivelate_energia": 0, "rivelate_giocate": 0, "presenza_distrutta": 0,
			"elementi_extra": {}, "giocate_extra": 0, "gittata_extra": 0,
			"carte_da_guadagnare": [], "recuperi_extra": 0, "lente_come_veloci": 0,
			"ripeti_costo_max": -1, "ripeti_pagando": 0, "usati": [],
		}
		if Dati.spiriti[sid].has("grafo"):
			st.spiriti[sid]["grafo_rivelati"] = Dati.spiriti[sid]["grafo"]["inizio"].duplicate()
		st.spiriti[sid]["presenza_distrutta"] = int(Dati.spiriti[sid].get("presenze_distrutte_iniziali", 0))
		st.spiriti[sid]["preparati"] = Dati.spiriti[sid].get("preparati_iniziali", {}).duplicate()
		if Dati.spiriti[sid].has("elementi_permanenti"):
			st.spiriti[sid]["elementi_fissi"] = Dati.spiriti[sid]["elementi_permanenti"].duplicate()
		if Dati.spiriti[sid].get("regole_speciali", []).has("terrore_terra"):
			st.buio.append("esploratore")
		if Dati.spiriti[sid].has("tracce_crescita"):
			st.spiriti[sid]["rivelate_c"] = []
			for i in Dati.spiriti[sid]["tracce_crescita"].size():
				st.spiriti[sid]["rivelate_c"].append(0)
			st.spiriti[sid]["da_sbloccare"] = []
			st.spiriti[sid]["sbloccate"] = []
	# mazzi
	st.mazzo_minori = Dati.carte_di_tipo("minore", st.espansioni)
	st.mazzo_minori.shuffle()
	st.mazzo_maggiori = Dati.carte_di_tipo("maggiore", st.espansioni)
	st.mazzo_maggiori.shuffle()
	for c in st.assistenza:
		st.mazzo_minori.erase(c)
		st.mazzo_maggiori.erase(c)
	var paura := Dati.paura.filter(func(c): return c.get("espansione", "") == "" or c["espansione"] in st.espansioni).map(func(c): return c["id"])
	paura.shuffle()
	var soglie: Array = PAURA_AVV.get(avversario, PAURA_AVV[""])[mini(livello_avv, PAURA_AVV.get(avversario, PAURA_AVV[""]).size() - 1)]
	st.soglie_terrore = soglie.duplicate()
	if scenario == "invocazione":
		# Invocazione Elementale: 1 carta Paura in più nel Livello di Terrore I
		st.soglie_terrore[0] += 1
		soglie = st.soglie_terrore
	if scenario == "rituali" or scenario == "coste":
		# Rituali del Terrore: tutte le carte Paura nel mazzo, il Terrore sale solo coi Rituali.
		# Custodire le Coste: le carte rimaste vanno in fondo al mazzo (che si rimescola se finisce).
		st.mazzo_paura = paura
	else:
		st.mazzo_paura = paura.slice(0, soglie[0] + soglie[1] + soglie[2])
	# Inghilterra 6: un segnalino Paura in più per giocatore nella riserva
	if st.avv("inghilterra", 6):
		st.paura_per_carta += spiriti_scelti.size()
	st.mazzo_invasori = _mazzo_invasori()
	if st.avv("inghilterra", 3):
		st.riquadro_immigrazione = true
	# Blitz: un Flagello in più per plancia sulla carta Flagello
	if scenario == "blitz":
		st.flagello_carta += isole.size()
	# pezzi stampati sulle plance
	for lettera in isole:
		for t in Dati.isole[lettera]["terre"]:
			var chiave := "%s%d" % [lettera, int(t["n"])]
			for pezzo0 in t["preparazione"]:
				var pezzo: String = pezzo0
				if not ondata.is_empty():
					if pezzo == "villaggio_discordia":
						pezzo = "villaggio"
					# Seconda Ondata: niente Flagello, Dahan e segnalini stampati; gli Invasori più verso la costa
					if pezzo in Stato.INVASORI:
						var n := int(t["n"])
						var sposta: int = {2: 3, 3: 2, 4: 1}.get(st.ondata, 0)
						if n >= 6 and sposta > 0:
							n -= sposta
						m.aggiungi(pezzo, "%s%d" % [lettera, n])
					continue
				if pezzo.begins_with("bc_"):
					# icone di Branch & Claw stampate sulle plance: Bestie, Malattia, Terre Selvagge
					if "bc" in st.espansioni or "je" in st.espansioni or "ni" in st.espansioni:
						m.aggiungi({"bc_bestie": "bestia", "bc_spirale": "malattia", "bc_selvaggio": "selvaggio"}[pezzo], chiave)
					continue
				# plance tematiche: Terre Aride (Jagged Earth) e Vitalità (Nature Incarnate) del tappetino
				if pezzo == "je_aride":
					if "je" in st.espansioni:
						m.aggiungi("terre_aride", chiave)
					continue
				if pezzo == "ni_vitalita":
					if "ni" in st.espansioni:
						m.aggiungi("vitalita", chiave)
					continue
				if pezzo == "villaggio_discordia":
					# plance tematiche: Villaggio con l'icona della Discordia sopra (solo con Branch & Claw)
					var idv := m.aggiungi("villaggio", chiave)
					if "bc" in st.espansioni:
						m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia", "terra": chiave, "id": idv}))
					continue
				if pezzo == "flagello":
					m.aggiungi("flagello", chiave)
				else:
					m.aggiungi(pezzo, chiave)
	_preparazione_avversario()
	if not ondata.is_empty():
		_prepara_ondata(ondata)
	# Presenza iniziale degli Spiriti (ognuno sulla propria plancia)
	for i in spiriti_scelti.size():
		var sid: String = spiriti_scelti[i]
		var lettera: String = isole[i % isole.size()]
		for regola in Dati.spiriti[sid]["preparazione"]:
			var dove := _terra_preparazione(lettera, regola)
			if dove != "":
				for j in int(regola.get("presenze", 1)):
					m.aggiungi("presenza", dove, "", sid)
				# Cuore dell'Incendio: Flagello preso dalla scatola, non dalla carta
				for j in int(regola.get("flagelli", 0)):
					m.aggiungi("flagello", dove)
				if regola.has("segnalino"):
					m.aggiungi(regola["segnalino"], dove, "", sid if regola["segnalino"] == "incarna" else "")
				for j in int(regola.get("dahan", 0)):
					m.aggiungi("dahan", dove)
	# Svezia 4: si scarta la prima carta Invasore e si aggiunge un Villaggio per plancia
	if st.avv("svezia", 4) and not st.mazzo_invasori.is_empty():
		var scartata: String = st.mazzo_invasori.pop_front()
		var terreni := terreni_carta(scartata)
		for lettera in lettere:
			var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and _terra_di(k, terreni))
			cand.sort_custom(func(a, b): return st.invasori_in(a).size() < st.invasori_in(b).size())
			if not cand.is_empty():
				m.aggiungi("villaggio", cand[0])
	if scenario == "dimenticati":
		Reliquie.prepara(m, lettere)
	# Giorni Spezzati: il mazzetto dei Giorni Mai Esistiti (4 Minori e 4 Maggiori, 6 e 6 con 1-2 giocatori)
	for sid in spiriti_scelti:
		if st._ha_regola(sid, "giorni_mai_esistiti"):
			var nn := 6 if spiriti_scelti.size() <= 2 else 4
			st.spiriti[sid]["giorni"] = st.mazzo_minori.slice(0, nn) + st.mazzo_maggiori.slice(0, nn)
			for c in st.spiriti[sid]["giorni"]:
				st.mazzo_minori.erase(c)
				st.mazzo_maggiori.erase(c)
			if lettere.size() == 1:
				st.guadagna_tempo(sid)
	if scenario == "furto":
		ScenariFF.prepara_furto(st)
	if scenario == "invocazione":
		# 1 Villaggio nella terra 6 di ogni plancia, mazzo Invasori accelerato, spigoli delle terre
		for lettera in lettere:
			m.aggiungi("villaggio", "%s6" % lettera)
		ScenariFF.accelera(st)
		ScenariFF.calcola_spigoli(st, lettere)
	# prima Esplorazione
	m.fase("preparazione")
	var prima: String = st.mazzo_invasori.pop_front()
	st.slot_esplora = prima
	_impero_ascendente(m.esplora(terreni_carta(prima)))
	_avanza_carte_invasori()
	# Blitz: gli Invasori fanno un altro giro di azioni (Costruiscono ed Esplorano)
	if scenario == "blitz" and not st.mazzo_invasori.is_empty():
		m.costruisci(terreni_carta(st.slot_costruisci))
		st.slot_esplora = st.mazzo_invasori.pop_front()
		m.esplora(terreni_carta(st.slot_esplora))
		_avanza_carte_invasori()
	if scenario == "cuore_isola":
		_prepara_cuore_isola(spiriti_scelti)


## Mazzo Invasori: 3/4/5 carte delle fasi I/II/III, o la sequenza della Prussia.
func _mazzo_invasori() -> Array:
	var per_fase := {}
	for fase_inv in [1, 2, 3]:
		var carte := Dati.invasori.filter(func(c): return int(c["fase"]) == fase_inv and not c.get("speciale", false)).map(func(c): return c["id"])
		carte.shuffle()
		per_fase[fase_inv] = carte
	var schema := "111-2222-33333"
	if avversario == "prussia":
		schema = MAZZO_PRUSSIA[mini(livello_avv, MAZZO_PRUSSIA.size() - 1)]
	if avversario == "scozia" and livello_avv >= 2:
		# Scozia: la carta «Terre Costiere» è la terza della fase II (C); dal livello 4 l'ultima della fase I diventa una III
		schema = "11-22-1-C2-33333" if livello_avv < 4 else "11-22-3-C2-3333"
		per_fase[2].erase("c")
	if avversario == "asburgo" and livello_avv >= 3:
		schema = "11-2222-33333"
	if avversario == "russia" and livello_avv >= 4:
		schema = "111-2-3-2-3-2-3-2-33"
	if avversario == "miniere" and livello_avv >= 4:
		# Depositi di Sale: via la carta «Terre Costiere», il Sale al posto della seconda carta di fase II
		schema = "111-2S22-33333"
		per_fase[2].erase("c")
	var r: Array = []
	for ch in schema.replace("-", ""):
		if ch == "C":
			r.append("c")
			continue
		if ch == "S":
			r.append("sale")
			continue
		var f := int(ch)
		if not per_fase[f].is_empty():
			r.append(per_fase[f].pop_front())
	return r


static func _fase_carta_statica(id: String) -> int:
	for c in Dati.invasori:
		if c["id"] == id:
			return int(c["fase"])
	return 1


## Poteri Lenti usati subito (Eventi): per gli Spiriti indicati (tutti se vuoto), fino a «quanti» ciascuno.
func usa_lenti_subito(chi: Array = [], quanti: int = 99) -> void:
	var st := s()
	for sid in st.ordine_spiriti:
		if not chi.is_empty() and not sid in chi:
			continue
		var usati := 0
		while usati < quanti:
			var disp: Array = poteri_usabili(sid, "lenta").filter(func(v): return v["tipo"] == "carta")
			if disp.is_empty():
				break
			var voce = await decisori[sid].scegli_potere(self, sid, disp)
			if voce == null:
				break
			await usa_potere(sid, voce)
			usati += 1
			if _controlla_fine():
				return


func _fase_carta(id: String) -> int:
	for c in Dati.invasori:
		if c["id"] == id:
			return int(c["fase"])
	return 0


func _terra_di(k: String, terreni: Array) -> bool:
	var t: Dictionary = s().terre[k]
	for x in terreni:
		if t["terreno"] == x or (x == "costiera" and t["costiera"]):
			return true
	return false


func _terra_numero(lettera: String, n: int) -> String:
	var k := "%s%d" % [lettera, n]
	return k if s().terre.has(k) else ""


## Pezzi in più della preparazione per Avversario (su ogni plancia).
func _preparazione_avversario() -> void:
	var st := s()
	for lettera in lettere:
		if st.avv("prussia", 1):
			m.aggiungi("villaggio", _terra_numero(lettera, 3))
		if st.avv("inghilterra", 2):
			m.aggiungi("citta", _terra_numero(lettera, 1))
			m.aggiungi("villaggio", _terra_numero(lettera, 2))
		if st.avv("svezia", 2):
			var t4 := _terra_numero(lettera, 4)
			m.aggiungi("citta", t4)
			for p in st.pezzi_in(t4, "flagello"):
				m.sposta(p["id"], _terra_numero(lettera, 5))
		if st.avv("svezia", 6):
			var t8 := _terra_numero(lettera, 8)
			m.aggiungi("villaggio", t8)
			m.aggiungi("flagello", t8)
		if st.avv("scozia", 2):
			m.aggiungi("citta", _terra_numero(lettera, 2))
		if st.avv("asburgo", 2):
			# più rurale che urbana: 1 Villaggio nella terra 2 e 1 nella terra più alta senza pezzi iniziali
			m.aggiungi("villaggio", _terra_numero(lettera, 2))
			for n in range(8, 0, -1):
				var k := _terra_numero(lettera, n)
				if k != "" and st.pezzi_in(k).is_empty():
					m.aggiungi("villaggio", k)
					break
		if st.avv("miniere", 2):
			# minatori da ogni dove: 1 Esploratore in ogni terra senza Dahan; Malattia e Città nella terra più alta con un Villaggio stampato
			for k in st.terre_di_gioco():
				if st.terre[k]["isola"] == lettera and not st.e_oceano(k) and st.conta(k, "dahan") == 0:
					m.aggiungi("esploratore", k)
			var alta := 0
			for t in Dati.isole[lettera]["terre"]:
				if "villaggio" in t["preparazione"]:
					alta = maxi(alta, int(t["n"]))
			if alta > 0:
				m.aggiungi("malattia", _terra_numero(lettera, alta))
				m.aggiungi("citta", _terra_numero(lettera, alta))
		if st.avv("russia", 1):
			# i cacciatori cercano pelli e corna: 1 Bestia e 1 Esploratore nella terra più alta senza Villaggi/Città
			for n in range(8, 0, -1):
				var k := _terra_numero(lettera, n)
				if k != "" and st.conta_tipi(k, ["villaggio", "citta"]) == 0:
					m.aggiungi("bestia", k)
					m.aggiungi("esploratore", k)
					break
		if st.avv("francia", 3):
			# piantagioni precoci: 1 Villaggio nella terra col numero più alto senza Villaggi, 1 nella terra 1
			for n in range(8, 0, -1):
				var k := _terra_numero(lettera, n)
				if st.conta(k, "villaggio") == 0:
					m.aggiungi("villaggio", k)
					break
			m.aggiungi("villaggio", _terra_numero(lettera, 1))


## Proteggere il cuore dell'isola: terre interne, via gli Esploratori, un Esploratore e una Presenza
## nel cuore di ogni plancia, due carte Potere in più a testa.
func _prepara_cuore_isola(spiriti_scelti: Array) -> void:
	var st := s()
	st.terre_interne = []
	for lettera in lettere:
		var k := _terra_numero(lettera, 7)
		if lettere.size() >= 3:
			# con 3-4 plance il cuore è la terra della plancia che tocca più terre delle altre plance
			var migliore := k
			var best := -1
			for c in st.terre_di_gioco():
				if st.terre[c]["isola"] != lettera:
					continue
				var fuori: int = st.terre[c]["adiacenti"].filter(func(a): return st.terre[a]["isola"] != lettera and not st.e_oceano(a)).size()
				if fuori > best:
					best = fuori
					migliore = c
			k = migliore
		st.terre_interne.append(k)
	for k in st.terre_di_gioco():
		for p in st.pezzi_in(k, "esploratore"):
			m.rimuovi(p["id"])
	for i in lettere.size():
		var k: String = st.terre_interne[i]
		m.aggiungi("esploratore", k)
		if i < spiriti_scelti.size():
			m.aggiungi("presenza", k, "", spiriti_scelti[i])
	for sid in spiriti_scelti:
		for mazzo in ["mazzo_minori", "mazzo_maggiori"]:
			var lista: Array = st.get(mazzo)
			if not lista.is_empty():
				st.spiriti[sid]["mano"].append(lista.pop_front())


func _terra_preparazione(lettera: String, regola: Dictionary) -> String:
	var st := s()
	var candidati: Array = []
	for k in st.terre.keys():
		var t: Dictionary = st.terre[k]
		if t["isola"] != lettera:
			continue
		if regola.has("numero"):
			if t["n"] == int(regola["numero"]):
				return k
			continue
		var terreno: String = regola.get("terreno", "")
		if terreno == "oceano":
			if t["terreno"] == "oceano":
				return k
			continue
		if t["terreno"] == "oceano":
			continue
		if terreno == "costiera" and not t["costiera"]:
			continue
		if terreno == "deserto_o_montagna":
			if not t["terreno"] in ["deserto", "montagna"]:
				continue
		elif terreno != "" and terreno != "costiera" and t["terreno"] != terreno:
			continue
		candidati.append(k)
	if regola.get("scelta", "") == "con_bestie_ovunque":
		# Zanne Affilate: la seconda Presenza va in una terra con Bestie, ovunque sull'isola
		var con: Array = st.terre_di_gioco().filter(func(k): return st.conta(k, "bestia") > 0)
		con.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
		return con[0] if not con.is_empty() else ""
	match regola.get("scelta", "piu_alta"):
		"senza_dahan":
			candidati = candidati.filter(func(k): return st.conta(k, "dahan") == 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_dahan", "piu_dahan_seconda":
			candidati.sort_custom(func(a, b):
				var da: int = st.conta(a, "dahan")
				var db: int = st.conta(b, "dahan")
				return da > db if da != db else st.terre[a]["n"] > st.terre[b]["n"])
			if regola["scelta"] == "piu_dahan_seconda":
				candidati = candidati.slice(1)
		"piu_bassa":
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] < st.terre[b]["n"])
		"con_bestie":
			candidati = candidati.filter(func(k): return st.conta(k, "bestia") > 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"con_flagello":
			candidati = candidati.filter(func(k): return st.conta(k, "flagello") > 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_alta_villaggio_stampato":
			var stampati: Array = []
			for t in Dati.isole[lettera]["terre"]:
				if "villaggio" in t["preparazione"]:
					stampati.append("%s%d" % [lettera, int(t["n"])])
			candidati = candidati.filter(func(k): return k in stampati)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_alta_vicino_giungla":
			candidati = candidati.filter(func(k): return st.terre[k]["adiacenti"].any(func(a): return st.terre.has(a) and st.terre[a]["terreno"] == "giungla"))
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_alta_senza_flagello":
			candidati = candidati.filter(func(k): return st.conta(k, "flagello") == 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_alta_con_dahan":
			candidati = candidati.filter(func(k): return st.conta(k, "dahan") > 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_bassa_due_dahan":
			candidati = candidati.filter(func(k): return st.conta(k, "dahan") >= 2)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] < st.terre[b]["n"])
		"piu_bassa_con_dahan":
			candidati = candidati.filter(func(k): return st.conta(k, "dahan") > 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] < st.terre[b]["n"])
		"piu_alta_con_dahan":
			candidati = candidati.filter(func(k): return st.conta(k, "dahan") > 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
		"piu_bassa_senza_dahan":
			candidati = candidati.filter(func(k): return st.conta(k, "dahan") == 0)
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] < st.terre[b]["n"])
		"vicina_flagello_o_deserto":
			# accanto alla Presenza già messa: una terra col Flagello, altrimenti un Deserto
			var vicine: Array = candidati.filter(func(k): return st.conta(k, "presenza") == 0 and st.terre[k]["adiacenti"].any(func(a): return st.conta(a, "presenza") > 0))
			var col_fl: Array = vicine.filter(func(k): return st.conta(k, "flagello") > 0)
			candidati = col_fl if not col_fl.is_empty() else vicine.filter(func(k): return st.terre[k]["terreno"] == "deserto")
			if candidati.is_empty():
				candidati = vicine
		_:
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
	if candidati.is_empty() and Disposizione.tematica(lettere) and not regola.has("numero") and regola.get("terreno", "") != "oceano":
		# mappa tematica: la plancia può non avere quel terreno (o quella condizione); si usa la terra
		# con il numero più alto dello stesso terreno, altrimenti la più alta della plancia
		var terreno_r: String = regola.get("terreno", "")
		for passo in 2:
			for k in st.terre.keys():
				var t2: Dictionary = st.terre[k]
				if t2["isola"] == lettera and t2["terreno"] != "oceano" and (passo == 1 or t2["terreno"] == terreno_r) and st.conta(k, "presenza") == 0:
					candidati.append(k)
			if not candidati.is_empty():
				break
		candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
	return candidati[0] if not candidati.is_empty() else ""


static func terreni_carta(id: String) -> Array:
	for c in Dati.invasori:
		if c["id"] == id:
			return c["terreni"]
	return []


func _avanza_carte_invasori() -> void:
	var st := s()
	# Inghilterra 3-4: la carta che lascia la Devastazione scivola sul riquadro dell'Alta immigrazione
	if st.riquadro_immigrazione and st.slot_devasta != "":
		st.alta_immigrazione = st.slot_devasta
		if not st.avv("inghilterra", 4) and _fase_carta(st.alta_immigrazione) == 2:
			st.alta_immigrazione = ""
			st.riquadro_immigrazione = false
	if st.slot_devasta != "":
		st.scarti_invasori.append(st.slot_devasta)
	st.slot_devasta = st.slot_costruisci
	st.slot_costruisci = st.slot_esplora
	st.slot_esplora = ""


# ---------------------------------------------------------------- turno

func gioca() -> void:
	while not terminata:
		await turno()
		if _controlla_fine():
			return


func turno() -> void:
	var st := s()
	if scenario == "dimenticati":
		for k in st.reliquie.keys():
			Reliquie.controlla(m, k)
		if _controlla_fine():
			return
	# Il Destino si Compie: prima della prima Crescita ogni Spirito sceglie i Poteri del suo Destino
	if scenario == "destino" and not st.destino_fatto:
		await _draft_destino()
	# 1. Crescita
	m.fase("crescita", {"turno": st.turno})
	for sid in st.ordine_spiriti:
		await _crescita(sid)
		if _controlla_fine():
			return
	# Rituali della Fiamma Distruttrice: dopo tutta la Crescita
	if scenario == "fiamma":
		await _offri_fiamma()
		if _controlla_fine():
			return
	# 2. Energia
	m.fase("energia")
	for sid in st.ordine_spiriti:
		var bonus := 1 if st.isola_flagellata and st.carta_flagello == "back_against_the_wall" else 0
		# Poteri Dimenticati, reliquia 3 degli Spiriti: +2 Energia se in questo turno non hai recuperato carte
		if scenario == "dimenticati" and Reliquie.attiva(st, 3, "spiriti") and not st.spiriti[sid].get("ha_recuperato", false):
			bonus += 2
		st.spiriti[sid]["ha_recuperato"] = false
		# Patti di Potere e Protezione: 1 Energia in meno a turno per ogni patto
		bonus -= int(st.spiriti[sid].get("patti", 0))
		# Nature Incarnate, Patti: Energia persa a ogni turno
		bonus -= int(st.spiriti[sid].get("patti_energia", 0))
		m.energia(sid, maxi(0, st.energia_per_turno(sid) + bonus))
		# Danza dei Terremoti, Crescendo Cataclismico: le carte imminenti guadagnano Energia
		if st._ha_regola(sid, "crescendo_cataclismico"):
			var passo := 1 + st.caselle_scoperte(sid, "imminente_energia")
			for x in st.spiriti[sid].get("imminenti", []):
				x["e"] = int(x["e"]) + passo
			_gioca_imminenti(sid)
	# Invocazione Elementale: segnalini Elemento sugli spigoli
	if scenario == "invocazione":
		await ScenariFF.invocazione_spiriti(self)
	# 3. Carte Potere
	m.fase("carte")
	for sid in st.ordine_spiriti:
		var scelte: Array = await decisori[sid].scegli_carte_da_giocare(self, sid)
		gioca_carte(sid, scelte)
		if st._ha_regola(sid, "danza_decenni"):
			_rendi_imminenti(sid)
		if st._ha_regola(sid, "via_guarigione"):
			await _via_guarigione(sid)
		# Aiuto dagli Spiriti Minori (carta Flagello): il Potere ricevuto si usa ogni turno senza costo
		for c in st.spiriti[sid].get("aiuti", []):
			if not c in st.spiriti[sid]["giocate"]:
				st.spiriti[sid]["giocate"].append(c)
	aggiornata.emit()
	# 4. Poteri Veloci
	m.fase("veloci")
	# Soffio di Tenebra: all'Incarna potenziata si Rapisce 1 Esploratore/Villaggio
	for sid in st.ordine_spiriti:
		if st._ha_regola(sid, "terrore_terra") and st.spiriti[sid].get("incarna_potenziata", false) and st.incarna_di(sid) != "":
			var ki14 := st.incarna_di(sid)
			var pz14: Array = st.pezzi_in(ki14, "villaggio") + st.pezzi_in(ki14, "esploratore")
			if not pz14.is_empty():
				m.nuovo_contesto(sid)
				m.rapisci(pz14[0]["id"])
	Aspetti.inizio_fase_poteri(self, "veloce")
	await _fase_poteri("veloce")
	st.mod_turno["fine_veloci"] = true
	var finita := _controlla_fine()
	st.mod_turno.erase("fine_veloci")
	if finita:
		return
	# 5. Invasori
	await _fase_invasori()
	if _controlla_fine():
		return
	# 6. Poteri Lenti
	# Il Colosso si Alza: una volta per turno l'Incarna viene Spinta o va in un Luogo Sacro (scelta automatica)
	for sid in st.ordine_spiriti:
		if st._ha_regola(sid, "behemoth_sorge"):
			_muovi_incarna_verso_invasori(sid, 1, true)
		m.fase("lenti")
	Aspetti.inizio_fase_poteri(self, "lenta")
	await _fase_poteri("lenta")
	if _controlla_fine():
		return
	# Il Grande Fiume: i Villaggi migrano verso est
	if scenario == "fiume":
		ScenariFF.fiume_migrazione(self)
		aggiornata.emit()
		if _controlla_fine():
			return
	# 7. Il tempo passa
	m.fase("tempo")
	_tempo_passa()
	aggiornata.emit()


func _crescita(sid: String) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var dati: Dictionary = Dati.spiriti[sid]
	var azioni: Array = dati.get("crescita_sempre", []).duplicate()
	# alcune opzioni costano Energia (si possono scegliere solo se la si ha); alcuni Spiriti ne scelgono due
	var disponibili: Array = []
	# Luce delle Stelle: le tracce di Crescita svuotate sbloccano una delle loro due opzioni
	if sp.has("da_sbloccare"):
		for idx in sp["da_sbloccare"]:
			var opz: Array = dati["tracce_crescita"][idx]["opzioni"]
			var iz: int = await decisori[sid].scegli_crescita(self, sid, opz)
			sp["sbloccate"].append(opz[clampi(iz, 0, opz.size() - 1)])
			m.messaggio("crescita_sbloccata", {"spirito": sid})
		sp["da_sbloccare"].clear()
	for o in dati["crescita"] + sp.get("sbloccate", []):
		# Nature Incarnate: opzioni di Crescita usabili una sola volta per partita
		if o.any(func(a): return a["op"] == "una_volta") and sp.get("una_volta_usata", false):
			continue
		if o.any(func(a): return a["op"] == "richiede_guarigione") and sp.get("guarigioni", []).is_empty():
			continue
		var costo := 0
		for a in o:
			if a["op"] == "costo":
				costo += int(a["n"])
		if costo <= int(sp["energia"]):
			disponibili.append(o)
	for volta in int(dati.get("crescita_scelte", 1)):
		if disponibili.is_empty():
			break
		var i: int = await decisori[sid].scegli_crescita(self, sid, disponibili)
		var scelta_o: Array = disponibili[clampi(i, 0, disponibili.size() - 1)]
		disponibili.erase(scelta_o)
		if scelta_o.any(func(a): return a["op"] == "una_volta"):
			sp["una_volta_usata"] = true
		azioni.append_array(scelta_o)
		# l'Energia per la seconda scelta va ricontata
		var spesa := 0
		for a in scelta_o:
			if a["op"] == "costo":
				spesa += int(a["n"])
		disponibili = disponibili.filter(func(o):
			var c := 0
			for a in o:
				if a["op"] == "costo":
					c += int(a["n"])
			return c <= int(sp["energia"]) - spesa)
	# Cercatore: azioni dei nodi scoperti della traccia a rete, ogni turno
	if not st.grafo_di(sid).is_empty():
		for k in st.nodi_rivelati(sid):
			match String(st.grafo_di(sid)["nodi"][k].get("azione", "")):
				"muovi_presenza":
					await _muovi_presenza(sid, 1)
				"spingi_edificio":
					_spingi_edificio(sid)
		_responsabilita(sid)
	# caselle «Sposta una Presenza» scoperte sulle tracce: ogni turno, durante la Crescita
	for tr in ["energia", "giocate"]:
		var traccia: Array = Dati.spiriti[sid][tr]
		for i in range(0, mini(int(sp["rivelate_" + tr]) + 1, traccia.size())):
			if str(traccia[i]) == "muovi_presenza":
				await _muovi_presenza(sid, 1)
			elif str(traccia[i]) == "scarta_due" and st._ha_regola(sid, "intuizioni_del_mondo"):
				# Memoria Mutevole: con molti segnalini se ne scartano 2 per +1 carta giocabile
				var prep: Dictionary = sp.get("preparati", {})
				var tot := 0
				for e in prep:
					tot += int(prep[e])
				if tot >= 4:
					for j in 2:
						for e in prep:
							if int(prep[e]) > 0:
								prep[e] = int(prep[e]) - 1
								break
					sp["giocate_extra"] = int(sp["giocate_extra"]) + 1
			elif str(traccia[i]) == "raduna_flagello":
				# Acque Ferite: Raduna 1 Flagello in una sua terra (da una terra vicina con 2+ Flagelli)
				for k17 in st.terre_con_presenza(sid):
					var fonti17: Array = st.terre[k17]["adiacenti"].filter(func(x): return st.conta(x, "flagello") >= 2 and st.presenza_di(sid, x) == 0)
					if not fonti17.is_empty() and st.conta(k17, "flagello") == 0:
						m.nuovo_contesto(sid)
						m.sposta(st.pezzi_in(fonti17[0], "flagello")[0]["id"], k17)
						break
			elif str(traccia[i]) == "raduna_dahan":
				azioni.append({"op": "raduna_dahan_crescita"})
			elif str(traccia[i]) == "potenzia_incarna":
				sp["incarna_potenziata"] = true
			elif str(traccia[i]) == "spingi_incarna":
				var ef12 := Effetti.new(m, sid)
				m.nuovo_contesto(sid)
				ef12.spingi_incarna(0)
			elif str(traccia[i]) == "spingi_dahan":
				_spingi_dahan_traccia(sid)
			elif str(traccia[i]) == "carta_pagando" and int(sp["energia"]) >= 4:
				# Molte Menti: paga 2 Energia per guadagnare una carta Potere
				m.energia(sid, -2)
				await guadagna_carta(sid, "minore")
	# Nature Incarnate: la casella Bonus scoperta dà la sua azione a ogni Crescita
	if sp.get("bonus_rivelato", false):
		azioni.append_array(Dati.spiriti[sid].get("bonus", []))
	if st.recupera_una_rivelata(sid) and not sp["scarti"].is_empty():
		var c: String = await decisori[sid].scegli_carta_da_recuperare(self, sid)
		_recupera(sid, c)
	for a in azioni:
		match a["op"]:
			"recupera_carte":
				sp["ha_recuperato"] = true
				sp["mano"].append_array(sp["scarti"])
				sp["scarti"].clear()
				m.messaggio("recupero_carte", {"spirito": sid})
			"recupera_una":
				sp["ha_recuperato"] = true
				if not sp["scarti"].is_empty():
					var c: String = await decisori[sid].scegli_carta_da_recuperare(self, sid)
					_recupera(sid, c)
			"carta_potere":
				await guadagna_carta(sid, "")
			"energia":
				m.energia(sid, int(a["n"]))
			"costo":
				m.energia(sid, -int(a["n"]))
			"giocata_extra":
				sp["giocate_extra"] = int(sp["giocate_extra"]) + 1
			"lente_come_veloci":
				sp["lente_come_veloci"] = int(sp["lente_come_veloci"]) + 1
			"recupera_meta":
				# recupera metà delle carte scartate (per eccesso), le più costose
				sp["ha_recuperato"] = true
				var sc: Array = sp["scarti"].duplicate()
				sc.sort_custom(func(x, y): return int(Dati.poteri[x]["costo"]) > int(Dati.poteri[y]["costo"]))
				for i in ceili(sc.size() / 2.0):
					sp["scarti"].erase(sc[i])
					sp["mano"].append(sc[i])
			"danno_crescita":
				# 2 Danni in una terra con la propria Presenza (quella con più Invasori)
				var mie6: Array = st.terre_con_presenza(sid).filter(func(x): return st.ha_invasori(x))
				mie6.sort_custom(func(x, y): return st.invasori_in(x).size() > st.invasori_in(y).size())
				if not mie6.is_empty():
					var ef6 := Effetti.new(m, sid)
					ef6.terra = mie6[0]
					m.nuovo_contesto(sid)
					ef6.esegui([{"op": "danno", "n": int(a.get("n", 2))}])
			"muovi_presenza":
				await _muovi_presenza(sid, int(a.get("g", 1)))
			"richiede_guarigione":
				pass
			"presenza_distrutta_crescita":
				var terre16 := terre_per_presenza(sid, a)
				if not terre16.is_empty() and int(sp["presenza_distrutta"]) > 0:
					terre16.sort_custom(func(x, y): return st.invasori_in(x).size() > st.invasori_in(y).size())
					m.nuovo_contesto(sid)
					Effetti.new(m, sid).aggiungi_presenza_da_traccia(sid, terre16[0], "distrutta")
			"presenze_distrutte_insieme":
				# fino a 3 Presenze distrutte insieme in una terra entro la Gittata (quella con più Invasori)
				var terre10 := terre_per_presenza(sid, a)
				if not terre10.is_empty() and int(sp["presenza_distrutta"]) > 0:
					terre10.sort_custom(func(x, y): return st.invasori_in(x).size() + st.presenza_di(sid, x) > st.invasori_in(y).size() + st.presenza_di(sid, y))
					var ef10 := Effetti.new(m, sid)
					m.nuovo_contesto(sid)
					for i10 in mini(3, int(sp["presenza_distrutta"])):
						ef10.aggiungi_presenza_da_traccia(sid, terre10[0], "distrutta")
			"energia_di_nuovo":
				m.energia(sid, st.energia_per_turno(sid))
			"muovi_presenze_insieme":
				# fino a 3 Presenze da una terra a un'altra entro la Gittata: verso la terra minacciata vicina più forte
				var mie10: Array = st.terre_con_presenza(sid)
				mie10.sort_custom(func(x, y): return st.presenza_di(sid, x) > st.presenza_di(sid, y))
				if not mie10.is_empty() and st.presenza_di(sid, mie10[0]) >= 2:
					var da10: String = mie10[0]
					var dest10: Array = st.entro([da10], int(a.get("g", 3))).filter(func(x): return x != da10 and not st.e_oceano(x) and st.ha_invasori(x))
					dest10.sort_custom(func(x, y): return st.invasori_in(x).size() + st.presenza_di(sid, x) * 2 > st.invasori_in(y).size() + st.presenza_di(sid, y) * 2)
					if not dest10.is_empty() and st.invasori_in(dest10[0]).size() > st.invasori_in(da10).size():
						m.nuovo_contesto(sid)
						var mossi10 := 0
						for pz10 in st.pezzi_in(da10, "presenza"):
							if pz10["spirito"] == sid and mossi10 < 3 and st.presenza_di(sid, da10) > 0:
								m.sposta(pz10["id"], dest10[0])
								mossi10 += 1
			"presenza_o_maggiore":
				# Danza dei Terremoti: una Presenza, oppure un Potere Maggiore senza Dimenticare (quando ha già molte Presenze)
				if st.presenze_sull_isola(sid) >= 7 or Effetti.origini_presenza(st, sid).is_empty():
					await guadagna_carta(sid, "maggiore_libero")
				else:
					var terre15 := terre_per_presenza(sid, a)
					var origini15 := Effetti.origini_presenza(st, sid)
					if not terre15.is_empty():
						var scelta15: Array = await decisori[sid].scegli_presenza(self, sid, origini15, terre15)
						Effetti.new(m, sid).aggiungi_presenza_da_traccia(sid, scelta15[1], scelta15[0])
			"energia_imminenti":
				var imm15: Array = sp.get("imminenti", [])
				imm15.sort_custom(func(x, y): return int(Dati.poteri[x["c"]]["costo"]) - int(x["e"]) < int(Dati.poteri[y["c"]]["costo"]) - int(y["e"]))
				for i15 in mini(2, imm15.size()):
					imm15[i15]["e"] = int(imm15[i15]["e"]) + 1
				_gioca_imminenti(sid)
			"muovi_incarna_ovunque":
				# Soffio di Tenebra: l'Incarna va nella terra con più Invasori dell'isola
				var tutte13: Array = st.terre_di_gioco().filter(func(x): return not st.e_oceano(x))
				tutte13.sort_custom(func(x, y): return st.invasori_in(x).size() > st.invasori_in(y).size())
				if not tutte13.is_empty():
					m.nuovo_contesto(sid)
					_sposta_incarna(sid, tutte13[0])
			"fuggono":
				m.fuggono(sid, int(a.get("n", 1)))
			"energia_per_giocate":
				m.energia(sid, st.giocate_per_turno(sid))
			"muovi_incarna_presenza":
				# Voce Errante: aggiunge o sposta l'Incarna in una sua terra (quella con più Invasori)
				var mie11: Array = st.terre_con_presenza(sid).filter(func(x): return not st.e_oceano(x))
				mie11.sort_custom(func(x, y): return st.invasori_in(x).size() > st.invasori_in(y).size())
				if not mie11.is_empty() and (st.incarna_di(sid) == "" or st.invasori_in(mie11[0]).size() > st.invasori_in(st.incarna_di(sid)).size()):
					m.nuovo_contesto(sid)
					_sposta_incarna(sid, mie11[0])
			"scarta_carta_fuoco":
				var fuoco9: Array = sp["mano"].filter(func(c): return "fuoco" in Dati.poteri[c]["elementi"])
				if not fuoco9.is_empty():
					fuoco9.sort_custom(func(x, y): return int(Dati.poteri[x]["costo"]) < int(Dati.poteri[y]["costo"]))
					sp["mano"].erase(fuoco9[0])
					sp["scarti"].append(fuoco9[0])
			"recupera_fuoco":
				sp["ha_recuperato"] = true
				for c9 in sp["scarti"].duplicate():
					if "fuoco" in Dati.poteri[c9]["elementi"]:
						sp["scarti"].erase(c9)
						sp["mano"].append(c9)
			"potenzia_incarna":
				sp["incarna_potenziata"] = true
				if st.incarna_di(sid) != "":
					m.effetto("potenziamento", st.incarna_di(sid), ["fuoco"])
			"muovi_incarna":
				_muovi_incarna_verso_invasori(sid, int(a.get("g", 1)), false)
			"una_volta":
				pass
			"vitalita_incarna":
				var ki8 := st.incarna_di(sid)
				if ki8 != "":
					m.nuovo_contesto(sid)
					m.aggiungi("vitalita", ki8, ki8)
			"sostituisci_con_incarna":
				# Radici Torreggianti: l'Incarna prende il posto di 1 Presenza (nella terra più minacciata con 2+ Presenze)
				var mie8: Array = st.terre_con_presenza(sid).filter(func(x): return st.presenza_di(sid, x) >= 2 and x != st.incarna_di(sid))
				mie8.sort_custom(func(x, y): return st.invasori_in(x).size() + st.conta(x, "dahan") > st.invasori_in(y).size() + st.conta(y, "dahan"))
				if not mie8.is_empty() and (st.incarna_di(sid) == "" or st.invasori_in(mie8[0]).size() > st.invasori_in(st.incarna_di(sid)).size()):
					m.nuovo_contesto(sid)
					for pz8 in st.pezzi_in(mie8[0], "presenza"):
						if pz8["spirito"] == sid:
							m.distruggi(pz8["id"], "incarna")
							break
					_sposta_incarna(sid, mie8[0])
			"raduna_dahan_crescita":
				# Veglia del Focolare: Raduna 1 Dahan in una delle sue terre (quella più minacciata)
				var mie7: Array = st.terre_con_presenza(sid).filter(func(x): return not st.e_oceano(x) and st.terre[x]["adiacenti"].any(func(a): return st.conta(a, "dahan") > 0))
				mie7.sort_custom(func(x, y): return st.invasori_in(x).size() - st.conta(x, "dahan") > st.invasori_in(y).size() - st.conta(y, "dahan"))
				if not mie7.is_empty():
					for a7 in st.terre[mie7[0]]["adiacenti"]:
						if st.conta(a7, "dahan") > 0 and st.conta(a7, "dahan") > 1 or (st.conta(a7, "dahan") > 0 and st.presenza_di(sid, a7) == 0):
							m.nuovo_contesto(sid)
							m.sposta(st.pezzi_in(a7, "dahan")[0]["id"], mie7[0])
							break
			"ignora_gittata":
				sp["ignora_gittata"] = true
			"elementi":
				for el in a["el"]:
					sp["elementi_extra"][el] = int(sp["elementi_extra"].get(el, 0)) + int(a["el"][el])
			"scarta_carte":
				for i in int(a.get("n", 1)):
					if sp["mano"].is_empty():
						break
					var c: String = await decisori[sid].scegli_carta_da_scartare(self, sid) if decisori[sid].has_method("scegli_carta_da_scartare") else sp["mano"][0]
					if c in sp["mano"]:
						sp["mano"].erase(c)
						sp["scarti"].append(c)
			"tempo":
				for i in int(a.get("n", 1)):
					st.guadagna_tempo(sid)
			"tempo_o_giocate", "tempo_o_energia":
				# ogni volta: 1 Tempo, oppure +2 carte giocabili / +2 Energia (la IA tiene 2-3 Tempo di scorta)
				for i in int(a.get("n", 1)):
					if int(sp.get("tempo", 0)) < 3 and st.guadagna_tempo(sid):
						continue
					if a["op"] == "tempo_o_giocate":
						sp["giocate_extra"] = int(sp["giocate_extra"]) + 2
					else:
						m.energia(sid, 2)
			"carta_giorni":
				var giorni: Array = sp.get("giorni", [])
				if not giorni.is_empty():
					var c: String = await decisori[sid].scegli_tra_carte(self, sid, giorni)
					giorni.erase(c)
					sp["mano"].append(c)
					m.messaggio("carta_guadagnata", {"spirito": sid, "carta": c})
			"presenza_con_bestia":
				var terre3 := terre_per_presenza(sid, a)
				var origini3 := Effetti.origini_presenza(st, sid)
				if not terre3.is_empty() and not origini3.is_empty():
					var scelta3: Array = await decisori[sid].scegli_presenza(self, sid, origini3, terre3)
					Effetti.new(m, sid).aggiungi_presenza_da_traccia(sid, scelta3[1], scelta3[0])
					m.aggiungi("bestia", scelta3[1], scelta3[1])
			"raduna_bestia_crescita":
				# raduna 1 Bestia da fino a 2 terre di distanza nella terra (sua) con più Invasori
				var mie3: Array = st.terre_con_presenza(sid).filter(func(k): return not st.e_oceano(k))
				mie3.sort_custom(func(x, y): return st.invasori_in(x).size() > st.invasori_in(y).size())
				if not mie3.is_empty():
					for k in st.entro([mie3[0]], 2):
						if k != mie3[0] and st.conta(k, "bestia") > 0:
							m.nuovo_contesto(sid)
							m.sposta(st.pezzi_in(k, "bestia")[0]["id"], mie3[0])
							break
			"presenza_o_malattia":
				# Vendetta: aggiunge una Presenza oppure una Malattia entro la Gittata
				var terre2 := terre_per_presenza(sid, a)
				var con_ed: Array = terre2.filter(func(k): return st.conta_tipi(k, ["villaggio", "citta"]) > 0 and st.conta(k, "malattia") == 0)
				var origini2 := Effetti.origini_presenza(st, sid)
				if not con_ed.is_empty() and (origini2.is_empty() or st.presenze_sull_isola(sid) >= 5):
					m.aggiungi("malattia", con_ed[0], con_ed[0])
				elif not terre2.is_empty() and not origini2.is_empty():
					var scelta2: Array = await decisori[sid].scegli_presenza(self, sid, origini2, terre2)
					Effetti.new(m, sid).aggiungi_presenza_da_traccia(sid, scelta2[1], scelta2[0])
			"energia_pari_giocate":
				m.energia(sid, st.giocate_per_turno(sid))
			"elementi_uno":
				# un elemento a scelta tra quelli indicati: quello che si ha già di più (aiuta le soglie)
				var el_ora := st.elementi(sid)
				var scelto: String = a["el"][0]
				for e in a["el"]:
					if int(el_ora.get(e, 0)) > int(el_ora.get(scelto, 0)):
						scelto = e
				sp["elementi_extra"][scelto] = int(sp["elementi_extra"].get(scelto, 0)) + 1
			"energia_fuoco_tracce":
				# Cuore dell'Incendio: 2 Energia e 1 in più per ogni Fuoco visibile sulle tracce
				m.energia(sid, int(a["n"]) + int(st.elementi_tracce(sid).get("fuoco", 0)))
			"presenza":
				var terre := terre_per_presenza(sid, a)
				var origini := Effetti.origini_presenza(st, sid)
				if terre.is_empty() or origini.is_empty():
					continue
				var scelta: Array = await decisori[sid].scegli_presenza(self, sid, origini, terre)
				var ef := Effetti.new(m, sid)
				ef.aggiungi_presenza_da_traccia(sid, scelta[1], scelta[0])
				# Follia: con la Presenza della Crescita può arrivare 1 Discordia
				if st._ha_regola(sid, "follia") and st.ha_invasori(scelta[1]):
					var ef_f := Effetti.new(m, sid)
					ef_f.terra = scelta[1]
					m.nuovo_contesto(sid)
					ef_f.esegui([{"op": "discordia", "n": 1}])
			"raduna_presenza_oceani":
				for k in st.terre.keys():
					if st.e_oceano(k):
						for adj in st.terre[k]["adiacenti"]:
							var fatto := false
							for p in st.pezzi_in(adj, "presenza"):
								if p["spirito"] == sid:
									m.sposta(p["id"], k)
									fatto = true
									break
							if fatto:
								break
			"spingi_presenza_oceani":
				for k in st.terre.keys():
					if st.e_oceano(k):
						for p in st.pezzi_in(k, "presenza"):
							if p["spirito"] == sid:
								var costa: Array = st.terre[k]["adiacenti"].filter(func(x): return not st.e_oceano(x))
								if not costa.is_empty():
									m.sposta(p["id"], costa[0])
								break
	await _richiamo_predatori(sid)
	Aspetti.dopo_crescita(self, sid)
	# Una Varietà di Spiriti, la forza nella varietà: 1 Energia o Recupera 1 carta non Maggiore
	if sp.get("diversita", false):
		sp.erase("diversita")
		var minori: Array = sp["scarti"].filter(func(c): return Dati.poteri[c].get("tipo", "") != "maggiore")
		if not minori.is_empty() and sp["mano"].size() <= 2:
			minori.sort_custom(func(a, b): return int(Dati.poteri[a]["costo"]) > int(Dati.poteri[b]["costo"]))
			_recupera(sid, minori[0])
		else:
			m.energia(sid, 1)
	aggiornata.emit()


## Zanne Affilate: una volta per fase degli Spiriti può sostituire 1 sua Presenza con 1 Bestia.
func _richiamo_predatori(sid: String) -> void:
	var st := s()
	if not st._ha_regola(sid, "richiamo_dei_predatori"):
		return
	var cand: Array = st.terre_con_presenza(sid).filter(func(k): return not st.e_oceano(k) and st.presenza_di(sid, k) >= 1)
	if cand.is_empty() or st.pezzi.values().filter(func(p): return p["tipo"] == "presenza" and p["spirito"] == sid).size() < 3:
		return
	var dove := ""
	if decisori[sid].has_method("scegli_tra_testi"):
		var testi: Array = cand.map(func(k): return "Bestia al posto della Presenza in %s" % k)
		testi.append("Non ora")
		var i: int = await decisori[sid].scegli_tra_testi(self, sid, "Richiamo dei Predatori", testi)
		if i < cand.size():
			dove = cand[i]
	else:
		# l'IA lo fa dove ci sono Invasori e nessuna Bestia, se ha Presenza da parte
		for k in cand:
			if st.ha_invasori(k) and st.conta(k, "bestia") == 0 and st.presenza_di(sid, k) >= 2:
				dove = k
				break
	if dove == "":
		return
	for p in st.pezzi_in(dove, "presenza"):
		if p["spirito"] == sid:
			m.applica(Evento.new(Evento.Tipo.RIMUOVI, {"id": p["id"], "tipo": "presenza", "terra": dove}))
			m.aggiungi("bestia", dove)
			break


## Briccone, casella della traccia: Spingi 1 Dahan da una sua terra (verso dove ci sono Invasori da combattere).
func _spingi_dahan_traccia(sid: String) -> void:
	var st := s()
	var cand: Array = st.terre_con_presenza(sid).filter(func(k): return st.conta(k, "dahan") > 1 or (st.conta(k, "dahan") > 0 and not st.ha_invasori(k)))
	if cand.is_empty():
		return
	var da: String = cand[0]
	var vie: Array = st.terre[da]["adiacenti"].filter(func(a): return not st.e_oceano(a))
	if vie.is_empty():
		return
	vie.sort_custom(func(a, b): return st.invasori_in(a).size() - st.conta(a, "dahan") > st.invasori_in(b).size() - st.conta(b, "dahan"))
	m.nuovo_contesto(sid)
	m.sposta(st.pezzi_in(da, "dahan")[0]["id"], vie[0])


## Cercatore, nodo della traccia: Spingi 1 Villaggio/Città da una tua terra (verso la terra con meno Dahan).
func _spingi_edificio(sid: String) -> void:
	var st := s()
	var cand: Array = st.terre_con_presenza(sid).filter(func(k): return st.conta_tipi(k, ["villaggio", "citta"]) > 0)
	if cand.is_empty():
		return
	cand.sort_custom(func(a, b): return st.conta(a, "dahan") + st.presenza_di(sid, a) > st.conta(b, "dahan") + st.presenza_di(sid, b))
	var da: String = cand[0]
	var vie: Array = st.terre[da]["adiacenti"].filter(func(a): return not st.e_oceano(a))
	if vie.is_empty():
		return
	vie.sort_custom(func(a, b): return st.conta(a, "dahan") < st.conta(b, "dahan"))
	m.nuovo_contesto(sid)
	var pz: Array = st.pezzi_in(da, "citta") + st.pezzi_in(da, "villaggio")
	m.sposta(pz[0]["id"], vie[0])


## Cercatore, Responsabilità verso i Morti: se una sua azione ha distrutto Dahan o Invasori,
## perde 1 Presenza e 1 Energia (senza Energia, un'altra Presenza).
func _responsabilita(sid: String) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	if not sp.get("morti_azione", false):
		return
	sp["morti_azione"] = false
	m.messaggio("responsabilita", {"spirito": sid})
	m.distruggi_una_presenza(sid)
	if int(sp["energia"]) > 0:
		m.energia(sid, -1)
	else:
		m.distruggi_una_presenza(sid)


## Cercatore, Aprire le Vie: due sue terre diventano adiacenti (si può cambiare tra un'azione e l'altra).
func _aprire_le_vie(sid: String) -> void:
	var st := s()
	var mie: Array = st.terre_con_presenza(sid).filter(func(k): return not st.e_oceano(k))
	var coppie: Array = []
	for i in mie.size():
		for j in range(i + 1, mie.size()):
			var a: String = mie[i]
			var b: String = mie[j]
			if b in st.terre[a]["adiacenti"] and not st.vie_aperte.get(sid, []).has(a):
				continue
			# conta quanto serve collegarle: Invasori da raggiungere e Dahan da far passare
			var v: float = st.invasori_in(a).size() + st.invasori_in(b).size() + 0.5 * (st.conta(a, "dahan") + st.conta(b, "dahan"))
			coppie.append([v, a, b])
	if coppie.is_empty():
		return
	coppie.sort_custom(func(x, y): return x[0] > y[0])
	var scelta: Array = coppie[0]
	# chi gioca dall'interfaccia sceglie fra le coppie migliori (o lascia le vie come sono)
	if decisori.has(sid) and decisori[sid].has_method("scegli_vie"):
		var poche: Array = coppie.slice(0, 5)
		var i: int = await decisori[sid].scegli_vie(self, sid, poche)
		if i < 0 or i >= poche.size():
			return
		scelta = poche[i]
	st.apri_vie(sid, scelta[1], scelta[2])
	m.effetto("vie_aperte", scelta[1], ["aria"])
	m.effetto("vie_aperte", scelta[2], ["aria"])
	m.messaggio("vie_aperte", {"spirito": sid, "a": scelta[1], "b": scelta[2]})


## Crescita «Sposta una Presenza» (Serpente): da una tua terra a una entro la Gittata.
func _muovi_presenza(sid: String, g: int) -> void:
	var st := s()
	var mie: Array = st.terre_con_presenza(sid)
	if mie.is_empty():
		return
	var da := ""
	var verso := ""
	if decisori.has(sid) and decisori[sid] is Decisori.Umano:
		da = await decisori[sid].scegli_terra(self, sid, mie, "Sposta una Presenza: tocca la terra da cui parte")
		var dest: Array = st.entro([da], g).filter(func(k): return k != da and not st.e_oceano(k))
		if dest.is_empty():
			return
		verso = await decisori[sid].scegli_terra(self, sid, dest, "Sposta una Presenza: tocca la terra dove arriva")
	else:
		# la IA sposta una Presenza da una terra dove ne ha di più verso la minaccia più vicina
		var best := -INF
		for k in mie:
			if st.presenza_di(sid, k) < 2 and mie.size() < 3:
				continue
			for a in st.entro([k], g):
				if a == k or st.e_oceano(a):
					continue
				var v: float = st.invasori_in(a).size() * 1.5 + st.conta(a, "dahan") * 0.4 - st.conta(a, "flagello") * 2.0
				v += 1.0 if st.presenza_di(sid, a) == 0 else -1.0
				v += st.presenza_di(sid, k) * 0.5
				if v > best:
					best = v
					da = k
					verso = a
	if da == "" or verso == "":
		return
	for p in st.pezzi_in(da, "presenza"):
		if p["spirito"] == sid:
			m.sposta(p["id"], verso)
			break


## Pioggia di Potere: vero se ha usato la regola (poi si torna a scegliere i Poteri).
func _pioggia_di_potere(sid: String, velocita: String) -> bool:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var usi := mini(5, int(st.elementi(sid).get("acqua", 0)) / 2) - int(sp.get("piogge", 0))
	if usi <= 0:
		return false
	# carte già usate in questa fase che bersagliano una terra e si possono ripagare
	var ripetibili: Array = []
	for c in sp["giocate"]:
		if c in sp["usati"] and Dati.poteri[c].get("gittata") != null and Dati.poteri[c]["velocita"] == velocita and st.costo_carta(c) <= int(sp["energia"]):
			ripetibili.append(c)
	var scelta := -1
	if decisori[sid] is Decisori.Umano:
		var testi: Array = ["Guadagna 1 Energia"] + ripetibili.map(func(c): return "Ripeti %s (%d Energia)" % [Dati.poteri[c]["nome"], st.costo_carta(c)])
		testi.append("Non ora")
		var i: int = await decisori[sid].scegli_tra_testi(self, sid, "Pioggia di Potere (ancora %d)" % usi, testi)
		if i >= testi.size() - 1:
			return false
		scelta = i - 1
	else:
		# la IA ripete la carta che vale di più se se la può permettere, altrimenti prende Energia
		var migliore := -1
		var mv := 1.5
		for j in ripetibili.size():
			var v := Ia.valore_statico(st, sid, ripetibili[j]) - st.costo_carta(ripetibili[j])
			if v > mv:
				mv = v
				migliore = j
		scelta = migliore
	sp["piogge"] = int(sp.get("piogge", 0)) + 1
	if scelta < 0:
		m.energia(sid, 1)
	else:
		var c: String = ripetibili[scelta]
		if st.costo_carta(c) > 0:
			m.energia(sid, -st.costo_carta(c))
		sp["usati"].erase(c)
		m.messaggio("carta_ripetuta", {"spirito": sid, "carta": c})
	return true


func _recupera(sid: String, c: String) -> void:
	var sp: Dictionary = s().spiriti[sid]
	if c in sp["scarti"]:
		sp["scarti"].erase(c)
		sp["mano"].append(c)


## Terre dove lo Spirito può aggiungere Presenza con questa azione di Crescita.
func terre_per_presenza(sid: String, a: Dictionary) -> Array:
	var st := s()
	var origini := st.terre_con_presenza(sid)
	if st.incarna_di(sid) != "" and not st.incarna_di(sid) in origini:
		origini.append(st.incarna_di(sid))
	var cand: Array
	if a.get("g") == null:
		cand = st.terre.keys()
	else:
		cand = st.entro(origini, int(a["g"]))
	var oceano_ok := st._ha_regola(sid, "oceano_in_gioco")
	var r: Array = []
	for k in cand:
		var t: Dictionary = st.terre[k]
		var filtro = a.get("terreni", null)
		if t["terreno"] == "oceano":
			if not oceano_ok:
				continue
			if filtro is Array and not "oceano" in filtro:
				continue
			if filtro is String and filtro != "costiera":
				continue
		else:
			if oceano_ok and not t["costiera"]:
				continue     # l'Oceano non entra nelle terre interne
			if st._ha_regola(sid, "casa_montana") and t["terreno"] != "montagna":
				continue     # Vulcano: solo nelle Montagne
			if st._ha_regola(sid, "casa_cuore_isola") and t["costiera"]:
				continue     # Richiamo delle Terre Selvagge: solo nelle terre Interne
			if filtro is Array and not t["terreno"] in filtro:
				continue
			if filtro is String:
				match filtro:
					"costiera": if not t["costiera"]: continue
					"dahan": if st.conta(k, "dahan") == 0: continue
					"giungla_o_presenza": if t["terreno"] != "giungla" and st.presenza_di(sid, k) == 0: continue
					"dahan_o_invasori": if st.conta(k, "dahan") == 0 and not st.ha_invasori(k): continue
					"selvaggio_o_presenza": if st.conta(k, "selvaggio") == 0 and st.presenza_di(sid, k) == 0: continue
					"montagna_o_presenza": if t["terreno"] != "montagna" and st.presenza_di(sid, k) == 0: continue
					"interna": if t["costiera"]: continue
					"deserto_o_montagna": if not t["terreno"] in ["deserto", "montagna"]: continue
					"edifici_o_flagello": if st.conta_tipi(k, ["villaggio", "citta", "flagello"]) == 0: continue
					"senza_flagello": if st.conta(k, "flagello") > 0: continue
					"giungla_o_bestie": if t["terreno"] != "giungla" and st.conta(k, "bestia") == 0: continue
		r.append(k)
	r.sort()
	return r


func guadagna_carta(sid: String, tipo: String) -> void:
	var st := s()
	# Il Destino si Compie: si prende un Potere del proprio Destino (del tipo richiesto, se c'è)
	if scenario == "destino" and await _guadagna_dal_destino(sid, tipo):
		return
	if tipo == "":
		tipo = await decisori[sid].scegli_tipo_carta(self, sid)
	var libero := tipo == "maggiore_libero"
	if libero:
		tipo = "maggiore"
	# Sacrificio Trasformante: un Potere Minore preso e giocato subito, gratis
	var gioca := tipo == "minore_gioca"
	if gioca:
		tipo = "minore"
	var mazzo: Array = st.mazzo_minori if tipo == "minore" else st.mazzo_maggiori
	var scarti: Array = st.scarti_minori if tipo == "minore" else st.scarti_maggiori
	if mazzo.size() < 4:
		scarti.shuffle()
		mazzo.append_array(scarti)
		scarti.clear()
	var mentore := st._ha_regola(sid, "mentore") and not gioca
	var pescate: Array = mazzo.slice(0, 2 if (libero or mentore) else 4)
	for c in pescate:
		mazzo.erase(c)
	if pescate.is_empty():
		return
	var scelta: String = await decisori[sid].scegli_tra_carte(self, sid, pescate)
	for c in pescate:
		if c != scelta:
			scarti.append(c)
	if gioca:
		st.spiriti[sid]["giocate"].append(scelta)
		m.messaggio("carta_giocata", {"spirito": sid, "carta": scelta})
		return
	st.spiriti[sid]["mano"].append(scelta)
	m.messaggio("carta_guadagnata", {"spirito": sid, "carta": scelta})
	# Mentore, Insegnamenti del Passato: si guadagnano entrambe le carte pescate
	if mentore:
		for c in pescate:
			if c != scelta and c in scarti:
				scarti.erase(c)
				st.spiriti[sid]["mano"].append(c)
				m.messaggio("carta_guadagnata", {"spirito": sid, "carta": c})
	# Giorni Spezzati, Giorni Mai Esistiti: una carta non scelta va nel mazzetto
	if st._ha_regola(sid, "giorni_mai_esistiti") and pescate.size() > 1:
		var altre: Array = pescate.filter(func(c): return c != scelta)
		altre.sort_custom(func(a, b): return int(Dati.poteri[a]["costo"]) > int(Dati.poteri[b]["costo"]))
		st.spiriti[sid]["giorni"].append(altre[0])
		scarti.erase(altre[0])
	# Coltre di Nebbia, Forza dal Freddo e dal Buio: una carta senza Fuoco dà 1 Energia (una volta per turno)
	if st._ha_regola(sid, "forza_freddo_buio") and not "fuoco" in Dati.poteri[scelta]["elementi"] and st.spiriti[sid].get("freddo_turno", -1) != st.turno:
		st.spiriti[sid]["freddo_turno"] = st.turno
		m.energia(sid, 1)
	if tipo == "maggiore" and not libero and not (scenario == "dimenticati" and Reliquie.attiva(st, 5, "spiriti")):
		var dim: String = await decisori[sid].scegli_carta_da_dimenticare(self, sid)
		dimentica(sid, dim)
	# Nutrimento, Fiorire con la Forza della Natura: dopo un Maggiore, un Minore
	if tipo == "maggiore" and st._ha_regola(sid, "nutrimento"):
		await guadagna_carta(sid, "minore")


## Il Destino si Compie: invece di pescare dal mazzo, lo Spirito sceglie un Potere del suo Destino,
## rispettando il tipo richiesto (Minore o Maggiore). Se non ne ha, pesca normalmente (restituisce false).
func _guadagna_dal_destino(sid: String, tipo: String) -> bool:
	var st := s()
	var dest: Array = st.spiriti[sid].get("destino", [])
	var libero := tipo == "maggiore_libero"
	var gioca := tipo == "minore_gioca"
	var richiesto := "maggiore" if libero else ("minore" if gioca else tipo)
	var cand: Array = dest.filter(func(c): return richiesto == "" or Dati.poteri[c]["tipo"] == richiesto)
	if cand.is_empty():
		return false
	var scelta: String = cand[0]
	if cand.size() > 1:
		if decisori[sid].has_method("scegli_dal_destino"):
			scelta = await decisori[sid].scegli_dal_destino(self, sid, cand)
		else:
			scelta = await decisori[sid].scegli_tra_carte(self, sid, cand)
	dest.erase(scelta)
	if gioca:
		st.spiriti[sid]["giocate"].append(scelta)
		m.messaggio("carta_giocata", {"spirito": sid, "carta": scelta})
		return true
	st.spiriti[sid]["mano"].append(scelta)
	m.messaggio("carta_guadagnata", {"spirito": sid, "carta": scelta})
	var maggiore: bool = Dati.poteri[scelta]["tipo"] == "maggiore"
	if maggiore and not libero and not (scenario == "dimenticati" and Reliquie.attiva(st, 5, "spiriti")):
		var dim: String = await decisori[sid].scegli_carta_da_dimenticare(self, sid)
		dimentica(sid, dim)
	if maggiore and st._ha_regola(sid, "nutrimento"):
		await guadagna_carta(sid, "minore")
	return true


## Il Destino si Compie, preparazione: due giri di scelta. In ogni giro ogni Spirito riceve 6 Poteri
## (4 Minori e 2 Maggiori, poi 5 e 1), ne tiene 1 e passa gli altri al vicino (a sinistra nel primo
## giro, a destra nel secondo), finché ne ha scelti 5. Gli avanzi vanno negli scarti.
func _draft_destino() -> void:
	var st := s()
	st.destino_fatto = true
	var ordine: Array = st.ordine_spiriti
	var n: int = ordine.size()
	for sid in ordine:
		st.spiriti[sid]["destino"] = []
	for giro in [[4, 2, 1], [5, 1, -1]]:
		var mani: Array = []
		for i in n:
			var mano: Array = []
			for t in [["minore", giro[0]], ["maggiore", giro[1]]]:
				var mazzo: Array = st.mazzo_minori if t[0] == "minore" else st.mazzo_maggiori
				var scarti: Array = st.scarti_minori if t[0] == "minore" else st.scarti_maggiori
				if mazzo.size() < int(t[1]):
					scarti.shuffle()
					mazzo.append_array(scarti)
					scarti.clear()
				for j in int(t[1]):
					if not mazzo.is_empty():
						mano.append(mazzo.pop_front())
			mani.append(mano)
		for passo in 5:
			for i in n:
				var sid: String = ordine[i]
				var mano: Array = mani[i]
				if mano.is_empty():
					continue
				var scelta: String = mano[0]
				if mano.size() > 1:
					if decisori[sid].has_method("scegli_per_destino"):
						scelta = await decisori[sid].scegli_per_destino(self, sid, mano, st.spiriti[sid]["destino"])
					else:
						scelta = await decisori[sid].scegli_tra_carte(self, sid, mano)
				mano.erase(scelta)
				st.spiriti[sid]["destino"].append(scelta)
			# le mani passano al vicino (da soli si tiene la propria)
			if n > 1:
				var nuove: Array = []
				for i in n:
					nuove.append(mani[(i - int(giro[2]) + n) % n])
				mani = nuove
		for mano in mani:
			for c in mano:
				(st.scarti_minori if Dati.poteri[c]["tipo"] == "minore" else st.scarti_maggiori).append(c)
		# a fine giro i Destini si rivelano
		for sid in ordine:
			var dest: Array = st.spiriti[sid]["destino"]
			for c in dest.slice(dest.size() - 5):
				m.messaggio("carta_destino", {"spirito": sid, "carta": c})


func dimentica(sid: String, c: String) -> void:
	var sp: Dictionary = s().spiriti[sid]
	# Memoria Mutevole, Lunghe Ere: la carta da Dimenticare dalla mano viene invece scartata
	if s()._ha_regola(sid, "lunghe_ere") and c in sp["mano"]:
		sp["mano"].erase(c)
		sp["scarti"].append(c)
		return
	for l in ["mano", "giocate", "scarti"]:
		if c in sp[l]:
			sp[l].erase(c)
			sp["dimenticate"].append(c)
			return


func gioca_carte(sid: String, carte: Array) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var max_g := st.giocate_per_turno(sid)
	var max_normali := st.giocate_normali(sid)
	var usate := 0
	var normali := 0
	for c in carte:
		if usate >= max_g or not c in sp["mano"]:
			continue
		# Violenza: le Giocate in più solo per carte con Danno o Distruzione
		var violenta := _carta_violenta(c)
		if not violenta and normali >= max_normali:
			continue
		var costo := st.costo_carta(c)
		if costo > int(sp["energia"]):
			continue
		if costo > 0:
			m.energia(sid, -costo)
		elif st.scenario == "blitz":
			m.energia(sid, 1)
		sp["mano"].erase(c)
		sp["giocate"].append(c)
		usate += 1
		if not violenta:
			normali += 1
		m.messaggio("carta_giocata", {"spirito": sid, "carta": c})
		# Immensità: ogni Potere Maggiore dà 2 Elementi diversi a scelta
		if st._ha_regola(sid, "immenso") and Dati.poteri[c].get("tipo", "") == "maggiore":
			_elementi_scelti(sid, 2)
	# Immensità: una Giocata avanzata (dispari o non usata) dà 1 Elemento a scelta
	if st._ha_regola(sid, "immenso"):
		var grezze := _giocate_grezze(sid)
		if grezze - usate * 2 >= 1:
			_elementi_scelti(sid, 1)


func _giocate_grezze(sid: String) -> int:
	# Giocate prima del dimezzamento dell'Immensità
	var st := s()
	var regole: Array = Dati.spiriti[sid]["regole_speciali"]
	regole.erase("immenso")
	var g := st.giocate_per_turno(sid)
	regole.append("immenso")
	return g


## Elementi «a scelta»: quelli che mancano di più alle soglie (diversi tra loro).
func _elementi_scelti(sid: String, n: int) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var presi: Array = []
	for _i in n:
		var e := st.elemento_da_preparare(sid)
		if e in presi:
			for x in Stato.ELEMENTI:
				if not x in presi:
					e = x
					break
		presi.append(e)
		sp["elementi_extra"][e] = int(sp["elementi_extra"].get(e, 0)) + 1


func _carta_violenta(c: String) -> bool:
	var testo := JSON.stringify(Dati.poteri[c].get("effetti", [])) + JSON.stringify(Dati.poteri[c].get("soglie", []))
	return "\"danno" in testo or "\"distruggi" in testo


# ---------------------------------------------------------------- Poteri

## Poteri ancora da usare in questa fase (carte giocate + innati con almeno un livello).
func poteri_usabili(sid: String, velocita: String) -> Array:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var r: Array = []
	var lente_ok := int(sp["lente_come_veloci"])
	if st._ha_regola(sid, "fulmine_rapido"):
		lente_ok += int(st.elementi(sid)["aria"])
	# Seconda Ondata: dalla fase III le carte degli Spiriti di prima si usano gratis, una volta ciascuna
	if not st.assistenza.is_empty() and Eventi.fase_invasori(st) >= 3:
		for c in st.assistenza:
			if Dati.poteri[c]["velocita"] == velocita:
				r.append({"tipo": "carta", "id": c, "velocita": velocita, "assistenza": true})
	for c in sp["giocate"]:
		if c in sp["usati"]:
			continue
		var v: String = Dati.poteri[c]["velocita"]
		for so in Dati.poteri[c].get("soglie", []):
			if so.get("veloce", false) and st.soddisfa(sid, so["el"]):
				v = "veloce"
		if st.scenario == "blitz":
			v = "veloce"
		if v == velocita or (velocita == "veloce" and v == "lenta" and lente_ok > 0):
			r.append({"tipo": "carta", "id": c, "velocita": v})
	var innati: Array = Dati.spiriti[sid]["innati"]
	for i in innati.size():
		var inn: Dictionary = innati[i]
		var chiave := "innato_%d" % i
		if chiave in sp["usati"]:
			continue
		if Effetti.livello_innato(st, sid, inn) == 0 or not Effetti.innato_attivo(st, sid, inn):
			continue
		var v: String = inn["velocita"]
		for lv in inn["livelli"]:
			if not lv["eff"].is_empty() and lv["eff"][0]["op"] == "diventa_veloce" and st.soddisfa(sid, lv["el"]):
				v = "veloce"
		if st.scenario == "blitz":
			v = "veloce"
		if v == velocita or (velocita == "veloce" and lente_ok > 0):
			r.append({"tipo": "innato", "id": chiave, "indice": i, "velocita": v})
	return r


func dati_potere(sid: String, voce: Dictionary) -> Dictionary:
	if voce.get("assistenza", false):
		# Seconda Ondata: bersaglia qualsiasi terra
		var pa: Dictionary = Dati.poteri[voce["id"]].duplicate()
		if pa.get("gittata") != null:
			pa["gittata"] = 99
			pa["da"] = "presenza"
		pa["assistenza"] = true
		return pa
	if voce["tipo"] == "carta":
		return Dati.poteri[voce["id"]]
	return Dati.spiriti[sid]["innati"][int(voce["indice"])]


func _fase_poteri(velocita: String) -> void:
	var st := s()
	if scenario == "rituali":
		await _offri_rituale()
		if _controlla_fine():
			return
	for sid in st.ordine_spiriti:
		if velocita == "veloce" and st._ha_regola(sid, "aprire_le_vie"):
			await _aprire_le_vie(sid)
	if scenario == "coste" and velocita == "veloce":
		await _offri_protezioni()
		if _controlla_fine():
			return
	for sid in st.ordine_spiriti:
		while true:
			var disp := poteri_usabili(sid, velocita)
			if disp.is_empty():
				break
			var voce = await decisori[sid].scegli_potere(self, sid, disp)
			if voce == null:
				break
			await usa_potere(sid, voce)
			if _controlla_fine():
				return
			aggiornata.emit()
		# Pioggia che Inzuppa il Mondo: per ogni 2 Acqua, 1 Energia o una carta Ripetuta (max 5 per turno)
		while st._ha_regola(sid, "pioggia_di_potere") and await _pioggia_di_potere(sid, velocita):
			while true:
				var disp2 := poteri_usabili(sid, velocita)
				if disp2.is_empty():
					break
				var voce2 = await decisori[sid].scegli_potere(self, sid, disp2)
				if voce2 == null:
					break
				await usa_potere(sid, voce2)
				if _controlla_fine():
					return
				aggiornata.emit()


func usa_potere(sid: String, voce: Dictionary) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var pot := dati_potere(sid, voce)
	if voce.get("assistenza", false):
		st.assistenza.erase(voce["id"])
	else:
		sp["usati"].append(voce["id"])
	# Blitz: i Poteri Innati (che non costano nulla) danno 1 Energia
	if st.scenario == "blitz" and voce["tipo"] == "innato":
		m.energia(sid, 1)
	if voce["velocita"] == "lenta" and st.fase == "veloci":
		sp["lente_come_veloci"] = maxi(0, int(sp["lente_come_veloci"]) - 1)
	var bersagli := bersagli_validi(sid, pot)
	if bersagli.is_empty():
		m.messaggio("nessun_bersaglio", {"spirito": sid, "potere": voce["id"]})
		return
	var b: String = await decisori[sid].scegli_bersaglio(self, sid, voce, bersagli)
	if b in _bersagli_ombre:
		m.energia(sid, -1)
	if b in _bersagli_portata:
		sp["portata_usata"] = true
	var opzioni_scelta := _conta_scelte(pot)
	var scelte: Array = []
	for n in opzioni_scelta:
		scelte.append(await decisori[sid].scegli_opzione(self, sid, voce, b, n))
	var ef := crea_effetti(sid, pot, b)
	ef.scelte = scelte
	if decisori[sid].has_method("scegli_terra"):
		await _chiedi_spinte_e_raduni(sid, voce, pot, b, scelte, ef)
	m.applica(Evento.new(Evento.Tipo.MESSAGGIO, {"testo": "potere_usato", "spirito": sid, "potere": voce["id"], "bersaglio": b}))
	if voce["tipo"] == "carta":
		ef.esegui_carta(pot)
	else:
		ef.esegui_innato(pot)
	# Sguardo del Sole, Punizione Implacabile: con 3+ Presenze nella terra di origine la carta si può Ripetere pagando
	if voce["tipo"] == "carta" and not voce.get("assistenza", false) and st._ha_regola(sid, "punizione_implacabile") and pot.get("gittata") != null:
		var forti: Array = st.terre_con_presenza(sid).filter(func(k): return st.presenza_di(sid, k) >= 3 and b in st.entro([k], int(pot["gittata"])))
		var volte := 1
		while not forti.is_empty() and st.ha_invasori(b) and int(sp["energia"]) >= st.costo_carta(voce["id"]) + volte:
			var si := true
			if decisori[sid].has_method("scegli_tra_testi") and not decisori[sid].has_method("pianifica"):
				si = await decisori[sid].scegli_tra_testi(self, sid, "Punizione Implacabile", ["Ripeti %s pagando %d Energia" % [pot.get("nome", voce["id"]), st.costo_carta(voce["id"]) + volte], "Non ripetere"]) == 0
			elif volte > 2 or int(sp["energia"]) - st.costo_carta(voce["id"]) - volte < 1:
				si = false
			if not si:
				break
			m.energia(sid, -(st.costo_carta(voce["id"]) + volte))
			var ef2 := crea_effetti(sid, pot, b)
			ef2.scelte = scelte
			m.messaggio("carta_ripetuta", {"spirito": sid, "carta": voce["id"]})
			ef2.esegui_carta(pot)
			volte += 1
	# Scintille: una volta per turno, dopo un Potere su una terra, 1 Danno a ogni Invasore
	if sp.get("scintilla", false) and pot.get("gittata") != null and st.terre.has(b) and st.ha_invasori(b):
		sp.erase("scintilla")
		var efs := crea_effetti(sid, {"gittata": 0}, b)
		m.nuovo_contesto(sid, ["fuoco", "aria"])
		m.effetto("fulmine", b, ["fuoco", "aria"])
		efs.esegui([{"op": "danno_ciascuno", "pezzi": Stato.INVASORI, "n": 1}])
	# Fulcro: si Ripete una carta nella terra dell'Incarna del Serpente, pagandola
	if voce["tipo"] == "carta" and pot.get("gittata") != null and not voce.get("assistenza", false):
		for ser in st.ordine_spiriti:
			var ki_f := st.incarna_di(ser)
			if st.spiriti[ser].get("fulcro_ripeti", false) and ki_f != "" and ki_f != b and st.ha_invasori(ki_f) and int(sp["energia"]) >= st.costo_carta(voce["id"]) and _filtro_bersaglio(ki_f, pot.get("bersaglio", "qualsiasi")):
				st.spiriti[ser].erase("fulcro_ripeti")
				m.energia(sid, -st.costo_carta(voce["id"]))
				var ef_r := crea_effetti(sid, pot, ki_f)
				m.messaggio("carta_ripetuta", {"spirito": sid, "carta": voce["id"]})
				ef_r.esegui_carta(pot)
				break
	for x in ef.non_automatizzati:
		m.messaggio("effetto_non_automatizzato", {"potere": voce["id"], "parte": x})
	_responsabilita(sid)
	# Incitare con Parole di Fuoco: lo Spirito bersaglio gioca subito un'altra carta pagandola
	for altro in st.ordine_spiriti:
		var sa: Dictionary = st.spiriti[altro]
		while int(sa.get("gioca_subito", 0)) > 0:
			sa["gioca_subito"] = int(sa["gioca_subito"]) - 1
			var pagabili: Array = sa["mano"].filter(func(c): return st.costo_carta(c) <= int(sa["energia"]))
			if pagabili.is_empty():
				break
			var c: String = await decisori[altro].scegli_tra_carte(self, altro, pagabili)
			if st.costo_carta(c) > 0:
				m.energia(altro, -st.costo_carta(c))
			sa["mano"].erase(c)
			sa["giocate"].append(c)
			m.messaggio("carta_giocata", {"spirito": altro, "carta": c})
	# carte guadagnate da un Potere
	while not sp["carte_da_guadagnare"].is_empty():
		var tipo: String = sp["carte_da_guadagnare"].pop_front()
		await guadagna_carta(sid, tipo)
	for altro in st.ordine_spiriti:
		while not st.spiriti[altro]["carte_da_guadagnare"].is_empty():
			await guadagna_carta(altro, st.spiriti[altro]["carte_da_guadagnare"].pop_front())


## Giocatore umano: prova il Potere su una copia dello stato per sapere quali pezzi
## verranno spinti o radunati, poi chiede dove (solo quando c'è più di una possibilità).
func _chiedi_spinte_e_raduni(sid: String, voce: Dictionary, pot: Dictionary, b: String, scelte: Array, ef: Effetti) -> void:
	var m2 := m.copia_per_simulazione()
	var prova := crea_effetti(sid, pot, b, m2)
	prova.scelte = scelte.duplicate()
	if voce["tipo"] == "carta":
		prova.esegui_carta(pot)
	else:
		prova.esegui_innato(pot)
	var nome: String = pot.get("nome", pot.get("nome_en", ""))
	for r in prova.registro_scelte:
		# «fino a»: la terra di partenza (o quella bersaglio, per Radunare) vuol dire «questo no»
		if r.get("fino", false):
			r["opzioni"].append(r["da"] if r["tipo"] == "spingi" else r["verso"])
		if r["opzioni"].size() < 2:
			if r["tipo"] == "spingi":
				ef.destinazioni.append(r["opzioni"][0])
			else:
				ef.sorgenti.append(r["opzioni"][0])
			continue
		if r["tipo"] == "spingi":
			var testo := "%s: Spingi %s da %s, tocca la terra di arrivo" % [nome, Descrizioni.NOMI_PEZZI.get(r["pezzo"], r["pezzo"]), Descrizioni.nome_terra(s(), r["da"])]
			if r.get("fino", false):
				testo += " (o la stessa terra per lasciarlo lì)"
			ef.destinazioni.append(await decisori[sid].scegli_terra(self, sid, r["opzioni"], testo))
		else:
			var testo := "%s: Raduna %s in %s, tocca la terra da cui prenderlo" % [nome, Descrizioni.pezzi(r["pezzi"]), Descrizioni.nome_terra(s(), r["verso"])]
			if r.get("fino", false):
				testo += " (o la terra bersaglio per non prenderlo)"
			ef.sorgenti.append(await decisori[sid].scegli_terra(self, sid, r["opzioni"], testo))


func crea_effetti(sid: String, pot: Dictionary, b: String, motore: Motore = null) -> Effetti:
	var ef := Effetti.new(motore if motore != null else m, sid)
	if pot.get("gittata") == null:
		ef.bersaglio_spirito = b
	else:
		ef.terra = b
	ef.elementi_carta = pot.get("elementi", [])
	ef.soglie_libere = pot.get("assistenza", false)
	return ef


static func _conta_scelte(pot: Dictionary) -> Array:
	var r: Array = []
	for op in pot.get("effetti", []):
		if op["op"] == "scelta":
			r.append(op["opzioni"].size())
		elif op.get("facoltativo", false) and op.has("altrimenti"):
			r.append(2)
	return r


var _bersagli_ombre: Array = []
var _bersagli_portata: Array = []


func bersagli_validi(sid: String, pot: Dictionary) -> Array:
	var st := s()
	_bersagli_ombre = []
	var b = pot.get("bersaglio", "qualsiasi")
	# Nature Incarnate: bersaglio «la tua Incarna»
	if b is String and b.begins_with("incarna"):
		var ki := st.incarna_di(sid)
		if ki == "" or (b == "incarna_invasori" and not st.ha_invasori(ki)) or (b == "incarna_dahan" and st.conta(ki, "dahan") == 0):
			return []
		if pot.get("gittata") != null and not ki in st.entro(st.terre_con_presenza(sid), int(pot["gittata"])):
			return []
		return [ki]
	if pot.get("gittata") == null:
		if b == "altro_spirito":
			return st.ordine_spiriti.filter(func(x): return x != sid)
		if b == "io":
			return [sid]
		return st.ordine_spiriti.duplicate()
	var sp: Dictionary = st.spiriti[sid]
	var origini: Array
	match pot.get("da", "presenza"):
		"luogo_sacro": origini = st.luoghi_sacri(sid)
		"presenza_palude": origini = st.terre_con_presenza(sid).filter(func(k): return st.e_palude(k))
		"presenza_giungla": origini = st.terre_con_presenza(sid).filter(func(k): return st.terre[k]["terreno"] == "giungla")
		"presenza_montagna": origini = st.terre_con_presenza(sid).filter(func(k): return st.terre[k]["terreno"] == "montagna")
		"presenza_deserto": origini = st.terre_con_presenza(sid).filter(func(k): return st.terre[k]["terreno"] == "deserto")
		"presenza_montagna_giungla": origini = st.terre_con_presenza(sid).filter(func(k): return st.terre[k]["terreno"] in ["montagna", "giungla"])
		"presenza_dahan": origini = st.terre_con_presenza(sid).filter(func(k): return st.conta(k, "dahan") > 0)
		"presenza_flagello": origini = st.terre_con_presenza(sid).filter(func(k): return st.conta(k, "flagello") > 0)
		_: origini = st.terre_con_presenza(sid)
	# Nature Incarnate: l'Incarna conta come Presenza (e come Luogo Sacro se potenziata)
	var ki_o := st.incarna_di(sid)
	if ki_o != "" and not ki_o in origini:
		var da_o: String = pot.get("da", "presenza")
		if da_o == "presenza" or (da_o == "luogo_sacro" and sp.get("incarna_potenziata", false)):
			origini.append(ki_o)
	# Ricrescita: i segnalini contano come Presenza per la Gittata
	if st._ha_regola(sid, "ricrescita") and pot.get("da", "presenza") == "presenza":
		for pz in st.pezzi.values():
			if pz["tipo"] == "ricrescita" and not pz["terra"] in origini:
				origini.append(pz["terra"])
	# Ricrescita Incredibile: con la soglia giusta il bersaglio diventa qualsiasi terreno
	var bs_soglia: Dictionary = pot.get("bersaglio_soglia", {})
	if not bs_soglia.is_empty() and st.soddisfa(sid, bs_soglia["el"]):
		b = bs_soglia["bersaglio"]
	# Potere Intrecciato: si usano anche le Presenze dello Spirito alleato
	for alleato in sp.get("presenza_alleata", []):
		if pot.get("da", "presenza") == "presenza":
			for k in st.terre_con_presenza(alleato):
				if not k in origini:
					origini.append(k)
	var g := int(pot["gittata"]) + int(sp["gittata_extra"]) + st.gittata_grafo(sid)
	if st._ha_regola(sid, "nebbie_mobili"):
		g += 1
	if sp.get("ignora_gittata", false):
		g = 99
	if st.scenario == "dimenticati":
		# reliquia 6 degli Spiriti: +1 Gittata; reliquia 2: una Presenza in un Deserto è in tutti i Deserti
		if Reliquie.attiva(st, 6, "spiriti"):
			g += 1
		if Reliquie.attiva(st, 2, "spiriti") and origini.any(func(k): return st.terre[k]["terreno"] == "deserto"):
			for k in st.terre_di_gioco():
				if st.terre[k]["terreno"] == "deserto" and not k in origini:
					origini.append(k)
	# Innati con livelli che allungano la gittata (es. Terre Selvagge che Dilagano)
	for lv in pot.get("livelli", []):
		for e in lv["eff"]:
			if e["op"] == "gittata" and st.soddisfa(sid, lv["el"]):
				g += int(e.get("n", 1))
	var cand := st.entro(origini, g)
	# Radici Torreggianti: +1 Gittata se l'Incarna è nella terra di origine
	if st._ha_regola(sid, "albero_cuore") and st.incarna_di(sid) in origini:
		for k in st.entro([st.incarna_di(sid)], g + 1):
			if not k in cand:
				cand.append(k)
	# Vulcano, I Picchi Torreggiano sul Paesaggio: +1 Gittata alle carte dalle terre con 3+ Presenze
	if st._ha_regola(sid, "picchi_torreggianti") and pot.get("tipo", "") != "" and not pot.has("livelli"):
		var alte: Array = origini.filter(func(k): return st.presenza_di(sid, k) >= 3)
		for k in st.entro(alte, g + 1):
			if not k in cand:
				cand.append(k)
	# Accerchiamento, Caccia in Branco: +1 Gittata verso le terre con Bestie
	if st._ha_regola(sid, "caccia_branco"):
		for k in st.entro(origini, g + 1):
			if not k in cand and st.conta(k, "bestia") > 0:
				cand.append(k)
	# Presagio: la terra del Terrore Presago si bersaglia ignorando la Gittata
	var presagio: String = String(sp.get("terra_senza_gittata", ""))
	if presagio != "" and not presagio in cand and not pot.has("livelli"):
		cand.append(presagio)
	_bersagli_portata = []
	var r: Array = []
	var oceano_ok := st._ha_regola(sid, "oceano_in_gioco")
	for k in cand:
		if st.e_oceano(k) and not (oceano_ok and st.presenza_di(sid, k) > 0):
			continue
		if k in st.terre_proibite:
			continue
		if _filtro_bersaglio(k, b):
			r.append(k)
	# Portata: una volta per turno si ignora la Gittata
	if st._ha_regola(sid, "portata") and not sp.get("portata_usata", false):
		for k in st.terre_di_gioco():
			if not k in r and not k in st.terre_proibite and _filtro_bersaglio(k, b):
				r.append(k)
				_bersagli_portata.append(k)
	if st._ha_regola(sid, "ombre_dei_dahan") and int(sp["energia"]) >= 1:
		for k in st.terre_di_gioco():
			if not k in r and st.conta(k, "dahan") > 0 and _filtro_bersaglio(k, b):
				r.append(k)
				_bersagli_ombre.append(k)
	return r


func _filtro_bersaglio(k: String, b) -> bool:
	var st := s()
	var t: Dictionary = st.terre[k]
	if b is Array:
		return t["terreno"] in b or ("palude" in b and st.e_palude(k))
	match b:
		"dahan": return st.conta(k, "dahan") > 0
		"invasori": return st.ha_invasori(k)
		"senza_invasori": return not st.ha_invasori(k)
		"senza_flagello": return st.conta(k, "flagello") == 0
		"flagello": return st.conta(k, "flagello") > 0
		"costiera": return t["costiera"] or t["terreno"] == "oceano"
		"interna": return not t["costiera"] and t["terreno"] != "oceano"
		"senza_dahan": return st.conta(k, "dahan") == 0
		"costiera_o_palude": return t["costiera"] or t["terreno"] in ["palude", "oceano"]
		"bestie": return st.conta(k, "bestia") > 0
		"citta": return st.conta(k, "citta") > 0
		"flagello_e_invasori": return st.conta(k, "flagello") > 0 and st.ha_invasori(k)
		"edifici": return st.conta_tipi(k, ["villaggio", "citta"]) > 0
		"malattia": return st.conta(k, "malattia") > 0
		"giungla_o_senza_flagello": return t["terreno"] == "giungla" or st.conta(k, "flagello") == 0
		"dahan_2": return st.conta(k, "dahan") >= 2
		"discordia": return st.conta_discordia(k) > 0
		"scossa": return st.conta(k, "scossa") > 0
		"costiera_citta": return t["costiera"] and st.conta(k, "citta") > 0
		"abisso": return st.conta(k, "abisso") > 0
	return true


# ---------------------------------------------------------------- Invasori e Paura

func _fase_invasori() -> void:
	var st := s()
	m.fase("invasori")
	st.paura_risolta_fase = false
	_difesa_patti()
	await _effetti_isola_flagellata()
	if _controlla_fine():
		return
	# Branch & Claw: fase degli Eventi (dal secondo turno)
	EventiJE.inizio_fase(self)
	await _comandare_bestie()
	if ("bc" in st.espansioni or "je" in st.espansioni or "ni" in st.espansioni) and st.turno > 1 and not st.mazzo_eventi.is_empty():
		var ev: String = st.mazzo_eventi.pop_front()
		await Eventi.risolvi(self, ev)
		aggiornata.emit()
		if _controlla_fine():
			return
	# carte Paura guadagnate (coi Rituali del Terrore si risolvono solo durante il Rituale)
	while not st.paura_da_risolvere.is_empty() and scenario != "rituali":
		st.paura_risolta_fase = true
		var id: String = st.paura_da_risolvere.pop_front()
		st.carte_paura_guadagnate = st.paura_da_risolvere.size()
		var livello := st.livello_terrore()
		m.fase("paura", {"carta": id, "livello": livello})
		await risolvi_paura(id, livello)
		st.paura_usate.append(id)
		st.paura_risolte += 1
		aggiornata.emit()
		if _controlla_fine():
			return
	# Inghilterra 3+: Costruzione dell'Alta immigrazione prima della Devastazione
	if st.riquadro_immigrazione and st.alta_immigrazione != "":
		var volte := 2 if st.avv("inghilterra", 6) and not st.paura_risolta_fase else 1
		for i in volte:
			m.costruisci(terreni_carta(st.alta_immigrazione), "alta_immigrazione")
		if _controlla_fine():
			return
	# Furto Spregevole: i Ladri cercano di fuggire per mare prima della Devastazione
	if scenario == "furto":
		ScenariFF.furto_fuga(self)
		aggiornata.emit()
	if st.slot_devasta != "":
		if st.mod_persistenti.get("devasta_diventa_costruzione", false):
			# Istruire gli Invasori (Evento): la prossima Devastazione normale diventa una Costruzione
			st.mod_persistenti.erase("devasta_diventa_costruzione")
			m.costruisci(terreni_carta(st.slot_devasta))
		else:
			if st.mod_persistenti.get("devasta_meno3", false):
				st.mod_persistenti.erase("devasta_meno3")
				st.mod_turno["devasta_meno3"] = true
			m.devasta(terreni_carta(st.slot_devasta))
			st.mod_turno.erase("devasta_meno3")
			if st.avv("scozia", 6) and st.sconfitta == "":
				# l'esportazione spinge la crescita: 1 Villaggio nelle terre Interne devastate vicine a Villaggi/Città
				for k in st.terre_di_gioco():
					if not st.terre[k]["costiera"] and _corrisponde_terreno(k, terreni_carta(st.slot_devasta)):
						if st.entro([k], 1).any(func(a): return st.conta_tipi(a, ["villaggio", "citta"]) > 0):
							m.aggiungi("villaggio", k)
			st.mod_persistenti.erase("citta_extra")
			st.mod_persistenti.erase("villaggi_extra")
		# Russia 6: pressione per un profitto veloce, sulle plance dove la Devastazione non ha aggiunto Flagello
		if st.avv("russia", 6) and st.turno >= 2 and st.sconfitta == "":
			for lettera in lettere:
				if st.mod_turno.get("flagello_devasta_" + lettera, false):
					continue
				var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "esploratore") > 0)
				cand.sort_custom(func(a, b): return st.conta(a, "esploratore") > st.conta(b, "esploratore"))
				if not cand.is_empty():
					m.effetto("escalation", cand[0])
					m.aggiungi("esploratore", cand[0])
					m.aggiungi("villaggio", cand[0])
	await _dopo_devastazione_eventi()
	if _controlla_fine():
		return
	if st.slot_costruisci != "":
		if st.salta_prossima.get("costruisci", false):
			st.salta_prossima.erase("costruisci")
			m.messaggio("azione_saltata", {"azione": "costruisci"})
		else:
			if st.salta_prossima.get("costruisci_minima", false):
				st.salta_prossima.erase("costruisci_minima")
				_salta_minima(terreni_carta(st.slot_costruisci), "costruisci")
			m.costruisci(terreni_carta(st.slot_costruisci))
			# Asburgo 1: pastori migranti, nelle terre della carta Costruzione si Raduna 1 Villaggio da fuori
			if st.avv("asburgo", 1):
				var terreni_c := terreni_carta(st.slot_costruisci)
				for k in st.terre_di_gioco():
					if not _corrisponde_terreno(k, terreni_c):
						continue
					for a in st.terre[k]["adiacenti"]:
						if not st.e_oceano(a) and not _corrisponde_terreno(a, terreni_c) and st.conta(a, "villaggio") > 0:
							m.sposta(st.pezzi_in(a, "villaggio")[0]["id"], k)
							break
	# Asburgo minerario 3/5: boom minerario, su ogni plancia un Esploratore migliora (al 5 prima si Costruisce lì)
	if st.avv("miniere", 3):
		for lettera in lettere:
			var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "esploratore") > 0)
			if cand.is_empty():
				continue
			cand.sort_custom(func(a, b): return st.conta(a, "presenza") + st.conta(a, "dahan") < st.conta(b, "presenza") + st.conta(b, "dahan"))
			m.effetto("escalation", cand[0])
			if st.avv("miniere", 5):
				m.costruisci_terra(cand[0])
			m.migliora_in(cand[0], true)
	# Eventi di Jagged Earth: costruzioni in più, Esploratori Impazienti
	for k in st.mod_turno.get("costruzioni_extra", []):
		m.costruisci_terra(k)
	if st.mod_turno.get("dopo_costruzione_impazienti", false) and st.slot_costruisci != "":
		var terreni_i := terreni_carta(st.slot_costruisci)
		for lettera in lettere:
			for k in st.terre_di_gioco():
				if st.terre[k]["isola"] != lettera or not _corrisponde_terreno(k, terreni_i) or not st.ha_invasori(k):
					continue
				var vuote: Array = st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a) and not st.ha_invasori(a))
				if not vuote.is_empty():
					m.aggiungi("esploratore", vuote[0], k)
					break
	# Russia 5: costruzioni in più con carte Invasore non usate (alla terza e settima carta Paura)
	for fase_r in st.mod_persistenti.get("russia_costruisci", []):
		var usate: Array = st.mazzo_invasori + st.scarti_invasori + [st.slot_devasta, st.slot_costruisci, st.slot_esplora]
		var libere: Array = Dati.invasori.filter(func(c): return int(c["fase"]) == int(fase_r) and not c["id"] in usate and c["id"] != "c" and not c.get("speciale", false))
		if not libere.is_empty():
			m.costruisci(terreni_carta(libere[randi() % libere.size()]["id"]))
	st.mod_persistenti.erase("russia_costruisci")
	if scenario == "fiume":
		ScenariFF.fiume_costruisci(self)
	NatInc.dopo_invasori(self)
	if _controlla_fine():
		return
	if st.mazzo_invasori.is_empty():
		st.sconfitta = "tempo"
		return
	st.slot_esplora = st.mazzo_invasori.pop_front()
	# Asburgo 5: ondata di immigrazione, dopo le prime 5 carte Invasore
	st.carte_invasori_rivelate += 1
	if st.avv("asburgo", 5) and st.carte_invasori_rivelate == 5:
		_ondata_asburgo()
	var escalation := st.slot_esplora.length() == 2 and st.slot_esplora.ends_with("e")
	if escalation:
		_escalation_prima()
	var esplorate: Array = []
	if st.salta_prossima.get("esplora", false):
		st.salta_prossima.erase("esplora")
		m.messaggio("azione_saltata", {"azione": "esplora"})
	else:
		if st.salta_prossima.get("esplora_minima", false):
			st.salta_prossima.erase("esplora_minima")
			_salta_minima(terreni_carta(st.slot_esplora), "esplora")
		st.mod_turno["esplora_fase"] = _fase_carta_statica(st.slot_esplora)
		st.mod_turno["esplora_costiera"] = terreni_carta(st.slot_esplora) == ["costiera"]
		var terreni_e := terreni_carta(st.slot_esplora)
		# Cercatori di Fortuna (Evento): la carta vale per tutte le terre senza Villaggi/Città
		if st.mod_persistenti.get("esplora_senza_edifici", false):
			st.mod_persistenti.erase("esplora_senza_edifici")
			terreni_e = ["senza_edifici"]
		esplorate = m.esplora(terreni_e)
		_impero_ascendente(esplorate)
		if st.avv("francia", 6):
			# esploratori tenaci: dopo l'Esplorazione normale, su ogni plancia 1 Esploratore in una terra che non ne ha
			for lettera in lettere:
				var vuote: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "esploratore") == 0)
				if not vuote.is_empty():
					m.aggiungi("esploratore", vuote[0])
	if scenario == "fiume":
		ScenariFF.fiume_esplora(self)
	st.salta_prossima.erase("malattia_non_fonte")
	if escalation:
		_escalation_dopo(esplorate)
	_avanza_carte_invasori()
	if escalation and st.avversario == "miniere":
		_gallerie_minerarie()
	Eventi.dopo_scorrimento(self)
	aggiornata.emit()


## Patti di Potere e Protezione: ogni Dahan entro 1 dalla Presenza dello Spirito dà Difesa 1 nella sua terra.
func _difesa_patti() -> void:
	var st := s()
	for sid in st.ordine_spiriti:
		var patti := int(st.spiriti[sid].get("patti", 0))
		if patti == 0:
			continue
		var vicine := st.entro(st.terre_con_presenza(sid), 1)
		for k in vicine:
			if not st.e_oceano(k) and st.conta(k, "dahan") > 0:
				m.difendi(k, st.conta(k, "dahan") * patti)


## Rituali del Terrore: terre dove il Rituale si può celebrare adesso.
## Carte Flagello con effetto all'inizio di ogni Fase degli Invasori.
func _effetti_isola_flagellata() -> void:
	var st := s()
	if not st.isola_flagellata:
		return
	if st.carta_flagello == "downward_spiral":
		for sid in st.ordine_spiriti:
			await _distruggi_presenza_scelta(sid, "Spirale Discendente: distruggi 1 tua Presenza")
	elif st.carta_flagello == "memory_fades_to_dust":
		for sid in st.ordine_spiriti:
			var sp: Dictionary = st.spiriti[sid]
			var carte: int = sp["mano"].size() + sp["giocate"].size() + sp["scarti"].size()
			var dimentica_carta := carte > 4
			if decisori.has(sid) and decisori[sid].has_method("scegli_tra_testi") and carte > 0:
				var i: int = await decisori[sid].scegli_tra_testi(self, sid, "La Memoria Svanisce in Polvere",
					["Dimentica un Potere", "Distruggi 1 tua Presenza"])
				dimentica_carta = i == 0
			if dimentica_carta and carte > 0:
				var c: String = await decisori[sid].scegli_carta_da_dimenticare(self, sid)
				dimentica(sid, c)
				m.messaggio("carta_dimenticata", {"spirito": sid, "carta": c})
			else:
				await _distruggi_presenza_scelta(sid, "La Memoria Svanisce in Polvere: distruggi 1 tua Presenza")
	elif st.carta_flagello == "power_corrodes_the_spirit":
		# chi ha 3+ carte Potere in gioco, o una da 4+ Energia, distrugge 1 Presenza
		for sid in st.ordine_spiriti:
			var g: Array = st.spiriti[sid]["giocate"]
			if g.size() >= 3 or g.any(func(c): return int(Dati.poteri[c]["costo"]) >= 4):
				await _distruggi_presenza_scelta(sid, "Il Potere Corrode lo Spirito: distruggi 1 tua Presenza")
	elif st.carta_flagello == "attenuated_essence":
		for sid in st.ordine_spiriti:
			if st.presenze_sull_isola(sid) >= 5:
				await _distruggi_presenza_scelta(sid, "Essenza Attenuata: distruggi 1 tua Presenza")
	elif st.carta_flagello == "blight_corrodes_the_spirit":
		for lettera in lettere:
			var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "flagello") > 0 and st.conta(k, "presenza") > 0)
			if cand.is_empty():
				continue
			cand.sort_custom(func(a, b): return st.conta(a, "presenza") > st.conta(b, "presenza"))
			var pr: Array = st.pezzi_in(cand[0], "presenza")
			m.distruggi(pr[0]["id"], "flagello")
	elif st.carta_flagello == "slow_dissolution_of_will":
		for sid in st.ordine_spiriti:
			var mie: Array = st.terre_con_presenza(sid)
			if mie.size() == 0 or st.presenze_sull_isola(sid) <= 1:
				continue
			mie.sort_custom(func(a, b): return st.presenza_di(sid, a) > st.presenza_di(sid, b))
			for p in st.pezzi_in(mie[0], "presenza"):
				if p["spirito"] == sid:
					m.sostituisci(p["id"], str(st.spiriti[sid].get("dissoluzione", "selvaggio")))
					break
	elif st.carta_flagello == "the_border_of_life_and_death":
		m.confine_vita_morte()
	elif st.carta_flagello == "untended_land_crumbles":
		# su ogni plancia 1 Flagello vicino al Flagello, a meno che gli Spiriti paghino 3 Energia
		for lettera in lettere:
			var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.terre[k]["adiacenti"].any(func(a): return st.conta(a, "flagello") > 0))
			if cand.is_empty():
				continue
			var ricco := ""
			for sid in st.ordine_spiriti:
				if int(st.spiriti[sid]["energia"]) >= 5 and (ricco == "" or int(st.spiriti[sid]["energia"]) > int(st.spiriti[ricco]["energia"])):
					ricco = sid
			if ricco != "":
				m.energia(ricco, -3)
				continue
			cand.sort_custom(func(a, b): return st.conta(a, "presenza") < st.conta(b, "presenza"))
			m.aggiungi_flagello(cand[0])
			if st.sconfitta != "":
				return


func _distruggi_presenza_scelta(sid: String, testo: String) -> void:
	var terre: Array = s().terre_con_presenza(sid)
	if terre.is_empty():
		return
	var k := ""
	if terre.size() > 1 and decisori.has(sid) and decisori[sid].has_method("scegli_terra"):
		k = await decisori[sid].scegli_terra(self, sid, terre, testo)
	m.distruggi_una_presenza(sid, k)


func terre_rituale() -> Array:
	var st := s()
	var energia := 0
	for sid in st.ordine_spiriti:
		energia += int(st.spiriti[sid]["energia"])
	if energia < 3:
		return []
	var r: Array = []
	for k in st.terre_di_gioco():
		if st.conta(k, "dahan") < 3 * st.ordine_spiriti.size():
			continue
		if st.conta(k, "presenza") < 3:
			continue
		if st.ordine_spiriti.all(func(sid): return st.presenza_di(sid, k) > 0):
			r.append(k)
	return r


# ---------------------------------------------------------------- Seconda Ondata (scenario)

## Villaggi in più per plancia, ondata per ondata (terre numero).
const VILLAGGI_ONDATA := {2: [5], 3: [4, 5], 4: [3, 4, 5], 5: [2, 3, 4, 5], 6: [1, 2, 3, 4, 5], 7: [1, 2, 3, 4, 5, 6]}


func _prepara_ondata(ondata: Dictionary) -> void:
	var st := s()
	for lettera in lettere:
		for n in VILLAGGI_ONDATA.get(mini(st.ondata, 7), [5]):
			var k := _terra_numero(lettera, n)
			if k != "":
				m.aggiungi("villaggio", k)
	# quello che gli Spiriti di prima hanno lasciato sull'isola
	for voce in ondata.get("pezzi", []):
		if st.terre.has(String(voce[1])):
			m.aggiungi(String(voce[0]), String(voce[1]))


## Fine partita: cosa resta per la Seconda Ondata (o per l'ondata successiva).
func dati_seconda_ondata() -> Dictionary:
	var st := s()
	var n := lettere.size()
	var prossima := maxi(2, st.ondata + 1)
	var pezzi: Array = []
	# segnalini: tanti quante le plance per tipo
	for t in ["bestia", "selvaggio", "malattia"]:
		var tenuti := 0
		var terre: Array = st.terre_di_gioco()
		terre.sort()
		for k in terre:
			for i in st.conta(k, t):
				if tenuti < n:
					pezzi.append([t, k])
					tenuti += 1
	# Flagello: 2 per plancia per la seconda ondata, poi quanto dice la tabella per giocatore
	var max_fl := 2 * n if prossima == 2 else mini(prossima, 7) * st.ordine_spiriti.size()
	var terre_fl: Array = st.terre_di_gioco().filter(func(k): return st.conta(k, "flagello") > 0)
	terre_fl.sort_custom(func(a, b): return st.conta(a, "flagello") > st.conta(b, "flagello"))
	var tenuti_fl := 0
	var sull_isola := 0
	for k in terre_fl:
		for i in st.conta(k, "flagello"):
			sull_isola += 1
			if tenuti_fl < max_fl:
				pezzi.append(["flagello", k])
				tenuti_fl += 1
	# Dahan: tutti; dove sono 3 o più se ne Spinge 1 finché sono al massimo 2
	var dahan := {}
	for k in st.terre_di_gioco():
		if st.conta(k, "dahan") > 0:
			dahan[k] = st.conta(k, "dahan")
	for giro in 200:
		var troppi := ""
		for k in dahan:
			if dahan[k] >= 3:
				troppi = k
				break
		if troppi == "":
			break
		var vie: Array = st.terre[troppi]["adiacenti"].filter(func(a): return not st.e_oceano(a) and st.terre.has(a))
		if vie.is_empty():
			break
		vie.sort_custom(func(a, b): return dahan.get(a, 0) < dahan.get(b, 0))
		dahan[troppi] -= 1
		dahan[vie[0]] = dahan.get(vie[0], 0) + 1
	for lettera in lettere:
		var sue: Array = dahan.keys().filter(func(k): return st.terre[k]["isola"] == lettera and dahan[k] > 0)
		var tot := 0
		for k in sue:
			tot += dahan[k]
		if tot >= 2 and tot <= 4:
			sue.sort_custom(func(a, b): return int(st.terre[a]["n"]) < int(st.terre[b]["n"]))
			dahan[sue[0]] += 1
		while tot >= 9:
			sue.sort_custom(func(a, b): return dahan[a] > dahan[b])
			dahan[sue[0]] -= 1
			tot -= 1
	for k in dahan:
		for i in dahan[k]:
			pezzi.append(["dahan", k])
	# ogni Spirito mette da parte la sua carta Potere più forte
	var assistenza: Array = []
	for sid in st.ordine_spiriti:
		var sp: Dictionary = st.spiriti[sid]
		var migliore := ""
		for c in sp["mano"] + sp["giocate"] + sp["scarti"]:
			if c in assistenza:
				continue
			if migliore == "" or Ia.valore_statico(st, sid, c) > Ia.valore_statico(st, sid, migliore):
				migliore = c
		if migliore != "":
			assistenza.append(migliore)
	return {
		"ondata": prossima, "avversario": avversario, "livello": livello_avv, "lettere": lettere.duplicate(),
		"espansioni": st.espansioni.duplicate(), "carta_flagello": st.carta_flagello,
		"flagellata": st.isola_flagellata,
		"flagello_avanzato": maxi(0, st.flagello_carta) + sull_isola - tenuti_fl,
		"pezzi": pezzi, "assistenza": assistenza,
	}


# ---------------------------------------------------------------- Custodire le Coste (scenario)

## Costo di un Disegno di Protezione: 2 Energia per Flagello e per Villaggio o Città nella terra.
func costo_protezione(k: String) -> int:
	var st := s()
	return 2 * (st.conta(k, "flagello") + st.conta_tipi(k, ["villaggio", "citta"]))


## Carte giocate in questo turno (senza i Poteri degli Spiriti Minori, che non contano).
func giocate_turno(sid: String) -> int:
	var sp: Dictionary = s().spiriti[sid]
	var n := 0
	for c in sp["giocate"]:
		if not c in sp.get("aiuti", []):
			n += 1
	return n + int(sp.get("protezioni_turno", 0))


## Terre dove lo Spirito può tracciare un Disegno di Protezione adesso (Gittata 0, uno per terra).
func terre_protezione(sid: String) -> Array:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	if int(sp.get("protezioni_turno", 0)) > 0 or sp["mano"].is_empty():
		return []
	if giocate_turno(sid) >= st.giocate_per_turno(sid):
		return []
	var r: Array = []
	for k in st.terre_con_presenza(sid):
		if st.conta(k, "protezione") == 0 and costo_protezione(k) <= int(sp["energia"]):
			r.append(k)
	return r


func _offri_protezioni() -> void:
	var st := s()
	for sid in st.ordine_spiriti:
		var cand := terre_protezione(sid)
		if cand.is_empty():
			continue
		var dove := ""
		if decisori.has(sid) and decisori[sid].has_method("scegli_protezione"):
			dove = await decisori[sid].scegli_protezione(self, sid, cand)
		if dove == "" or not dove in cand:
			continue
		var carta := ""
		if decisori[sid].has_method("scegli_carta_coperta"):
			carta = await decisori[sid].scegli_carta_coperta(self, sid)
		traccia_protezione(sid, dove, carta)
		aggiornata.emit()


## Gioca una carta coperta (va negli scarti) e paga per mettere un Disegno di Protezione.
func traccia_protezione(sid: String, k: String, carta: String = "") -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	if carta == "" or not carta in sp["mano"]:
		carta = sp["mano"][0]
	sp["mano"].erase(carta)
	sp["scarti"].append(carta)
	sp["protezioni_turno"] = 1
	var costo := costo_protezione(k)
	if costo > 0:
		m.energia(sid, -costo)
	m.effetto("protezione", k, ["aria", "terra"])
	m.aggiungi("protezione", k, "", sid)
	m.messaggio("protezione", {"spirito": sid, "terra": k})


# ---------------------------------------------------------------- Rituali della Fiamma Distruttrice (scenario)

func carte_di_fuoco(sid: String) -> Array:
	var sp: Dictionary = s().spiriti[sid]
	return (sp["mano"] + sp["scarti"]).filter(func(c): return "fuoco" in Dati.poteri[c].get("elementi", []))


func _offri_fiamma() -> void:
	var st := s()
	for sid in st.ordine_spiriti:
		var fuoco := carte_di_fuoco(sid)
		var terre: Array = st.terre_con_presenza(sid)
		if fuoco.is_empty() or terre.is_empty():
			continue
		var dove := ""
		if decisori.has(sid) and decisori[sid].has_method("scegli_fiamma"):
			dove = await decisori[sid].scegli_fiamma(self, sid, terre)
		if dove == "" or not dove in terre:
			continue
		var carta := ""
		if decisori[sid].has_method("scegli_carta_di_fuoco"):
			carta = await decisori[sid].scegli_carta_di_fuoco(self, sid, fuoco)
		if not carta in fuoco:
			carta = fuoco[0]
		celebra_fiamma(sid, dove, carta)
		aggiornata.emit()
		if _controlla_fine():
			return


## Il Rituale: lo Spirito Dimentica una carta di Fuoco; nella terra un segnale di Fiamma e 1 Flagello;
## Energia pari alla fase degli Invasori; se ci sono Invasori, altrettanta Paura e 1 Danno per Dahan.
func celebra_fiamma(sid: String, k: String, carta: String) -> void:
	var st := s()
	dimentica(sid, carta)
	m.messaggio("carta_dimenticata", {"spirito": sid, "carta": carta})
	m.effetto("fiamma", k, ["fuoco"])
	m.aggiungi("fiamma", k, "", sid)
	m.aggiungi_flagello(k)
	if st.sconfitta != "":
		return
	var fase_inv := Eventi.fase_invasori(st)
	m.energia(sid, fase_inv)
	if st.ha_invasori(k):
		m.aggiungi_paura(fase_inv)
		m.nuovo_contesto(sid)
		m.danneggia_invasori(k, st.conta(k, "dahan"), "dahan")
	m.messaggio("fiamma", {"spirito": sid, "terra": k})


func _vittoria_coste() -> void:
	var st := s()
	if st.livello_terrore() < 2:
		return
	for k in st.terre_di_gioco():
		if st.terre[k]["costiera"] and st.conta(k, "protezione") == 0:
			return
	st.vittoria = "coste"


func _offri_rituale() -> void:
	var st := s()
	var cand := terre_rituale()
	if cand.is_empty():
		return
	var sid: String = st.ordine_spiriti[0]
	var dove := ""
	if decisori.has(sid) and decisori[sid].has_method("scegli_tra_testi"):
		var testi: Array = cand.map(func(k): return "Celebra il Rituale in %s" % k)
		testi.append("Non ora")
		var i: int = await decisori[sid].scegli_tra_testi(self, sid, "Rituale del Terrore: 3 Energia e 3 Presenze", testi)
		if i < cand.size():
			dove = cand[i]
	else:
		dove = cand[0]
	if dove != "":
		await celebra_rituale(dove)


func celebra_rituale(k: String) -> void:
	var st := s()
	m.effetto("rituale", k, ["luna", "fuoco"])
	# 3 Energia in tutto, da chi ne ha di più
	for i in 3:
		var ricco: String = st.ordine_spiriti[0]
		for sid in st.ordine_spiriti:
			if int(st.spiriti[sid]["energia"]) > int(st.spiriti[ricco]["energia"]):
				ricco = sid
		m.energia(ricco, -1)
	# 3 Presenze distrutte nella terra, da chi ne ha di più
	for i in 3:
		var pres: Array = st.pezzi_in(k, "presenza")
		if pres.is_empty():
			break
		pres.sort_custom(func(a, b): return st.presenza_di(a["spirito"], k) > st.presenza_di(b["spirito"], k))
		m.distruggi(pres[0]["id"], "rituale")
	st.rituali += 1
	m.messaggio("rituale_celebrato", {"terra": k, "rituali": st.rituali})
	if st.rituali >= 3:
		st.vittoria = "rituali"
		return
	while not st.paura_da_risolvere.is_empty():
		var id: String = st.paura_da_risolvere.pop_front()
		st.carte_paura_guadagnate = st.paura_da_risolvere.size()
		m.fase("paura", {"carta": id, "livello": st.livello_terrore()})
		await risolvi_paura(id, st.livello_terrore())
		st.paura_risolte += 1
		aggiornata.emit()
	# i Dahan si sparpagliano nelle terre vicine, il più possibile alla pari
	var vicine: Array = st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a))
	var i := 0
	if not vicine.is_empty():
		for p in st.pezzi_in(k, "dahan"):
			m.sposta(p["id"], vicine[i % vicine.size()])
			i += 1


## Carte Paura: in ogni plancia salta la terra col numero più basso fra quelle della carta.
func _salta_minima(terreni: Array, azione: String) -> void:
	var st := s()
	for lettera in lettere:
		var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and _terra_di(k, terreni))
		cand.sort_custom(func(a, b): return st.terre[a]["n"] < st.terre[b]["n"])
		if not cand.is_empty():
			if not st.salta.has(cand[0]):
				st.salta[cand[0]] = []
			st.salta[cand[0]].append(azione)


## Escalation delle carte di fase II, prima dell'Esplorazione (Prussia: corsa alla terra).
func _escalation_prima() -> void:
	var st := s()
	if st.avversario == "scozia":
		# i porti si allargano: sulla plancia con più Villaggi/Città Costieri, 1 Villaggio nelle N terre Costiere con meno Villaggi
		var migliore := ""
		var mv := -1
		for lettera in lettere:
			var n := 0
			for k in st.terre_di_gioco():
				if st.terre[k]["isola"] == lettera and st.terre[k]["costiera"]:
					n += st.conta_tipi(k, ["villaggio", "citta"])
			if n > mv:
				mv = n
				migliore = lettera
		m.effetto("escalation", "")
		var coste: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == migliore and st.terre[k]["costiera"])
		coste.sort_custom(func(a, b): return st.conta(a, "villaggio") < st.conta(b, "villaggio"))
		for k in coste.slice(0, st.ordine_spiriti.size()):
			m.aggiungi("villaggio", k)
		return
	if st.avversario != "prussia":
		return
	m.effetto("escalation", "")
	for lettera in lettere:
		var terre: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera)
		if not terre.any(func(k): return st.conta_tipi(k, ["villaggio", "citta"]) > 0):
			continue
		var senza: Array = terre.filter(func(k): return st.conta(k, "villaggio") == 0)
		senza.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
		if not senza.is_empty():
			m.aggiungi("villaggio", senza[0])


## Escalation dopo l'Esplorazione (Inghilterra: boom edilizio; Svezia: piegati dagli Invasori).
func _escalation_dopo(esplorate: Array) -> void:
	var st := s()
	if st.avversario == "inghilterra":
		m.effetto("escalation", "")
		for lettera in lettere:
			var terre: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta_tipi(k, ["villaggio", "citta"]) > 0)
			if terre.is_empty():
				continue
			terre.sort_custom(func(a, b): return st.conta_tipi(a, ["villaggio", "citta"]) > st.conta_tipi(b, ["villaggio", "citta"]))
			m.costruisci_terra(terre[0])
	elif st.avversario == "francia":
		# domanda di nuove colture: su ogni plancia una terra del terreno mostrato, Flagello se ha Villaggi/Città, se no 1 Villaggio
		m.effetto("escalation", "")
		var terreni := terreni_carta(st.slot_esplora)
		for lettera in lettere:
			var terre: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and _corrisponde_terreno(k, terreni))
			if terre.is_empty():
				continue
			var libere := terre.filter(func(k): return st.conta_tipi(k, ["villaggio", "citta"]) == 0)
			if not libere.is_empty():
				libere.sort_custom(func(a, b): return st.conta(a, "presenza") < st.conta(b, "presenza"))
				m.aggiungi("villaggio", libere[0])
			else:
				m.aggiungi_flagello(terre[0])
	elif st.avversario == "asburgo":
		# in cerca dei pascoli migliori: su ogni plancia con 4 o meno Flagelli 1 Villaggio (2 con 2 o meno)
		m.effetto("escalation", "")
		for lettera in lettere:
			var terre: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera)
			var fl := 0
			for k in terre:
				fl += st.conta(k, "flagello")
			var volte := (1 if fl <= 4 else 0) + (1 if fl <= 2 else 0)
			for i in volte:
				var libere: Array = terre.filter(func(k): return st.conta(k, "villaggio") == 0 and st.conta(k, "flagello") == 0)
				if not libere.is_empty():
					m.aggiungi("villaggio", libere[0])
	elif st.avversario == "russia":
		# braccare i predatori: 2 Esploratori per plancia fra le terre con Bestie (o di un'altra plancia)
		m.effetto("escalation", "")
		for lettera in lettere:
			var con_b: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "bestia") > 0)
			if con_b.is_empty():
				con_b = st.terre_di_gioco().filter(func(k): return st.conta(k, "bestia") > 0)
			for i in 2:
				if not con_b.is_empty():
					m.aggiungi("esploratore", con_b[i % con_b.size()])
	elif st.avversario == "svezia":
		m.effetto("escalation", "")
		for k in esplorate:
			if st.conta(k, "dahan") > 0 and st.invasori_in(k).size() >= st.conta(k, "dahan"):
				m.sostituisci(st.pezzi_in(k, "dahan")[0]["id"], "villaggio")


## Acque Ferite, In Cerca della Guarigione: un Segno di Guarigione, forse una carta Guarigione, poi il prezzo.
const GUARIGIONI := {"roiling_waters": "Acque Tumultuose", "serene_waters": "Acque Serene",
	"waters_renew": "Le Acque si Rinnovano", "waters_taste_of_ruin": "Le Acque Assaggiano la Rovina"}
const TESTI_GUARIGIONI := {
	"roiling_waters": "Terre di Sangue e Ferocia: quando i tuoi Poteri aggiungono o spostano Bestie in una terra, 1 Danno lì per ogni Bestia; quando vi aggiungono o spostano Dahan, 1 Danno (una volta per Potere).",
	"serene_waters": "Terre di Pace e Armonia: quando i tuoi Poteri spostano Invasori o aggiungono o spostano Dahan in una tua terra, puoi Peggiorare lì 1 Invasore (una volta per Potere).",
	"waters_renew": "Sostituisce Contagio Sanguinario e In Cerca della Guarigione: nuovo Potere Innato Richiamo a un Rifugio di Rinnovamento (Veloce, Gittata 1): Raduna Dahan, Difendi o Peggiora, aggiungi Bestie, trasforma un Invasore in Dahan.",
	"waters_taste_of_ruin": "Sostituisce Turbinare e Riversarsi e In Cerca della Guarigione: nuovo Potere Innato Affliggere con la Sete di Sangue (Veloce, Gittata 1): Raduna Bestie, Paura, gli Invasori si colpiscono fra loro, le Bestie Spingono Invasori."}
func _via_guarigione(sid: String) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var g: Array = sp.get("guarigioni", [])
	if "waters_renew" in g or "waters_taste_of_ruin" in g:
		return
	var segni: Dictionary = sp.get("segni_guarigione", {"acqua": 0, "animale": 0})
	var el := st.elementi(sid)
	var a := int(el.get("acqua", 0))
	var b := int(el.get("animale", 0))
	var tipo := "acqua" if a > b or (a == b and int(segni["acqua"]) >= int(segni["animale"])) else "animale"
	segni[tipo] = int(segni[tipo]) + 1
	sp["segni_guarigione"] = segni
	var tot := int(segni["acqua"]) + int(segni["animale"])
	var nuova := ""
	if st.turno >= 3:
		if tot >= 5 and int(segni["acqua"]) >= 3:
			nuova = "waters_renew"
		elif tot >= 5 and int(segni["animale"]) >= 3:
			nuova = "waters_taste_of_ruin"
		elif g.is_empty() and tot >= 3 and int(segni["acqua"]) >= 2:
			nuova = "serene_waters"
		elif g.is_empty() and tot >= 3 and int(segni["animale"]) >= 2:
			nuova = "roiling_waters"
	if nuova != "" and not nuova in g:
		g.append(nuova)
		sp["guarigioni"] = g
		m.messaggio("evento", {"carta": nuova, "titolo": "Carta Guarigione: " + GUARIGIONI[nuova], "corpo": TESTI_GUARIGIONI[nuova]})
		if nuova in ["waters_renew", "waters_taste_of_ruin"]:
			return
	# il prezzo: 1 Presenza distrutta oppure un Potere Dimenticato
	var carte: int = sp["mano"].size() + sp["scarti"].size()
	if st.presenze_sull_isola(sid) >= 4 or carte <= 4:
		m.nuovo_contesto(sid)
		m.distruggi_una_presenza(sid)
	else:
		var c: String = await decisori[sid].scegli_carta_da_dimenticare(self, sid)
		dimentica(sid, c)
		m.messaggio("carta_dimenticata", {"spirito": sid, "carta": c})


## Danza dei Terremoti: con le giocate «solo per carte imminenti» le carte più care della mano diventano imminenti.
func _rendi_imminenti(sid: String) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	if not sp.has("imminenti"):
		sp["imminenti"] = []
	var extra := st.caselle_scoperte(sid, "imminente_giocata")
	var mano: Array = sp["mano"].filter(func(c): return int(Dati.poteri[c]["costo"]) >= 2)
	mano.sort_custom(func(x, y): return int(Dati.poteri[x]["costo"]) > int(Dati.poteri[y]["costo"]))
	for c in mano.slice(0, extra):
		var paga := mini(int(sp["energia"]) / 2, int(Dati.poteri[c]["costo"]) - 1)
		if paga > 0:
			m.energia(sid, -paga)
		sp["mano"].erase(c)
		sp["imminenti"].append({"c": c, "e": paga})
		m.messaggio("carta_imminente", {"spirito": sid, "carta": c})


## Le carte imminenti con abbastanza Energia vanno in gioco (senza usare carte giocabili).
func _gioca_imminenti(sid: String) -> void:
	var sp: Dictionary = s().spiriti[sid]
	for x in sp.get("imminenti", []).duplicate():
		if int(x["e"]) >= int(Dati.poteri[x["c"]]["costo"]):
			sp["imminenti"].erase(x)
			sp["giocate"].append(x["c"])
			m.messaggio("carta_giocata", {"spirito": sid, "carta": x["c"]})


## L'Incarna va dove ci sono più Invasori: entro la distanza data e, se si può, nei Luoghi Sacri.
func _muovi_incarna_verso_invasori(sid: String, distanza: int, luoghi_sacri: bool) -> void:
	var st := s()
	var ki := st.incarna_di(sid)
	var cand: Array = []
	if ki != "":
		cand = st.entro([ki], distanza).filter(func(k): return not st.e_oceano(k))
	if luoghi_sacri or ki == "":
		for k in st.luoghi_sacri(sid):
			if not k in cand and not st.e_oceano(k):
				cand.append(k)
	if cand.is_empty():
		return
	var valore := func(k: String) -> int: return st.invasori_in(k).size() * 3 + st.conta_tipi(k, ["villaggio", "citta"]) * 2 - st.conta(k, "dahan")
	cand.sort_custom(func(x, y): return valore.call(x) > valore.call(y))
	if ki == "" or valore.call(cand[0]) > valore.call(ki):
		m.nuovo_contesto(sid)
		_sposta_incarna(sid, cand[0])


## Sposta (o mette sull'isola) l'Incarna dello Spirito.
func _sposta_incarna(sid: String, verso: String) -> void:
	var st := s()
	for p in st.pezzi.values():
		if p["tipo"] == "incarna" and p.get("spirito", "") == sid:
			m.sposta(p["id"], verso)
			return
	m.aggiungi("incarna", verso, verso, sid)


## Asburgo minerario 6, l'Impero Ascendente: sulle plance con 3 o meno Flagelli +1 Esploratore
## in ogni terra esplorata (al massimo 2 terre per plancia).
func _impero_ascendente(esplorate: Array) -> void:
	var st := s()
	if not st.avv("miniere", 6):
		return
	var per_plancia := {}
	for k in esplorate:
		var lettera: String = st.terre[k]["isola"]
		var fl := 0
		for x in st.terre_di_gioco():
			if st.terre[x]["isola"] == lettera:
				fl += st.conta(x, "flagello")
		if fl > 3 or int(per_plancia.get(lettera, 0)) >= 2:
			continue
		per_plancia[lettera] = int(per_plancia.get(lettera, 0)) + 1
		m.aggiungi("esploratore", k)


## Escalation dell'Asburgo minerario, Gallerie: su ogni plancia si Esplora in 2 terre che non sono
## dei terreni delle carte Devastazione e Costruzione (senza bisogno di una fonte).
func _gallerie_minerarie() -> void:
	var st := s()
	m.effetto("escalation", "")
	var ter: Array = []
	for slot in [st.slot_devasta, st.slot_costruisci]:
		if slot != "":
			ter.append_array(terreni_carta(slot))
	for lettera in lettere:
		var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and not st.e_oceano(k) and not _corrisponde_terreno(k, ter))
		cand.sort_custom(func(a, b): return st.conta(a, "presenza") + st.conta(a, "dahan") < st.conta(b, "presenza") + st.conta(b, "dahan"))
		for k in cand.slice(0, 2):
			m.aggiungi("esploratore", k)


## Senza Eventi: una volta dalla fase II e una dalla fase III si possono Comandare le Bestie
## (versione semplificata: ogni Bestia fa 1 Danno agli Invasori della sua terra).
func _comandare_bestie() -> void:
	var st := s()
	if st.comando_bestie.is_empty():
		return
	var fase_ora := Eventi.fase_invasori(st)
	var disponibili: Array = st.comando_bestie.filter(func(f): return f <= fase_ora)
	if disponibili.is_empty():
		return
	var utili := 0
	for k in st.terre_di_gioco():
		if st.ha_invasori(k):
			utili += st.conta(k, "bestia")
	if utili == 0:
		return
	var usa := false
	var umano := Eventi._umano(self)
	if umano != "":
		var i: int = await decisori[umano].scegli_tra_testi(self, umano, "Comandare le Bestie (fase %s)" % ("III" if disponibili[0] == 3 else "II"),
			["Comandare le Bestie adesso: ogni Bestia fa 1 Danno agli Invasori della sua terra (%d Bestie con Invasori)" % utili, "Non ora"])
		usa = i == 0
	else:
		# l'IA aspetta che le Bestie possano colpire almeno 2 volte per giocatore, o l'ultima occasione
		usa = utili >= 2 * st.ordine_spiriti.size() or st.mazzo_invasori.size() <= 2
	if not usa:
		return
	st.comando_bestie.erase(disponibili[0])
	m.nuovo_contesto("")
	m.messaggio("evento", {"carta": "", "titolo": "Comandare le Bestie", "corpo": "Ogni Bestia fa 1 Danno agli Invasori della sua terra."})
	for k in st.terre_di_gioco():
		var b := st.conta(k, "bestia")
		if b > 0 and st.ha_invasori(k):
			m.effetto("assalto_bestie", k, ["animale"])
			m.danneggia_invasori(k, b, "bestie")


## Eventi di Jagged Earth che agiscono dopo la Devastazione.
func _dopo_devastazione_eventi() -> void:
	var st := s()
	var mt := st.mod_turno
	# Visioni Fuori dal Tempo: ai Presagi 2 Paura e gli Invasori Devastano
	if int(st.mod_persistenti.get("presagi_turno", -1)) == st.turno:
		for k in st.mod_persistenti.get("presagi", []):
			m.effetto("presagio", k, ["luna"])
			m.aggiungi_paura(2)
			m.devasta_terra(k)
		st.mod_persistenti.erase("presagi")
		st.mod_persistenti.erase("presagi_turno")
	if mt.get("dopo_devasta_saccheggio", false):
		for lettera in lettere:
			var c: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "citta") > 0)
			c.sort_custom(func(a, b): return st.conta(a, "citta") > st.conta(b, "citta"))
			if not c.is_empty():
				m.devasta_terra(c[0])
				var cc := st.pezzi_in(c[0], "citta")
				if not cc.is_empty():
					m.rimuovi(cc[0]["id"])
	if mt.get("dopo_devasta_vorace", false):
		for lettera in lettere:
			var c: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "citta") > 0 and st.conta(k, "flagello") == 0)
			if not c.is_empty():
				await Eventi._flagello_evitabile(self, lettera, c[0], 2)
	if mt.get("dopo_devasta_aristocrazia", false):
		for lettera in lettere:
			if mt.get("flagello_devasta_" + lettera, false):
				continue
			var c: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and not st.ha_invasori(k))
			c.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
			if not c.is_empty():
				m.aggiungi("villaggio", c[0])


## Asburgo 5: su ogni plancia 1 Città in una terra Costiera senza Città e 1 Villaggio nelle 3 terre Interne con meno Flagello.
func _ondata_asburgo() -> void:
	var st := s()
	m.effetto("escalation", "")
	for lettera in lettere:
		var terre: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera)
		var coste: Array = terre.filter(func(k): return st.terre[k]["costiera"] and st.conta(k, "citta") == 0)
		if not coste.is_empty():
			m.aggiungi("citta", coste[0])
		var interne: Array = terre.filter(func(k): return not st.terre[k]["costiera"])
		interne.sort_custom(func(a, b): return st.conta(a, "flagello") < st.conta(b, "flagello"))
		for k in interne.slice(0, 3):
			m.aggiungi("villaggio", k)


func _corrisponde_terreno(k: String, terreni: Array) -> bool:
	var t: Dictionary = s().terre[k]
	return t["terreno"] in terreni or ("costiera" in terreni and t["costiera"])


func risolvi_paura(id: String, livello: int) -> void:
	m.nuovo_contesto("")
	var carta: Dictionary = {}
	for c in Dati.paura:
		if c["id"] == id:
			carta = c
	if carta.is_empty():
		return
	var lista: Array = carta["livelli"][clampi(livello - 1, 0, 2)]
	for op in lista:
		await _paura_op(op)


func _terre_filtro(filtro: String) -> Array:
	var st := s()
	var r: Array = []
	for k in st.terre_di_gioco():
		var ok := true
		match filtro:
			"con_presenza": ok = _qualcuno(func(sid): return st.presenza_di(sid, k) > 0)
			"con_luogo_sacro": ok = _qualcuno(func(sid): return st.e_luogo_sacro(sid, k))
			"con_dahan": ok = st.conta(k, "dahan") > 0
			"dahan_almeno_2": ok = st.conta(k, "dahan") >= 2
			"dahan_superano_edifici": ok = st.conta(k, "dahan") > st.conta_tipi(k, ["villaggio", "citta"])
			"costiera": ok = st.terre[k]["costiera"]
			"interna": ok = not st.terre[k]["costiera"]
			"con_villaggio": ok = st.conta(k, "villaggio") > 0
			"con_citta": ok = st.conta(k, "citta") > 0
			"con_edifici": ok = st.conta_tipi(k, ["villaggio", "citta"]) > 0
			"senza_citta": ok = st.conta(k, "citta") == 0 and st.ha_invasori(k)
			"unico_invasore_ev": ok = st.invasori_in(k).size() == 1 and st.conta(k, "citta") == 0
			"max_2_invasori": ok = st.invasori_in(k).size() in [1, 2]
			# Branch & Claw
			"tutte": ok = true
			"con_invasori": ok = st.ha_invasori(k)
			"con_malattia": ok = st.conta(k, "malattia") > 0
			"con_bestie": ok = st.conta(k, "bestia") > 0
			"con_discordia": ok = st.conta_discordia(k) > 0
			"almeno_2_invasori": ok = st.invasori_in(k).size() >= 2
			"pericolosa": ok = st.ha_invasori(k) and (st.conta(k, "bestia") > 0 or st.conta(k, "malattia") > 0 or st.conta(k, "dahan") >= 2)
			"bestie_malattia_dahan": ok = st.ha_invasori(k) and (st.conta(k, "bestia") > 0 or st.conta(k, "malattia") > 0 or st.conta(k, "dahan") > 0)
			"vicino_bestie":
				ok = st.ha_invasori(k) and ([k] + st.terre[k]["adiacenti"]).any(func(a): return st.conta(a, "bestia") > 0)
			"interna_con_esploratori": ok = not st.terre[k]["costiera"] and st.conta(k, "esploratore") > 0
			"interna_con_invasori": ok = not st.terre[k]["costiera"] and st.ha_invasori(k)
			# Jagged Earth
			"con_segnalini_je": ok = _segnalini_je(k) > 0
			"segnalini_je_o_vicini_3":
				var vic := 0
				for a in st.terre[k]["adiacenti"]:
					vic += _segnalini_je(a)
				ok = _segnalini_je(k) > 0 or vic >= 3
			"costiera_con_dahan": ok = st.terre[k]["costiera"] and st.conta(k, "dahan") > 0
			"pericolo_je": ok = st.conta_tipi(k, ["villaggio", "esploratore"]) > 0 and (st.conta(k, "terre_aride") + st.conta(k, "selvaggio") + st.conta(k, "dahan") > 0)
			"non_devasta": ok = st.ha_invasori(k) and not _corrisponde_terreno(k, terreni_carta(st.slot_devasta) if st.slot_devasta != "" else [])
			"devasta_inv": ok = st.ha_invasori(k) and st.slot_devasta != "" and _corrisponde_terreno(k, terreni_carta(st.slot_devasta))
			# Feather & Flame
			"esploratori_2": ok = st.conta(k, "esploratore") >= 2
			"dahan_2_esp_vil": ok = st.conta(k, "dahan") >= 2 and st.conta_tipi(k, ["esploratore", "villaggio"]) > 0
			"dahan_o_3_vicini_esp_vil":
				var vic := 0
				for a in st.terre[k]["adiacenti"]:
					vic += st.conta(a, "dahan")
				ok = st.conta_tipi(k, ["esploratore", "villaggio"]) > 0 and (st.conta(k, "dahan") > 0 or vic >= 3)
			"dahan_vicini_5", "dahan_vicini_3", "dahan_vicini_1":
				var soglia := int(filtro.right(1))
				var vicini := 0
				for a in st.terre[k]["adiacenti"]:
					vicini += st.conta(a, "dahan")
				ok = st.ha_invasori(k) and (st.conta(k, "dahan") > 0 or vicini >= soglia)
		if ok:
			r.append(k)
	return r


## Segnalini di Jagged Earth e Branch & Claw in una terra: Terre Aride, Bestie, Malattia, Terre Selvagge, Discordia.
func _segnalini_je(k: String) -> int:
	var st := s()
	return st.conta(k, "terre_aride") + st.conta(k, "bestia") + st.conta(k, "malattia") + st.conta(k, "selvaggio") + st.conta_discordia(k)


func _qualcuno(f: Callable) -> bool:
	for sid in s().ordine_spiriti:
		if f.call(sid):
			return true
	return false


func _paura_op(op: Dictionary) -> void:
	var st := s()
	match op["op"]:
		"salta":
			for k in _terre_filtro(op["filtro"]):
				if not st.salta.has(k):
					st.salta[k] = []
				st.salta[k].append(op["azione"])
		"difesa_terre":
			for k in _terre_filtro(op["filtro"]):
				m.difendi(k, int(op.get("n", 0)) + int(op.get("per_dahan", 0)) * st.conta(k, "dahan"))
		"energia_per_luogo_sacro_con_invasori":
			for sid in st.ordine_spiriti:
				var n := st.luoghi_sacri(sid).filter(func(k): return st.ha_invasori(k)).size()
				if n > 0:
					m.energia(sid, n)
		"per_giocatore":
			var usate: Array = []
			for sid in st.ordine_spiriti:
				var cand := _terre_filtro(op["filtro"]).filter(func(k): return not k in usate)
				if cand.is_empty() and op.has("oppure"):
					cand = _terre_filtro(op["oppure"]["filtro"])
				var migliore := ""
				if decisori.has(sid) and decisori[sid].has_method("scegli_terra") and cand.size() > 1:
					migliore = await decisori[sid].scegli_terra(self, sid, cand, "Carta Paura: scegli la terra in cui applicarla")
				else:
					migliore = Ia.migliore_terra_per(self, sid, cand, op["eff"])
				if migliore == "":
					continue
				usate.append(migliore)
				_paura_effetti(sid, migliore, op["eff"])
		"ogni_terra":
			for k in _terre_filtro(op["filtro"]):
				_paura_effetti(st.ordine_spiriti[0], k, op["eff"])
		# Branch & Claw
		"ni_paura":
			await NatInc.paura(self, op["carta"], int(op["l"]))
		"salute_meno_discordia":
			st.salute_meno_discordia = true
		"danno_per_discordia":
			for k in st.terre_di_gioco():
				for p in st.invasori_in(k):
					var d := st.discordia_di(p)
					if d > 0 and st.pezzi.has(p["id"]):
						if st.salute_residua(p) <= d:
							m.distruggi(p["id"], "discordia")
						else:
							m.applica(Evento.new(Evento.Tipo.DANNO, {"terra": k, "quantita": d, "bersaglio_id": p["id"]}))
		"discordia_infligge_ovunque":
			for k in st.terre_di_gioco():
				var forza := 0
				for p in st.invasori_in(k):
					if st.discordia_di(p) > 0:
						forza += st.danno_di(p["tipo"])
				if forza > 0:
					m.effetto("discordia", k, ["fuoco"])
					m.danneggia_invasori(k, forza, "discordia")
		"salta_minima":
			# nella prossima azione normale salta la terra col numero più basso di ogni plancia
			st.salta_prossima[op["azione"] + "_minima"] = true
		"salta_prossima":
			st.salta_prossima[op["azione"]] = true
		"malattia_non_fonte":
			st.salta_prossima["malattia_non_fonte"] = true
		# Jagged Earth
		"difesa_per_segnalini":
			# ogni segnalino dà Difesa nella sua terra e in quelle adiacenti
			var dif := {}
			for k in st.terre_di_gioco():
				var n := _segnalini_je(k)
				if n == 0:
					continue
				for a in [k] + st.terre[k]["adiacenti"]:
					if not st.e_oceano(a):
						dif[a] = int(dif.get(a, 0)) + n * int(op.get("n", 3))
			for a in dif:
				m.difendi(a, dif[a])
		# Feather & Flame
		"edifici_deboli":
			# Città e Villaggi fanno meno Danno in Devastazione e gli Invasori non guariscono a fine turno
			st.mod_turno["meno_danno_citta"] = int(op.get("citta", 0))
			st.mod_turno["meno_danno_villaggio"] = int(op.get("villaggio", 0))
			st.mod_turno["non_guariscono"] = true
		"per_plancia":
			for lettera in lettere:
				var cand := _terre_filtro(op["filtro"]).filter(func(k): return st.terre[k]["isola"] == lettera)
				if cand.is_empty():
					continue
				var migliore := Ia.migliore_terra_per(self, st.ordine_spiriti[0], cand, op["eff"])
				if migliore != "":
					_paura_effetti(st.ordine_spiriti[0], migliore, op["eff"])


func _paura_effetti(sid: String, k: String, eff: Array) -> void:
	var st := s()
	var ef := Effetti.new(m, sid)
	ef.mille_morti = false
	ef.terra = k
	m.effetto("paura", k, [])
	for op in eff:
		match op["op"]:
			"rimuovi_salute":
				var budget := int(op.get("n", 2)) * (st.presenza_di(sid, k) if op.get("per", "") == "presenza" else 1)
				for t in ["citta", "villaggio", "esploratore"]:
					for p in st.pezzi_in(k, t):
						var h := st.salute_di(t)
						if h <= budget:
							budget -= h
							m.rimuovi(p["id"])
			"rimuovi_2e_o_1v":
				if st.conta(k, "villaggio") > 0 and st.conta(k, "esploratore") < 2:
					m.rimuovi(st.pezzi_in(k, "villaggio")[0]["id"])
				else:
					for p in st.pezzi_in(k, "esploratore").slice(0, 2):
						m.rimuovi(p["id"])
			"dahan_verso_invasori":
				if st.ha_invasori(k):
					ef.raduna(["dahan"], 1, k)
			"esploratore_verso_edifici", "raduna_verso_edifici":
				ef.raduna(["esploratore"], 1, k)
			"rimuovi_villaggio_o_declassa":
				if st.conta(k, "villaggio") > 0:
					m.rimuovi(st.pezzi_in(k, "villaggio")[0]["id"])
				elif st.conta(k, "citta") > 0:
					m.sostituisci(st.pezzi_in(k, "citta")[0]["id"], "villaggio", 1)
			_:
				ef.esegui([op])


# ---------------------------------------------------------------- fine turno ed esito

func _tempo_passa() -> void:
	var st := s()
	Aspetti.tempo_passa(m)
	for sid in st.ordine_spiriti:
		var sp: Dictionary = st.spiriti[sid]
		var recuperi := int(sp["recuperi_extra"])
		for c in sp["giocate"]:
			if c in sp.get("aiuti", []):
				continue
			if recuperi > 0:
				sp["mano"].append(c)
				recuperi -= 1
			else:
				sp["scarti"].append(c)
		sp["giocate"].clear()
		sp["usati"].clear()
		sp["elementi_extra"] = {}
		sp["giocate_extra"] = 0
		sp["gittata_extra"] = 0
		sp["recuperi_extra"] = 0
		sp["lente_come_veloci"] = 0
		sp["ripeti_costo_max"] = -1
		sp["ripeti_pagando"] = 0
		sp["presenza_alleata"] = []
		sp["protezioni_turno"] = 0
		sp["furia"] = 0
		sp["furia_una"] = 0
		sp["piogge"] = 0
		sp["ignora_gittata"] = false
	# Coltre di Nebbia, Morte Lenta e Silenziosa: Paura ed Energia per le terre con Invasori danneggiati
	for sid in st.ordine_spiriti:
		if st._ha_regola(sid, "morte_lenta_silenziosa"):
			var feriti := 0
			for k in st.terre_con_presenza(sid):
				if st.invasori_in(k).any(func(p): return int(p.get("danno", 0)) > 0):
					feriti += 1
			m.aggiungi_paura(mini(5, feriti))
			if feriti >= 3:
				m.energia(sid, feriti / 3)
	m.fine_turno()


func _controlla_fine() -> bool:
	if terminata:
		return true
	var st := s()
	for sid in st.ordine_spiriti:
		if st.terre_con_presenza(sid).is_empty():
			st.sconfitta = "presenza"
	_controlla_avversario_e_scenario()
	if st.sconfitta == "" and st.vittoria == "" and scenario == "insurrezione":
		_vittoria_insurrezione()
	elif st.sconfitta == "" and st.vittoria == "" and scenario == "coste":
		# niente vittoria per Paura: servono i Disegni di Protezione su tutte le coste
		_vittoria_coste()
	elif st.sconfitta == "" and st.vittoria == "":
		var lv := st.livello_terrore()
		var inv := 0
		var edifici := 0
		var citta := 0
		for k in st.terre_di_gioco():
			inv += st.invasori_in(k).size()
			edifici += st.conta_tipi(k, ["villaggio", "citta"])
			citta += st.conta(k, "citta")
		if (lv == 1 and inv == 0) or (lv == 2 and edifici == 0) or (lv == 3 and citta == 0):
			st.vittoria = "terrore_%d" % lv
		elif st.mazzo_paura.is_empty() and st.paura_da_risolvere.is_empty() and scenario != "rituali":
			st.vittoria = "paura"
	if st.sconfitta != "":
		terminata = true
		m.fase("fine", {"esito": "sconfitta", "motivo": st.sconfitta})
		finita.emit("sconfitta", st.sconfitta)
		return true
	if st.vittoria != "":
		terminata = true
		m.fase("fine", {"esito": "vittoria", "motivo": st.vittoria})
		finita.emit("vittoria", st.vittoria)
		return true
	return false


func _controlla_avversario_e_scenario() -> void:
	var st := s()
	if st.sconfitta != "":
		return
	if st.avversario == "inghilterra":
		for k in st.terre_di_gioco():
			if st.conta_tipi(k, ["villaggio", "citta"]) >= 7:
				st.sconfitta = "capitale"
				return
	if st.avversario == "scozia":
		# porto commerciale: troppe terre Costiere con Città
		var n := st.terre_di_gioco().filter(func(k): return st.terre[k]["costiera"] and st.conta(k, "citta") > 0).size()
		if n > 2 * lettere.size():
			st.sconfitta = "porto"
			return
	if st.avversario == "asburgo" and st.danni_irreparabili > st.ordine_spiriti.size():
		st.sconfitta = "irreparabile"
		return
	if st.avversario == "miniere" and st.mod_turno.get("fine_veloci", false):
		st.mod_turno.erase("fine_veloci")
		for k in st.terre_di_gioco():
			if st.invasori_in(k).size() + st.conta(k, "flagello") >= 8:
				st.sconfitta = "spogliata"
				return
	if st.avversario == "russia" and st.bestie_scheda > 0:
		var sull_isola := 0
		for k in st.terre_di_gioco():
			sull_isola += st.conta(k, "bestia")
		if st.bestie_scheda > sull_isola:
			st.sconfitta = "cacciatori"
			return
	if st.avversario == "francia":
		# piantagioni estese: ci sono solo 7 Villaggi per giocatore
		var villaggi := 0
		for k in st.terre_di_gioco():
			villaggi += st.conta(k, "villaggio")
		if villaggi > 7 * st.ordine_spiriti.size():
			st.sconfitta = "piantagioni"
			return
	if scenario == "cuore_isola" and st.turno >= 2:
		for k in st.terre_interne:
			if st.conta_tipi(k, ["villaggio", "citta"]) > 0:
				st.sconfitta = "cuore"
				return
	if scenario == "insurrezione":
		var dahan := 0
		for k in st.terre_di_gioco():
			dahan += st.conta(k, "dahan")
		if dahan < 2 * st.ordine_spiriti.size():
			st.sconfitta = "dahan"


## Terre in cui Villaggi e Città sono più dei Dahan.
func _terre_oppresse() -> int:
	var st := s()
	var n := 0
	for k in st.terre_di_gioco():
		if st.conta_tipi(k, ["villaggio", "citta"]) > st.conta(k, "dahan"):
			n += 1
	return n


## Insurrezione dei Dahan: niente vittoria per Paura, ma le condizioni della carta Scenario.
func _vittoria_insurrezione() -> void:
	var st := s()
	if st.vittoria == "paura" or (st.mazzo_paura.is_empty() and st.paura_da_risolvere.is_empty()):
		# insurrezione coordinata: i Dahan colpiscono ovunque come se reagissero a una Devastazione
		st.vittoria = ""
		for k in st.terre_di_gioco():
			var d := st.conta(k, "dahan")
			if d > 0 and st.ha_invasori(k):
				m.effetto("contrattacco_dahan", k)
				m.danneggia_invasori(k, d * 2, "dahan")
		if _terre_oppresse() < st.ordine_spiriti.size():
			st.vittoria = "insurrezione"
		else:
			st.sconfitta = "insurrezione_fallita"
		return
	var lv := st.livello_terrore()
	if lv == 2 and _terre_oppresse() == 0:
		st.vittoria = "terrore_2"
	elif lv >= 3 and _terre_oppresse() < st.ordine_spiriti.size():
		st.vittoria = "terrore_3"


## LOG completo della partita (per addestrare la IA).
func _aspetti_partita() -> Dictionary:
	var r := {}
	for sid in s().ordine_spiriti:
		if Dati.spiriti[sid].has("aspetto"):
			r[sid] = Dati.spiriti[sid]["aspetto"]
	return r


func esporta_log() -> String:
	var st := s()
	return JSON.stringify({
		"gioco": "Spirit Island (base)", "versione": 1,
		"spiriti": st.ordine_spiriti, "aspetti": _aspetti_partita(), "isole": lettere,
		"avversario": avversario, "livello_avversario": livello_avv, "scenario": scenario,
		"esito": {"vittoria": st.vittoria, "sconfitta": st.sconfitta, "turni": st.turno},
		"eventi": m.registro,
	}, " ")
