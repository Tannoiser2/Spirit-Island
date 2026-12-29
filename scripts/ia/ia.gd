class_name Ia
extends RefCounted
## IA degli Spiriti. Valuta le mosse simulandole su una copia dello stato.
## forza: 1 = principiante (sceglie spesso a caso), 2 = esperta, 3 = maestra (più simulazioni).

var forza := 2
static var PESO_PRESENZA := 1.0
static var PESO_ENERGIA := 0.45
static var PESO_GIOCATE := 0.6
static var DEBUG_CRESCITA := false


func _init(f: int = 2) -> void:
	forza = f


# ---------------------------------------------------------------- valutazione

static func valuta(st: Stato) -> float:
	var devasta: Array = Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
	var costruisci: Array = Partita.terreni_carta(st.slot_costruisci) if st.slot_costruisci != "" else []
	var v := 0.0
	for k in st.terre_di_gioco():
		var t: Dictionary = st.terre[k]
		var in_dev := _corrisponde(t, devasta)
		var in_cos := _corrisponde(t, costruisci)
		var danno := 0
		var salute := 0
		for p in st.invasori_in(k):
			danno += st.danno_di(p["tipo"])
			salute += st.salute_residua(p)
		v -= salute * 0.6
		# gli edifici crescono e devastano ogni turno: pesano più della loro sola Salute
		v -= st.conta(k, "villaggio") * 2.4 + st.conta(k, "citta") * 3.8
		if in_dev and danno > 0 and not st.salta_azione(k, "devasta"):
			var minaccia := danno - int(st.difese.get(k, 0))
			if minaccia >= 2:
				v -= 9.0
			v -= maxf(0, minaccia) * 0.8
		if in_cos and danno > 0 and not st.salta_azione(k, "costruisci"):
			v -= 2.5
			# le terre della Costruzione saranno devastate al turno dopo
			if danno + 2 >= 2:
				v -= 2.0
		if not in_dev and not in_cos and danno >= 2:
			v -= 0.8
		v -= st.conta(k, "flagello") * 3.0
		v += st.conta(k, "dahan") * 1.6
		# segnalini di Branch & Claw: fermano Costruzioni ed Esplorazioni, le Bestie cacciano
		v += st.conta(k, "malattia") * (1.6 if in_cos else 0.8) + st.conta(k, "selvaggio") * 0.9 + st.conta(k, "bestia") * 0.8
		v += st.conta_discordia(k) * (1.5 if in_dev else 0.6)
		for p in st.pezzi_in(k, "presenza"):
			v += 2.5
	v += (st.paura + (st.paura_risolte + st.paura_da_risolvere.size()) * st.paura_per_carta) * 1.4
	var fl := st.flagello_totale()
	v += fl * 8.0
	# girare la carta Flagello costa (effetti dell'Isola Flagellata)
	if st.isola_flagellata:
		v -= 14.0
	# con poco Flagello rimasto ogni altro Flagello pesa molto di più
	if fl <= 3:
		v -= (4 - fl) * 12.0
	for sid in st.ordine_spiriti:
		# l'Energia serve finché si spende: oltre 5 vale poco (niente accumulo inutile)
		var e := int(st.spiriti[sid]["energia"])
		v += mini(e, 5) * 0.35 + maxi(0, e - 5) * 0.05
	if st.vittoria != "":
		v += 1000.0
	if st.sconfitta != "":
		v -= 1000.0
	return v


static func _terre_minacciate(st: Stato) -> Array:
	var r: Array = []
	for slot in [st.slot_devasta, st.slot_costruisci]:
		if slot == "":
			continue
		for terreno in Partita.terreni_carta(slot):
			for k in st.terre_di_terreno(terreno):
				if st.ha_invasori(k):
					r.append(k)
	return r


static func _corrisponde(t: Dictionary, terreni: Array) -> bool:
	for x in terreni:
		if x == t["terreno"] or (x == "costiera" and t["costiera"]):
			return true
	return false


## Simula sulla copia le azioni degli Invasori che verranno: se siamo prima della fase
## Invasori la Devastazione e la Costruzione di questo turno, dopo quelle del turno seguente.
static func simula_invasori(m2: Motore) -> void:
	var st := m2.stato
	if st.slot_devasta != "":
		m2.devasta(Partita.terreni_carta(st.slot_devasta))
	if st.slot_costruisci != "" and st.sconfitta == "":
		m2.costruisci(Partita.terreni_carta(st.slot_costruisci))
	# dopo questa fase la Costruzione diventa la prossima Devastazione (l'Esplorazione è coperta)
	st.slot_devasta = st.slot_costruisci
	st.slot_costruisci = ""


static func valuta_futuro(m2: Motore) -> float:
	simula_invasori(m2)
	return valuta(m2.stato)


static func _prima_degli_invasori(st: Stato) -> bool:
	return st.fase in ["preparazione", "crescita", "energia", "carte", "veloci"]


## Simula: (Potere) -> Invasori di questo turno -> (Potere lento) -> Invasori del turno dopo.
static func _futuro(m2: Motore, applica: Callable, lento: bool) -> float:
	var st := m2.stato
	if _prima_degli_invasori(st):
		if not lento:
			applica.call(m2)
		simula_invasori(m2)
		if lento:
			applica.call(m2)
	else:
		applica.call(m2)
	simula_invasori(m2)
	return valuta(m2.stato)


static var _cache_base := {}


static func base_futura(p: Partita, lento: bool = false) -> float:
	# la chiave deve distinguere anche le copie simulate (che non allungano il registro)
	var en := 0
	for x in p.s().ordine_spiriti:
		en += int(p.s().spiriti[x]["energia"]) * 31 + p.s().terre_con_presenza(x).size()
	var chiave := "%d_%d_%d_%d_%s_%s_%d" % [p.m.get_instance_id(), p.m.registro.size(), p.s().prossimo_id, p.s().turno, p.s().fase, lento, en]
	if not _cache_base.has(chiave):
		if _cache_base.size() > 8:
			_cache_base.clear()
		_cache_base[chiave] = _futuro(p.m.copia_per_simulazione(), func(_m): pass, lento)
	return _cache_base[chiave]


static func valuta_potere(p: Partita, sid: String, voce: Dictionary, b: String, scelte: Array) -> float:
	var lento: bool = voce.get("velocita", "veloce") == "lenta" and p.s().fase != "veloci"
	var base := base_futura(p, lento)
	var pot := p.dati_potere(sid, voce)
	var applica := func(m2: Motore):
		var ef := Effetti.new(m2, sid)
		if pot.get("gittata") == null:
			ef.bersaglio_spirito = b
		else:
			ef.terra = b
		ef.scelte = scelte.duplicate()
		if voce["tipo"] == "carta":
			ef.esegui_carta(pot)
		else:
			ef.esegui_innato(pot)
	return _futuro(p.m.copia_per_simulazione(), applica, lento) - base


static func migliore_terra_per(p: Partita, sid: String, cand: Array, eff: Array) -> String:
	var migliore := ""
	var best := -INF
	var base := valuta(p.s())
	for k in cand:
		var m2 := p.m.copia_per_simulazione()
		var ef := Effetti.new(m2, sid)
		ef.mille_morti = false
		ef.terra = k
		ef.esegui(eff)
		var v := valuta(m2.stato) - base + randf() * 0.01
		if v > best:
			best = v
			migliore = k
	return migliore


# ---------------------------------------------------------------- decisioni

func scegli_crescita(p: Partita, sid: String, opzioni: Array) -> int:
	if forza >= 2:
		return _crescita_simulata(p, sid, opzioni)
	return _crescita_euristica(p, sid, opzioni)


## Prova ogni opzione di Crescita su una copia: applica Crescita ed Energia, poi stima
## il valore delle carte che potrebbe giocare in questo turno.
func _crescita_simulata(p: Partita, sid: String, opzioni: Array) -> int:
	var migliore := 0
	var best := -INF
	var sempre: Array = Dati.spiriti[sid].get("crescita_sempre", [])
	for i in opzioni.size():
		var p2 := Partita.new()
		p2.m = p.m.copia_per_simulazione()
		p2.lettere = p.lettere
		var st2 := p2.s()
		var sp2: Dictionary = st2.spiriti[sid]
		var extra := 0.0
		for a in sempre + opzioni[i]:
			match a["op"]:
				"recupera_carte":
					sp2["mano"].append_array(sp2["scarti"])
					sp2["scarti"].clear()
				"recupera_una":
					if not sp2["scarti"].is_empty():
						sp2["mano"].append(sp2["scarti"].pop_back())
				"carta_potere":
					# si guarda davvero quale carta arriverebbe (si sceglie fra le prime 4 dei Minori)
					var pesca: Array = st2.mazzo_minori.slice(0, 4)
					if not pesca.is_empty():
						var cm: String = pesca[0]
						for c in pesca:
							if valore_statico(st2, sid, c) > valore_statico(st2, sid, cm):
								cm = c
						sp2["mano"].append(cm)
					extra += 1.5
				"energia":
					sp2["energia"] = int(sp2["energia"]) + int(a["n"])
				"giocata_extra":
					sp2["giocate_extra"] = int(sp2["giocate_extra"]) + 1
				"costo":
					sp2["energia"] = int(sp2["energia"]) - int(a["n"])
				"presenza":
					var terre := p2.terre_per_presenza(sid, a)
					var origini := Effetti.origini_presenza(st2, sid)
					if terre.is_empty() or origini.is_empty():
						continue
					var sc := scegli_presenza(p2, sid, origini, terre)
					Effetti.new(p2.m, sid).aggiungi_presenza_da_traccia(sid, sc[1], sc[0])
					extra += PESO_PRESENZA
		sp2["energia"] = int(sp2["energia"]) + st2.energia_per_turno(sid)
		var combo := scegli_carte_da_giocare(p2, sid)
		var v := extra + _ultimo_valore_combo + int(sp2["energia"]) * 0.1
		# a lungo andare contano energia e carte giocabili per turno
		# ogni casella scoperta sulla plancia vale per tutto il resto della partita: nei primi turni pesa molto
		var resto: float = clampf(9.0 - float(st2.turno), 2.0, 8.0)
		v += st2.energia_per_turno(sid) * PESO_ENERGIA * resto + st2.giocate_per_turno(sid) * PESO_GIOCATE * resto
		# poche carte fra mano e scarti: una carta nuova vale di più
		if int(sp2["mano"].size()) + int(sp2["scarti"].size()) < 7:
			v += extra * 0.5
		v += randf() * 0.2
		if DEBUG_CRESCITA:
			print("  crescita ", i, " v=%.2f extra=%.1f combo=%.2f E/t=%d G/t=%d" % [v, extra, _ultimo_valore_combo, st2.energia_per_turno(sid), st2.giocate_per_turno(sid)])
		if v > best:
			best = v
			migliore = i
	return migliore


func _crescita_euristica(p: Partita, sid: String, opzioni: Array) -> int:
	var st := p.s()
	var sp: Dictionary = st.spiriti[sid]
	var migliore := 0
	var best := -INF
	for i in opzioni.size():
		var v := 0.0
		for a in opzioni[i]:
			match a["op"]:
				"presenza": v += 3.2 if not Effetti.origini_presenza(st, sid).is_empty() else 0.0
				"carta_potere": v += 3.4 if sp["mano"].size() <= 3 else 2.4
				"recupera_carte": v += sp["scarti"].size() * 1.4 - (2.5 if sp["mano"].size() >= 2 else 0.0)
				"recupera_una": v += 1.0 if not sp["scarti"].is_empty() else 0.0
				"energia": v += int(a["n"]) * (1.1 if int(sp["energia"]) < 3 else 0.6)
				"giocata_extra": v += 1.2 if sp["mano"].size() > st.giocate_per_turno(sid) else 0.2
				"raduna_presenza_oceani", "spingi_presenza_oceani": v += 0.5
		if forza == 1:
			v += randf() * 3.0
		else:
			v += randf() * 0.3
		if v > best:
			best = v
			migliore = i
	return migliore


func scegli_presenza(p: Partita, sid: String, origini: Array, terre: Array) -> Array:
	var st := p.s()
	var origine := Effetti.origine_consigliata(st, sid)
	if origine == "" or not origine in origini:
		origine = origini[0]
	var migliore: String = terre[0]
	var best := -INF
	var minacciate := _terre_minacciate(st)
	var coperte := st.entro(st.terre_con_presenza(sid), 1)
	for k in terre:
		var v := 0.0
		var n := st.presenza_di(sid, k)
		if n == 1:
			v += 1.5
		v -= maxf(0, n - 1) * 3.0
		v -= st.conta(k, "flagello") * 3.0
		for vic in st.entro([k], 1):
			if st.e_oceano(vic):
				continue
			var nuova: bool = not vic in coperte
			if st.ha_invasori(vic):
				v += 1.5 if nuova else 0.3
			if vic in minacciate:
				v += 1.2 if nuova else 0.4
			elif nuova:
				v += 0.3
		v += st.conta(k, "dahan") * 0.3
		v += randf() * (2.0 if forza == 1 else 0.2)
		if v > best:
			best = v
			migliore = k
	return [origine, migliore]


func scegli_tipo_carta(p: Partita, sid: String) -> String:
	var st := p.s()
	if forza >= 2 and st.energia_per_turno(sid) >= 3 and st.spiriti[sid]["mano"].size() + st.spiriti[sid]["scarti"].size() >= 5 and randf() < 0.35:
		return "maggiore"
	return "minore"


func scegli_tra_carte(p: Partita, sid: String, carte: Array) -> String:
	var migliore: String = carte[0]
	var best := -INF
	for c in carte:
		var v := valore_statico(p.s(), sid, c) + randf() * (2.0 if forza == 1 else 0.1)
		if v > best:
			best = v
			migliore = c
	return migliore


func scegli_carta_da_dimenticare(p: Partita, sid: String) -> String:
	var sp: Dictionary = p.s().spiriti[sid]
	var tutte: Array = sp["mano"] + sp["scarti"]
	var peggiore: String = tutte[0]
	var w := INF
	for c in tutte:
		var v := valore_statico(p.s(), sid, c)
		if v < w:
			w = v
			peggiore = c
	return peggiore


func scegli_carta_da_recuperare(p: Partita, sid: String) -> String:
	var sp: Dictionary = p.s().spiriti[sid]
	var migliore: String = sp["scarti"][0]
	var best := -INF
	for c in sp["scarti"]:
		var v := valore_statico(p.s(), sid, c)
		if v > best:
			best = v
			migliore = c
	return migliore


## Valore indicativo di una carta senza simularla (per pescare e dimenticare).
static func valore_statico(st: Stato, sid: String, c: String) -> float:
	var carta: Dictionary = Dati.poteri[c]
	var testo := JSON.stringify(carta.get("effetti", []))
	var v := 0.0
	v += testo.count("\"danno") * 1.4 + testo.count("\"paura\"") * 1.2 + testo.count("\"distruggi\"") * 1.5
	v += testo.count("\"difesa\"") * 0.6 + testo.count("\"spingi\"") * 0.7 + testo.count("flagello") * 0.8
	v -= int(carta["costo"]) * 0.35
	# elementi che servono agli innati
	for inn in Dati.spiriti[sid]["innati"]:
		for lv in inn["livelli"]:
			for el in carta["elementi"]:
				if lv["el"].has(el):
					v += 0.3
	return v


func scegli_carte_da_giocare(p: Partita, sid: String) -> Array:
	var st := p.s()
	var sp: Dictionary = st.spiriti[sid]
	var guadagno := {}
	for c in sp["mano"]:
		var voce := {"tipo": "carta", "id": c, "velocita": Dati.poteri[c]["velocita"]}
		var uso: Array = _miglior_uso(p, sid, voce)
		if uso[0] == "" and Dati.poteri[c]["velocita"] == "veloce":
			continue      # Potere veloce senza bersagli: inutile giocarlo ora
		var g: float = uso[1]
		if forza == 1:
			g += randf() * 4.0
		guadagno[c] = g
	var max_g := st.giocate_per_turno(sid)
	var energia := int(sp["energia"])
	var migliore: Array = []
	var best := -INF
	var cache_innati := {}
	for combo in _combinazioni(guadagno.keys(), max_g):
		var costo := 0
		var tot := 0.0
		for c in combo:
			costo += st.costo_carta(c)
			tot += maxf(-0.5, guadagno[c])
		if costo > energia:
			continue
		tot += _bonus_innati(p, sid, combo, cache_innati)
		tot += mini(energia - costo, 3) * 0.08
		if tot > best:
			best = tot
			migliore = combo
	_ultimo_valore_combo = maxf(0.0, best)
	return migliore


var _ultimo_valore_combo := 0.0


static func _combinazioni(lista: Array, k: int) -> Array:
	var r: Array = [[]]
	for x in lista:
		var nuove: Array = []
		for c in r:
			if c.size() < k:
				nuove.append(c + [x])
		r.append_array(nuove)
	return r


## Valore aggiunto dagli Innati grazie agli elementi delle carte scelte.
func _bonus_innati(p: Partita, sid: String, combo: Array, cache: Dictionary) -> float:
	var st := p.s()
	var sp: Dictionary = st.spiriti[sid]
	var salvate: Array = sp["giocate"]
	sp["giocate"] = salvate + combo
	var livelli: Array = []
	var innati: Array = Dati.spiriti[sid]["innati"]
	for inn in innati:
		livelli.append(Effetti.livello_innato(st, sid, inn))
	var chiave := str(livelli)
	if not cache.has(chiave):
		var v := 0.0
		for i in innati.size():
			if livelli[i] > 0:
				var voce := {"tipo": "innato", "id": "innato_%d" % i, "indice": i, "velocita": innati[i]["velocita"]}
				v += maxf(0.0, _miglior_uso(p, sid, voce)[1])
		cache[chiave] = v
	sp["giocate"] = salvate
	return cache[chiave]


func scegli_potere(p: Partita, sid: String, disp: Array):
	var migliore = disp[0]
	var best := -INF
	for voce in disp:
		var g: float = _miglior_uso(p, sid, voce)[1]
		if g > best:
			best = g
			migliore = voce
	return migliore


func scegli_bersaglio(p: Partita, sid: String, voce: Dictionary, bersagli: Array) -> String:
	return _miglior_uso(p, sid, voce, bersagli)[0]


func scegli_opzione(p: Partita, sid: String, voce: Dictionary, b: String, n: int) -> int:
	var best := -INF
	var migliore := 0
	for i in n:
		var v := valuta_potere(p, sid, voce, b, [i])
		if v > best:
			best = v
			migliore = i
	return migliore


## [miglior bersaglio, guadagno stimato] per un Potere.
func _miglior_uso(p: Partita, sid: String, voce: Dictionary, bersagli: Array = []) -> Array:
	var pot := p.dati_potere(sid, voce)
	if bersagli.is_empty():
		bersagli = p.bersagli_validi(sid, pot)
	if bersagli.is_empty():
		return ["", -1.0]
	var n_scelte := Partita._conta_scelte(pot)
	var migliore: String = bersagli[0]
	var best := -INF
	var limite := 6 if forza == 1 else (14 if forza == 2 else 40)
	var lista := bersagli.duplicate()
	lista.shuffle()
	for b in lista.slice(0, limite):
		var opzioni: Array = [[]]
		if not n_scelte.is_empty():
			opzioni = []
			for i in int(n_scelte[0]):
				opzioni.append([i])
		for sc in opzioni:
			var v := valuta_potere(p, sid, voce, b, sc)
			if v > best:
				best = v
				migliore = b
	return [migliore, best]
