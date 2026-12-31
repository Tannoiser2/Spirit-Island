class_name EventiNI
extends RefCounted
## Carte Evento di Nature Incarnate: evento principale (lato sano / flagellato, Terrore o scelta di
## ogni Spirito), evento dei segnalini ed evento dei Dahan. Le scelte dell'IA sono regole semplici.

const EVENTI := {
	"251700": {"titolo": "Devastazione Accumulata / La Vitalità del Mondo Svanisce", "tipo": "salute",
		"a": "Devastazione Accumulata: su ogni plancia, nella prossima Devastazione gli Invasori fanno alla terra (non ai Dahan) tanti Danni in più quanto la fase Invasori attuale. Vale per una sola terra per plancia.",
		"b": "La Vitalità del Mondo Svanisce: togli dalla carta Flagello 1 Flagello per giocatore (torna nella scatola). Ogni Spirito può evitarne 1 distruggendo 2 sue Presenze.",
		"seg": "bestie_territoriali", "dah": "anni_di_salute"},
	"251800": {"titolo": "Un'Alba Minacciosa / Risolutezza Vacillante", "tipo": "terrore", "soglia_b": 2,
		"a": "Un'Alba Minacciosa: 1 Paura per ogni carta Potere in gioco che nelle sue istruzioni genera Paura (le soglie contano anche senza gli Elementi).",
		"b": "Risolutezza Vacillante: togli 1 Salute di Invasori per ogni carta Potere in gioco che nelle sue istruzioni genera Paura.",
		"seg": "terre_pericolose", "dah": "sostegno_che_cala"},
	"252100": {"titolo": "Coltivazione Intensiva / L'Essenza si Disperde", "tipo": "salute",
		"a": "Coltivazione Intensiva: su ogni plancia aggiungi 1 Esploratore e 1 Villaggio in una terra con Villaggi o Flagello.",
		"b": "L'Essenza si Disperde: ogni Spirito sceglie: Dimenticare un Potere, oppure perdere 2 Energia e distruggere 1 Presenza (dove la distrugge, 1 Flagello torna nella scatola).",
		"seg": "esploratori_maldestri", "dah": "offerte_di_storie"},
	"252200": {"titolo": "Afflusso di Coloni / Letargia e Degenerazione", "tipo": "salute",
		"a": "Afflusso di Coloni: sulla plancia con più Villaggi/Città aggiungi 1 Villaggio per giocatore, in terre diverse.",
		"b": "Letargia e Degenerazione: su ogni plancia salta la prossima Devastazione in una terra e aggiungi 1 Flagello in una terra con Villaggi/Città (si evita distruggendo 2 Presenze sulla plancia).",
		"seg": "predatori_sabbie", "dah": "rete_sostegno"},
	"252300": {"titolo": "In Cerca di Terre Libere / Caccia Diffusa", "tipo": "salute",
		"a": "In Cerca di Terre Libere: su ogni plancia si Esplora nella terra con meno Invasori e Dahan in tutto (senza bisogno di una fonte).",
		"b": "Caccia Diffusa: una volta per plancia, nella prossima Devastazione con Villaggi/Città: se ci sono Bestie se ne distrugge 1, altrimenti gli Invasori fanno +2 Danni.",
		"seg": "pestilenze_popolose", "dah": "conflitto_che_si_allarga"},
	"252400": {"titolo": "Il Terrore Sale / Il Raccolto Finale", "tipo": "terrore", "soglia_b": 3,
		"a": "Il Terrore Sale: se hai carte Paura ottenute, risolvi subito la prima come se il Terrore fosse più alto di 1. Altrimenti 1 Paura per giocatore.",
		"b": "Il Raccolto Finale: ogni Città fa +3 Danni nelle Devastazioni; dopo ogni Devastazione togli 1 Villaggio o Città da quella terra.",
		"seg": "territorio_sicuro", "dah": "guerra_tra_dahan"},
	"ethereal_conjunction": {"titolo": "Congiunzione Eterea", "tipo": "spiriti",
		"opzioni": ["Sopportare le sue Forze: distruggi 1 tua Presenza e perdi 1 Energia.",
			"Cercare di Controllarla: metti in gioco gratis un tuo Potere non Maggiore, poi Dimenticalo e scarta tutte le carte che hai in mano."],
		"seg": "focolai_irregolari", "dah": "curare_la_terra"},
	"far_off_wars_touch_the_island": {"titolo": "Guerre Lontane Toccano l'Isola", "tipo": "guerre",
		"opzioni": ["Incoraggiare la Distruzione: 4 Paura, distruggi metà dei Villaggi e metà delle Città (per eccesso), aggiungi 2 Flagelli senza cascata.",
			"Smorzare l'Offensiva: distruggi 1 Villaggio, senza guadagnare Paura."],
		"seg": "danni_ecosistema", "dah": "antichi_pilastri"},
	"visions_out_of_time": {"titolo": "Visioni Fuori dal Tempo", "tipo": "spiriti",
		"opzioni": ["Lasciare che l'Avvertimento Torni nel Passato: perdi 1 Energia e sostituisci il tuo Potere non Unico più caro (mano o scarti) con uno dello stesso tipo, scelto fra le prime 4 carte del mazzo.",
			"Prevenire i Problemi: un Presagio nella terra con più Invasori; dopo la Devastazione del prossimo turno lì 2 Paura e gli Invasori Devastano."],
		"seg": "predare_incauti_je", "dah": "forza_dal_commercio"},
}

const SEGNALINI := {
	"bestie_territoriali": "Bestie Territoriali: su ogni plancia Isola una terra con Bestie; 1 Paura se ci sono Invasori.",
	"terre_pericolose": "Terre Pericolose: su ogni plancia 1 Danno in una terra con Terre Aride/Bestie e 1 Danno ai Dahan in una terra con Terre Aride/Bestie e Dahan.",
	"predatori_sabbie": "Predatori delle Sabbie: su ogni plancia aggiungi 1 Bestia nel Deserto con più Invasori; 1 Paura se lì ci sono Invasori.",
	"pestilenze_popolose": "Pestilenze nelle Terre Popolose: su ogni plancia aggiungi 1 Malattia in una terra con 3 o più Invasori.",
	"territorio_sicuro": "Mettere al Sicuro il Territorio: su ogni plancia, in una terra con Terre Aride/Bestie e Villaggi/Città, distruggi 1 Terre Aride/Bestia, 1 Danno ai Dahan, 1 Danno.",
	"danni_ecosistema": "Danni all'Ecosistema: su ogni plancia aggiungi 1 Terre Aride in una terra con Flagello.",
}

const DAHAN := {
	"anni_di_salute": "Anni di Salute e Armonia: su ogni plancia con 5 o più Dahan aggiungi 1 Dahan nella terra con più Dahan.",
	"sostegno_che_cala": "Sostegno che Cala: su ogni plancia con Villaggi/Città e 5 o meno Dahan distruggi 1 Presenza; con 3 o meno Dahan aggiungi anche 1 Flagello in una terra con Villaggi/Città.",
	"rete_sostegno": "Rete di Sostegno e Commercio: quando gli Invasori Devastano, se la terra ha Dahan, Difesa 1 più 1 per ogni Dahan adiacente.",
	"conflitto_che_si_allarga": "Il Conflitto che si Allarga Spinge alla Prudenza: su ogni plancia Spingi fino a 3 Dahan da una terra della carta Devastazione a una che non lo è.",
	"guerra_tra_dahan": "Guerra tra i Dahan: su ogni plancia, nella terra con più Dahan (almeno 2), Spingi metà dei Dahan (per difetto).",
	"curare_la_terra": "Curare la Terra Vivente: su ogni plancia con 5 o più Dahan togli 1 Flagello in una terra con Dahan.",
	"forza_dal_commercio": "Forza dal Commercio: le terre con Dahan hanno Difesa 2; nelle terre con Villaggi/Città e senza Dahan le Devastazioni fanno +1 Danno.",
}


static func mazzo() -> Array:
	return EVENTI.keys()


static func risolvi(p: Partita, id: String) -> void:
	var st := p.s()
	var m := p.m
	m.nuovo_contesto("")
	var ev: Dictionary = EVENTI[id]
	m.fase("evento", {"carta": id})
	var parte := "a"
	match ev["tipo"]:
		"terrore":
			parte = "b" if st.livello_terrore() >= int(ev["soglia_b"]) else "a"
		"salute":
			parte = "b" if st.isola_flagellata else "a"
	if ev.has("opzioni"):
		m.messaggio("evento", {"carta": id, "titolo": ev["titolo"], "corpo": "\n".join(ev["opzioni"])})
	else:
		m.messaggio("evento", {"carta": id, "titolo": ev["titolo"], "corpo": ev[parte]})
	await _principale(p, id, parte)
	if st.sconfitta != "":
		return
	var seg: String = ev["seg"]
	if seg != "":
		var testo: String = SEGNALINI.get(seg, EventiJE.SEGNALINI.get(seg, ""))
		m.messaggio("evento", {"carta": id, "titolo": "Evento dei segnalini", "corpo": testo})
		if SEGNALINI.has(seg):
			_segnalini(p, seg)
		else:
			EventiJE._segnalini(p, seg)
	if st.sconfitta != "":
		return
	var dah: String = ev["dah"]
	if dah != "":
		var testo_d: String = DAHAN.get(dah, EventiJE.DAHAN.get(dah, ""))
		m.messaggio("evento", {"carta": id, "titolo": "Evento dei Dahan", "corpo": testo_d})
		if DAHAN.has(dah):
			_dahan(p, dah)
		else:
			EventiJE._dahan(p, dah)


# ---------------------------------------------------------------- utilità

static func _plance(st: Stato) -> Array:
	return Eventi._plance(st)


static func _terre(st: Stato, lettera: String, filtro: Callable = Callable()) -> Array:
	return Eventi._terre(st, lettera, filtro).filter(func(k): return not st.e_oceano(k))


static func _ed(st: Stato, k: String) -> int:
	return st.conta_tipi(k, ["villaggio", "citta"])


static func _scelta_spirito(p: Partita, sid: String, titolo: String, opzioni: Array, ia: int) -> int:
	if p.decisori.has(sid) and p.decisori[sid].has_method("scegli_tra_testi") and not p.decisori[sid].has_method("pianifica"):
		return clampi(await p.decisori[sid].scegli_tra_testi(p, sid, titolo, opzioni), 0, opzioni.size() - 1)
	return ia


## Carte Potere in gioco che nelle loro istruzioni generano Paura (soglie comprese).
static func _carte_che_spaventano(st: Stato) -> int:
	var n := 0
	for sid in st.ordine_spiriti:
		for c in st.spiriti[sid]["giocate"]:
			var testo := JSON.stringify(Dati.poteri[c].get("effetti", [])) + JSON.stringify(Dati.poteri[c].get("soglie", []))
			if testo.contains("\"paura\""):
				n += 1
	return n


# ---------------------------------------------------------------- eventi principali

static func _principale(p: Partita, id: String, parte: String) -> void:
	var st := p.s()
	var m := p.m
	var n_gioc := st.ordine_spiriti.size()
	match id + "_" + parte:
		"251700_a":
			var fase := Eventi.fase_invasori(st)
			var per_plancia := {}
			for lettera in _plance(st):
				per_plancia[lettera] = fase
			st.mod_turno["devasta_plancia_extra"] = per_plancia
		"251700_b":
			var togli := n_gioc
			for sid in st.ordine_spiriti:
				if togli > 0 and st.flagello_carta - togli <= n_gioc and st.presenze_sull_isola(sid) >= 5:
					m.distruggi_una_presenza(sid)
					m.distruggi_una_presenza(sid)
					togli -= 1
			if togli > 0:
				m.applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": maxi(0, st.flagello_carta - togli)}))
				if st.flagello_carta <= 0 and not st.isola_flagellata:
					m.gira_carta_flagello()
				elif st.flagello_carta <= 0:
					st.sconfitta = "flagello"
		"251800_a":
			m.aggiungi_paura(_carte_che_spaventano(st))
		"251800_b":
			var resta := _carte_che_spaventano(st)
			var terre: Array = st.terre_di_gioco().filter(func(k): return st.conta(k, "esploratore") > 0)
			terre.sort_custom(func(a, b): return st.conta(a, "presenza") > st.conta(b, "presenza"))
			for k in terre:
				for pz in st.pezzi_in(k, "esploratore"):
					if resta > 0:
						m.rimuovi(pz["id"])
						resta -= 1
		"252100_a":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0 or st.conta(k, "flagello") > 0)
				if cand.is_empty():
					continue
				cand.sort_custom(func(a, b): return st.conta(a, "presenza") + st.conta(a, "dahan") < st.conta(b, "presenza") + st.conta(b, "dahan"))
				m.aggiungi("esploratore", cand[0])
				m.aggiungi("villaggio", cand[0])
		"252100_b":
			for sid in st.ordine_spiriti:
				var sp: Dictionary = st.spiriti[sid]
				var carte: int = sp["mano"].size() + sp["scarti"].size()
				var ia := 0 if carte > 5 else 1
				var i := await _scelta_spirito(p, sid, "L'Essenza si Disperde", ["Dimentica un Potere", "Perdi 2 Energia e distruggi 1 Presenza"], ia)
				if i == 0 and carte > 0:
					EventiJE._dimentica_peggiore(p, sid)
				else:
					m.energia(sid, -mini(2, int(sp["energia"])))
					var mie: Array = st.terre_con_presenza(sid)
					if mie.is_empty():
						continue
					mie.sort_custom(func(a, b): return st.conta(a, "flagello") > st.conta(b, "flagello"))
					m.distruggi_una_presenza(sid, mie[0])
					if st.conta(mie[0], "flagello") > 0:
						m.rimuovi(st.pezzi_in(mie[0], "flagello")[0]["id"])
		"252200_a":
			var migliore := ""
			var mv := -1
			for lettera in _plance(st):
				var tot := 0
				for k in _terre(st, lettera):
					tot += _ed(st, k)
				if tot > mv:
					mv = tot
					migliore = lettera
			if migliore != "":
				var cand := _terre(st, migliore)
				cand.sort_custom(func(a, b): return st.conta(a, "presenza") + st.conta(a, "dahan") < st.conta(b, "presenza") + st.conta(b, "dahan"))
				for i in n_gioc:
					m.aggiungi("villaggio", cand[i % cand.size()])
		"252200_b":
			for lettera in _plance(st):
				var dev := _terre(st, lettera, func(k): return st.ha_invasori(k) and st.slot_devasta != "" and p._corrisponde_terreno(k, Partita.terreni_carta(st.slot_devasta)))
				dev.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not dev.is_empty():
					if not st.salta.has(dev[0]):
						st.salta[dev[0]] = []
					st.salta[dev[0]].append("devasta")
				var ed := _terre(st, lettera, func(k): return _ed(st, k) > 0)
				if not ed.is_empty():
					await Eventi._flagello_evitabile(p, lettera, ed[0], 2)
				if st.sconfitta != "":
					return
		"252300_a":
			for lettera in _plance(st):
				var cand := _terre(st, lettera)
				cand.sort_custom(func(a, b): return st.invasori_in(a).size() + st.conta(a, "dahan") < st.invasori_in(b).size() + st.conta(b, "dahan"))
				if not cand.is_empty():
					m.aggiungi("esploratore", cand[0])
		"252300_b":
			st.mod_turno["caccia_diffusa"] = []
		"252400_a":
			if not st.paura_da_risolvere.is_empty():
				var c: String = st.paura_da_risolvere.pop_front()
				st.carte_paura_guadagnate = st.paura_da_risolvere.size()
				var liv := mini(3, st.livello_terrore() + 1)
				m.fase("paura", {"carta": c, "livello": liv})
				await p.risolvi_paura(c, liv)
				st.paura_usate.append(c)
				st.paura_risolte += 1
			else:
				m.aggiungi_paura(n_gioc)
		"252400_b":
			st.mod_turno["raccolto_finale"] = true
		"ethereal_conjunction_a", "visions_out_of_time_a":
			await _per_spirito(p, id)
		"far_off_wars_touch_the_island_a":
			await _guerre_lontane(p)


static func _per_spirito(p: Partita, id: String) -> void:
	var st := p.s()
	var m := p.m
	var ev: Dictionary = EVENTI[id]
	for sid in st.ordine_spiriti:
		var sp: Dictionary = st.spiriti[sid]
		if id == "ethereal_conjunction":
			var ia := 0 if st.presenze_sull_isola(sid) >= 3 or sp["mano"].size() > 3 else 1
			var i := await _scelta_spirito(p, sid, ev["titolo"], ev["opzioni"], ia)
			if i == 0:
				m.distruggi_una_presenza(sid)
				m.energia(sid, -mini(1, int(sp["energia"])))
			else:
				# semplificato: il Potere non Maggiore più economico dà i suoi Elementi per questo turno, poi si Dimentica
				var pool: Array = (sp["mano"] + sp["scarti"]).filter(func(c): return Dati.poteri[c]["tipo"] != "maggiore")
				if not pool.is_empty():
					pool.sort_custom(func(a, b): return int(Dati.poteri[a]["costo"]) < int(Dati.poteri[b]["costo"]))
					var c: String = pool[0]
					sp["mano"].erase(c)
					sp["scarti"].erase(c)
					sp["giocate"].append(c)
				sp["scarti"].append_array(sp["mano"])
				sp["mano"].clear()
		else:
			var ia := 0 if int(sp["energia"]) >= 2 else 1
			var i := await _scelta_spirito(p, sid, ev["titolo"], ev["opzioni"], ia)
			if i == 0:
				m.energia(sid, -mini(1, int(sp["energia"])))
				_sostituisci_carta(st, sid)
			else:
				var cand: Array = st.terre_di_gioco().filter(func(k): return st.ha_invasori(k) and not k in st.mod_persistenti.get("presagi", []))
				cand.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not cand.is_empty():
					var pr: Array = st.mod_persistenti.get("presagi", [])
					pr.append(cand[0])
					st.mod_persistenti["presagi"] = pr
					st.mod_persistenti["presagi_turno"] = st.turno + 1
					m.effetto("presagio", cand[0], ["luna"])


## Visioni: il Potere non Unico più caro di mano e scarti si scambia col migliore fra 4 dello stesso mazzo.
static func _sostituisci_carta(st: Stato, sid: String) -> void:
	var sp: Dictionary = st.spiriti[sid]
	var pool: Array = (sp["mano"] + sp["scarti"]).filter(func(c): return Dati.poteri[c]["tipo"] in ["minore", "maggiore"])
	if pool.is_empty():
		return
	pool.sort_custom(func(a, b): return int(Dati.poteri[a]["costo"]) > int(Dati.poteri[b]["costo"]))
	var vecchia: String = pool[0]
	var maggiore: bool = Dati.poteri[vecchia]["tipo"] == "maggiore"
	var mazzo: Array = st.mazzo_maggiori if maggiore else st.mazzo_minori
	var scarti: Array = st.scarti_maggiori if maggiore else st.scarti_minori
	if mazzo.size() < 4:
		mazzo.append_array(scarti)
		scarti.clear()
	var viste: Array = mazzo.slice(0, 4)
	if viste.is_empty():
		return
	viste.sort_custom(func(a, b): return int(Dati.poteri[a]["costo"]) > int(Dati.poteri[b]["costo"]))
	var nuova: String = viste[0]
	mazzo.erase(nuova)
	var dove: Array = sp["mano"] if vecchia in sp["mano"] else sp["scarti"]
	dove[dove.find(vecchia)] = nuova
	scarti.append(vecchia)


static func _guerre_lontane(p: Partita) -> void:
	var st := p.s()
	var m := p.m
	# una carta Paura in più in cima al mazzo (dalla scatola)
	var fuori: Array = []
	for c in Dati.paura:
		var esp: String = c.get("espansione", "")
		if (esp == "" or esp in st.espansioni) and not c["id"] in st.mazzo_paura and not c["id"] in st.paura_usate and not c["id"] in st.paura_da_risolvere:
			fuori.append(c["id"])
	if not fuori.is_empty():
		st.mazzo_paura.push_front(fuori[randi() % fuori.size()])
		st.carte_paura_totali += 1
	var umano := Eventi._umano(p)
	for lettera in _plance(st):
		var cand := _terre(st, lettera, func(k): return _ed(st, k) > 0)
		if cand.is_empty():
			continue
		cand.sort_custom(func(a, b): return _ed(st, a) > _ed(st, b))
		var k: String = cand[0]
		var ia := 0 if st.isola_flagellata == false and st.flagello_carta > 3 * st.ordine_spiriti.size() else 1
		var i := ia
		if umano != "":
			i = await p.decisori[umano].scegli_tra_testi(p, umano, "Guerre Lontane, plancia %s" % lettera, EVENTI["far_off_wars_touch_the_island"]["opzioni"])
		if i == 0:
			m.aggiungi_paura(4)
			for t in ["villaggio", "citta"]:
				var l := st.pezzi_in(k, t)
				for j in (l.size() + 1) / 2:
					m.distruggi(l[j]["id"], "evento")
			for j in 2:
				if st.sconfitta == "":
					m.aggiungi_flagello(k, false)
		else:
			var v := st.pezzi_in(k, "villaggio")
			if not v.is_empty():
				m.rimuovi(v[0]["id"])


# ---------------------------------------------------------------- segnalini

static func _segnalini(p: Partita, chiave: String) -> void:
	var st := p.s()
	var m := p.m
	for lettera in _plance(st):
		match chiave:
			"bestie_territoriali":
				var cand := _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0)
				cand.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not cand.is_empty():
					if not st.salta.has(cand[0]):
						st.salta[cand[0]] = []
					st.salta[cand[0]].append("isolata")
					if st.ha_invasori(cand[0]):
						m.aggiungi_paura(1)
			"terre_pericolose":
				var cand := _terre(st, lettera, func(k): return st.ha_invasori(k) and st.conta(k, "terre_aride") + st.conta(k, "bestia") > 0)
				if not cand.is_empty():
					m.danneggia_invasori(cand[0], 1, "evento")
				var cd := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and st.conta(k, "terre_aride") + st.conta(k, "bestia") > 0)
				if not cd.is_empty():
					m.danneggia_dahan(cd[0], 1, "evento")
			"predatori_sabbie":
				var cand := _terre(st, lettera, func(k): return st.terre[k]["terreno"] == "deserto")
				cand.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not cand.is_empty():
					m.aggiungi("bestia", cand[0])
					if st.ha_invasori(cand[0]):
						m.aggiungi_paura(1)
			"pestilenze_popolose":
				var cand := _terre(st, lettera, func(k): return st.invasori_in(k).size() >= 3)
				cand.sort_custom(func(a, b): return _ed(st, a) > _ed(st, b))
				if not cand.is_empty():
					m.aggiungi("malattia", cand[0])
			"territorio_sicuro":
				var cand := _terre(st, lettera, func(k): return _ed(st, k) > 0 and st.conta(k, "terre_aride") + st.conta(k, "bestia") > 0)
				if not cand.is_empty():
					var k: String = cand[0]
					var t := "terre_aride" if st.conta(k, "terre_aride") > 0 else "bestia"
					m.distruggi(st.pezzi_in(k, t)[0]["id"], "evento")
					m.danneggia_dahan(k, 1, "evento")
					m.danneggia_invasori(k, 1, "evento")
			"danni_ecosistema":
				var cand := _terre(st, lettera, func(k): return st.conta(k, "flagello") > 0)
				if not cand.is_empty():
					m.aggiungi("terre_aride", cand[0])


# ---------------------------------------------------------------- Dahan

static func _dahan(p: Partita, chiave: String) -> void:
	var st := p.s()
	var m := p.m
	match chiave:
		"rete_sostegno":
			st.mod_turno["rete_sostegno"] = true
			return
		"forza_dal_commercio":
			st.mod_turno["forza_commercio"] = true
			return
	for lettera in _plance(st):
		var dahan_tot := 0
		for k in _terre(st, lettera):
			dahan_tot += st.conta(k, "dahan")
		match chiave:
			"anni_di_salute":
				if dahan_tot >= 5:
					var cand := _terre(st, lettera)
					cand.sort_custom(func(a, b): return st.conta(a, "dahan") > st.conta(b, "dahan"))
					m.aggiungi("dahan", cand[0])
			"sostegno_che_cala":
				var ed := _terre(st, lettera, func(k): return _ed(st, k) > 0)
				if ed.is_empty() or dahan_tot > 5:
					continue
				var pr := EventiJE._presenze_plancia(st, lettera)
				if not pr.is_empty():
					m.distruggi(pr[0]["id"], "evento")
				if dahan_tot <= 3 and st.sconfitta == "":
					m.aggiungi_flagello(ed[0])
			"conflitto_che_si_allarga":
				if st.slot_devasta == "":
					continue
				var ter := Partita.terreni_carta(st.slot_devasta)
				var da := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and p._corrisponde_terreno(k, ter))
				da.sort_custom(func(a, b): return st.conta(a, "dahan") > st.conta(b, "dahan"))
				if da.is_empty():
					continue
				var verso: Array = st.terre[da[0]]["adiacenti"].filter(func(a): return not st.e_oceano(a) and not p._corrisponde_terreno(a, ter))
				if verso.is_empty():
					continue
				for i in mini(3, st.conta(da[0], "dahan")):
					m.sposta(st.pezzi_in(da[0], "dahan")[0]["id"], verso[0])
			"guerra_tra_dahan":
				var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") >= 2)
				cand.sort_custom(func(a, b): return st.conta(a, "dahan") > st.conta(b, "dahan"))
				if not cand.is_empty():
					var vie: Array = st.terre[cand[0]]["adiacenti"].filter(func(a): return not st.e_oceano(a))
					vie.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
					for i in st.conta(cand[0], "dahan") / 2:
						if not vie.is_empty():
							m.sposta(st.pezzi_in(cand[0], "dahan")[0]["id"], vie[i % vie.size()])
			"curare_la_terra":
				if dahan_tot >= 5:
					var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and st.conta(k, "flagello") > 0)
					if not cand.is_empty():
						m.rimuovi(st.pezzi_in(cand[0], "flagello")[0]["id"])
