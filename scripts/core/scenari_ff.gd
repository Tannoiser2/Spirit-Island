class_name ScenariFF
extends RefCounted
## Scenari di Feather & Flame:
## - «Il Grande Fiume» (fiume): plance una sotto l'altra con l'Oceano a ovest; gli Invasori costruiscono
##   ed esplorano anche su tutte le coste e i Villaggi migrano verso l'interno, fino a fuggire a est.
## - «Furto Spregevole» (furto): Ladri che arrivano con gli Esploratori nelle terre 6+ e scappano per mare.
## - «Invocazione Elementale» (invocazione): segnalini Elemento sugli spigoli delle terre.


# ---------------------------------------------------------------- distanze dall'Oceano

## Distanza (in terre) dall'Oceano per ogni terra; con `stessa_plancia` conta solo l'Oceano della
## plancia della terra e i passi dentro la plancia.
static func distanze_oceano(st: Stato, stessa_plancia := false) -> Dictionary:
	var dist := {}
	var coda: Array = []
	for k in st.terre:
		if st.e_oceano(k):
			dist[k] = 0
			coda.append(k)
	while not coda.is_empty():
		var k: String = coda.pop_front()
		for a in st.terre[k]["adiacenti"]:
			if dist.has(a):
				continue
			if stessa_plancia and st.terre[a]["isola"] != st.terre[k]["isola"]:
				continue
			dist[a] = int(dist[k]) + 1
			coda.append(a)
	return dist


## Accelera il mazzo Invasori: si scarta la prima carta della fase più bassa rimasta.
static func accelera(st: Stato) -> void:
	var minima := 99
	for c in st.mazzo_invasori:
		minima = mini(minima, Partita._fase_carta_statica(c))
	for i in st.mazzo_invasori.size():
		if Partita._fase_carta_statica(st.mazzo_invasori[i]) == minima:
			st.mazzo_invasori.remove_at(i)
			return


# ---------------------------------------------------------------- Il Grande Fiume

static func _senza_edifici(st: Stato, k: String) -> bool:
	return st.conta_tipi(k, ["villaggio", "citta"]) == 0


## Dopo la Costruzione normale: si costruisce in tutte le terre Costiere senza edifici ma con Esploratori.
static func fiume_costruisci(p: Partita) -> void:
	var st := p.s()
	for k in st.terre_di_gioco():
		if st.terre[k]["costiera"] and _senza_edifici(st, k) and st.conta(k, "esploratore") > 0 and not st.salta_azione(k, "costruisci"):
			p.m.costruisci_terra(k)


## Dopo l'Esplorazione normale: si esplora in tutte le terre Costiere senza edifici.
static func fiume_esplora(p: Partita) -> void:
	var st := p.s()
	for k in st.terre_di_gioco():
		if not st.terre[k]["costiera"] or not _senza_edifici(st, k) or st.salta_azione(k, "esplora"):
			continue
		if st.conta(k, "selvaggio") > 0:
			p.m.effetto("selvaggio_ferma", k, ["pianta"])
			p.m.rimuovi(st.pezzi_in(k, "selvaggio")[0]["id"])
			continue
		var mare := "%s0" % st.terre[k]["isola"]
		p.m.aggiungi("esploratore", k, mare if st.terre.has(mare) else "")
		furto_arrivo(p.m, k)


## Fine dei Poteri Lenti: ogni Villaggio si sposta di una terra verso l'interno, partendo dalle terre
## più interne; chi non può andare oltre e sta sul bordo est della sua plancia fugge.
static func fiume_migrazione(p: Partita) -> void:
	var st := p.s()
	var m := p.m
	var dist := distanze_oceano(st)
	var terre: Array = st.terre_di_gioco()
	terre.sort_custom(func(a, b): return int(dist.get(a, 0)) > int(dist.get(b, 0)))
	var mossi := {}
	m.messaggio("migrazione")
	for k in terre:
		var d := int(dist.get(k, 0))
		var villaggi: Array = st.pezzi_in(k, "villaggio").filter(func(x): return not mossi.has(x["id"]))
		if villaggi.is_empty():
			continue
		var vie: Array = st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a))
		var oltre: Array = vie.filter(func(a): return int(dist.get(a, 0)) > d)
		# da nord verso sud
		oltre.sort_custom(func(a, b): return float(st.terre[a].get("pos", [0, 0])[1]) < float(st.terre[b].get("pos", [0, 0])[1]))
		for i in villaggi.size():
			var v: Dictionary = villaggi[i]
			mossi[v["id"]] = true
			var dest := ""
			if not oltre.is_empty():
				dest = oltre[i % oltre.size()]
			elif st.terre[k].get("est", false):
				# fugge dal bordo est sulla scheda dello scenario
				m.effetto("fuga_est", k, ["aria"])
				m.rimuovi(v["id"])
				st.fiume_fuggiti += 1
				continue
			else:
				var pari: Array = vie.filter(func(a): return int(dist.get(a, 0)) == d)
				# verso est, dove la migrazione prosegue
				pari.sort_custom(func(a, b): return float(st.terre[a].get("pos", [0, 0])[0]) > float(st.terre[b].get("pos", [0, 0])[0]))
				if not pari.is_empty():
					dest = pari[0]
			if dest == "":
				continue
			if st.isolata(k) or st.isolata(dest):
				# l'Isolamento ferma la migrazione solo se uno Spirito paga 1 Energia
				var chi := ""
				for sid in st.ordine_spiriti:
					if int(st.spiriti[sid]["energia"]) >= 2 and (chi == "" or int(st.spiriti[sid]["energia"]) > int(st.spiriti[chi]["energia"])):
						chi = sid
				if chi != "":
					m.energia(chi, -1)
					continue
			m.sposta(v["id"], dest)
	if st.fiume_fuggiti > 3 * p.lettere.size():
		st.sconfitta = "fiume"


# ---------------------------------------------------------------- Furto Spregevole

static func prepara_furto(st: Stato) -> void:
	st.ladri_riserva = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 3]
	st.ladri_riserva.shuffle()


## Gli Invasori esplorano con successo una terra numerata 6 o più: arriva un Ladro.
static func furto_arrivo(m: Motore, terra: String) -> void:
	var st := m.stato
	if st.scenario != "furto" or st.fase == "preparazione" or int(st.terre[terra]["n"]) < 6 or st.ladri_riserva.is_empty():
		return
	var v: int = st.ladri_riserva.pop_front()
	var id := m.aggiungi("ladro", terra, "", "", {"valore": v})
	if id < 0:
		st.ladri_riserva.append(v)


## I Ladri si possono catturare solo dove non ci sono Villaggi né Città e ci sono 2 o più Dahan.
static func catturabili(st: Stato, terra: String) -> bool:
	return st.conta_tipi(terra, ["villaggio", "citta"]) == 0 and st.conta(terra, "dahan") >= 2


## Un Ladro catturato: 1 Paura e torna nella riserva a fine turno.
static func cattura(m: Motore, p: Dictionary) -> void:
	m.stato.ladri_usciti.append(int(p.get("valore", 0)))
	m.distruggi(p["id"], "cattura")
	m.aggiungi_paura(1)


## Un Ladro che non si può catturare sfugge: viene Spinto (verso la terra più lontana dall'Oceano).
static func sfugge(m: Motore, p: Dictionary) -> void:
	var st := m.stato
	var dist := distanze_oceano(st, true)
	var vie: Array = st.terre[p["terra"]]["adiacenti"].filter(func(a): return not st.e_oceano(a))
	if vie.is_empty():
		return
	vie.sort_custom(func(a, b): return int(dist.get(a, 0)) > int(dist.get(b, 0)))
	m.sposta(p["id"], vie[0])


## Prima della Devastazione: i Ladri sulle coste scappano per mare, gli altri vanno verso l'Oceano.
static func furto_fuga(p: Partita) -> void:
	var st := p.s()
	var m := p.m
	var dist := distanze_oceano(st, true)
	var ladri: Array = st.pezzi.values().filter(func(x): return x["tipo"] == "ladro")
	for l in ladri:
		var k: String = l["terra"]
		if st.terre[k]["costiera"]:
			var v := int(l.get("valore", 0))
			m.effetto("fuga_ladro", k, ["acqua"])
			m.messaggio("ladro_fugge", {"terra": k, "valore": v})
			m.rimuovi(l["id"])
			st.ladri_usciti.append(v)
			# perdono 4 Paura guadagnata (se possibile)
			var tolta := mini(4, st.paura)
			if tolta > 0:
				m.applica(Evento.new(Evento.Tipo.PAURA, {"quantita": -tolta, "totale": st.paura - tolta}))
			for i in v:
				accelera(st)
		else:
			var vie: Array = st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a) and st.terre[a]["isola"] == st.terre[k]["isola"] and int(dist.get(a, 0)) < int(dist.get(k, 0)))
			if not vie.is_empty():
				vie.sort_custom(func(a, b): return st.conta(a, "dahan") < st.conta(b, "dahan"))
				m.sposta(l["id"], vie[0])


## Fine turno: i Ladri usciti dall'isola tornano mescolati nella riserva.
static func furto_fine_turno(st: Stato) -> void:
	if st.ladri_usciti.is_empty():
		return
	st.ladri_riserva.append_array(st.ladri_usciti)
	st.ladri_usciti.clear()
	st.ladri_riserva.shuffle()


# ---------------------------------------------------------------- Invocazione Elementale

## Spigoli delle terre di tutte le plance (coordinate del tavolo): quelli che coincidono sulle giunture
## si uniscono.
static func calcola_spigoli(st: Stato, lettere: Array) -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/spigoli_base.json"))["spigoli"]
	var xfs := Disposizione.trasformazioni(lettere.size(), lettere)
	var lista: Array = []
	for i in lettere.size():
		var l: String = lettere[i]
		for sp in dati.get(l, []):
			var pos: Vector2 = xfs[i] * Vector2(sp["pos"][0], sp["pos"][1])
			var terre: Array = sp["terre"].map(func(n): return "%s%d" % [l, int(n)])
			var unito := false
			for c in lista:
				if Vector2(c["pos"][0], c["pos"][1]).distance_to(pos) < 0.035 and c["isola"] != l:
					for t in terre:
						if not t in c["terre"]:
							c["terre"].append(t)
					c["oceano"] = c["oceano"] or sp["oceano"]
					c["bordo"] = false
					unito = true
					break
			if not unito:
				lista.append({"pos": [pos.x, pos.y], "terre": terre, "oceano": sp["oceano"], "bordo": sp["bordo"], "isola": l})
	for i in lista.size():
		lista[i]["id"] = str(i)
	# spigoli vicini: lungo lo stesso confine (due terre in comune, o una terra sulla stessa costa)
	for a in lista:
		a["vicini"] = []
		for b in lista:
			if a == b:
				continue
			var comuni := 0
			for t in a["terre"]:
				if t in b["terre"]:
					comuni += 1
			if a["oceano"] and b["oceano"]:
				comuni += 1
			if comuni >= 2:
				a["vicini"].append(b["id"])
	st.spigoli = lista


static func spigoli_di(st: Stato, terra: String) -> Array:
	return st.spigoli.filter(func(c): return terra in c["terre"])


## Elementi dei segnalini sugli spigoli della terra (contano per le soglie dei Poteri che la bersagliano).
static func elementi_terra(st: Stato, terra: String) -> Dictionary:
	var e := {}
	for c in spigoli_di(st, terra):
		var el: String = st.elementi_spigoli.get(c["id"], "")
		if el != "":
			e[el] = int(e.get(el, 0)) + 1
	return e


static func costo_spigolo(st: Stato, c: Dictionary) -> int:
	var n := 1
	for v in c["vicini"]:
		if st.elementi_spigoli.has(v):
			n += 1
	return n


## Elementi che lo Spirito ha sulle sue carte Potere (in mano, giocate e scartate).
static func elementi_disponibili(st: Stato, sid: String) -> Array:
	var sp: Dictionary = st.spiriti[sid]
	var r: Array = []
	for cid in sp["mano"] + sp["giocate"] + sp["scarti"]:
		for el in Dati.poteri[cid]["elementi"]:
			if not el in r:
				r.append(el)
	return r


## Scelte possibili [elemento, id spigolo, costo] ordinate dalla migliore (per la IA e per l'elenco).
static func opzioni_spigoli(st: Stato, sid: String) -> Array:
	var energia := int(st.spiriti[sid]["energia"])
	var mie: Array = st.terre_con_presenza(sid)
	var elem: Array = elementi_disponibili(st, sid)
	if elem.is_empty():
		return []
	# elemento più utile: quello che manca di poco alle soglie degli innati
	var el_ora := st.elementi(sid)
	var peso := {}
	for e in elem:
		peso[e] = 0.1
	for inn in Dati.spiriti[sid]["innati"]:
		for lv in inn["livelli"]:
			for e in lv["el"]:
				if peso.has(e):
					var manca: int = int(lv["el"][e]) - int(el_ora.get(e, 0))
					if manca > 0 and manca <= 2:
						peso[e] += 1.0 / manca
	var r: Array = []
	for c in st.spigoli:
		if st.elementi_spigoli.has(c["id"]):
			continue
		var tocca := 0
		for t in c["terre"]:
			if t in mie:
				tocca += 1
		if tocca == 0:
			continue
		var costo := costo_spigolo(st, c)
		if costo > energia:
			continue
		var inv := 0
		for t in c["terre"]:
			inv += st.invasori_in(t).size()
		for e in elem:
			var gia := 0
			for t in c["terre"]:
				gia += int(elementi_terra(st, t).get(e, 0))
			var v: float = float(peso[e]) * (c["terre"].size() + tocca) + inv * 0.2 - costo * 1.2 - gia * 0.5
			r.append([e, c["id"], costo, v])
	r.sort_custom(func(a, b): return a[3] > b[3])
	return r


static func descrivi_spigolo(st: Stato, c: Dictionary) -> String:
	var nomi: Array = c["terre"].map(func(t): return Descrizioni.nome_terra(st, t))
	if c["oceano"]:
		nomi.append("l'Oceano")
	return ", ".join(nomi)


## Fase degli Spiriti: ogni Spirito può pagare Energia per un segnalino Elemento su uno spigolo di una sua terra.
static func invocazione_spiriti(p: Partita) -> void:
	var st := p.s()
	for sid in st.ordine_spiriti:
		var opz: Array = opzioni_spigoli(st, sid)
		if opz.is_empty():
			continue
		var scelta: Array = []
		var dec = p.decisori.get(sid)
		if dec != null and dec.has_method("scegli_spigolo"):
			var poche: Array = opz.slice(0, 6)
			var i: int = await dec.scegli_spigolo(p, sid, poche)
			if i >= 0 and i < poche.size():
				scelta = poche[i]
		else:
			# IA: solo se conviene e resta Energia per giocare le carte
			var energia := int(st.spiriti[sid]["energia"])
			if float(opz[0][3]) > 1.0 and energia - int(opz[0][2]) >= 2:
				scelta = opz[0]
		if scelta.is_empty():
			continue
		var c: Dictionary = st.spigoli[int(scelta[1])]
		p.m.energia(sid, -int(scelta[2]))
		st.elementi_spigoli[c["id"]] = scelta[0]
		p.m.aggiungi("elemento", c["terre"][0], "", "", {"spigolo": c["id"], "pos": c["pos"], "elemento": scelta[0]})
		p.m.messaggio("elemento_spigolo", {"spirito": sid, "elemento": scelta[0], "terre": descrivi_spigolo(st, c)})
