class_name Ia
extends RefCounted
## IA degli Spiriti. Valuta le mosse simulandole su una copia dello stato.
## forza: 1 = principiante (sceglie spesso a caso), 2 = esperta, 3 = maestra (più simulazioni).

var forza := 2
static var PESO_PRESENZA := 1.0
static var PESO_ENERGIA := 0.8
static var PESO_GIOCATE := 1.2
static var PESO_QUALITA := 0.2
static var PESO_PAURA := 6.0
static var COSTO_GIOCATA := 0.0
static var DEBUG_CRESCITA := false
## Crescita: peso dell'economia futura (Energia e giocate per turno) e costo di Recuperare poche carte.
static var PESO_ECONOMIA := 1.0
static var COSTO_RECUPERO := 0.0
## Turni di apertura in cui la Crescita privilegia le opzioni con più Presenza (0 = spenta).
static var APERTURA := 0


func _init(f: int = 2) -> void:
	_carica_pesi()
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
		v -= salute * W_SALUTE
		# gli edifici crescono e devastano ogni turno: pesano più della loro sola Salute
		v -= st.conta(k, "villaggio") * W_VILLAGGIO + st.conta(k, "citta") * W_CITTA
		if in_dev and danno > 0 and not st.salta_azione(k, "devasta"):
			var minaccia := danno - int(st.difese.get(k, 0))
			if minaccia >= 2:
				v -= 9.0 * PESO_MINACCIA
			v -= maxf(0, minaccia) * 0.8 * PESO_MINACCIA
		if in_cos and danno > 0 and not st.salta_azione(k, "costruisci"):
			v -= 2.5 * PESO_MINACCIA
			# le terre della Costruzione saranno devastate al turno dopo
			if danno + 2 >= 2:
				v -= 2.0 * PESO_MINACCIA
		if not in_dev and not in_cos and danno >= 2:
			v -= 0.8
		v -= st.conta(k, "flagello") * W_FLAGELLO_TERRA
		v += st.conta(k, "dahan") * W_DAHAN
		# segnalini di Branch & Claw: fermano Costruzioni ed Esplorazioni, le Bestie cacciano
		v += st.conta(k, "malattia") * (1.6 if in_cos else 0.8) + st.conta(k, "selvaggio") * 0.9 + st.conta(k, "bestia") * 0.8
		v += st.conta_discordia(k) * (1.5 if in_dev else 0.6)
		for p in st.pezzi_in(k, "presenza"):
			v += W_PRESENZA
		# Poteri Dimenticati: un segnalino ancora nascosto va perquisito dai Dahan prima che dagli Invasori
		if st.reliquie.has(k):
			v += mini(st.conta(k, "dahan"), 2) * 1.2 - st.invasori_in(k).size() * 1.5
	v += (st.paura + (st.paura_risolte + st.paura_da_risolvere.size()) * st.paura_per_carta) * PESO_PAURA
	var fl := st.flagello_totale()
	v += fl * W_FLAGELLO
	# girare la carta Flagello costa (effetti dell'Isola Flagellata)
	if st.isola_flagellata:
		v -= 14.0
	# con poco Flagello rimasto ogni altro Flagello pesa molto di più
	if fl <= 3:
		v -= (4 - fl) * W_POCO_FLAGELLO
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


## Quanto avanti guarda la IA nelle simulazioni:
## -1 = fino agli Invasori di questo turno (scelto: 65 vittorie su 384 partite di prova contro 55);
##  0 = anche la Devastazione del turno dopo; 1/2 = anche la carta Invasore non ancora rivelata.
## Le prove (tools/confronta.py) mostrano che guardare più lontano senza simulare anche le mosse
## future degli Spiriti rende la IA pessimista e la fa perdere più spesso (fino a 8 vittorie su 96).
static var ORIZZONTE := -1
static var PESO_RESPONSABILITA := 8.0


## Guarda avanti oltre le carte rivelate: la Devastazione ancora in coda, poi per la prossima carta
## Invasore (non ancora rivelata) la media fra le carte possibili della sua fase, come se gli Invasori
## esplorassero, costruissero e devastassero lì senza che gli Spiriti intervengano.
## Così una scelta che lascia Esploratori e Villaggi destinati a crescere costa già adesso.
static func valuta_orizzonte(m2: Motore) -> float:
	var st := m2.stato
	if ORIZZONTE <= 0 or st.sconfitta != "" or st.vittoria != "":
		return valuta(st)
	if ORIZZONTE == 2:
		return valuta(st) - minaccia_futura(st)
	var v_ora := valuta(st)
	if st.slot_devasta != "":
		m2.devasta(Partita.terreni_carta(st.slot_devasta))
		st.slot_devasta = ""
		if st.sconfitta != "":
			return valuta(st)
	if st.mazzo_invasori.is_empty():
		return 0.5 * (v_ora + valuta(st))
	var fase_carta := Partita._fase_carta_statica(st.mazzo_invasori[0])
	var cand: Array = []
	for c in st.mazzo_invasori:
		if Partita._fase_carta_statica(c) == fase_carta and not c in cand:
			cand.append(c)
	if cand.size() > 5:
		cand = cand.slice(0, 5)
	var somma := 0.0
	for c in cand:
		var m3 := m2.copia_per_simulazione()
		var t: Array = Partita.terreni_carta(c)
		m3.esplora(t)
		if m3.stato.sconfitta == "":
			m3.costruisci(t)
		if m3.stato.sconfitta == "":
			m3.devasta(t)
		somma += valuta(m3.stato)
	# il futuro lontano pesa meno: gli Spiriti nel frattempo agiranno
	return 0.5 * v_ora + 0.5 * (somma / cand.size())


## Minaccia attesa dalle carte Invasore non ancora rivelate: per ogni terra la probabilità che la
## prossima carta (fra quelle possibili della sua fase) la colpisca, per quanto costerebbe.
## Dopo le simulazioni la Devastazione ancora in coda è nota e conta per intero.
static var PESO_ORIZZONTE := 0.6


static func minaccia_futura(st: Stato) -> float:
	var cand: Array = []
	if not st.mazzo_invasori.is_empty():
		var fase_carta := Partita._fase_carta_statica(st.mazzo_invasori[0])
		for c in st.mazzo_invasori:
			if Partita._fase_carta_statica(c) == fase_carta and not c in cand:
				cand.append(c)
	var in_coda: Array = Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
	var r := 0.0
	for k in st.terre_di_gioco():
		if not st.ha_invasori(k):
			continue
		var t: Dictionary = st.terre[k]
		var danno := 0
		for pz in st.invasori_in(k):
			danno += st.danno_di(pz["tipo"])
		var prob := 0.0
		if not cand.is_empty():
			var colpi := 0
			for c in cand:
				if _corrisponde(t, Partita.terreni_carta(c)):
					colpi += 1
			prob = float(colpi) / cand.size()
		var costo := 0.0
		# Devastazione ancora in coda (certa)
		if _corrisponde(t, in_coda):
			costo += (9.0 if danno >= 2 else 0.0) + danno * 0.8
		# la prossima carta: Costruzione (un edificio in più) e poi Devastazione col nuovo edificio
		costo += prob * (2.5 + (9.0 if danno + 1 >= 2 else 0.0) * 0.5)
		r += costo * PESO_MINACCIA
	return r * PESO_ORIZZONTE


## Guardare avanti senza pessimismo: prima degli Invasori del turno dopo, gli Spiriti avranno un altro
## turno per reagire. Si stima quanto Danno ciascuno potrà fare (cresce con le sue terre) e lo si usa
## sulle terre che stanno per essere devastate, dove serve di più a evitare il Flagello.
## Così il futuro simulato conta solo le minacce che gli Spiriti non riusciranno a fermare.
static var RISPOSTA := 0.0


static func risposta_virtuale(m2: Motore) -> void:
	if RISPOSTA <= 0.0:
		return
	var st := m2.stato
	if st.slot_costruisci == "" and st.slot_devasta == "":
		return
	var prossima: Array = Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
	for sid in st.ordine_spiriti:
		var terre: Array = st.terre_con_presenza(sid)
		var budget := int(round(RISPOSTA * (1.0 + terre.size() / 3.0)))
		var portata := st.entro(terre, 1)
		while budget > 0:
			# la terra in arrivo alla Devastazione dove togliere meno Invasori evita il Flagello
			var scelta := ""
			var sv := 0.0
			for k in portata:
				if st.e_oceano(k) or not st.ha_invasori(k) or not _corrisponde(st.terre[k], prossima):
					continue
				var danno := 0
				for pz in st.invasori_in(k):
					danno += st.danno_di(pz["tipo"])
				var v := float(danno) + (6.0 if danno >= 2 else 0.0)
				if v > sv:
					sv = v
					scelta = k
			if scelta == "":
				break
			# toglie l'Invasore più piccolo che si può permettere
			var tolto := false
			for tipo in ["esploratore", "villaggio", "citta"]:
				var costo: int = {"esploratore": 1, "villaggio": 2, "citta": 3}[tipo]
				var pz: Array = st.pezzi_in(scelta, tipo)
				if not pz.is_empty() and costo <= budget:
					st.pezzi.erase(pz[0]["id"])
					budget -= costo
					tolto = true
					break
			if not tolto:
				break


static func valuta_futuro(m2: Motore) -> float:
	simula_invasori(m2)
	return valuta(m2.stato)


static func _prima_degli_invasori(st: Stato) -> bool:
	return st.fase in ["preparazione", "crescita", "energia", "carte", "veloci"]


## Simula: (Potere) -> Invasori di questo turno -> (Potere lento) -> Invasori del turno dopo.
static func _futuro(m2: Motore, applica: Callable, lento: bool) -> float:
	var st := m2.stato
	if _prima_degli_invasori(st):
		_applica_piani(m2, false)
		if not lento:
			applica.call(m2)
		simula_invasori(m2)
		_applica_piani(m2, true)
		if lento:
			applica.call(m2)
		if ORIZZONTE >= 0:
			risposta_virtuale(m2)
			simula_invasori(m2)
	else:
		_applica_piani(m2, true)
		applica.call(m2)
		risposta_virtuale(m2)
		simula_invasori(m2)
	return valuta_orizzonte(m2)


# ---------------------------------------------------------------- coordinamento fra Spiriti
## Poteri già scelti dagli altri Spiriti in questo turno e non ancora risolti: [sid, voce, bersaglio, potere].
## Chi decide dopo li considera come già giocati, così non si colpisce due volte la stessa minaccia.
static var _piani: Array = []
static var _piani_turno := -1
static var _escluso := ""


static func _applica_piani(m2: Motore, lente: bool) -> void:
	for pi in _piani:
		if pi[0] == _escluso:
			continue
		var voce: Dictionary = pi[1]
		if (voce.get("velocita", "veloce") == "lenta") != lente:
			continue
		var pot: Dictionary = pi[3]
		var ef := Effetti.new(m2, pi[0])
		if pot.get("gittata") == null:
			ef.bersaglio_spirito = pi[2]
		else:
			ef.terra = pi[2]
		if voce["tipo"] == "carta":
			ef.esegui_carta(pot)
		else:
			ef.esegui_innato(pot)


static func _prepara_piani(st: Stato, sid: String) -> void:
	if _piani_turno != st.turno:
		_piani.clear()
		_piani_turno = st.turno
	_escluso = sid


static func _togli_piano(sid: String, id: String) -> void:
	for i in range(_piani.size() - 1, -1, -1):
		if _piani[i][0] == sid and _piani[i][1].get("id", "") == id:
			_piani.remove_at(i)
			return


static var _cache_base := {}


static func base_futura(p: Partita, lento: bool = false) -> float:
	# la chiave deve distinguere anche le copie simulate (che non allungano il registro)
	var en := 0
	for x in p.s().ordine_spiriti:
		en += int(p.s().spiriti[x]["energia"]) * 31 + p.s().terre_con_presenza(x).size()
	# impronta completa dello stato: due stati diversi non devono mai condividere la stessa base
	var st := p.s()
	var chiave := "%d|%s|%s|%s|%s|%s|%s|%d|%d|%s|%s" % [hash(str(st.pezzi)), st.slot_devasta, st.slot_costruisci, st.fase, lento,
		str(st.difese), str(st.salta), st.flagello_carta, st.paura, str(st.salta_prossima), str(_piani.size()) + _escluso]
	if not _cache_base.has(chiave):
		if _cache_base.size() > 8:
			_cache_base.clear()
		_cache_base[chiave] = _futuro(p.m.copia_per_simulazione(), func(_m): pass, lento)
	return _cache_base[chiave]


static func valuta_potere(p: Partita, sid: String, voce: Dictionary, b: String, scelte: Array) -> float:
	var lento: bool = voce.get("velocita", "veloce") == "lenta" and p.s().fase != "veloci"
	var base := base_futura(p, lento)
	var pot := p.dati_potere(sid, voce)
	var morti := [false]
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
		# Cercatore: distruggere costa una Presenza e un'Energia
		if m2.stato.spiriti.has(sid) and m2.stato.spiriti[sid].get("morti_azione", false):
			m2.stato.spiriti[sid]["morti_azione"] = false
			morti[0] = true
	var v := _futuro(p.m.copia_per_simulazione(), applica, lento) - base
	return v - (PESO_RESPONSABILITA if morti[0] else 0.0)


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
	_prepara_piani(p.s(), sid)
	# apertura: nei primi turni si cresce sull'isola (più Presenza = più Energia, giocate e Gittata),
	# a meno che non resti in mano quasi nulla da giocare
	var st0 := p.s()
	if APERTURA > 0 and st0.turno <= APERTURA and st0.spiriti[sid]["mano"].size() >= 2:
		var max_p := 0
		for o in opzioni:
			max_p = maxi(max_p, o.filter(func(a): return a["op"] == "presenza").size())
		if max_p > 0:
			var ammesse: Array = []
			for i in opzioni.size():
				if opzioni[i].filter(func(a): return a["op"] == "presenza").size() == max_p:
					ammesse.append(i)
			if ammesse.size() == 1:
				return ammesse[0]
	if forza >= 2:
		return _crescita_simulata(p, sid, opzioni)
	return _crescita_euristica(p, sid, opzioni)


## Prova ogni opzione di Crescita su una copia: applica Crescita ed Energia, poi stima
## il valore delle carte che potrebbe giocare in questo turno.
func _crescita_simulata(p: Partita, sid: String, opzioni: Array) -> int:
	var migliore := 0
	var best := -INF
	var miglior_piano: Array = []
	var sempre: Array = Dati.spiriti[sid].get("crescita_sempre", [])
	# ogni opzione si prova con ogni scelta di tracciato per le sue Presenze (Energia o carte giocabili)
	var prove: Array = []
	for i in opzioni.size():
		var n_pres := 0
		for a in sempre + opzioni[i]:
			if a["op"] == "presenza":
				n_pres += 1
		var piani: Array = [[]]
		for _k in mini(n_pres, 3):
			var nuovi: Array = []
			for pi in piani:
				nuovi.append(pi + ["energia"])
				nuovi.append(pi + ["giocate"])
			piani = nuovi
		for pi in piani:
			prove.append([i, pi])
	for prova in prove:
		var i: int = prova[0]
		var piano: Array = prova[1].duplicate()
		var piano_usato: Array = []
		var p2 := Partita.new()
		p2.m = p.m.copia_per_simulazione()
		p2.lettere = p.lettere
		var st2 := p2.s()
		var sp2: Dictionary = st2.spiriti[sid]
		var extra := 0.0
		for a in sempre + opzioni[i]:
			match a["op"]:
				"recupera_carte":
					# Recuperare quando negli scarti ci sono poche carte spreca un turno di Crescita
					extra -= COSTO_RECUPERO * maxf(0.0, 4.0 - float(sp2["scarti"].size()))
					sp2["mano"].append_array(sp2["scarti"])
					sp2["scarti"].clear()
				"recupera_una":
					if not sp2["scarti"].is_empty():
						sp2["mano"].append(sp2["scarti"].pop_back())
				"carta_potere":
					# si guarda davvero quale carta arriverebbe (si sceglie fra le prime 4 del mazzo che prenderebbe)
					var pesca: Array = st2.mazzo_maggiori.slice(0, 4) if _vuole_maggiore(st2, sid) else st2.mazzo_minori.slice(0, 4)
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
					var forzata: String = piano.pop_front() if not piano.is_empty() else ""
					if not st2.grafo_di(sid).is_empty() and forzata in ["energia", "giocate"]:
						forzata = Effetti.nodo_verso(st2, sid, forzata)
					var sc := scegli_presenza(p2, sid, origini, terre, forzata if forzata in origini else origini[0])
					piano_usato.append(sc[0])
					Effetti.new(p2.m, sid).aggiungi_presenza_da_traccia(sid, sc[1], sc[0])
					extra += PESO_PRESENZA
		sp2["energia"] = int(sp2["energia"]) + st2.energia_per_turno(sid)
		_in_crescita = true
		var combo := scegli_carte_da_giocare(p2, sid)
		_in_crescita = false
		var v := extra + _ultimo_valore_combo + int(sp2["energia"]) * 0.1
		# a lungo andare contano energia e carte giocabili per turno, ma solo quanto si riesce davvero a spendere
		var resto: float = clampf(9.0 - float(st2.turno), 2.0, 8.0)
		v += economia(st2, sid) * resto * PESO_ECONOMIA
		# poche carte fra mano e scarti: una carta nuova vale di più
		if int(sp2["mano"].size()) + int(sp2["scarti"].size()) < 7:
			v += extra * 0.5
		v += randf() * 0.2
		if DEBUG_CRESCITA:
			print("  crescita ", i, " ", JSON.stringify(opzioni[i].map(func(x): return x["op"])), " v=%.2f extra=%.1f combo=%.2f econ=%.2f E/t=%d G/t=%d" % [v, extra, _ultimo_valore_combo, economia(st2, sid), st2.energia_per_turno(sid), st2.giocate_per_turno(sid)])
		if v > best:
			best = v
			migliore = i
			miglior_piano = piano_usato
	_piano_origini = miglior_piano.duplicate()
	return migliore


## Quanto rende per turno la plancia dello Spirito: Energia che si riesce a spendere nelle carte migliori,
## carte giocabili (se ce ne sono) e qualità delle carte possedute. L'Energia in eccesso non vale nulla.
static func economia(st: Stato, sid: String) -> float:
	var sp: Dictionary = st.spiriti[sid]
	var possedute: Array = sp["mano"] + sp["scarti"] + sp["giocate"]
	possedute.sort_custom(func(a, b): return valore_statico(st, sid, a) > valore_statico(st, sid, b))
	var g := st.giocate_per_turno(sid)
	var e := st.energia_per_turno(sid)
	# carte che si riescono davvero a giocare ogni turno: le migliori, finché bastano giocate ed Energia
	var budget := e + 1
	var n := 0
	var spesa := 0
	var qualita := 0.0
	for c in possedute:
		if n >= g:
			break
		var costo := st.costo_carta(c)
		if costo > budget - spesa:
			continue
		spesa += costo
		n += 1
		qualita += maxf(0.0, valore_statico(st, sid, c))
	var v := mini(e, spesa + 1) * PESO_ENERGIA + n * PESO_GIOCATE + qualita * PESO_QUALITA
	# giocate in più senza Energia per usarle, o Energia senza giocate per spenderla: valgono poco
	v += mini(g - n, 2) * PESO_GIOCATE * 0.25
	var scorta := int(sp["energia"]) + e - spesa
	if scorta > 3:
		v -= (scorta - 3) * 0.15
	# guardare una casella più in là sulle tracce: una casella Elemento non deve fermare la traccia Energia
	if sp.has("rivelate_energia") and sp.has("rivelate_giocate"):
		sp["rivelate_energia"] = int(sp["rivelate_energia"]) + 1
		var e2 := st.energia_per_turno(sid)
		sp["rivelate_energia"] = int(sp["rivelate_energia"]) - 1
		sp["rivelate_giocate"] = int(sp["rivelate_giocate"]) + 1
		var g2 := st.giocate_per_turno(sid)
		sp["rivelate_giocate"] = int(sp["rivelate_giocate"]) - 1
		sp["rivelate_energia"] = int(sp["rivelate_energia"]) + 2
		var e3 := st.energia_per_turno(sid)
		sp["rivelate_energia"] = int(sp["rivelate_energia"]) - 2
		sp["rivelate_giocate"] = int(sp["rivelate_giocate"]) + 2
		var g3 := st.giocate_per_turno(sid)
		sp["rivelate_giocate"] = int(sp["rivelate_giocate"]) - 2
		v += 0.35 * maxi(0, e2 - e) * PESO_ENERGIA + 0.35 * maxi(0, g2 - g) * PESO_GIOCATE
		v += 0.2 * maxi(0, e3 - e2) * PESO_ENERGIA + 0.2 * maxi(0, g3 - g2) * PESO_GIOCATE
		# senza Energia le carte giocabili in più non servono
		if e <= 1 and int(sp["energia"]) <= 1:
			v += 0.3 * maxi(0, e3 - e) * PESO_ENERGIA
	return v


## Prende un Potere Maggiore quando l'Energia avanza e le carte non bastano a spenderla.
static func _vuole_maggiore(st: Stato, sid: String) -> bool:
	var sp: Dictionary = st.spiriti[sid]
	var possedute: Array = sp["mano"] + sp["scarti"] + sp["giocate"]
	if possedute.size() < 5:
		return false
	var costo := 0
	var lista := possedute.duplicate()
	lista.sort_custom(func(a, b): return st.costo_carta(a) > st.costo_carta(b))
	for c in lista.slice(0, st.giocate_per_turno(sid)):
		costo += st.costo_carta(c)
	return st.energia_per_turno(sid) >= 4 or int(sp["energia"]) + st.energia_per_turno(sid) - costo >= 4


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
				"recupera_meta": v += ceili(sp["scarti"].size() / 2.0) * 1.3 - (1.5 if sp["mano"].size() >= 2 else 0.0)
				"danno_crescita": v += 2.0 if st.terre_con_presenza(sid).any(func(k): return st.ha_invasori(k)) else 0.0
				"lente_come_veloci": v += 0.4
				"raduna_presenza_oceani", "spingi_presenza_oceani": v += 0.5
		if forza == 1:
			v += randf() * 3.0
		else:
			v += randf() * 0.3
		if v > best:
			best = v
			migliore = i
	return migliore


## Tracciati da cui prendere la Presenza, decisi dalla simulazione della Crescita.
var _piano_origini: Array = []


func scegli_presenza(p: Partita, sid: String, origini: Array, terre: Array, origine_forzata: String = "") -> Array:
	var st := p.s()
	var origine := origine_forzata
	if origine == "" and not _piano_origini.is_empty():
		origine = _piano_origini.pop_front()
	if origine == "" or not origine in origini:
		origine = Effetti.origine_consigliata(st, sid)
	if origine == "" or not origine in origini:
		origine = origini[0]
	var migliore: String = terre[0]
	var best := -INF
	var minacciate := _terre_minacciate(st)
	var coperte := st.entro(st.terre_con_presenza(sid), 1)
	# terre che nessuno Spirito raggiunge: con più Spiriti, ognuno si allarga dove gli altri non arrivano
	var tutte_presenze: Array = []
	for altro in st.ordine_spiriti:
		tutte_presenze.append_array(st.terre_con_presenza(altro))
	var coperte_da_tutti := st.entro(tutte_presenze, 1)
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
				if not vic in coperte_da_tutti:
					v += PESO_SCOPERTE
			if vic in minacciate:
				v += 1.2 if nuova else 0.4
			elif nuova:
				v += 0.3
		v += st.conta(k, "dahan") * 0.3
		# Custodire le Coste: servono Presenze su ogni costa ancora scoperta
		if st.scenario == "coste" and st.terre[k]["costiera"] and st.conta(k, "protezione") == 0:
			var mie := false
			for altro in st.ordine_spiriti:
				mie = mie or st.presenza_di(altro, k) > 0
			v += 1.0 if mie else 3.0
		v += randf() * (2.0 if forza == 1 else 0.2)
		if v > best:
			best = v
			migliore = k
	return [origine, migliore]


func scegli_tipo_carta(p: Partita, sid: String) -> String:
	var st := p.s()
	if forza >= 2 and _vuole_maggiore(st, sid):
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


func scegli_carta_da_scartare(p: Partita, sid: String) -> String:
	var sp: Dictionary = p.s().spiriti[sid]
	var peggiore: String = sp["mano"][0]
	for c in sp["mano"]:
		if valore_statico(p.s(), sid, c) < valore_statico(p.s(), sid, peggiore):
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


## Primo giro: sceglie le carte solo per far conoscere ai compagni le sue intenzioni.
func pianifica(p: Partita, sid: String) -> void:
	if COORDINA:
		scegli_carte_da_giocare(p, sid)


func scegli_carte_da_giocare(p: Partita, sid: String) -> Array:
	var scelte: Array = _scegli_carte_base(p, sid)
	# Custodire le Coste: tiene libera una giocata per il Disegno di Protezione su una costa scoperta
	var st := p.s()
	if st.scenario == "coste" and not scelte.is_empty() and scelte.size() >= st.giocate_per_turno(sid):
		var costa := _costa_da_proteggere(p, sid, int(st.spiriti[sid]["energia"]))
		if costa != "" and st.spiriti[sid]["mano"].size() > scelte.size():
			var peggiore: String = scelte[0]
			for c in scelte:
				if valore_statico(st, sid, c) < valore_statico(st, sid, peggiore):
					peggiore = c
			scelte.erase(peggiore)
	return scelte


## Terra costiera con la propria Presenza ancora senza Disegno di Protezione, alla portata dell'Energia.
func _costa_da_proteggere(p: Partita, sid: String, energia: int) -> String:
	var st := p.s()
	var best := ""
	for k in st.terre_con_presenza(sid):
		if st.terre[k]["costiera"] and st.conta(k, "protezione") == 0 and p.costo_protezione(k) <= energia:
			if best == "" or p.costo_protezione(k) < p.costo_protezione(best):
				best = k
	return best


func scegli_protezione(p: Partita, sid: String, terre: Array) -> String:
	var st := p.s()
	var best := ""
	var bv := 0.0
	for k in terre:
		var v := 0.0
		if st.terre[k]["costiera"]:
			v += 10.0
		# Difesa 3 dove gli Invasori stanno per devastare
		var devasta: Array = []
		for t in Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []:
			devasta.append_array(st.terre_di_terreno(t))
		if k in devasta:
			v += 2.0 * st.invasori_in(k).size()
		v -= 0.8 * p.costo_protezione(k)
		if v > bv:
			bv = v
			best = k
	return best


## Fiamma Distruttrice: il Rituale vale se apre una zona dove i Poteri funzionano e colpisce subito.
## Lo si prova sulla copia (Flagello, Energia, Paura, Danni dei Dahan) e lo si fa se conviene.
func scegli_fiamma(p: Partita, sid: String, terre: Array) -> String:
	var st := p.s()
	if st.flagello_totale() <= 3:
		return ""
	var fiamme: Array = st.terre_di_gioco().filter(func(k): return st.conta(k, "fiamma") > 0)
	var coperte := st.entro(fiamme, 1)
	var fuoco: Array = p.carte_di_fuoco(sid)
	if fuoco.is_empty():
		return ""
	var carta := scegli_carta_di_fuoco(p, sid, fuoco)
	var base := valuta(st)
	var best := ""
	var bv := 4.0 + valore_statico(st, sid, carta) * 0.5
	for k in terre:
		if st.presenza_di(sid, k) < 2 and st.terre_con_presenza(sid).size() < 2:
			continue
		var nuove := 0
		for a in st.entro([k], 1):
			if not a in coperte and st.ha_invasori(a):
				nuove += st.invasori_in(a).size()
		var m2 := p.m.copia_per_simulazione()
		var p2 := Partita.new()
		p2.m = m2
		p2.celebra_fiamma(sid, k, carta)
		var v := valuta(m2.stato) - base + nuove * 1.5
		if v > bv:
			bv = v
			best = k
	return best


func scegli_carta_di_fuoco(p: Partita, sid: String, carte: Array) -> String:
	var peggiore: String = carte[0]
	for c in carte:
		if valore_statico(p.s(), sid, c) < valore_statico(p.s(), sid, peggiore):
			peggiore = c
	return peggiore


func scegli_carta_coperta(p: Partita, sid: String) -> String:
	var sp: Dictionary = p.s().spiriti[sid]
	var peggiore: String = sp["mano"][0]
	for c in sp["mano"]:
		if valore_statico(p.s(), sid, c) < valore_statico(p.s(), sid, peggiore):
			peggiore = c
	return peggiore


func _scegli_carte_base(p: Partita, sid: String) -> Array:
	var st := p.s()
	var sp: Dictionary = st.spiriti[sid]
	if not _in_crescita:
		_prepara_piani(st, sid)
		for i in range(_piani.size() - 1, -1, -1):
			if _piani[i][0] == sid:
				_piani.remove_at(i)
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
	var classifica: Array = []
	for combo in _combinazioni(guadagno.keys(), max_g):
		var costo := 0
		var tot := 0.0
		for c in combo:
			costo += st.costo_carta(c)
			tot += maxf(-0.5, guadagno[c])
		if costo > energia:
			continue
		tot += _bonus_innati(p, sid, combo, cache_innati)
		# ogni carta giocata finisce negli scarti e dovrà essere recuperata: giocarla ha un costo
		tot -= combo.size() * COSTO_GIOCATA
		tot += mini(energia - costo, 3) * 0.08
		classifica.append([tot, combo])
		if tot > best:
			best = tot
			migliore = combo
	# le combinazioni più promettenti si provano davvero insieme: carta dopo carta, ognuna sul bersaglio migliore
	if forza >= 2 and not _in_crescita and classifica.size() > 1:
		classifica.sort_custom(func(a, b): return a[0] > b[0])
		var best_j := -INF
		var scelte_migliori: Array = []
		var classifica_j: Array = []
		for voce_c in classifica.slice(0, COMBO_CONGIUNTE):
			var combo: Array = voce_c[1]
			var vj := _valuta_congiunta(p, sid, combo) + _bonus_innati(p, sid, combo, cache_innati) - combo.size() * COSTO_GIOCATA
			classifica_j.append([vj, combo, _ultime_scelte])
			if vj > best_j:
				best_j = vj
				migliore = combo
				scelte_migliori = _ultime_scelte
		best = best_j
		# le migliori si mettono alla prova anche sul turno dopo, con gli Spiriti che rispondono davvero
		if ROLLOUT > 1 and classifica_j.size() > 1:
			classifica_j.sort_custom(func(a, b): return a[0] > b[0])
			var best_r := -INF
			for vc in classifica_j.slice(0, ROLLOUT):
				var vr := turno_seguente(p, sid, vc[2])
				if vr > best_r:
					best_r = vr
					migliore = vc[1]
					scelte_migliori = vc[2]
		# i compagni vedono un solo piano per Spirito, quello vero: niente piani ipotetici delle
		# prove di Crescita né doppioni del primo giro (prima si accumulavano e i compagni credevano
		# già risolte minacce che nessuno avrebbe colpito)
		if COORDINA and not _in_crescita:
			_piani = _piani.filter(func(pi): return pi[0] != sid)
			for sc in scelte_migliori:
				_piani.append([sid, sc[0], sc[1], sc[2]])
	_ultimo_valore_combo = maxf(0.0, best)
	return migliore


## Guardare avanti col turno completo: le ROLLOUT combinazioni migliori di questo turno si giocano
## fino alla fine del turno dopo, nel quale ogni Spirito cresce, prende Energia e gioca davvero
## carte e Poteri Innati (scegliendo il bersaglio che rende di più), prima degli Invasori.
## 0 o 1 = spento. Spento perché nelle prove fa perdere di più (192 partite: 24 vittorie con 3,
## 21 con 6, 26 senza gli Invasori del turno dopo, contro 36 senza): il turno simulato gioca peggio
## della IA vera (niente Crescita, carte scelte a valore fisso) e la sua stima la porta fuori strada.
static var ROLLOUT := 0
static var ROLLOUT_INVASORI := true


static func turno_seguente(p: Partita, sid: String, scelte: Array) -> float:
	var m2 := p.m.copia_per_simulazione()
	var st := m2.stato
	var applica := func(lente: bool):
		for sc in scelte:
			var voce: Dictionary = sc[0]
			if (voce["velocita"] == "lenta") != lente:
				continue
			var ef := Effetti.new(m2, sid)
			if sc[2].get("gittata") == null:
				ef.bersaglio_spirito = sc[1]
			else:
				ef.terra = sc[1]
			ef.esegui_carta(sc[2])
	var giocate: Array = scelte.map(func(sc): return sc[0]["id"])
	if _prima_degli_invasori(st):
		_applica_piani(m2, false)
		applica.call(false)
		simula_invasori(m2)
		_applica_piani(m2, true)
		applica.call(true)
	else:
		_applica_piani(m2, true)
		applica.call(false)
		applica.call(true)
	if st.sconfitta != "" or st.vittoria != "":
		return valuta(st)
	# il turno dopo: Energia, poi ogni Spirito gioca le carte rimaste e gli Innati
	var p2 := Partita.new()
	p2.m = m2
	for x in st.ordine_spiriti:
		var spx: Dictionary = st.spiriti[x]
		spx["usati"] = []
		m2.energia(x, st.energia_per_turno(x))
		var mano: Array = spx["mano"].filter(func(c): return not (x == sid and c in giocate))
		mano.sort_custom(func(a, b): return valore_statico(st, x, a) > valore_statico(st, x, b))
		var energia := int(spx["energia"])
		var n := 0
		for c in mano:
			if n >= st.giocate_per_turno(x):
				break
			var costo := st.costo_carta(c)
			if costo > energia:
				continue
			energia -= costo
			m2.energia(x, -costo)
			n += 1
			_gioca_meglio(p2, x, Dati.poteri[c], false)
		var innati: Array = Dati.spiriti[x]["innati"]
		for inn in innati:
			if Effetti.livello_innato(st, x, inn) > 0:
				_gioca_meglio(p2, x, inn, true)
		if st.sconfitta != "" or st.vittoria != "":
			return valuta(st)
	if ROLLOUT_INVASORI:
		simula_invasori(m2)
	return valuta(st)


## Nel turno simulato: usa il Potere sul bersaglio che rende di più subito (al massimo 8 provati).
static func _gioca_meglio(p2: Partita, x: String, pot: Dictionary, innato: bool) -> void:
	var m2 := p2.m
	var bersagli: Array = p2.bersagli_validi(x, pot)
	if bersagli.is_empty():
		return
	var esegui := func(m: Motore, b: String):
		var ef := Effetti.new(m, x)
		ef.mille_morti = false
		if pot.get("gittata") == null:
			ef.bersaglio_spirito = b
		else:
			ef.terra = b
		if innato:
			ef.esegui_innato(pot)
		else:
			ef.esegui_carta(pot)
	var migliore: String = bersagli[0]
	if bersagli.size() > 1:
		var bv := -INF
		for b in bersagli.slice(0, 8):
			var m3 := m2.copia_per_simulazione()
			esegui.call(m3, b)
			var v := valuta(m3.stato)
			if v > bv:
				bv = v
				migliore = b
	esegui.call(m2, migliore)


static var COMBO_CONGIUNTE := 6
static var COORDINA := true
static var PESO_MINACCIA := 1.0
static var PESO_SCOPERTE := 0.0
# pesi della valutazione dello stato (regolati dall'allenatore, tools/allena.py)
static var W_SALUTE := 0.6
static var W_VILLAGGIO := 2.4
static var W_CITTA := 3.8
static var W_FLAGELLO_TERRA := 3.0
static var W_DAHAN := 1.6
static var W_PRESENZA := 2.5
static var W_FLAGELLO := 8.0
static var W_POCO_FLAGELLO := 12.0


static var _pesi_caricati := false


## Pesi trovati dall'allenatore (dati/ia_pesi.json), se ci sono.
static func _carica_pesi() -> void:
	if _pesi_caricati:
		return
	_pesi_caricati = true
	if FileAccess.file_exists("res://dati/ia_pesi.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://dati/ia_pesi.json"))
		if d is Dictionary:
			imposta_pesi(d)


## Imposta i pesi da un dizionario {nome: valore} (per l'allenatore).
static func imposta_pesi(d: Dictionary) -> void:
	for k in d:
		match k:
			"PESO_PRESENZA": PESO_PRESENZA = float(d[k])
			"PESO_ENERGIA": PESO_ENERGIA = float(d[k])
			"PESO_GIOCATE": PESO_GIOCATE = float(d[k])
			"PESO_QUALITA": PESO_QUALITA = float(d[k])
			"PESO_PAURA": PESO_PAURA = float(d[k])
			"PESO_MINACCIA": PESO_MINACCIA = float(d[k])
			"W_SALUTE": W_SALUTE = float(d[k])
			"W_VILLAGGIO": W_VILLAGGIO = float(d[k])
			"W_CITTA": W_CITTA = float(d[k])
			"W_FLAGELLO_TERRA": W_FLAGELLO_TERRA = float(d[k])
			"W_DAHAN": W_DAHAN = float(d[k])
			"W_PRESENZA": W_PRESENZA = float(d[k])
			"W_FLAGELLO": W_FLAGELLO = float(d[k])
			"W_POCO_FLAGELLO": W_POCO_FLAGELLO = float(d[k])
			"ORIZZONTE": ORIZZONTE = int(d[k])
			"PESO_ECONOMIA": PESO_ECONOMIA = float(d[k])
			"COSTO_RECUPERO": COSTO_RECUPERO = float(d[k])
			"APERTURA": APERTURA = int(d[k])
			"PESO_ORIZZONTE": PESO_ORIZZONTE = float(d[k])
			"RISPOSTA": RISPOSTA = float(d[k])
			"ROLLOUT": ROLLOUT = int(d[k])
			"ROLLOUT_INVASORI": ROLLOUT_INVASORI = bool(d[k])
var _in_crescita := false


## Valore di una combinazione di carte provata insieme: ogni carta (prima le veloci) sul bersaglio
## che rende di più dopo quelle già scelte, poi Invasori di questo turno e del successivo.
func _valuta_congiunta(p: Partita, sid: String, combo: Array) -> float:
	if combo.is_empty():
		return 0.0
	var lista := combo.duplicate()
	lista.sort_custom(func(a, b): return int(Dati.poteri[a]["velocita"] == "veloce") > int(Dati.poteri[b]["velocita"] == "veloce"))
	var scelte: Array = []
	var valore := 0.0
	var base := base_futura(p, false)
	for c in lista:
		var voce := {"tipo": "carta", "id": c, "velocita": Dati.poteri[c]["velocita"]}
		var pot := p.dati_potere(sid, voce)
		var bersagli: Array = p.bersagli_validi(sid, pot)
		if bersagli.is_empty():
			continue
		var miglior_b: String = bersagli[0]
		var mv := -INF
		for b in bersagli.slice(0, 14):
			var v := _futuro_combo(p, sid, scelte + [[voce, b, pot]])
			if v > mv:
				mv = v
				miglior_b = b
		scelte.append([voce, miglior_b, pot])
		valore = mv
	_ultime_scelte = scelte
	return valore - base


var _ultime_scelte: Array = []


static func _futuro_combo(p: Partita, sid: String, scelte: Array) -> float:
	var m2 := p.m.copia_per_simulazione()
	var applica_tutte := func(m: Motore, lente: bool):
		for sc in scelte:
			var voce: Dictionary = sc[0]
			if (voce["velocita"] == "lenta") != lente:
				continue
			var pot: Dictionary = sc[2]
			var ef := Effetti.new(m, sid)
			if pot.get("gittata") == null:
				ef.bersaglio_spirito = sc[1]
			else:
				ef.terra = sc[1]
			ef.esegui_carta(pot)
	if _prima_degli_invasori(m2.stato):
		_applica_piani(m2, false)
		applica_tutte.call(m2, false)
		simula_invasori(m2)
		_applica_piani(m2, true)
		applica_tutte.call(m2, true)
		if ORIZZONTE >= 0:
			risposta_virtuale(m2)
			simula_invasori(m2)
	else:
		_applica_piani(m2, true)
		applica_tutte.call(m2, false)
		applica_tutte.call(m2, true)
		risposta_virtuale(m2)
		simula_invasori(m2)
	return valuta_orizzonte(m2)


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
	_prepara_piani(p.s(), sid)
	var migliore = disp[0]
	var best := -INF
	for voce in disp:
		var g: float = _miglior_uso(p, sid, voce)[1]
		if g > best:
			best = g
			migliore = voce
	return migliore


func scegli_bersaglio(p: Partita, sid: String, voce: Dictionary, bersagli: Array) -> String:
	_prepara_piani(p.s(), sid)
	_togli_piano(sid, voce.get("id", ""))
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
