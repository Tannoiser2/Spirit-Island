class_name Aspetti
extends RefCounted
## Aspetti degli Spiriti (Jagged Earth, Nature Incarnate): effetti speciali dei loro Poteri Innati
## e regole che agiscono in momenti precisi del turno. I dati stanno in dati/aspetti.json;
## le modifiche allo Spirito le applica Dati.applica_aspetti a inizio partita.


## Effetti «speciale» degli Innati e delle carte degli Aspetti. Vero se l'id era suo.
static func speciale(ef: Effetti, op: Dictionary) -> bool:
	var s := ef.s
	var m := ef.m
	var id: String = op["id"]
	var bs: String = ef.bersaglio_spirito
	match id:
		"asp_sole_energia":
			if bs != "" and s.spiriti.has(bs):
				m.energia(bs, maxi(0, s.energia_per_turno(ef.spirito) - 1))
		"asp_sole_energia_io":
			m.energia(ef.spirito, maxi(0, s.energia_per_turno(ef.spirito) - 1))
		"asp_sole_flagello":
			var k := _terra_con(s, bs if bs != "" else ef.spirito, "flagello")
			if k != "":
				m.effetto("luce", k, ["sole"])
				m.rimuovi(s.pezzi_in(k, "flagello")[0]["id"])
		"asp_rifugio":
			var e := s.energia_per_turno(ef.spirito)
			match int(op["liv"]):
				1:
					m.difendi(ef.terra, e)
				2:
					var vic: Array = s.terre[ef.terra]["adiacenti"].filter(func(a): return s.presenza_di(ef.spirito, a) > 0 and not s.e_oceano(a))
					vic.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
					if not vic.is_empty():
						m.difendi(vic[0], e)
				3:
					ef.raduna(["dahan"], e, ef.terra, true)
				4:
					var resto := e
					var inv := s.invasori_in(ef.terra)
					inv.sort_custom(func(a, b): return s.salute_residua(a) > s.salute_residua(b))
					for p in inv:
						if s.salute_residua(p) <= resto:
							resto -= s.salute_residua(p)
							m.rimuovi(p["id"])
		"asp_vento":
			var chi: Array = [ef.spirito]
			if bs != "" and bs != ef.spirito:
				chi.append(bs)
			for x in chi:
				var sp: Dictionary = s.spiriti[x]
				match int(op["liv"]):
					1:
						sp["lente_come_veloci"] = int(sp.get("lente_come_veloci", 0)) + 1
					2:
						sp["gittata_extra"] = int(sp.get("gittata_extra", 0)) + 1
					3:
						var k := _terra_con(s, x, "esploratore")
						if k != "":
							var t0 := ef.terra
							ef.terra = k
							ef.spingi(["esploratore"], 2, k, true)
							ef.terra = t0
		"asp_scintilla_danno":
			if bs != "":
				s.spiriti[bs]["scintilla"] = true
		"asp_guadagna":
			if bs != "":
				s.spiriti[bs]["carte_da_guadagnare"].append(op.get("tipo", "minore"))
		"asp_gioca_subito":
			var x2 := bs if bs != "" else ef.spirito
			s.spiriti[x2]["gioca_subito"] = int(s.spiriti[x2].get("gioca_subito", 0)) + 1
		"asp_mentore":
			var mio: Dictionary = s.spiriti[ef.spirito]
			if int(op["liv"]) == 1 and bs != "" and bs != ef.spirito:
				# la carta più utile da passare: quella dei miei scarti (o della mano) col costo più basso
				var pool: Array = mio["scarti"] if not mio["scarti"].is_empty() else mio["mano"]
				if not pool.is_empty():
					var c: String = pool[0]
					for x in pool:
						if s.costo_carta(x) < s.costo_carta(c):
							c = x
					pool.erase(c)
					s.spiriti[bs]["mano"].append(c)
					s.spiriti[ef.spirito]["ultima_passata"] = c
					m.messaggio("carta_guadagnata", {"spirito": bs, "carta": c})
			elif int(op["liv"]) == 4:
				var prep: Dictionary = mio.get("preparati", {})
				var c2: String = String(mio.get("ultima_passata", ""))
				var el1: String = Dati.poteri[c2]["elementi"][0] if c2 != "" and Dati.poteri.has(c2) and not Dati.poteri[c2]["elementi"].is_empty() else s.elemento_da_preparare(ef.spirito)
				prep[el1] = int(prep.get(el1, 0)) + 1
				var el2 := s.elemento_da_preparare(ef.spirito)
				prep[el2] = int(prep.get(el2, 0)) + 1
				mio["preparati"] = prep
		"asp_presagio":
			if int(op["liv"]) == 1:
				s.spiriti[ef.spirito]["terra_senza_gittata"] = ef.terra
			else:
				# Spinte alla fine del Potere: 1 Esploratore/Villaggio ogni 2 Paura generate qui
				ef._flag.append("presagio_spinte")
		"asp_dahan_salute":
			s.salute_extra_dahan[ef.terra] = int(s.salute_extra_dahan.get(ef.terra, 0)) + 2
		"asp_potenza_giocata":
			var sp2: Dictionary = s.spiriti[ef.spirito]
			var pag: Array = sp2["mano"].filter(func(c): return s.costo_carta(c) + 1 <= int(sp2["energia"]))
			if not pag.is_empty():
				m.energia(ef.spirito, -1)
				sp2["gioca_subito"] = int(sp2.get("gioca_subito", 0)) + 1
		"asp_danno_turno":
			s.spiriti[ef.spirito]["danno_extra_turno"] = int(s.spiriti[ef.spirito].get("danno_extra_turno", 0)) + 1
		"asp_abissi_danno":
			var n := s.conta(ef.terra, "abisso")
			if n > 0:
				m.danneggia_invasori(ef.terra, n, "potere", ["villaggio", "citta"])
		"asp_abissi_inghiotti":
			if s.conta(ef.terra, "abisso") >= 3 and s.conta_tipi(ef.terra, ["villaggio", "citta"]) == 0:
				sommergi(m, ef.terra, ef.spirito)
		"asp_abisso_altrove":
			var cand: Array = s.terre_di_gioco().filter(func(k): return s.terre[k]["costiera"] and not s.e_oceano(k) and k != ef.terra and not k in ef._flag)
			cand.sort_custom(func(a, b):
				var va: int = s.conta(a, "abisso") * 3 + s.invasori_in(a).size()
				var vb: int = s.conta(b, "abisso") * 3 + s.invasori_in(b).size()
				return va > vb)
			if not cand.is_empty():
				ef._flag.append(cand[0])
				m.effetto("inondazione", cand[0], ["acqua"])
				m.aggiungi("abisso", cand[0], cand[0])
		"asp_meno_danno":
			s.salta[ef.terra] = s.salta.get(ef.terra, []) + ["meno_danno"]
		"asp_ricrescita_adiacente":
			var vic2: Array = s.terre[ef.terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
			vic2.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not vic2.is_empty():
				m.aggiungi("ricrescita", vic2[0], ef.terra)
		"asp_accerchia":
			match int(op["liv"]):
				1:
					var fonti: Array = s.terre[ef.terra]["adiacenti"].filter(func(a): return s.conta(a, "bestia") > 0 and not s.isolata(a))
					if not fonti.is_empty() and not s.isolata(ef.terra):
						m.sposta(s.pezzi_in(fonti[0], "bestia")[0]["id"], ef.terra)
						m.danneggia_invasori(ef.terra, 1, "potere")
				2:
					var tot := 0
					for k in s.entro([ef.terra], 1):
						tot += s.conta(k, "bestia")
					if tot >= 2:
						m.danneggia_invasori(ef.terra, 1, "potere")
				3:
					var n2: int = s.terre[ef.terra]["adiacenti"].filter(func(a): return s.conta(a, "bestia") > 0).size()
					m.danneggia_invasori(ef.terra, n2, "potere")
		"asp_trasforma":
			var chi2: Array = [ef.spirito]
			if bs != "" and bs != ef.spirito:
				chi2.push_front(bs)
			for x in chi2:
				var sp3: Dictionary = s.spiriti[x]
				match int(op["liv"]):
					1:
						var vecchie: Array = sp3["scarti"].filter(func(c): return Dati.poteri[c].get("tipo", "") == "minore")
						if not vecchie.is_empty():
							sp3["scarti"].erase(vecchie[0])
							sp3["dimenticate"].append(vecchie[0])
							sp3["carte_da_guadagnare"].append("minore")
					2:
						var k2 := _terra_con(s, x, "flagello")
						if k2 != "" and int(sp3["energia"]) >= 1:
							m.energia(x, -1)
							m.rimuovi(s.pezzi_in(k2, "flagello")[0]["id"])
							m.aggiungi("selvaggio", k2, k2)
					3:
						var k3 := _terra_con(s, x, "esploratore")
						if k3 != "":
							m.sostituisci(s.pezzi_in(k3, "esploratore")[0]["id"], "bestia")
		"asp_fulcro":
			var ki := s.incarna_di(ef.spirito)
			if int(op["liv"]) == 1:
				s.spiriti[ef.spirito]["fulcro_ripeti"] = true
			elif ki != "":
				m.aggiungi("vitalita", ki, ki)
		"asp_tana":
			var kt := s.incarna_di(ef.spirito)
			if kt == "":
				return true
			var folla: int = s.conta(kt, "esploratore") + s.conta(kt, "dahan")
			if int(op["liv"]) == 1:
				var usati: Array = []
				for _i in folla / 3:
					var ed: Array = (s.pezzi_in(kt, "citta") + s.pezzi_in(kt, "villaggio")).filter(func(p): return not p["id"] in usati)
					if ed.is_empty():
						break
					usati.append(ed[0]["id"])
					m.declassa(ed[0]["id"])
			else:
				for _i in folla / 6:
					ef.raduna(Stato.INVASORI, 1, kt)
		"asp_raccolti":
			if s.terre[ef.terra]["adiacenti"].any(func(a): return s.conta(a, "selvaggio") > 0):
				m.aggiungi_paura(1)
				m.danneggia_invasori(ef.terra, 1, "potere", ["villaggio", "citta"])
		_:
			return false
	return true


## Una terra dello Spirito con quel pezzo (quella con più Invasori).
static func _terra_con(s: Stato, sid: String, tipo: String) -> String:
	if sid == "" or not s.spiriti.has(sid):
		return ""
	var cand: Array = s.terre_con_presenza(sid).filter(func(k): return s.conta(k, tipo) > 0)
	cand.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
	return cand[0] if not cand.is_empty() else ""


## Abissi: la terra affonda e diventa parte dell'Oceano della sua plancia.
static func sommergi(m: Motore, terra: String, sid: String) -> void:
	var s := m.stato
	m.effetto("sommergi", terra, ["acqua"])
	for p in s.pezzi_in(terra):
		if p["tipo"] in ["esploratore", "dahan"]:
			m.effetto("annega", terra, ["acqua"])
			m.distruggi(p["id"], "annega")
	for p in s.invasori_in(terra) + s.pezzi_in(terra, "dahan"):
		var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
		if not vie.is_empty():
			m.sposta(p["id"], vie[0])
	var ab: Array = s.pezzi_in(terra, "abisso")
	for i in range(2, ab.size()):
		m.rimuovi(ab[i]["id"])
	m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "terra_sommersa", "terra": terra}))


## Applicazione dell'evento «terra_sommersa» sullo stato (chiamata da Motore.applica).
static func applica_sommersa(s: Stato, terra: String) -> void:
	s.terre[terra]["terreno"] = "oceano"
	s.terre[terra]["sommersa"] = true
	for a in s.terre[terra]["adiacenti"]:
		if s.terre.has(a):
			s.terre[a]["costiera"] = true


## Dopo la Crescita di uno Spirito (Viaggio, I Predatori si Destano).
static func dopo_crescita(p, sid: String) -> void:
	var s: Stato = p.s()
	var m: Motore = p.m
	if s._ha_regola(sid, "viaggio_fiume"):
		# fino a 2 Dahan dalle mie terre verso la terra collegata con più Invasori (o dove mancano Dahan)
		var mie := s.terre_con_presenza(sid)
		for _i in 2:
			var meglio := ""
			var da := ""
			for k in mie:
				if s.conta(k, "dahan") == 0 or s.isolata(k):
					continue
				for d in mie:
					if d == k or s.isolata(d):
						continue
					var val: int = s.invasori_in(d).size() * 2 - s.conta(d, "dahan") - (s.invasori_in(k).size() * 2 if s.conta(k, "dahan") <= 1 else 0)
					if val > 0 and (meglio == "" or val > s.invasori_in(meglio).size() * 2 - s.conta(meglio, "dahan")):
						meglio = d
						da = k
			if meglio == "":
				break
			m.effetto("onda", da, ["acqua"])
			m.sposta(s.pezzi_in(da, "dahan")[0]["id"], meglio)
	if s._ha_regola(sid, "predatori_liberi"):
		var sp: Dictionary = s.spiriti[sid]
		var prep: Dictionary = sp.get("preparati", {})
		var mie2 := s.terre_con_presenza(sid)
		mie2.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
		if int(prep.get("animale", 0)) >= 2 and not mie2.is_empty() and s.ha_invasori(mie2[0]):
			for _i in int(prep["animale"]):
				m.aggiungi("bestia", mie2[0], mie2[0])
			prep["animale"] = 0
		else:
			prep["animale"] = int(prep.get("animale", 0)) + 1
		sp["preparati"] = prep


## All'inizio delle fasi dei Poteri (Amorfo, Nebbie alla Deriva, Smarriti nella Nebbia).
static func inizio_fase_poteri(p, velocita: String) -> void:
	var s: Stato = p.s()
	var m: Motore = p.m
	for sid in s.ordine_spiriti:
		# Intensità: un segnalino Aria rende Veloce un Potere Minore Lento
		if velocita == "veloce" and s._ha_regola(sid, "intensifica"):
			var sp_i: Dictionary = s.spiriti[sid]
			var prep_i: Dictionary = sp_i.get("preparati", {})
			if int(prep_i.get("aria", 0)) > 0 and sp_i["giocate"].any(func(c): return Dati.poteri[c].get("tipo", "") == "minore" and Dati.poteri[c].get("velocita", "") == "lenta"):
				prep_i["aria"] = int(prep_i["aria"]) - 1
				sp_i["lente_come_veloci"] = int(sp_i.get("lente_come_veloci", 0)) + 1
		if s._ha_regola(sid, "amorfo"):
			_avvicina_presenza(m, sid, 1, true)
		if s._ha_regola(sid, "nebbie_alla_deriva"):
			_avvicina_presenza(m, sid, 2, false)
			if velocita == "veloce":
				var mie := s.terre_con_presenza(sid).filter(func(k): return s.ha_invasori(k) and not s.isolata(k))
				mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				if not mie.is_empty():
					m.effetto("isola", mie[0], ["aria", "acqua"])
					s.salta[mie[0]] = s.salta.get(mie[0], []) + ["isolata"]


## Sposta fino a `volte` Presenze verso terre con Invasori dove non sono (da terre con 2+ Presenze o senza Invasori).
static func _avvicina_presenza(m: Motore, sid: String, volte: int, dahan_ovunque: bool) -> void:
	var s := m.stato
	for _v in volte:
		var fonti: Array = s.terre_con_presenza(sid).filter(func(k): return s.presenza_di(sid, k) >= 2 or not s.ha_invasori(k))
		var mosso := false
		for f in fonti:
			var dest: Array = s.terre[f]["adiacenti"].filter(func(a): return s.terre.has(a) and not s.e_oceano(a) and s.ha_invasori(a) and s.presenza_di(sid, a) == 0)
			if dahan_ovunque:
				for k in s.terre_di_gioco():
					if s.conta(k, "dahan") > 0 and s.ha_invasori(k) and s.presenza_di(sid, k) == 0 and not k in dest:
						dest.append(k)
			if dest.is_empty():
				continue
			dest.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			for pz in s.pezzi_in(f, "presenza"):
				if pz["spirito"] == sid:
					m.sposta(pz["id"], dest[0])
					mosso = true
					break
			if mosso:
				break
		if not mosso:
			return


## Tempo che Passa: la Ricrescita torna Presenza, si azzerano gli effetti del turno.
static func tempo_passa(m: Motore) -> void:
	var s := m.stato
	for sid in s.ordine_spiriti:
		var sp: Dictionary = s.spiriti[sid]
		for k in ["scintilla", "danno_extra_turno", "portata_usata", "terra_senza_gittata", "fulcro_ripeti", "giocate_violente_usate"]:
			sp.erase(k)
		if s._ha_regola(sid, "ricrescita"):
			for pz in s.pezzi.values().filter(func(x): return x["tipo"] == "ricrescita"):
				if int(sp["presenza_distrutta"]) <= 0:
					break
				var k2: String = pz["terra"]
				m.rimuovi(pz["id"])
				sp["presenza_distrutta"] = int(sp["presenza_distrutta"]) - 1
				m.aggiungi("presenza", k2, "", sid)


## Distruzione trasformata (Trasformare Invece di Consumare): vero se il pezzo è stato salvato.
static func trasforma(m: Motore, id: int) -> bool:
	var s := m.stato
	var p: Dictionary = s.pezzi[id]
	var tipo: String = p["tipo"]
	if not tipo in ["villaggio", "citta"] or m.pagante == "" or not s.spiriti.has(m.pagante) or not s._ha_regola(m.pagante, "trasformare"):
		return false
	var terra: String = p["terra"]
	var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
	m.effetto("trasforma", terra, ["fuoco", "pianta"])
	m.aggiungi_paura(2 if tipo == "citta" else 1)
	var nuovi: Array = ["villaggio", "esploratore"] if tipo == "citta" else ["esploratore", "esploratore"]
	m.rimuovi(id)
	for i in nuovi.size():
		var nid := m.aggiungi(nuovi[i], terra, terra)
		if not vie.is_empty() and s.pezzi.has(nid):
			m.sposta(nid, vie[i % vie.size()])
	return true


## Fuoco Oscuro: la prima Presenza che un'Azione distruggerebbe viene invece Spinta.
static func ombre_sfuggono(m: Motore, id: int) -> bool:
	var s := m.stato
	var p: Dictionary = s.pezzi[id]
	if p["tipo"] != "presenza" or not s._ha_regola(String(p["spirito"]), "fuoco_oscuro") or m._contesto_extra.has("ombre_sfuggono") or s.fase == "preparazione":
		return false
	var da: String = p["terra"]
	var vie: Array = s.terre[da]["adiacenti"].filter(func(a): return not s.e_oceano(a))
	if vie.is_empty():
		return false
	m._contesto_extra["ombre_sfuggono"] = true
	vie.sort_custom(func(a, b): return s.invasori_in(a).size() < s.invasori_in(b).size())
	m.sposta(id, vie[0])
	return s.pezzi.has(id) and s.pezzi[id]["terra"] != da
