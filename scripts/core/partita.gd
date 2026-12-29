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

func prepara(spiriti_scelti: Array, isole: Array, seme: int = -1) -> void:
	Dati.carica()
	if seme >= 0:
		seed(seme)
	lettere = isole
	m.giocatori = spiriti_scelti.size()
	var st := Stato.new()
	m.stato = st
	st.carica_isole(Dati.isole, isole)
	Disposizione.collega(st, Dati.isole, isole)
	st.paura_per_carta = 4 * spiriti_scelti.size()
	# Spazio Flagello della plancia Invasori del gioco base: 5 per giocatore + 1 (errata ufficiale)
	st.flagello_carta = 5 * spiriti_scelti.size() + 1
	st.ordine_spiriti = spiriti_scelti.duplicate()
	for sid in spiriti_scelti:
		st.spiriti[sid] = {
			"id": sid, "energia": 0, "mano": Dati.spiriti[sid]["carte_uniche"].duplicate(),
			"giocate": [], "scarti": [], "dimenticate": [],
			"rivelate_energia": 0, "rivelate_giocate": 0, "presenza_distrutta": 0,
			"elementi_extra": {}, "giocate_extra": 0, "gittata_extra": 0,
			"carte_da_guadagnare": [], "recuperi_extra": 0, "lente_come_veloci": 0,
			"ripeti_costo_max": -1, "ripeti_pagando": 0, "usati": [],
		}
	# mazzi
	st.mazzo_minori = Dati.carte_di_tipo("minore")
	st.mazzo_minori.shuffle()
	st.mazzo_maggiori = Dati.carte_di_tipo("maggiore")
	st.mazzo_maggiori.shuffle()
	var paura := Dati.paura.map(func(c): return c["id"])
	paura.shuffle()
	st.mazzo_paura = paura.slice(0, 9)
	st.mazzo_invasori = []
	for fase_inv in [1, 2, 3]:
		var carte := Dati.invasori.filter(func(c): return int(c["fase"]) == fase_inv).map(func(c): return c["id"])
		carte.shuffle()
		st.mazzo_invasori.append_array(carte.slice(0, int(Dati.mazzo_invasori[fase_inv - 1])))
	# pezzi stampati sulle plance
	for lettera in isole:
		for t in Dati.isole[lettera]["terre"]:
			var chiave := "%s%d" % [lettera, int(t["n"])]
			for pezzo in t["preparazione"]:
				if pezzo.begins_with("bc_"):
					continue
				if pezzo == "flagello":
					m.aggiungi("flagello", chiave)
				else:
					m.aggiungi(pezzo, chiave)
	# Presenza iniziale degli Spiriti (ognuno sulla propria plancia)
	for i in spiriti_scelti.size():
		var sid: String = spiriti_scelti[i]
		var lettera: String = isole[i % isole.size()]
		for regola in Dati.spiriti[sid]["preparazione"]:
			var dove := _terra_preparazione(lettera, regola)
			if dove != "":
				m.aggiungi("presenza", dove, "", sid)
	# prima Esplorazione
	m.fase("preparazione")
	var prima: String = st.mazzo_invasori.pop_front()
	st.slot_esplora = prima
	m.esplora(terreni_carta(prima))
	_avanza_carte_invasori()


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
		if terreno != "" and terreno != "costiera" and t["terreno"] != terreno:
			continue
		candidati.append(k)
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
		_:
			candidati.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
	return candidati[0] if not candidati.is_empty() else ""


static func terreni_carta(id: String) -> Array:
	for c in Dati.invasori:
		if c["id"] == id:
			return c["terreni"]
	return []


func _avanza_carte_invasori() -> void:
	var st := s()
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
	# 1. Crescita
	m.fase("crescita", {"turno": st.turno})
	for sid in st.ordine_spiriti:
		await _crescita(sid)
		if _controlla_fine():
			return
	# 2. Energia
	m.fase("energia")
	for sid in st.ordine_spiriti:
		m.energia(sid, st.energia_per_turno(sid))
	# 3. Carte Potere
	m.fase("carte")
	for sid in st.ordine_spiriti:
		var scelte: Array = await decisori[sid].scegli_carte_da_giocare(self, sid)
		gioca_carte(sid, scelte)
	aggiornata.emit()
	# 4. Poteri Veloci
	m.fase("veloci")
	await _fase_poteri("veloce")
	if _controlla_fine():
		return
	# 5. Invasori
	await _fase_invasori()
	if _controlla_fine():
		return
	# 6. Poteri Lenti
	m.fase("lenti")
	await _fase_poteri("lenta")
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
	var i: int = await decisori[sid].scegli_crescita(self, sid, dati["crescita"])
	azioni.append_array(dati["crescita"][clampi(i, 0, dati["crescita"].size() - 1)])
	if st.recupera_una_rivelata(sid) and not sp["scarti"].is_empty():
		var c: String = await decisori[sid].scegli_carta_da_recuperare(self, sid)
		_recupera(sid, c)
	for a in azioni:
		match a["op"]:
			"recupera_carte":
				sp["mano"].append_array(sp["scarti"])
				sp["scarti"].clear()
				m.messaggio("recupero_carte", {"spirito": sid})
			"recupera_una":
				if not sp["scarti"].is_empty():
					var c: String = await decisori[sid].scegli_carta_da_recuperare(self, sid)
					_recupera(sid, c)
			"carta_potere":
				await guadagna_carta(sid, "")
			"energia":
				m.energia(sid, int(a["n"]))
			"giocata_extra":
				sp["giocate_extra"] = int(sp["giocate_extra"]) + 1
			"presenza":
				var terre := terre_per_presenza(sid, a)
				var origini := Effetti.origini_presenza(st, sid)
				if terre.is_empty() or origini.is_empty():
					continue
				var scelta: Array = await decisori[sid].scegli_presenza(self, sid, origini, terre)
				var ef := Effetti.new(m, sid)
				ef.aggiungi_presenza_da_traccia(sid, scelta[1], scelta[0])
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
	aggiornata.emit()


func _recupera(sid: String, c: String) -> void:
	var sp: Dictionary = s().spiriti[sid]
	if c in sp["scarti"]:
		sp["scarti"].erase(c)
		sp["mano"].append(c)


## Terre dove lo Spirito può aggiungere Presenza con questa azione di Crescita.
func terre_per_presenza(sid: String, a: Dictionary) -> Array:
	var st := s()
	var origini := st.terre_con_presenza(sid)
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
			if filtro is Array and not t["terreno"] in filtro:
				continue
			if filtro is String:
				match filtro:
					"costiera": if not t["costiera"]: continue
					"dahan": if st.conta(k, "dahan") == 0: continue
					"dahan_o_invasori": if st.conta(k, "dahan") == 0 and not st.ha_invasori(k): continue
		r.append(k)
	r.sort()
	return r


func guadagna_carta(sid: String, tipo: String) -> void:
	var st := s()
	if tipo == "":
		tipo = await decisori[sid].scegli_tipo_carta(self, sid)
	var mazzo: Array = st.mazzo_minori if tipo == "minore" else st.mazzo_maggiori
	var scarti: Array = st.scarti_minori if tipo == "minore" else st.scarti_maggiori
	if mazzo.size() < 4:
		scarti.shuffle()
		mazzo.append_array(scarti)
		scarti.clear()
	var pescate: Array = mazzo.slice(0, 4)
	for c in pescate:
		mazzo.erase(c)
	if pescate.is_empty():
		return
	var scelta: String = await decisori[sid].scegli_tra_carte(self, sid, pescate)
	for c in pescate:
		if c != scelta:
			scarti.append(c)
	st.spiriti[sid]["mano"].append(scelta)
	m.messaggio("carta_guadagnata", {"spirito": sid, "carta": scelta})
	if tipo == "maggiore":
		var dim: String = await decisori[sid].scegli_carta_da_dimenticare(self, sid)
		dimentica(sid, dim)


func dimentica(sid: String, c: String) -> void:
	var sp: Dictionary = s().spiriti[sid]
	for l in ["mano", "giocate", "scarti"]:
		if c in sp[l]:
			sp[l].erase(c)
			sp["dimenticate"].append(c)
			return


func gioca_carte(sid: String, carte: Array) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var max_g := st.giocate_per_turno(sid)
	var usate := 0
	for c in carte:
		if usate >= max_g or not c in sp["mano"]:
			continue
		var costo := int(Dati.poteri[c]["costo"])
		if costo > int(sp["energia"]):
			continue
		m.energia(sid, -costo)
		sp["mano"].erase(c)
		sp["giocate"].append(c)
		usate += 1
		m.messaggio("carta_giocata", {"spirito": sid, "carta": c})


# ---------------------------------------------------------------- Poteri

## Poteri ancora da usare in questa fase (carte giocate + innati con almeno un livello).
func poteri_usabili(sid: String, velocita: String) -> Array:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var r: Array = []
	var lente_ok := int(sp["lente_come_veloci"])
	if st._ha_regola(sid, "fulmine_rapido"):
		lente_ok += int(st.elementi(sid)["aria"])
	for c in sp["giocate"]:
		if c in sp["usati"]:
			continue
		var v: String = Dati.poteri[c]["velocita"]
		if v == velocita or (velocita == "veloce" and v == "lenta" and lente_ok > 0):
			r.append({"tipo": "carta", "id": c, "velocita": v})
	var innati: Array = Dati.spiriti[sid]["innati"]
	for i in innati.size():
		var inn: Dictionary = innati[i]
		var chiave := "innato_%d" % i
		if chiave in sp["usati"]:
			continue
		if Effetti.livello_innato(st, sid, inn) == 0:
			continue
		var v: String = inn["velocita"]
		for lv in inn["livelli"]:
			if lv["eff"][0]["op"] == "diventa_veloce" and st.soddisfa(sid, lv["el"]):
				v = "veloce"
		if v == velocita or (velocita == "veloce" and lente_ok > 0):
			r.append({"tipo": "innato", "id": chiave, "indice": i, "velocita": v})
	return r


func dati_potere(sid: String, voce: Dictionary) -> Dictionary:
	if voce["tipo"] == "carta":
		return Dati.poteri[voce["id"]]
	return Dati.spiriti[sid]["innati"][int(voce["indice"])]


func _fase_poteri(velocita: String) -> void:
	var st := s()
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


func usa_potere(sid: String, voce: Dictionary) -> void:
	var st := s()
	var sp: Dictionary = st.spiriti[sid]
	var pot := dati_potere(sid, voce)
	sp["usati"].append(voce["id"])
	if voce["velocita"] == "lenta" and st.fase == "veloci":
		sp["lente_come_veloci"] = maxi(0, int(sp["lente_come_veloci"]) - 1)
	var bersagli := bersagli_validi(sid, pot)
	if bersagli.is_empty():
		m.messaggio("nessun_bersaglio", {"spirito": sid, "potere": voce["id"]})
		return
	var b: String = await decisori[sid].scegli_bersaglio(self, sid, voce, bersagli)
	if b in _bersagli_ombre:
		m.energia(sid, -1)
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
	for x in ef.non_automatizzati:
		m.messaggio("effetto_non_automatizzato", {"potere": voce["id"], "parte": x})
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
		if r["opzioni"].size() < 2:
			if r["tipo"] == "spingi":
				ef.destinazioni.append(r["opzioni"][0])
			else:
				ef.sorgenti.append(r["opzioni"][0])
			continue
		if r["tipo"] == "spingi":
			var testo := "%s: Spingi %s da %s, tocca la terra di arrivo" % [nome, Descrizioni.NOMI_PEZZI.get(r["pezzo"], r["pezzo"]), Descrizioni.nome_terra(s(), r["da"])]
			ef.destinazioni.append(await decisori[sid].scegli_terra(self, sid, r["opzioni"], testo))
		else:
			var testo := "%s: Raduna %s in %s, tocca la terra da cui prenderlo" % [nome, Descrizioni.pezzi(r["pezzi"]), Descrizioni.nome_terra(s(), r["verso"])]
			ef.sorgenti.append(await decisori[sid].scegli_terra(self, sid, r["opzioni"], testo))


func crea_effetti(sid: String, pot: Dictionary, b: String, motore: Motore = null) -> Effetti:
	var ef := Effetti.new(motore if motore != null else m, sid)
	if pot.get("gittata") == null:
		ef.bersaglio_spirito = b
	else:
		ef.terra = b
	ef.elementi_carta = pot.get("elementi", [])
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


func bersagli_validi(sid: String, pot: Dictionary) -> Array:
	var st := s()
	_bersagli_ombre = []
	var b = pot.get("bersaglio", "qualsiasi")
	if pot.get("gittata") == null:
		if b == "altro_spirito":
			return st.ordine_spiriti.filter(func(x): return x != sid)
		return st.ordine_spiriti.duplicate()
	var sp: Dictionary = st.spiriti[sid]
	var origini: Array
	match pot.get("da", "presenza"):
		"luogo_sacro": origini = st.luoghi_sacri(sid)
		"presenza_palude": origini = st.terre_con_presenza(sid).filter(func(k): return st.terre[k]["terreno"] == "palude")
		"presenza_giungla": origini = st.terre_con_presenza(sid).filter(func(k): return st.terre[k]["terreno"] == "giungla")
		_: origini = st.terre_con_presenza(sid)
	var g := int(pot["gittata"]) + int(sp["gittata_extra"])
	var cand := st.entro(origini, g)
	var r: Array = []
	var oceano_ok := st._ha_regola(sid, "oceano_in_gioco")
	for k in cand:
		if st.e_oceano(k) and not (oceano_ok and st.presenza_di(sid, k) > 0):
			continue
		if _filtro_bersaglio(k, b):
			r.append(k)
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
		return t["terreno"] in b
	match b:
		"dahan": return st.conta(k, "dahan") > 0
		"invasori": return st.ha_invasori(k)
		"senza_invasori": return not st.ha_invasori(k)
		"senza_flagello": return st.conta(k, "flagello") == 0
		"flagello": return st.conta(k, "flagello") > 0
		"costiera": return t["costiera"] or t["terreno"] == "oceano"
	return true


# ---------------------------------------------------------------- Invasori e Paura

func _fase_invasori() -> void:
	var st := s()
	m.fase("invasori")
	# carte Paura guadagnate
	while not st.paura_da_risolvere.is_empty():
		var id: String = st.paura_da_risolvere.pop_front()
		st.carte_paura_guadagnate = st.paura_da_risolvere.size()
		var livello := st.livello_terrore()
		m.fase("paura", {"carta": id, "livello": livello})
		await risolvi_paura(id, livello)
		st.paura_risolte += 1
		aggiornata.emit()
		if _controlla_fine():
			return
	if st.slot_devasta != "":
		m.devasta(terreni_carta(st.slot_devasta))
	if _controlla_fine():
		return
	if st.slot_costruisci != "":
		m.costruisci(terreni_carta(st.slot_costruisci))
	if st.mazzo_invasori.is_empty():
		st.sconfitta = "tempo"
		return
	st.slot_esplora = st.mazzo_invasori.pop_front()
	m.esplora(terreni_carta(st.slot_esplora))
	_avanza_carte_invasori()
	aggiornata.emit()


func risolvi_paura(id: String, livello: int) -> void:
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
		if ok:
			r.append(k)
	return r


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
						var h := int(Stato.SALUTE[t])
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
			_:
				ef.esegui([op])


# ---------------------------------------------------------------- fine turno ed esito

func _tempo_passa() -> void:
	var st := s()
	for sid in st.ordine_spiriti:
		var sp: Dictionary = st.spiriti[sid]
		var recuperi := int(sp["recuperi_extra"])
		for c in sp["giocate"]:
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
	m.fine_turno()


func _controlla_fine() -> bool:
	if terminata:
		return true
	var st := s()
	for sid in st.ordine_spiriti:
		if st.terre_con_presenza(sid).is_empty():
			st.sconfitta = "presenza"
	if st.sconfitta == "" and st.vittoria == "":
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
		elif st.mazzo_paura.is_empty() and st.paura_da_risolvere.is_empty():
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


## LOG completo della partita (per addestrare la IA).
func esporta_log() -> String:
	var st := s()
	return JSON.stringify({
		"gioco": "Spirit Island (base)", "versione": 1,
		"spiriti": st.ordine_spiriti, "isole": lettere,
		"esito": {"vittoria": st.vittoria, "sconfitta": st.sconfitta, "turni": st.turno},
		"eventi": m.registro,
	}, " ")
