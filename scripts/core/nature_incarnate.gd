class_name NatInc
extends RefCounted
## Nature Incarnate: carte Paura, Bestie di Pietra Furiosa e altre regole dell'espansione
## (le scelte sono automatiche, a favore degli Spiriti).


static func _terre_plancia(st: Stato, lettera: String) -> Array:
	return st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and not st.e_oceano(k))


static func _plance(st: Stato) -> Array:
	var r: Array = []
	for k in st.terre_di_gioco():
		if not st.terre[k]["isola"] in r:
			r.append(st.terre[k]["isola"])
	return r


static func _corrisponde(p: Partita, k: String, slot: String) -> bool:
	return slot != "" and p._corrisponde_terreno(k, Partita.terreni_carta(slot))


static func _isola(st: Stato, k: String) -> void:
	if not st.salta.has(k):
		st.salta[k] = []
	if not "isolata" in st.salta[k]:
		st.salta[k].append("isolata")


static func _salta(st: Stato, k: String, azione: String) -> void:
	if not st.salta.has(k):
		st.salta[k] = []
	if not azione in st.salta[k]:
		st.salta[k].append(azione)


static func _per_numero(st: Stato) -> Callable:
	return func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size()


## Carte Paura di Nature Incarnate.
static func paura(p: Partita, carta: String, l: int) -> void:
	var st := p.s()
	var m := p.m
	var ef := Effetti.new(m, "")
	match carta:
		"civil_unrest":
			for lettera in _plance(st):
				var cand: Array = _terre_plancia(st, lettera).filter(func(k): return st.conta_tipi(k, ["villaggio", "citta"]) > 0 \
					and (l > 1 or not _corrisponde(p, k, st.slot_devasta)))
				if l > 1 and cand.is_empty():
					cand = _terre_plancia(st, lettera).filter(func(k): return st.ha_invasori(k))
				if cand.is_empty():
					continue
				cand.sort_custom(func(a, b): return st.conta_discordia(a) > st.conta_discordia(b))
				ef.aggiungi_discordia(cand[0], ["citta", "villaggio"] if l == 1 else Stato.INVASORI)
			if l >= 2:
				await p._paura_op({"op": "danno_per_discordia"})
		"daunted_by_the_dahan":
			for lettera in _plance(st):
				if _terre_plancia(st, lettera).any(func(k): return st.ha_invasori(k)) and _terre_plancia(st, lettera).any(func(k): return st.conta(k, "dahan") > 0):
					m.aggiungi_paura(1)
			st.mod_turno["meno_danno_dahan"] = 6
			for k in st.terre_di_gioco():
				if st.conta(k, "dahan") == 0:
					continue
				if l >= 2:
					m.difendi(k, 3)
				if l >= 3:
					_isola(st, k)
		"distracted_by_local_troubles":
			if l >= 2:
				st.mod_turno["meno_per_danno_subito"] = true
			for lettera in _plance(st):
				var cand: Array = _terre_plancia(st, lettera).filter(func(k): return st.ha_invasori(k) and _corrisponde(p, k, st.slot_devasta))
				cand.sort_custom(_per_numero(st))
				match l:
					1:
						if not cand.is_empty():
							m.danneggia_invasori(cand[0], 1, "paura")
					2:
						if not cand.is_empty():
							var n := 0
							for pz in st.invasori_in(cand[0]):
								if n < 2:
									_danno_pezzo(m, st, pz, 1)
									n += 1
					_:
						for k in cand.slice(0, 2):
							m.danneggia_invasori(k, 2, "paura")
		"restlessness":
			var quanti := 1 if l == 1 else 3
			var usate: Array = []
			for sid in st.ordine_spiriti:
				var cand: Array = st.terre_di_gioco().filter(func(k): return not k in usate and not st.e_oceano(k) \
					and st.conta_tipi(k, ["esploratore", "villaggio"]) > 0 and not _corrisponde(p, k, st.slot_costruisci))
				if cand.is_empty():
					continue
				cand.sort_custom(func(a, b): return st.conta_tipi(a, ["esploratore", "villaggio"]) > st.conta_tipi(b, ["esploratore", "villaggio"]))
				var k: String = cand[0]
				usate.append(k)
				for i in quanti:
					var pz: Array = st.pezzi_in(k, "villaggio") + st.pezzi_in(k, "esploratore")
					if pz.is_empty():
						break
					if l >= 3:
						m.rimuovi(pz[0]["id"])
					else:
						var vie: Array = st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a))
						if vie.is_empty():
							break
						vie.sort_custom(func(a, b): return st.conta(a, "dahan") * 2 - st.conta(a, "presenza") > st.conta(b, "dahan") * 2 - st.conta(b, "presenza"))
						m.sposta(pz[0]["id"], vie[0])
		"seek_company":
			var tot := 1 if l == 1 else (3 if l == 2 else 4)
			var tipi := ["esploratore"] if l == 1 else ["esploratore", "villaggio"]
			for lettera in _plance(st):
				var dest: Array = _terre_plancia(st, lettera).filter(func(k): return st.invasori_in(k).size() >= 2)
				if dest.is_empty():
					continue
				# si radunano gli Invasori lontano dalle terre dei Dahan e delle Presenze
				dest.sort_custom(func(a, b): return st.conta(a, "dahan") * 2 + st.conta(a, "presenza") > st.conta(b, "dahan") * 2 + st.conta(b, "presenza"))
				var d: String = dest[0]
				var resta := tot
				var fonti: Array = st.terre[d]["adiacenti"].filter(func(a): return not st.e_oceano(a) and st.conta_tipi(a, tipi) > 0)
				fonti.sort_custom(func(a, b): return st.conta(a, "presenza") > st.conta(b, "presenza"))
				for f in fonti:
					if resta <= 0 or (l == 2 and resta < tot):
						break
					for t in tipi:
						for pz in st.pezzi_in(f, t):
							if resta > 0:
								m.sposta(pz["id"], d)
								resta -= 1
		"struggles_over_farmland":
			for sid in st.ordine_spiriti:
				var cand: Array = st.terre_di_gioco().filter(func(k): return st.ha_invasori(k) and st.conta(k, "flagello") > 0)
				if cand.is_empty() and l >= 2:
					cand = st.terre_di_gioco().filter(func(k): return st.conta(k, "villaggio") > 0 or (l >= 3 and st.ha_invasori(k)))
				if cand.is_empty():
					continue
				cand.sort_custom(_per_numero(st))
				ef.aggiungi_discordia(cand[0], Stato.INVASORI)
			if l >= 3:
				for k in st.terre_di_gioco():
					if st.conta(k, "flagello") == 0:
						continue
					for pz in st.invasori_in(k):
						if st.discordia_di(pz) > 0:
							m.effetto("discordia", k, ["fuoco"])
							m.danneggia_invasori(k, st.danno_di(pz["tipo"]), "discordia")
							break
		"supply_chains_abandoned":
			for lettera in _plance(st):
				var cand: Array = _terre_plancia(st, lettera)
				cand.sort_custom(func(a, b): return st.conta_tipi(a, ["villaggio", "citta"]) * 3 + st.invasori_in(a).size() > st.conta_tipi(b, ["villaggio", "citta"]) * 3 + st.invasori_in(b).size())
				for k in cand.slice(0, 2 if l >= 3 else 1):
					_isola(st, k)
					if l >= 2 and st.conta_tipi(k, ["villaggio", "citta"]) > 0:
						_salta(st, k, "costruisci")
		"unsettled":
			for lettera in _plance(st):
				var cand: Array = _terre_plancia(st, lettera).filter(func(k): return st.ha_invasori(k) \
					and (st.conta(k, "bestia") > 0 or st.conta_discordia(k) > 0 or st.conta(k, "dahan") > 0))
				if cand.is_empty():
					continue
				cand.sort_custom(func(a, b): return st.conta_tipi(a, ["villaggio", "citta"]) > st.conta_tipi(b, ["villaggio", "citta"]))
				var k: String = cand[0]
				if l == 3:
					var pz: Array = st.pezzi_in(k, "citta") + st.pezzi_in(k, "villaggio") + st.pezzi_in(k, "esploratore")
					if st.pezzi_in(k, "citta").is_empty() and _corrisponde(p, k, st.slot_costruisci):
						_salta(st, k, "costruisci")
					elif not pz.is_empty():
						m.rimuovi(pz[0]["id"])
				elif st.conta_tipi(k, ["villaggio", "citta"]) > 0:
					var ed: Array = st.pezzi_in(k, "citta") + st.pezzi_in(k, "villaggio")
					m.declassa(ed[0]["id"])
				elif l == 2:
					_salta(st, k, "costruisci")


static func _danno_pezzo(m: Motore, st: Stato, pz: Dictionary, n: int) -> void:
	if not st.pezzi.has(pz["id"]):
		return
	if st.salute_residua(pz) <= n:
		m.distruggi(pz["id"], "paura")
	else:
		m.applica(Evento.new(Evento.Tipo.DANNO, {"terra": pz["terra"], "quantita": n, "bersaglio_id": pz["id"]}))


## Dopo la fase degli Invasori: le Bestie di Pietra Furiosa si svegliano (se la loro terra non ha
## avuto Devastazione né Costruzione) e quelle segnate continuano a muoversi.
static func dopo_invasori(p: Partita) -> void:
	var st := p.s()
	var m := p.m
	if st.bestie_pietra.is_empty():
		return
	var restano: Array = []
	for b in st.bestie_pietra:
		var k: String = b["terra"]
		if int(b["id"]) < 0:
			var attiva := _corrisponde(p, k, st.slot_devasta) and st.ha_invasori(k) and not st.salta_azione(k, "devasta")
			attiva = attiva or (_corrisponde(p, k, st.slot_costruisci) and not st.salta_azione(k, "costruisci"))
			if attiva:
				restano.append(b)
				continue
			m.effetto("terremoto", k, ["terra", "animale"])
			m.aggiungi_paura(3)
			m.danneggia_invasori(k, 12, "potere")
			var id := m.aggiungi("bestia", k, k)
			_muovi_bestia(st, m, id)
			if b.get("marcata", false) and st.pezzi.has(id):
				b["id"] = id
				restano.append(b)
		else:
			if not st.pezzi.has(int(b["id"])):
				continue
			_muovi_bestia(st, m, int(b["id"]))
			restano.append(b)
	st.bestie_pietra = restano


static func _muovi_bestia(st: Stato, m: Motore, id: int) -> void:
	var da: String = st.pezzi[id]["terra"]
	var vie: Array = st.terre[da]["adiacenti"].filter(func(a): return not st.e_oceano(a))
	vie.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
	if not vie.is_empty() and st.invasori_in(vie[0]).size() > st.invasori_in(da).size():
		m.sposta(id, vie[0])
	var qui: String = st.pezzi[id]["terra"] if st.pezzi.has(id) else da
	m.aggiungi_paura(1)
	m.danneggia_invasori(qui, 2, "potere")
