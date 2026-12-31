class_name Effetti
extends RefCounted
## Interprete degli effetti delle carte (DSL in dati/poteri_base.json e spiriti_base.json).
## È sincrono: le scelte "o/oppure" vengono decise prima (ctx.scelte) da giocatore o IA.

var m: Motore
var s: Stato
var spirito: String          # chi usa il Potere
var bersaglio_spirito: String = ""
var terra: String = ""
var elementi_carta: Array = []
var scelte: Array = []       # indici delle opzioni già decise, consumati in ordine
var distrutti: Dictionary = {}   # tipo -> numero distrutti da questo Potere
var spinti_dahan: Array = []
var spinti_invasori: Array = []
var gittata_extra := 0
var soglie_libere := false      # Seconda Ondata: le carte degli Spiriti di prima hanno le soglie fino a 10 elementi
var mille_morti := false
var non_automatizzati: Array = []


func _init(motore: Motore, chi: String) -> void:
	m = motore
	s = motore.stato
	spirito = chi
	mille_morti = s._ha_regola(chi, "mille_morti")


## Esegue un Potere (carta o innato). `livelli` per gli innati, `soglie` per le carte.
func esegui_carta(carta: Dictionary) -> void:
	m.nuovo_contesto(spirito, carta.get("elementi", []))
	# Invocazione Elementale: gli Elementi sugli spigoli della terra bersaglio aiutano le soglie
	s.terra_elementi = terra
	_usa_preparati(carta.get("soglie", []).map(func(x): return x["el"]))
	_esegui_carta(carta)
	_fine_preparati()
	s.terra_elementi = ""


## Memoria Mutevole: spende i segnalini Elemento preparati che servono a raggiungere le soglie di questa azione.
func _usa_preparati(soglie: Array) -> void:
	if not s.spiriti.has(spirito) or not s._ha_regola(spirito, "intuizioni_del_mondo"):
		return
	var sp: Dictionary = s.spiriti[spirito]
	var prep: Dictionary = sp.get("preparati", {})
	sp["elementi_temp"] = {}
	for so in soglie:
		if s.soddisfa(spirito, so):
			continue
		var el := s.elementi(spirito)
		var serve := {}
		var ok := true
		for e in so:
			var manca: int = int(so[e]) - int(el.get(e, 0))
			if manca > 0:
				if int(prep.get(e, 0)) >= manca:
					serve[e] = manca
				else:
					ok = false
		if not ok:
			break
		for e in serve:
			prep[e] = int(prep[e]) - int(serve[e])
			sp["elementi_temp"][e] = int(sp["elementi_temp"].get(e, 0)) + int(serve[e])


func _fine_preparati() -> void:
	if s.spiriti.has(spirito):
		s.spiriti[spirito].erase("elementi_temp")


func _esegui_carta(carta: Dictionary) -> void:
	var soglie: Array = carta.get("soglie", [])
	var prima: Array = []
	var invece: Dictionary = {}
	var dopo: Array = []
	for so in soglie:
		var tot := 0
		for e in so["el"]:
			tot += int(so["el"][e])
		if not (soglie_libere and tot <= 10) and not s.soddisfa(spirito, so["el"]):
			continue
		if so.get("prima", false):
			prima.append(so)
		elif so.get("invece", false):
			invece = so
		else:
			dopo.append(so)
	if carta.has("effetto_visivo") and terra != "":
		m.effetto(carta["effetto_visivo"], terra, carta.get("elementi", []))
	elif terra != "":
		m.effetto("potere", terra, carta.get("elementi", []))
	for so in prima:
		esegui(so["eff"])
	if invece.is_empty():
		esegui(carta["effetti"])
	else:
		esegui(invece["eff"])
	for so in dopo:
		if so["eff"].size() == 1 and so["eff"][0]["op"] == "ripeti":
			esegui(carta["effetti"])
		elif so["eff"].size() == 1 and so["eff"][0]["op"] == "ripeti_adiacente":
			var vicina := _adiacente_migliore()
			if vicina != "":
				var t0 := terra
				terra = vicina
				m.effetto(carta.get("effetto_visivo", "potere"), terra, carta.get("elementi", []))
				esegui(carta["effetti"])
				terra = t0
		else:
			esegui(so["eff"])


func esegui_innato(innato: Dictionary) -> void:
	s.terra_elementi = terra
	_usa_preparati(innato["livelli"].map(func(x): return x["el"]))
	var paura0 := m.paura_generata
	_esegui_innato(innato)
	# Presagio: 1 Esploratore/Villaggio Spinto ogni 2 Paura generate da questo Potere
	if "presagio_spinte" in _flag and terra != "":
		spingi(["esploratore", "villaggio"], (m.paura_generata - paura0) / 2, terra, true)
	# Il Colosso: con l'Incarna potenziata il Potere si può ripetere una volta per turno
	if innato.get("ripeti_se_potenziata", false) and s.spiriti[spirito].get("incarna_potenziata", false) and terra != "" and s.ha_invasori(terra):
		_esegui_innato(innato)
	_fine_preparati()
	s.terra_elementi = ""


func _esegui_innato(innato: Dictionary) -> void:
	var el_innato: Array = []
	for lv in innato["livelli"]:
		if s.soddisfa(spirito, lv["el"]):
			for e in lv["el"]:
				if e != "qualsiasi" and not e in el_innato:
					el_innato.append(e)
	m.nuovo_contesto(spirito, el_innato)
	if innato.has("effetto_visivo") and terra != "":
		m.effetto(innato["effetto_visivo"], terra, el_innato)
	elif terra != "":
		m.effetto("potere", terra, el_innato)
	var attivi: Array = []
	for lv in innato["livelli"]:
		if s.soddisfa(spirito, lv["el"]):
			if lv.get("invece", false) and not attivi.is_empty():
				attivi[attivi.size() - 1] = lv
			else:
				attivi.append(lv)
	var ultimo: Array = []
	for lv in attivi:
		var eff: Array = lv["eff"]
		if eff.size() == 1 and eff[0]["op"] == "ripeti":
			esegui(ultimo)
		else:
			esegui(eff)
			ultimo = eff


## Acque Ferite: alcuni Innati arrivano o se ne vanno con le carte Guarigione.
static func innato_attivo(st: Stato, sid: String, innato: Dictionary) -> bool:
	var g: Array = st.spiriti[sid].get("guarigioni", [])
	if innato.has("richiede") and not innato["richiede"] in g:
		return false
	if innato.has("rimosso_da") and innato["rimosso_da"] in g:
		return false
	return true


static func livello_innato(st: Stato, sid: String, innato: Dictionary) -> int:
	var n := 0
	for lv in innato["livelli"]:
		if st.soddisfa(sid, lv["el"]) and (lv["eff"].is_empty() or lv["eff"][0]["op"] != "diventa_veloce"):
			n += 1
	return n


func esegui(lista: Array) -> void:
	for op in lista:
		if s.vittoria != "" or s.sconfitta != "":
			return
		_op(op)


func _n(op: Dictionary) -> int:
	var n := int(op.get("n", 1))
	match op.get("per", ""):
		"": return n
		"dahan": n *= s.conta(terra, "dahan")
		"flagello": n *= s.conta(terra, "flagello")
		"flagello_adiacenti":
			var k := 0
			for a in s.terre[terra]["adiacenti"]:
				k += s.conta(a, "flagello")
			n *= k
		"dahan_x_presenza": n *= s.conta(terra, "dahan") * s.presenza_di(spirito, terra)
		"presenza": n *= s.presenza_di(spirito, terra)
		"villaggio": n *= s.conta(terra, "villaggio")
		"citta": n *= s.conta(terra, "citta")
		"bestia", "malattia", "selvaggio", "terre_aride":
			n *= s.conta(terra, op["per"])
		"discordia_o_flagello": n *= s.conta_discordia(terra) + s.conta(terra, "flagello")
		"min_edifici_dahan": n *= mini(s.conta_tipi(terra, ["villaggio", "citta"]), s.conta(terra, "dahan"))
		"edifici_e_mia_presenza": n *= s.conta_tipi(terra, ["villaggio", "citta"]) + s.presenza_di(spirito, terra)
		"luoghi_sacri_vicini":
			var k := 0
			for x in [terra] + s.terre[terra]["adiacenti"]:
				if s.e_luogo_sacro(spirito, x):
					k += 1
			n *= k
		"coppie_sole_pianta":
			var el := s.elementi(spirito)
			n *= mini(int(el.get("sole", 0)), int(el.get("pianta", 0)))
	if op.has("per_elemento_diviso"):
		var pe: Array = op["per_elemento_diviso"]
		n = int(op.get("n", 1)) * (int(s.elementi(spirito).get(pe[0], 0)) / int(pe[1]))
	if op.has("per_elemento"):
		n = int(op.get("n", 1)) * int(s.elementi(spirito).get(op["per_elemento"], 0))
	if op.has("per_pezzo_diviso"):
		var pp: Array = op["per_pezzo_diviso"]
		n = int(op.get("n", 1)) * (s.conta(terra, pp[0]) / int(pp[1]))
	if op.has("per_dahan"):
		n = int(op.get("n", 1)) * (s.conta(terra, "dahan") / int(op["per_dahan"]))
	if op.has("max"):
		n = mini(n, int(op["max"]))
	return n


func _op(op: Dictionary) -> void:
	match op["op"]:
		"danno": _danno(_n(op), op)
		"paura":
			m.aggiungi_paura(_n(op))
			_apparizioni(terra, _n(op))
		"difesa":
			m.difendi(terra, _n(op) + _intensifica("terra", 2))
			# Occhi negli Alberi, I Dahan si Fidano: dopo una Difesa raduna 1 Dahan (una volta per Potere)
			if s._ha_regola(spirito, "i_dahan_si_fidano") and not "dahan_fiducia" in _flag:
				_flag.append("dahan_fiducia")
				raduna(["dahan"], 1, terra, true)
		"spingi": spingi(op["pezzi"], _n(op) + _intensifica("acqua", 1), terra, bool(op.get("fino", false)))
		"raduna": raduna(op["pezzi"], _n(op) + _intensifica("acqua", 1), terra, bool(op.get("fino", false)))
		"distruggi": _distruggi(op)
		"rimuovi":
			for i in _n(op):
				var p := _primo(terra, op["pezzi"])
				if p.is_empty():
					break
				# Francia 6, esploratori tenaci: le carte Paura non tolgono Esploratori, al massimo li Spingono
				if p["tipo"] == "esploratore" and s.avv("francia", 6) and s.fase == "paura":
					var adj: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
					if not adj.is_empty():
						m.sposta(p["id"], adj[0])
					continue
				m.rimuovi(p["id"])
				# Briccone, Pulire i Pasticci è una Seccatura: togliere Flagello costa una Presenza
				if p["tipo"] == "flagello" and s._ha_regola(spirito, "pulire_i_pasticci") and not "senza_pulizia" in _flag and s.presenze_sull_isola(spirito) > 1:
					m.distruggi_una_presenza(spirito)
		"aggiungi":
			for i in _n(op):
				if op["pezzo"] == "flagello" and s.mod_turno.get("armonia_luna_" + spirito, false) and s.presenze_sull_isola(spirito) > 3:
					m.distruggi_una_presenza(spirito)
				elif op["pezzo"] == "flagello":
					m.aggiungi_flagello(terra, true)
				else:
					m.aggiungi(op["pezzo"], terra, terra)
		"sostituisci":
			for i in _n(op):
				var p := _primo(terra, op["da"])
				if p.is_empty():
					break
				m.sostituisci(p["id"], op["a"], int(op.get("quanti", 1)))
		"declassa":
			for i in _n(op):
				var p := _primo(terra, op["pezzi"], ["citta", "villaggio"])
				if p.is_empty():
					break
				m.declassa(p["id"])
		"annega":
			for i in _n(op):
				var p := _primo(terra, op["pezzi"], ["citta", "villaggio", "esploratore", "dahan"])
				if p.is_empty():
					break
				m.effetto("annega", terra, ["acqua"])
				if p["tipo"] in Stato.INVASORI:
					_annega_invasore(p)
				else:
					m.distruggi(p["id"], "annegato")
		"se_terreno":
			var ok: bool = s.terre[terra]["terreno"] in op["terreni"] or ("palude" in op["terreni"] and s.e_palude(terra))
			if ok and op.get("facoltativo", false) and op.has("altrimenti"):
				ok = _scelta_facoltativa(op["eff"], op["altrimenti"])
			esegui(op["eff"] if ok else op.get("altrimenti", []))
		"scelta":
			var i := _prossima_scelta(op["opzioni"].size())
			esegui(op["opzioni"][i])
		"se_presente":
			esegui(op["eff"] if s.conta(terra, op["pezzo"]) > 0 else op.get("altrimenti", []))
		"se_invasori":
			if s.ha_invasori(terra):
				esegui(op["eff"])
		"se_senza_invasori":
			if not s.ha_invasori(terra):
				esegui(op["eff"])
		"se_almeno":
			if s.conta_tipi(terra, op["pezzi"]) >= int(op["n"]):
				esegui(op["eff"])
		"se_costiera":
			if s.terre[terra]["costiera"]:
				esegui(op["eff"])
		"se_oceano":
			if s.e_oceano(terra):
				esegui(op["eff"])
		"se_presenza_mia":
			if s.presenza_di(spirito, terra) > 0:
				esegui(op["eff"])
		"se_presenza_mia_e_invasori":
			if s.presenza_di(spirito, terra) > 0 and s.ha_invasori(terra):
				esegui(op["eff"])
		"se_luoghi_sacri":
			if s.luoghi_sacri(spirito).size() >= int(op["n"]):
				esegui(op["eff"])
		"se_altro_spirito":
			if bersaglio_spirito != "" and bersaglio_spirito != spirito:
				esegui(op["eff"])
		"se_me_stesso":
			if bersaglio_spirito == "" or bersaglio_spirito == spirito:
				esegui(op["eff"])
			else:
				esegui(op.get("altrimenti", []))
		"se_dahan_superano_invasori":
			if s.ha_invasori(terra) and s.conta(terra, "dahan") > s.invasori_in(terra).size():
				esegui(op["eff"])
		"danno_ciascuno":
			for p in s.invasori_in(terra):
				if p["tipo"] in op["pezzi"] and s.pezzi.has(p["id"]):
					_danno_pezzo(p, int(op.get("n", 1)))
		"danno_uno":
			var p := _primo(terra, op["pezzi"], ["villaggio", "citta"])
			if not p.is_empty():
				_danno_pezzo(p, int(op.get("n", 1)))
		"danno_invasori_distinti":
			var k := _n(op)
			for p in s.invasori_in(terra):
				if k <= 0:
					break
				_danno_pezzo(p, 1)
				k -= 1
		"energia": m.energia(_destinatario(), _n(op))
		"energia_io": m.energia(spirito, _n(op))
		"energia_per_carte_giocate": m.energia(_destinatario(), s.spiriti[_destinatario()]["giocate"].size())
		"carta_potere":
			s.spiriti[_destinatario()]["carte_da_guadagnare"].append(op.get("tipo", "minore"))
		"elementi_scelti":
			_elementi_extra(_destinatario(), int(op["n"]))
		"difesa_terre_spirito":
			for k in s.terre_con_presenza(_destinatario()):
				m.difendi(k, int(op["n"]))
		"recupera_invece_di_scartare":
			s.spiriti[_destinatario()]["recuperi_extra"] += int(op.get("n", 1))
		"gittata_extra":
			s.spiriti[_destinatario()]["gittata_extra"] += int(op["n"])
		"gittata", "diventa_veloce", "ripeti":
			pass
		"salta_azioni_invasori":
			_salta(terra, "tutte")
		"aggiungi_presenza":
			aggiungi_presenza_da_traccia(spirito, terra)
		"per_pezzo":
			for i in s.conta(terra, op["pezzo"]):
				esegui(op["eff"])
		"paura_per_distrutti":
			var k := 0
			for t in op["pezzi"]:
				k += int(distrutti.get(t, 0))
			m.aggiungi_paura(mini(k, int(op.get("max", 99))))
		"rimuovi_qui_o_adiacente":
			for k in [terra] + s.terre[terra]["adiacenti"]:
				var p := _primo(k, op["pezzi"])
				if not p.is_empty():
					m.rimuovi(p["id"])
					break
		"distruggi_adiacenti":
			for a in s.terre[terra]["adiacenti"]:
				var p := _primo(a, op["pezzi"])
				if not p.is_empty():
					_distruggi_pezzo(p)
		"spingi_sparpaglia":
			var dest: Array = []
			for a in s.terre[terra]["adiacenti"]:
				if not s.e_oceano(a):
					dest.append(a)
			var i := 0
			for p in s.pezzi_in(terra, "esploratore"):
				if dest.is_empty():
					break
				m.sposta(p["id"], dest[i % dest.size()])
				i += 1
		"speciale": _speciale(op)
		# ---- Branch & Claw
		"discordia":
			for i in _n(op):
				aggiungi_discordia(terra, op.get("pezzi", Stato.INVASORI))
		"discordia_adiacenti":
			var vicine: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.ha_invasori(a))
			vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			for a in vicine.slice(0, int(op.get("terre", 3))):
				aggiungi_discordia(a, Stato.INVASORI)
		"paga":
			var chi := _destinatario() if op.get("destinatario", false) else spirito
			if int(s.spiriti[chi]["energia"]) >= int(op["n"]):
				m.energia(chi, -int(op["n"]))
				esegui(op["eff"])
		"se_terrore_max":
			esegui(op["eff"] if s.livello_terrore() <= int(op["n"]) else op.get("altrimenti", []))
		"se_esattamente":
			if s.conta(terra, op["pezzo"]) == int(op["n"]):
				esegui(op["eff"])
		"se_al_massimo":
			if s.conta(terra, op["pezzo"]) <= int(op["n"]):
				esegui(op["eff"])
		"se_assente":
			if s.conta(terra, op["pezzo"]) == 0:
				esegui(op["eff"])
		"difesa_area":
			var v := _n(op)
			for x in [terra] + s.terre[terra]["adiacenti"]:
				if not s.e_oceano(x):
					m.difendi(x, v)
		"aggiungi_adiacenti":
			var vicine: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a) and (op.get("filtro", "") != "invasori" or s.ha_invasori(a)))
			vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			for a in vicine.slice(0, int(op.get("terre", 1))):
				m.aggiungi(op["pezzo"], a, a)
		"danno_dahan":
			m.danneggia_dahan(terra, _n(op), "potere")
		"danno_dahan_ciascuno":
			for p in s.pezzi_in(terra, "dahan"):
				if s.pezzi.has(p["id"]) and s.salute_residua(p) <= int(op.get("n", 1)):
					m.distruggi(p["id"], "potere")
				elif s.pezzi.has(p["id"]):
					m.applica(Evento.new(Evento.Tipo.DANNO, {"terra": terra, "quantita": int(op.get("n", 1)), "bersaglio_id": p["id"]}))
		"sostituisci_qui_o_adiacente":
			for x in [terra] + s.terre[terra]["adiacenti"]:
				var p := _primo(x, op["da"])
				if not p.is_empty():
					m.sostituisci(p["id"], op["a"])
					break
		"salta_azione":
			_salta(terra, op["azione"])
		"ripeti_adiacente":
			pass     # gestito in esegui_carta
		_:
			non_automatizzati.append(op["op"])


# ---------------------------------------------------------------- danno e distruzione

func _danno(n: int, op: Dictionary) -> void:
	if n <= 0 or not s.ha_invasori(terra):
		return
	# Soffio di Tenebra: l'unico Invasore della terra viene Rapito invece di subire il Danno
	if s._ha_regola(spirito, "terrore_terra") and s.invasori_in(terra).size() == 1:
		m.rapisci(s.invasori_in(terra)[0]["id"])
		return
	if mille_morti:
		_danno_sognato(n)
		return
	var prima := _conteggio_invasori(terra)
	var uccisi := m.danneggia_invasori(terra, n, "potere", op.get("pezzi", Stato.INVASORI))
	_registra_distrutti(prima, _conteggio_invasori(terra))
	if op.has("paura_per_distrutto"):
		m.aggiungi_paura(uccisi * int(op["paura_per_distrutto"]))


func _danno_pezzo(p: Dictionary, n: int) -> void:
	if not s.pezzi.has(p["id"]) or s.protetta_da_incarna(p["terra"]):
		return
	if mille_morti:
		if s.salute_residua(p) <= n:
			_sogna_morte(p)
		return
	if s.salute_residua(p) <= n:
		_distruggi_pezzo(p)
	else:
		m.applica(Evento.new(Evento.Tipo.DANNO, {"terra": p["terra"], "quantita": n, "bersaglio_id": p["id"]}))


func _distruggi(op: Dictionary) -> void:
	var n := _n(op)
	var uccisi := 0
	for i in n:
		var p := _primo(terra, op["pezzi"], ["citta", "villaggio", "esploratore", "dahan"])
		if p.is_empty():
			break
		if op.get("salvo_soglia", false) and p["tipo"] == "dahan" and "risparmia_dahan" in _flag:
			break
		_distruggi_pezzo(p)
		uccisi += 1
	if op.has("paura_per"):
		m.aggiungi_paura(uccisi * int(op["paura_per"]))


var _flag: Array = []


func _distruggi_pezzo(p: Dictionary) -> void:
	if mille_morti and p["tipo"] in Stato.INVASORI:
		_sogna_morte(p)
		return
	distrutti[p["tipo"]] = int(distrutti.get(p["tipo"], 0)) + 1
	m.distruggi(p["id"], "potere")


## Portatore di Sogni: invece di distruggere genera Paura (0/2/5) e spinge l'Invasore.
func _sogna_morte(p: Dictionary) -> void:
	m.effetto("incubo", p["terra"], ["luna"])
	var pa: int = {"esploratore": 0, "villaggio": 2, "citta": 5}.get(p["tipo"], 0)
	# Violenza: +1 Paura per Esploratore/Villaggio (1/3/5)
	if s._ha_regola(spirito, "violenza") and p["tipo"] != "citta":
		pa += 1
	m.aggiungi_paura(pa)
	_apparizioni(p["terra"], pa)
	var dest := _destinazione_spinta(p, p["terra"])
	if dest != "":
		m.sposta(p["id"], dest)


func _danno_sognato(n: int) -> void:
	var resto := n
	for tipo in ["citta", "villaggio", "esploratore"]:
		for p in s.pezzi_in(terra, tipo):
			var serve := s.salute_residua(p)
			if serve <= resto:
				resto -= serve
				_sogna_morte(p)


func _annega_invasore(p: Dictionary) -> void:
	var salute := s.salute_di(p["tipo"])
	distrutti[p["tipo"]] = int(distrutti.get(p["tipo"], 0)) + 1
	m.distruggi(p["id"], "annegato")
	if s._ha_regola(spirito, "annegamento"):
		var sp: Dictionary = s.spiriti[spirito]
		sp["salute_annegata"] = int(sp.get("salute_annegata", 0)) + salute
		var g := maxi(1, s.ordine_spiriti.size())
		while sp["salute_annegata"] >= g:
			sp["salute_annegata"] -= g
			m.energia(spirito, 1)


func _conteggio_invasori(k: String) -> Dictionary:
	return {"esploratore": s.conta(k, "esploratore"), "villaggio": s.conta(k, "villaggio"), "citta": s.conta(k, "citta")}


func _registra_distrutti(prima: Dictionary, dopo: Dictionary) -> void:
	for t in prima.keys():
		var d: int = prima[t] - dopo[t]
		if d > 0:
			distrutti[t] = int(distrutti.get(t, 0)) + d


# ---------------------------------------------------------------- spingere e radunare

## Scelte del giocatore umano, decise prima (Partita le chiede su una prova simulata):
## destinazioni delle spinte e terre di provenienza dei raduni, consumate in ordine.
## Una scelta non più valida viene sostituita da quella automatica.
var destinazioni: Array = []
var sorgenti: Array = []
## Durante la prova simulata: elenco delle scelte che il Potere richiede.
var registro_scelte: Array = []


## Spinge fino a n pezzi dei tipi dati dalla terra (invasori: i più pericolosi prima).
## Con «fino a» il giocatore può lasciare un pezzo dov'è (sceglie la terra di partenza).
## Poteri Dimenticati, reliquia 6 degli Invasori: niente Spinte o Raduni di Invasori senza 1 Energia in più.
func _senza_invasori_se_corda(tipi: Array) -> Array:
	if s.scenario != "dimenticati" or not Reliquie.attiva(s, 6, "invasori"):
		return tipi
	if not tipi.any(func(t): return t in Stato.INVASORI):
		return tipi
	if m.paga_reliquia("corda"):
		return tipi
	return tipi.filter(func(t): return not t in Stato.INVASORI)


func spingi(tipi: Array, n: int, da: String, fino := false) -> void:
	tipi = _senza_invasori_se_corda(tipi)
	var ordine := ["citta", "villaggio", "esploratore", "dahan", "flagello", "presenza"]
	var k := 0
	for t in ordine:
		if not t in tipi:
			continue
		for p in s.pezzi_in(da, t):
			if k >= n:
				return
			var dest := _destinazione_spinta(p, da, fino)
			if dest == da:
				k += 1
				continue
			if dest == "":
				continue
			m.sposta(p["id"], dest)
			if t == "dahan":
				spinti_dahan.append(dest)
			elif t in Stato.INVASORI:
				spinti_invasori.append(dest)
			k += 1


## Raduna fino a n pezzi dalle terre adiacenti nella terra bersaglio.
func raduna(tipi: Array, n: int, verso: String, fino := false) -> void:
	tipi = _senza_invasori_se_corda(tipi)
	for _k in n:
		var fonti: Array = s.terre[verso]["adiacenti"].filter(func(a): return s.conta_tipi(a, tipi) > 0)
		if fonti.is_empty():
			return
		fonti.sort_custom(func(a, b): return s.conta_tipi(a, tipi) > s.conta_tipi(b, tipi))
		registro_scelte.append({"tipo": "raduna", "pezzi": tipi, "verso": verso, "opzioni": fonti.duplicate(), "fino": fino})
		var f: String = fonti[0]
		if not sorgenti.is_empty():
			var voluta: String = sorgenti.pop_front()
			if voluta == verso and fino:
				continue
			if voluta in fonti:
				f = voluta
		for t in tipi:
			var lista := s.pezzi_in(f, t)
			if not lista.is_empty():
				m.sposta(lista[0]["id"], verso)
				break


func _destinazione_spinta(p: Dictionary, da: String, fino := false) -> String:
	var opzioni: Array = []
	for a in s.terre[da]["adiacenti"]:
		if s.e_oceano(a):
			# i pezzi spinti in mare annegano solo con l'Oceano in gioco
			if p["tipo"] in Stato.INVASORI and _oceano_affamato_in(a):
				opzioni.append(a)
			continue
		opzioni.append(a)
	if opzioni.is_empty():
		return ""
	registro_scelte.append({"tipo": "spingi", "pezzo": p["tipo"], "da": da, "opzioni": opzioni.duplicate(), "fino": fino})
	if not destinazioni.is_empty():
		var voluta: String = destinazioni.pop_front()
		if voluta in opzioni or (fino and voluta == da):
			return voluta
	var migliore := ""
	var best := -INF
	for a in opzioni:
		var v := _valore_destinazione(p, a)
		if not m.simula and p["tipo"] in Stato.INVASORI and not s.e_oceano(a):
			# fuori dalle simulazioni: prova davvero lo spostamento e guarda cosa faranno gli Invasori
			var m2 := m.copia_per_simulazione()
			m2.stato.pezzi[p["id"]]["terra"] = a
			v = Ia._futuro(m2, func(_x): pass, false) + randf() * 0.01
		if v > best:
			best = v
			migliore = a
	return migliore


func _oceano_affamato_in(oceano: String) -> bool:
	for sid in s.ordine_spiriti:
		if s._ha_regola(sid, "oceano_in_gioco") and s.presenza_di(sid, oceano) > 0:
			return true
	return false


func _valore_destinazione(p: Dictionary, a: String) -> float:
	if s.e_oceano(a):
		return 100.0
	var v := 0.0
	if p["tipo"] in Stato.INVASORI:
		# verso terre dove non costruiranno né devasteranno subito, senza Presenza
		var t: Dictionary = s.terre[a]
		for slot in [s.slot_devasta, s.slot_costruisci]:
			if slot == "":
				continue
			for terreno in Partita.terreni_carta(slot):
				if terreno == t["terreno"] or (terreno == "costiera" and t["costiera"]):
					v -= 3.0
		v -= s.presenza_di(spirito, a) * 2.0
		v -= s.conta(a, "flagello") * 1.0
		v += s.conta(a, "dahan") * 0.8
	elif p["tipo"] == "dahan":
		v += s.invasori_in(a).size() * 1.5
	return v + randf() * 0.01


func _primo(k: String, tipi: Array, ordine: Array = ["citta", "villaggio", "esploratore", "dahan", "flagello", "presenza"]) -> Dictionary:
	for t in ordine:
		if t in tipi:
			var l := s.pezzi_in(k, t)
			if not l.is_empty():
				return l[0]
	for t in tipi:
		var l := s.pezzi_in(k, t)
		if not l.is_empty():
			return l[0]
	return {}


# ---------------------------------------------------------------- Presenza

## Aggiunge Presenza prendendola dalla traccia che conviene (energia o giocate).
func aggiungi_presenza_da_traccia(sid: String, k: String, origine: String = "") -> void:
	var sp: Dictionary = s.spiriti[sid]
	if s._ha_regola(sid, "casa_montana") and s.terre[k]["terreno"] != "montagna":
		return
	if s._ha_regola(sid, "casa_cuore_isola") and (s.terre[k]["costiera"] or s.e_oceano(k)):
		return
	# Pietra, Strati Profondi: la prima volta che scopre una casella «+1 carta giocabile», un Potere Minore
	if s._ha_regola(sid, "strati_profondi"):
		var o2 := origine if origine != "" else Effetti.origine_consigliata(s, sid)
		var te: Array = Dati.spiriti[sid]["energia"]
		var prossima := int(sp["rivelate_energia"]) + 1
		if o2 == "energia" and prossima < te.size() and str(te[prossima]) == "giocata":
			sp["carte_da_guadagnare"].append("minore")
	# Memoria Mutevole: le caselle «Prepara 1 segnalino Elemento»
	if s._ha_regola(sid, "intuizioni_del_mondo"):
		var o3 := origine if origine != "" else Effetti.origine_consigliata(s, sid)
		var te3: Array = Dati.spiriti[sid]["energia"]
		var pr3 := int(sp["rivelate_energia"]) + 1
		if o3 == "energia" and pr3 < te3.size() and "prepara" in str(te3[pr3]).split("+"):
			var e := s.elemento_da_preparare(sid)
			sp["preparati"][e] = int(sp["preparati"].get(e, 0)) + 1
	if origine == "":
		origine = Effetti.origine_consigliata(s, sid)
	# Turbine Solare, Vento alle Spalle: dopo la Presenza della Crescita Spinge 1 Esploratore (o Dahan) da lì
	if s._ha_regola(sid, "vento_alle_spalle") and s.fase == "crescita" and s.conta(k, "esploratore") > 0:
		var vecchio := spirito
		spirito = sid
		spingi(["esploratore"], 1, k, true)
		spirito = vecchio
	# Una Varietà di Spiriti: si segna se la Presenza arriva dove ci sono altri Spiriti
	if s.scenario == "diversita" and s.fase == "crescita" and s.ordine_spiriti.any(func(x): return x != sid and s.presenza_di(x, k) > 0):
		sp["diversita"] = true
	# Luce delle Stelle: le 4 tracce di Crescita (c0..c3)
	if origine.begins_with("c") and origine.length() == 2:
		var idx := int(origine.substr(1))
		var tc: Dictionary = Dati.spiriti[sid]["tracce_crescita"][idx]
		var riv: Array = sp["rivelate_c"]
		if int(riv[idx]) >= tc["caselle"].size():
			return
		var casella: String = tc["caselle"][int(riv[idx])]
		riv[idx] = int(riv[idx]) + 1
		m.aggiungi("presenza", k, "", sid)
		if "+1" in casella.split("+") or casella.ends_with("+1"):
			m.energia(sid, 1)
		if casella.begins_with("elemento"):
			_elemento_fisso(sid)
		if int(riv[idx]) >= tc["caselle"].size():
			sp["da_sbloccare"].append(idx)
		return
	# Luce delle Stelle: caselle Elemento sulle tracce Energia e carte giocabili
	if s._ha_regola(sid, "natura_che_si_addensa") and origine in ["energia", "giocate"]:
		var tr4: Array = Dati.spiriti[sid][origine]
		var pr4 := int(sp["rivelate_" + origine]) + 1
		if pr4 < tr4.size() and str(tr4[pr4]) == "elemento":
			_elemento_fisso(sid)
	# Cercatore: traccia a rete
	if not s.grafo_di(sid).is_empty() and origine != "distrutta":
		if origine in ["energia", "giocate"]:
			origine = Effetti.nodo_verso(s, sid, origine)
		if not origine in s.nodi_scopribili(sid):
			return
		var riv: Array = s.nodi_rivelati(sid).duplicate()
		riv.append(origine)
		sp["grafo_rivelati"] = riv
		m.aggiungi("presenza", k, "", sid)
		return
	match origine:
		"bonus":
			sp["bonus_rivelato"] = true
		"energia":
			sp["rivelate_energia"] = int(sp["rivelate_energia"]) + 1
		"giocate":
			sp["rivelate_giocate"] = int(sp["rivelate_giocate"]) + 1
		"distrutta":
			sp["presenza_distrutta"] = int(sp["presenza_distrutta"]) - 1
		_:
			return
	m.aggiungi("presenza", k, "", sid)


## Raduna 1 Presenza propria da una terra adiacente (quella con più Presenze).
func _raduna_mia_presenza() -> void:
	var fonti: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.presenza_di(spirito, a) > 0)
	if fonti.is_empty():
		return
	fonti.sort_custom(func(a, b): return s.presenza_di(spirito, a) > s.presenza_di(spirito, b))
	for p in s.pezzi_in(fonti[0], "presenza"):
		if p["spirito"] == spirito:
			m.sposta(p["id"], terra)
			return


## Luce delle Stelle: segnalino Elemento permanente (quello che serve di più alle sue soglie).
func _elemento_fisso(sid: String) -> void:
	var sp: Dictionary = s.spiriti[sid]
	if not sp.has("elementi_fissi"):
		sp["elementi_fissi"] = {}
	var e := s.elemento_da_preparare(sid)
	sp["elementi_fissi"][e] = int(sp["elementi_fissi"].get(e, 0)) + 1


static func origini_presenza(st: Stato, sid: String) -> Array:
	var r: Array = []
	var sp: Dictionary = st.spiriti[sid]
	# Serpente: non oltre il limite del Sonno Profondo
	if st.presenze_sull_isola(sid) >= st.limite_presenze(sid):
		return r
	if not st.grafo_di(sid).is_empty():
		r = st.nodi_scopribili(sid)
		if int(sp["presenza_distrutta"]) > 0:
			r.append("distrutta")
		return r
	var vincoli: Dictionary = Dati.spiriti[sid].get("vincoli_tracce", {})
	for tr in ["energia", "giocate"]:
		var riv := int(sp["rivelate_" + tr])
		if riv >= Dati.spiriti[sid][tr].size() - 1:
			continue
		# casella che richiede anche l'altra traccia (la Terra del Serpente, tra le due tracce)
		var v = vincoli.get(tr, {}).get(str(riv + 1))
		if v != null and int(sp["rivelate_" + String(v[0])]) < int(v[1]):
			continue
		r.append(tr)
	# Nature Incarnate: la casella Bonus accanto alle tracce
	if Dati.spiriti[sid].has("bonus") and not sp.get("bonus_rivelato", false):
		r.append("bonus")
	if sp.has("rivelate_c"):
		var tcs: Array = Dati.spiriti[sid]["tracce_crescita"]
		for i in tcs.size():
			if int(sp["rivelate_c"][i]) < tcs[i]["caselle"].size():
				r.append("c%d" % i)
	if int(sp["presenza_distrutta"]) > 0:
		r.append("distrutta")
	return r


## Cercatore: il nodo da scoprire che rende di più (verso «energia» o «giocate» se richiesto).
static func nodo_verso(st: Stato, sid: String, verso: String = "") -> String:
	var g := st.grafo_di(sid)
	var migliore := ""
	var bv := -INF
	var e_ora := st.energia_per_turno(sid)
	var g_ora := st.giocate_per_turno(sid)
	for k in st.nodi_scopribili(sid):
		var n: Dictionary = g["nodi"][k]
		var ve: float = maxf(0, int(n.get("energia", 0)) - (e_ora - st._somma_grafo(sid, "energia_piu"))) + int(n.get("energia_piu", 0))
		var vg: float = float(n.get("giocate_piu", 0)) + maxf(0, int(n.get("giocate", 0)) - g_ora)
		var v: float = ve + vg * 1.3 + (0.3 if n.has("elemento") else 0.0) + int(n.get("gittata_piu", 0)) * 0.5 + (0.4 if n.has("azione") else 0.0)
		if verso == "energia":
			v += ve * 2.0
		elif verso == "giocate":
			v += vg * 2.0
		if v > bv:
			bv = v
			migliore = k
	return migliore


static func origine_consigliata(st: Stato, sid: String) -> String:
	var o := origini_presenza(st, sid)
	if o.is_empty():
		return ""
	if not st.grafo_di(sid).is_empty():
		var n := nodo_verso(st, sid)
		return n if n != "" else o[0]
	if st.spiriti[sid].has("rivelate_c"):
		# Luce delle Stelle: prima le caselle +1 e le tracce di Crescita corte, alternando con Energia e carte giocabili
		var sp5: Dictionary = st.spiriti[sid]
		var migliore := ""
		var bv := -INF
		for x in o:
			if x == "distrutta":
				continue
			var v := 0.0
			if x.begins_with("c"):
				var idx := int(x.substr(1))
				var tc: Dictionary = Dati.spiriti[sid]["tracce_crescita"][idx]
				var cas: String = tc["caselle"][int(sp5["rivelate_c"][idx])]
				v = 1.0 + (0.8 if cas.ends_with("+1") else 0.0) + (1.0 if int(sp5["rivelate_c"][idx]) + 1 == tc["caselle"].size() else 0.0) - idx * 0.1
			else:
				v = 1.6 - int(sp5["rivelate_" + x]) * 0.5
			if v > bv:
				bv = v
				migliore = x
		return migliore if migliore != "" else o[0]
	if o.has("bonus"):
		return "bonus"
	if o.has("energia") and o.has("giocate"):
		var sp: Dictionary = st.spiriti[sid]
		return "energia" if int(sp["rivelate_energia"]) <= int(sp["rivelate_giocate"]) else "giocate"
	return o[0]


# ---------------------------------------------------------------- utilità

## Apparizioni Spaventose: in quella terra ogni Paura generata dai Poteri dà Difesa 1.
func _apparizioni(k: String, n: int) -> void:
	if n > 0 and k != "" and "apparizioni" in s.salta.get(k, []):
		m.difendi(k, n)


var _terra_rinnovo := ""
var _calamita: Array = []
var _terra_crescita := ""


## Terra adiacente con più Invasori (per i Poteri che si ripetono accanto).
func _adiacente_migliore() -> String:
	var migliore := ""
	for a in s.terre[terra]["adiacenti"]:
		if s.e_oceano(a):
			continue
		if migliore == "" or s.invasori_in(a).size() > s.invasori_in(migliore).size():
			migliore = a
	return migliore


## Aggiunge 1 Discordia all'Invasore che fa più Danno (Città, poi Villaggio, poi Esploratore).
func aggiungi_discordia(k: String, tipi: Array) -> void:
	for t in ["citta", "villaggio", "esploratore"]:
		if not t in tipi:
			continue
		var l := s.pezzi_in(k, t)
		if not l.is_empty():
			# meglio su chi non ne ha ancora
			l.sort_custom(func(a, b): return s.discordia_di(a) < s.discordia_di(b))
			var p: Dictionary = l[0]
			m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia", "terra": k, "id": p["id"], "elementi": ["fuoco"]}))
			# Briccone, Talento per la Discordia: pagando 1 Energia, 1 Discordia in più entro 1
			if spirito != "" and s.spiriti.has(spirito) and s._ha_regola(spirito, "talento_per_la_discordia") \
					and not "talento" in _flag and int(s.spiriti[spirito]["energia"]) >= 2:
				var vicine: Array = s.terre[k]["adiacenti"].filter(func(a): return s.ha_invasori(a))
				vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				if not vicine.is_empty():
					m.energia(spirito, -1)
					_flag.append("talento")
					aggiungi_discordia(vicine[0], Stato.INVASORI)
					_flag.erase("talento")
			return


## Bestie in una terra; per Molte Menti un suo Luogo Sacro conta come Bestia (al massimo 1).
func _bestie(k: String) -> int:
	var n := s.conta(k, "bestia")
	if s._ha_regola(spirito, "unione_di_sciami") and s.e_luogo_sacro(spirito, k) and n == 0:
		n = 1
	return n


## Vediamo Cosa Succede: ogni «oppure» diventa «e», ogni «fino a» si usa al massimo.
func _tutte_le_opzioni(lista: Array) -> Array:
	var r: Array = []
	for op in lista:
		if op.get("op", "") == "scelta":
			for o in op["opzioni"]:
				r.append_array(_tutte_le_opzioni(o))
		else:
			var c: Dictionary = op.duplicate()
			c.erase("fino")
			if c.has("eff"):
				c["eff"] = _tutte_le_opzioni(c["eff"])
			if c.has("altrimenti"):
				c["altrimenti"] = _tutte_le_opzioni(c["altrimenti"])
			r.append(c)
	return r


## 1 Danno a ogni Invasore della terra.
func op_danno_ciascuno(n: int) -> void:
	for p in s.invasori_in(terra):
		_danno_pezzo(p, n)


## Spinge l'Incarna verso la terra adiacente con più Invasori (paura: Paura se ci arriva fra gli Invasori).
func spingi_incarna(paura: int) -> void:
	var ki := s.incarna_di(spirito)
	if ki == "":
		return
	var vie: Array = s.terre[ki]["adiacenti"].filter(func(a): return not s.e_oceano(a))
	if vie.is_empty():
		return
	vie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
	if s.invasori_in(vie[0]).size() < s.invasori_in(ki).size() and paura == 0:
		return
	if paura > 0 and s.ha_invasori(vie[0]):
		m.aggiungi_paura(paura)
	for p in s.pezzi.values():
		if p["tipo"] == "incarna" and p.get("spirito", "") == spirito:
			m.sposta(p["id"], vie[0])
			return


## Nature Incarnate, Patto: paga Presenze (dall'isola, o dalle tracce con la soglia) e Energia a ogni turno.
func _paga_patto(presenze: int, energia_turno: int) -> void:
	var dest := spirito
	if not "patto_traccia" in _flag:
		for i in presenze:
			if s.presenze_sull_isola(dest) > 1:
				m.distruggi_una_presenza(dest)
	s.spiriti[dest]["patti_energia"] = int(s.spiriti[dest].get("patti_energia", 0)) + energia_turno


func _destinatario() -> String:
	return bersaglio_spirito if bersaglio_spirito != "" else spirito


func _prossima_scelta(n: int) -> int:
	if scelte.is_empty():
		return 0
	return clampi(int(scelte.pop_front()), 0, n - 1)


func _scelta_facoltativa(_a: Array, _b: Array) -> bool:
	if scelte.is_empty():
		return true
	return int(scelte.pop_front()) == 0


func _salta(k: String, azione: String) -> void:
	if not s.salta.has(k):
		s.salta[k] = []
	if not azione in s.salta[k]:
		s.salta[k].append(azione)


func _elementi_extra(sid: String, n: int) -> void:
	var sp: Dictionary = s.spiriti[sid]
	var e := s.elementi(sid)
	var ordine := Stato.ELEMENTI.duplicate()
	ordine.sort_custom(func(a, b): return e[a] > e[b])
	for i in n:
		var el: String = ordine[i]
		sp["elementi_extra"][el] = int(sp["elementi_extra"].get(el, 0)) + 1


## Intensità: spende un segnalino Elemento preparato per potenziare l'Azione (una volta per tipo).
func _intensifica(el: String, quanto: int) -> int:
	if not s.spiriti.has(spirito) or not s._ha_regola(spirito, "intensifica") or ("int_" + el) in _flag:
		return 0
	var prep: Dictionary = s.spiriti[spirito].get("preparati", {})
	if int(prep.get(el, 0)) <= 0:
		return 0
	# si spende solo dove serve: Difesa con Invasori, Spinte e Raduni di pezzi presenti
	if el == "terra" and not s.ha_invasori(terra):
		return 0
	_flag.append("int_" + el)
	prep[el] = int(prep[el]) - 1
	return quanto


func _speciale(op: Dictionary) -> void:
	if String(op["id"]).begins_with("asp_") and Aspetti.speciale(self, op):
		return
	match op["id"]:
		# ---- Horizons
		"forza_furiosa":
			s.spiriti[_destinatario()]["furia_una"] = 3
		"raduna_mia_presenza_se_assente":
			if s.presenza_di(spirito, terra) == 0:
				_raduna_mia_presenza()
		"raduna_mia_presenza":
			_raduna_mia_presenza()
		"guardia_vigile":
			# in una terra dello Spirito bersaglio Difesa 4 (8 pagando 1 Energia): quella più minacciata
			var dest := _destinatario()
			var mie: Array = s.terre_con_presenza(dest).filter(func(k): return s.ha_invasori(k))
			if mie.is_empty():
				mie = s.terre_con_presenza(dest)
			if not mie.is_empty():
				mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				var forte: bool = int(s.spiriti[dest]["energia"]) >= 1 and s.invasori_in(mie[0]).size() >= 3
				if forte:
					m.energia(dest, -1)
				var vecchia := terra
				terra = mie[0]
				esegui([{"op": "difesa", "n": 8 if forte else 4}])
				terra = vecchia
		"crescita_intrecciata":
			var dest := _destinatario()
			if int(s.spiriti[dest]["energia"]) >= 1:
				m.energia(dest, -1)
				s.spiriti[dest]["carte_da_guadagnare"].append("minore")
			if int(s.spiriti[spirito]["energia"]) >= 2 and s.spiriti[spirito]["mano"].size() <= 4:
				m.energia(spirito, -2)
				s.spiriti[spirito]["carte_da_guadagnare"].append("minore")
		"sposta_presenza_dal_luogo_sacro":
			# sposta 1 Presenza da un Luogo Sacro adiacente (l'origine) alla terra bersaglio
			if true:
				for a in s.terre[terra]["adiacenti"]:
					if s.e_luogo_sacro(spirito, a):
						for p in s.pezzi_in(a, "presenza"):
							if p["spirito"] == spirito:
								m.sposta(p["id"], terra)
								break
						break
		"pastori":
			# per ogni Dahan presente Spingi fino a 1 Esploratore/Villaggio (prima i Villaggi)
			spingi(["villaggio", "esploratore"], s.conta(terra, "dahan"), terra, true)
		"calore_rovente":
			var dest := _destinatario()
			var con_inv: Array = s.terre_con_presenza(dest).filter(func(k): return s.ha_invasori(k))
			if not con_inv.is_empty() and int(s.spiriti[dest]["energia"]) >= 1 and int(s.spiriti[dest]["energia"]) >= 3:
				m.energia(dest, -1)
				var vecchia := terra
				terra = con_inv[0]
				_danno(1, {})
				terra = vecchia
			else:
				m.energia(dest, 2)
		"salta_devasta_o_costruisci":
			_salta(terra, "devasta" if s.ha_invasori(terra) and s.invasori_in(terra).size() >= 2 else "costruisci")
		"passi_di_vento":
			s.spiriti[_destinatario()]["lente_come_veloci"] = int(s.spiriti[_destinatario()]["lente_come_veloci"]) + 1
		"danno_dove_spinti":
			var vecchia := terra
			for d in spinti_invasori:
				terra = d
				_danno(1, {})
			terra = vecchia
		# ---- Nature Incarnate: Acque Ferite che Sanguinano
		"sangue_corrotto":
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest).filter(func(k): return s.ha_invasori(k))
			if sue.is_empty():
				return
			sue.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			var t0 := terra
			terra = sue[0]
			_danno(1, {})
			if dest != spirito and s.presenze_sull_isola(dest) > 2:
				m.distruggi_una_presenza(dest, terra)
				_danno(1, {})
				raduna(["bestia"], 1, terra, true)
			terra = t0
		"peggiora_dove_spinti":
			for d in spinti_invasori.slice(0, 1):
				for p in s.pezzi_in(d, "villaggio") + s.pezzi_in(d, "citta"):
					m.declassa(p["id"])
		"difesa_o_peggiora":
			if s.invasori_in(terra).size() >= 3 or s.conta(terra, "dahan") > 0:
				m.difendi(terra, 3)
			else:
				var p := _primo(terra, ["citta", "villaggio", "esploratore"])
				if not p.is_empty():
					if p["tipo"] == "esploratore":
						m.rimuovi(p["id"])
					else:
						m.declassa(p["id"])
		"invasore_in_dahan":
			if s.conta(terra, "dahan") >= 2:
				var p := _primo(terra, ["citta", "villaggio", "esploratore"])
				if not p.is_empty():
					m.sostituisci(p["id"], "dahan")
		"sete_di_sangue":
			var forza := 0
			if s.conta(terra, "esploratore") > 0:
				forza += 1
			if s.conta(terra, "villaggio") > 0:
				forza += 2
			elif s.conta(terra, "dahan") > 0:
				forza += 2
			if forza > 0 and s.invasori_in(terra).size() > 1:
				m.effetto("discordia", terra, ["animale"])
				m.danneggia_invasori(terra, forza, "discordia")
		"bestie_spingono":
			for i in s.conta(terra, "bestia"):
				spingi(["esploratore"], 1, terra, true)
				spingi(["villaggio", "dahan"], 1, terra, true)
		# ---- Nature Incarnate: Danza che Risveglia i Terremoti
		"passi_eco":
			for chi in [_destinatario(), spirito]:
				var sue: Array = s.terre_con_presenza(chi).filter(func(k): return s.conta_tipi(k, ["esploratore", "villaggio"]) > 0)
				if sue.is_empty():
					continue
				var t0 := terra
				terra = sue[0]
				spingi(["villaggio", "esploratore"], 1, terra, true)
				terra = t0
		"energia_sismica":
			var dest := _destinatario()
			if dest == spirito:
				m.energia(spirito, 3)
			else:
				m.energia(dest, mini(6, s.spiriti[spirito]["giocate"].size()))
		"spargi_scosse":
			var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
			vie.sort_custom(func(a, b): return s.conta_tipi(a, ["villaggio", "citta"]) > s.conta_tipi(b, ["villaggio", "citta"]))
			var i := 0
			while s.conta(terra, "scossa") > 0 and not vie.is_empty() and s.conta_tipi(vie[i % vie.size()], ["villaggio", "citta"]) > 0:
				m.sposta(s.pezzi_in(terra, "scossa")[0]["id"], vie[i % vie.size()])
				i += 1
		"brontolii":
			if s.spiriti[spirito].get("imminenti", []).size() >= s.spiriti[spirito]["giocate"].size():
				m.aggiungi_paura(1)
				m.aggiungi("scossa", terra, terra)
		"scossa_se_imminenti":
			if s.spiriti[spirito].get("imminenti", []).size() >= int(op.get("n", 1)):
				var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return not s.e_oceano(k))
				if not mie.is_empty():
					mie.sort_custom(func(a, b): return s.conta_tipi(a, ["villaggio", "citta"]) > s.conta_tipi(b, ["villaggio", "citta"]))
					m.aggiungi("scossa", mie[0], mie[0])
		"difesa_imminenti":
			var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return s.ha_invasori(k))
			if not mie.is_empty():
				mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				m.difendi(mie[0], mini(3, s.spiriti[spirito].get("imminenti", []).size()))
		"se_carte_in_gioco":
			if s.spiriti[spirito]["giocate"].size() >= int(op.get("n", 1)):
				esegui(op["eff"])
		"danno_per_scossa":
			_danno(int(op.get("n", 2)) * s.conta(terra, "scossa"), {"pezzi": ["villaggio", "citta"]})
		"scosse_ovunque":
			var tolte: Array = []
			var t0 := terra
			for k in s.terre_di_gioco():
				if s.conta(k, "scossa") > 0 and s.conta_tipi(k, ["villaggio", "citta"]) > 0:
					terra = k
					_danno(2 * s.conta(k, "scossa"), {"pezzi": ["villaggio", "citta"]})
					m.rimuovi(s.pezzi_in(k, "scossa")[0]["id"])
					tolte.append(k)
			terra = t0
			s.mod_turno["scosse_tolte_" + spirito] = tolte
		"crollo_finale":
			var t0 := terra
			for k in s.mod_turno.get("scosse_tolte_" + spirito, []):
				terra = k
				op_danno_ciascuno(1)
			terra = t0
		# ---- Nature Incarnate: un Soffio di Tenebra lungo la Schiena
		"rapisci":
			var p := _primo(terra, op["pezzi"], ["citta", "villaggio", "esploratore"])
			if not p.is_empty():
				m.rapisci(p["id"])
		"emergi_dal_vento":
			for p0 in s.pezzi.values():
				if p0["tipo"] == "incarna" and p0.get("spirito", "") == spirito:
					m.sposta(p0["id"], terra)
					break
			if s.incarna_di(spirito) == "":
				m.aggiungi("incarna", terra, terra, spirito)
			m.aggiungi_paura(1)
			if s.invasori_in(terra).size() == 1:
				m.rapisci(s.invasori_in(terra)[0]["id"])
			else:
				var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
				for i in mini(2, vie.size()):
					var pz: Array = s.pezzi_in(terra, "villaggio") + s.pezzi_in(terra, "esploratore")
					if not pz.is_empty():
						m.sposta(pz[0]["id"], vie[i])
			spingi(["dahan"], 2, terra, true)
		"discordia_per_terrore":
			for i in s.livello_terrore():
				aggiungi_discordia(terra, Stato.INVASORI)
		"danno_incarna":
			var ki := s.incarna_di(spirito)
			if ki != "":
				var t0 := terra
				terra = ki
				_danno(int(op.get("n", 1)), {})
				terra = t0
		"incarna_nel_buio":
			var ki := s.incarna_di(spirito)
			if ki != "":
				var l := s.invasori_in(ki)
				if not l.is_empty():
					l.sort_custom(func(a, b): return s.danno_di(a["tipo"]) > s.danno_di(b["tipo"]))
					m.rapisci(l[0]["id"])
				for p0 in s.pezzi.values():
					if p0["tipo"] == "incarna" and p0.get("spirito", "") == spirito:
						m.rimuovi(p0["id"])
						break
		"paura_buio":
			var n := 0
			for t in s.buio:
				if t in Stato.INVASORI:
					n += 1
			m.aggiungi_paura(mini(4, n))
		"peggiora_buio":
			for i in mini(int(op.get("n", 1)), s.buio.size()):
				var idx := -1
				for j in s.buio.size():
					if s.buio[j] in Stato.INVASORI and (idx < 0 or s.danno_di(s.buio[j]) > s.danno_di(s.buio[idx])):
						idx = j
				if idx < 0:
					break
				match s.buio[idx]:
					"citta": s.buio[idx] = "villaggio"
					"villaggio": s.buio[idx] = "esploratore"
					_: s.buio.remove_at(idx)
		"bestia_mia_terra":
			var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return not s.e_oceano(k))
			if not mie.is_empty():
				mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				m.aggiungi("bestia", mie[0], mie[0])
		# ---- Nature Incarnate: la Voce Errante
		"spingi_incarna":
			spingi_incarna(int(op.get("paura", 0)))
		"potenzia_incarna":
			s.spiriti[spirito]["incarna_potenziata"] = true
			if s.incarna_di(spirito) != "":
				m.effetto("potenziamento", s.incarna_di(spirito), ["aria"])
		"discordia_fuori_devastazione":
			s.salta[terra + "#discordia_fuori"] = 1
		"tocco_tumulto":
			for chi in [_destinatario(), spirito]:
				var sc: Dictionary = s.spiriti[chi]
				if int(sc["energia"]) >= 2:
					m.energia(chi, -1)
				elif sc["mano"].size() > 3:
					var peggiore: String = sc["mano"][0]
					for c in sc["mano"]:
						if int(Dati.poteri[c]["costo"]) < int(Dati.poteri[peggiore]["costo"]):
							peggiore = c
					sc["mano"].erase(peggiore)
					sc["scarti"].append(peggiore)
				else:
					continue
				if s.mazzo_minori.is_empty():
					s.mazzo_minori.append_array(s.scarti_minori)
					s.scarti_minori.clear()
				if not s.mazzo_minori.is_empty():
					var nuova: String = s.mazzo_minori.pop_front()
					sc["scarti"].append(nuova)
					m.messaggio("carta_guadagnata", {"spirito": chi, "carta": nuova})
		"torci_percezioni":
			var l := s.invasori_in(terra)
			if l.is_empty():
				return
			l.sort_custom(func(a, b): return s.danno_di(a["tipo"]) > s.danno_di(b["tipo"]))
			var bersaglio: Dictionary = l[0]
			for x in l:
				if x["tipo"] == "villaggio":
					bersaglio = x
					break
			m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia", "terra": terra, "id": bersaglio["id"], "elementi": ["aria"]}))
			if bersaglio["tipo"] in ["esploratore", "villaggio"]:
				var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
				if not vie.is_empty():
					vie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
					m.sposta(bersaglio["id"], vie[0])
		"paura_per_elemento":
			m.aggiungi_paura(int(s.elementi(spirito).get(op["el"], 0)))
		"danno_discordia_per_sole":
			var resta := int(s.elementi(spirito).get("sole", 0))
			for p in s.invasori_in(terra):
				if resta <= 0:
					break
				if s.discordia_di(p) > 0:
					var colpi := mini(resta, s.salute_residua(p))
					resta -= colpi
					_danno_pezzo(p, colpi)
		"distruggi_discordia_coppie":
			var el := s.elementi(spirito)
			var n := mini(int(el.get("sole", 0)), int(el.get("luna", 0)))
			for p in s.invasori_in(terra):
				if n <= 0:
					break
				if s.discordia_di(p) > 0:
					_distruggi_pezzo(p)
					n -= 1
		# ---- Nature Incarnate: lo Sguardo Implacabile del Sole
		"salta_devasta":
			_salta(terra, "devasta")
		"raggi_concentrati":
			var resta := 3
			var fonti: Array = s.terre_con_presenza(spirito).filter(func(k): return k != terra)
			fonti.sort_custom(func(a, b): return s.presenza_di(spirito, a) > s.presenza_di(spirito, b))
			var aride := false
			for k in fonti:
				if resta <= 0:
					break
				for pz in s.pezzi_in(k, "presenza"):
					if pz["spirito"] == spirito and resta > 0 and s.presenza_di(spirito, k) > 1:
						m.sposta(pz["id"], terra)
						resta -= 1
				if not aride and s.conta(k, "terre_aride") > 0 and resta < 3:
					m.sposta(s.pezzi_in(k, "terre_aride")[0]["id"], terra)
					aride = true
		"convergenza":
			var origini: Array = s.entro([terra], 1).filter(func(k): return k != terra and s.e_luogo_sacro(spirito, k))
			origini.sort_custom(func(a, b): return s.presenza_di(spirito, a) > s.presenza_di(spirito, b))
			if not origini.is_empty():
				for pz in s.pezzi_in(origini[0], "presenza"):
					if pz["spirito"] == spirito:
						m.sposta(pz["id"], terra)
		"flagello_senza_cascata":
			if s.mod_turno.get("armonia_luna_" + spirito, false) and s.presenze_sull_isola(spirito) > 3:
				m.distruggi_una_presenza(spirito)
			else:
				m.aggiungi_flagello(terra, false)
		"paura_se_distrutti":
			var tot := 0
			for t in distrutti:
				if t in Stato.INVASORI:
					tot += int(distrutti[t])
			if tot > 0:
				m.aggiungi_paura(int(op.get("n", 3)))
		"danno_per_mia_presenza":
			_danno(s.presenza_di(spirito, terra), {})
		"armonia":
			s.mod_turno["armonia_%s_%s" % [op["tipo"], spirito]] = true
		"armonia_presenza", "armonia_energia":
			var altri: Array = s.ordine_spiriti.filter(func(x): return x != spirito)
			if altri.is_empty():
				return
			altri.sort_custom(func(a, b): return int(s.spiriti[a]["presenza_distrutta"]) > int(s.spiriti[b]["presenza_distrutta"]))
			var chi: String = s.mod_turno.get("armonia_scelto_" + spirito, altri[0])
			s.mod_turno["armonia_scelto_" + spirito] = chi
			if op["id"] == "armonia_presenza":
				if int(s.spiriti[chi]["presenza_distrutta"]) > 0:
					var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return not s.e_oceano(k))
					if not mie.is_empty():
						aggiungi_presenza_da_traccia(chi, mie[0], "distrutta")
			else:
				var dono := mini(3, int(s.spiriti[spirito]["energia"]) - 2)
				if dono > 0:
					m.energia(spirito, -dono)
					m.energia(chi, dono)
		# ---- Nature Incarnate: il Colosso dagli Occhi di Brace
		"intimidazione":
			var ki := s.incarna_di(spirito)
			var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a) and a != ki)
			if not vie.is_empty():
				vie.sort_custom(func(a, b): return s.conta(a, "dahan") * 2 - s.conta(a, "presenza") > s.conta(b, "dahan") * 2 - s.conta(b, "presenza"))
				for i in 2:
					var pz: Array = s.pezzi_in(terra, "villaggio") + s.pezzi_in(terra, "esploratore")
					if pz.is_empty():
						break
					m.sposta(pz[0]["id"], vie[i % vie.size()])
		"radici_avvinghianti":
			for chi in [_destinatario(), spirito]:
				var sue: Array = s.terre_con_presenza(chi).filter(func(k): return not s.e_oceano(k) and s.conta(k, "selvaggio") == 0)
				if sue.is_empty():
					continue
				sue.sort_custom(func(a, b): return s.terre[a]["adiacenti"].filter(func(x): return s.ha_invasori(x)).size() > s.terre[b]["adiacenti"].filter(func(x): return s.ha_invasori(x)).size())
				m.aggiungi("selvaggio", sue[0], sue[0])
		"se_mia_presenza_aggiungi":
			if s.presenza_di(spirito, terra) > 0:
				m.aggiungi(op["pezzo"], terra, terra)
		"fuori_devastazione":
			s.salta[terra + "#fuori"] = int(s.salta.get(terra + "#fuori", 0)) + int(op.get("n", 1))
		# ---- Nature Incarnate: Radici Torreggianti della Giungla
		"fioritura":
			var entrambe: bool = op.get("entrambe", false)
			var fatta := false
			if s.conta(terra, "flagello") == 0:
				m.aggiungi("vitalita", terra, terra)
				fatta = true
			if (entrambe or not fatta) and not s.ha_invasori(terra):
				m.aggiungi("selvaggio", terra, terra)
		"dono_resiliente":
			var dest := _destinatario()
			if int(s.spiriti[dest]["presenza_distrutta"]) > 0:
				var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return not s.e_oceano(k))
				if not mie.is_empty():
					mie.sort_custom(func(a, b): return s.presenza_di(dest, a) < s.presenza_di(dest, b))
					aggiungi_presenza_da_traccia(dest, mie[0], "distrutta")
			s.spiriti[dest]["carte_da_guadagnare"].append("maggiore" if dest == spirito else "")
		"intreccia_destini":
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest).filter(func(k): return s.ha_invasori(k))
			if sue.is_empty():
				sue = s.terre_con_presenza(dest)
			if not sue.is_empty():
				var tutte := func(k: String) -> int: return s.conta(k, "presenza")
				sue.sort_custom(func(a, b): return s.invasori_in(a).size() * 2 + tutte.call(a) > s.invasori_in(b).size() * 2 + tutte.call(b))
				m.difendi(sue[0], 2 * s.conta(sue[0], "presenza"))
		"boschetto_radioso":
			var vicini: bool = s.ha_invasori(terra) or s.terre[terra]["adiacenti"].any(func(a): return s.ha_invasori(a))
			if vicini:
				m.aggiungi_paura(2)
				_apparizioni(terra, 2)
			var terrore := s.livello_terrore()
			var adiacenti: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.ha_invasori(a))
			adiacenti.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			for k in [terra] + adiacenti.slice(0, 1):
				for tipo in ["citta", "villaggio", "esploratore"]:
					if s.salute_di(tipo) <= terrore and s.conta(k, tipo) > 0:
						m.rimuovi(s.pezzi_in(k, tipo)[0]["id"])
						break
		# ---- Nature Incarnate: la Veglia del Focolare
		"vigilanza":
			var origini: Array = s.entro([terra], 1).filter(func(k): return s.presenza_di(spirito, k) > 0 and s.conta(k, "dahan") > 0)
			var n := 0
			for k in origini:
				n = maxi(n, s.conta(k, "dahan"))
			spingi(["esploratore", "villaggio"], n, terra, true)
		"favori_storie":
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest).filter(func(k): return not s.e_oceano(k))
			if not sue.is_empty():
				var vicini := func(k: String) -> int:
					var n := 0
					for a in s.terre[k]["adiacenti"]:
						n += s.conta(a, "dahan")
					return n + s.invasori_in(k).size()
				sue.sort_custom(func(a, b): return vicini.call(a) > vicini.call(b))
				var t0 := terra
				terra = sue[0]
				raduna(["dahan"], 3, terra, true)
				terra = t0
			var tot := 0
			for k in s.terre_con_presenza(dest):
				tot += s.conta(k, "dahan")
			if tot >= 3:
				m.energia(dest, 1)
				s.spiriti[dest]["recuperi_extra"] = int(s.spiriti[dest]["recuperi_extra"]) + 1
		"dahan_superano_edifici_paura":
			if s.conta(terra, "dahan") > s.conta_tipi(terra, ["villaggio", "citta"]):
				m.aggiungi_paura(1)
		"dahan_prima":
			var k: String = s.mod_turno.get("dahan_prima_terra", "")
			if k == "":
				var dev: Array = []
				if s.slot_devasta != "":
					for t in Partita.terreni_carta(s.slot_devasta):
						dev.append_array(s.terre_di_terreno(t))
				var mie: Array = s.terre_con_presenza(spirito).filter(func(x): return s.conta(x, "dahan") > 0 and not s.e_oceano(x))
				mie.sort_custom(func(a, b): return (100 if a in dev else 0) + s.invasori_in(a).size() > (100 if b in dev else 0) + s.invasori_in(b).size())
				if mie.is_empty():
					return
				k = mie[0]
				s.mod_turno["dahan_prima_terra"] = k
			s.salta[k + "#dahan_prima"] = int(s.salta.get(k + "#dahan_prima", 0)) + int(op.get("n", 1))
			m.effetto("vigilanza", k, ["sole"])
		"dahan_prima_ovunque":
			for k in s.terre_con_presenza(spirito):
				s.salta[k + "#dahan_prima"] = 99
		"raduna_dahan_dalle_mie":
			var resta := int(op.get("n", 2))
			for a in s.terre[terra]["adiacenti"]:
				if s.presenza_di(spirito, a) == 0:
					continue
				for pz in s.pezzi_in(a, "dahan"):
					if resta > 0:
						m.sposta(pz["id"], terra)
						resta -= 1
		"veglia_arrivi":
			_salta(terra, "veglia")
		# ---- Nature Incarnate: Poteri Maggiori
		"patto_dalle_tracce":
			_flag.append("patto_traccia")
		"patto_sentieri":
			_paga_patto(1, 1)
			if not terra in s.sentieri:
				s.sentieri.append(terra)
			var altre: Array = s.terre_di_gioco().filter(func(k): return k != terra and not k in s.sentieri and s.conta(k, "dahan") >= 2)
			altre.sort_custom(func(a, b): return s.conta(a, "dahan") > s.conta(b, "dahan"))
			if not altre.is_empty():
				s.sentieri.append(altre[0])
				m.effetto("sentieri", altre[0], ["aria", "acqua"])
		"cielo_incandescente":
			# lo Spirito bersaglio (e chi lo usa) gioca 1 carta in più pagandola, 2 Poteri diventano Veloci, 3 Danni in una sua terra
			for chi in ([_destinatario(), spirito] if _destinatario() != spirito else [spirito]):
				var sc: Dictionary = s.spiriti[chi]
				sc["gioca_subito"] = int(sc.get("gioca_subito", 0)) + 1
				sc["lente_come_veloci"] = int(sc["lente_come_veloci"]) + 2
				var sue: Array = s.terre_con_presenza(chi).filter(func(k): return s.ha_invasori(k))
				if not sue.is_empty():
					sue.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
					var t0 := terra
					terra = sue[0]
					m.effetto("fuoco", terra, ["sole", "fuoco"])
					_danno(3, {})
					terra = t0
		"salta_quattro_terre":
			var piene: Array = s.terre_di_gioco().filter(func(k): return s.ha_invasori(k))
			piene.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			for k in piene.slice(0, 4):
				_salta(k, "devasta" if s.invasori_in(k).size() >= 2 else "costruisci")
		"artigli_rossi":
			var b := s.conta(terra, "bestia")
			var k := b
			for p in s.invasori_in(terra):
				if k <= 0:
					break
				_danno_pezzo(p, 1)
				k -= 1
			spingi(["esploratore", "villaggio"], b, terra, true)
		"frammenti_risparmia":
			_flag.append("frammenti_risparmia")
		"frammenti_passato":
			var risparmia := "frammenti_risparmia" in _flag
			m.effetto("tempo", terra, ["sole", "luna"])
			for p in s.pezzi.values().filter(func(x): return x["terra"] == terra):
				if risparmia and p["tipo"] in ["dahan", "presenza"] + Stato.SEGNALINI:
					continue
				m.rimuovi(p["id"])
			var lett: String = s.terre[terra]["isola"]
			var num := int(terra.substr(lett.length()))
			if Dati.isole.has(lett):
				for t in Dati.isole[lett]["terre"]:
					if int(t["n"]) != num:
						continue
					for pezzo in t["preparazione"]:
						if risparmia and (pezzo in Stato.INVASORI or pezzo == "flagello" or pezzo in ["dahan"]):
							continue
						m.aggiungi(pezzo, terra, terra)
		"liberare_terre":
			# ogni Dahan toglie fino a 3 Salute di Invasori
			for d in s.conta(terra, "dahan"):
				var budget := 3
				for tipo in ["citta", "villaggio", "esploratore", "esploratore", "esploratore"]:
					var sal: int = {"citta": 3, "villaggio": 2, "esploratore": 1}[tipo]
					if sal <= budget and s.conta(terra, tipo) > 0:
						m.rimuovi(s.pezzi_in(terra, tipo)[0]["id"])
						budget -= sal
				if not s.ha_invasori(terra):
					break
		"liberare_terre_extra":
			if s.conta(terra, "dahan") > 0:
				var con_f: Array = s.entro([terra], 1).filter(func(k): return s.conta(k, "flagello") > 0)
				if not con_f.is_empty():
					m.rimuovi(s.pezzi_in(con_f[0], "flagello")[0]["id"])
				var vicine: Array = s.entro([terra], 1).filter(func(k): return s.ha_invasori(k))
				vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				if not vicine.is_empty():
					for tipo in ["esploratore", "villaggio", "citta"]:
						if s.conta(vicine[0], tipo) > 0:
							m.rimuovi(s.pezzi_in(vicine[0], tipo)[0]["id"])
		"navi_della_peste":
			var coste: Array = s.terre_di_gioco().filter(func(k): return k != terra and s.terre[k]["costiera"] and not s.e_oceano(k))
			coste.sort_custom(func(a, b): return s.conta_tipi(a, ["villaggio", "citta"]) > s.conta_tipi(b, ["villaggio", "citta"]))
			for i in mini(4, coste.size()):
				m.aggiungi("malattia", coste[i], terra)
		"sottobosco_respinge":
			for k in s.entro([terra], 1):
				if s.conta(k, "vitalita") == 0 or s.e_oceano(k):
					continue
				var verso: Array = s.terre[k]["adiacenti"].filter(func(a): return not s.e_oceano(a) and s.conta(a, "vitalita") == 0)
				if verso.is_empty():
					continue
				verso.sort_custom(func(a, b): return s.conta(a, "presenza") < s.conta(b, "presenza"))
				for tipo in ["esploratore", "villaggio"]:
					if s.conta(k, tipo) > 0:
						m.sposta(s.pezzi_in(k, tipo)[0]["id"], verso[0])
		"danno_adiacenti_edifici":
			var zone: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
			if op.get("anche_qui", false):
				zone.append(terra)
			var resta := int(op.get("n", 6))
			var t0 := terra
			while resta > 0:
				var migliore := ""
				var sal_m := 0
				for k in zone:
					var sal := 0
					for p in s.invasori_in(k):
						if p["tipo"] in ["villaggio", "citta"]:
							sal += s.salute_residua(p)
					if sal > sal_m:
						migliore = k
						sal_m = sal
				if migliore == "":
					break
				terra = migliore
				m.effetto("terremoto", terra, ["terra"])
				_danno(mini(resta, sal_m), {"pezzi": ["villaggio", "citta"]})
				resta -= mini(resta, sal_m)
				zone.erase(migliore)
			terra = t0
		"echi_di_maesta":
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest).filter(func(k): return not s.e_oceano(k))
			if sue.is_empty():
				return
			var minaccia := func(k: String) -> int:
				var n := 0
				for x in s.entro([k], 1):
					n += s.invasori_in(x).size()
				return n
			sue.sort_custom(func(a, b): return minaccia.call(a) > minaccia.call(b))
			var centro: String = sue[0]
			m.difendi(centro, 3)
			for a in s.terre[centro]["adiacenti"]:
				if s.e_oceano(a):
					continue
				m.difendi(a, 3)
				m.aggiungi("vitalita", a, centro)
				if s.ha_invasori(a):
					_salta(a, "devasta" if s.invasori_in(a).size() >= 2 else "costruisci")
		"echi_recupera":
			var sd: Dictionary = s.spiriti[_destinatario()]
			if not sd["scarti"].is_empty():
				var migliore: String = sd["scarti"][0]
				for c in sd["scarti"]:
					if int(Dati.poteri[c]["costo"]) > int(Dati.poteri[migliore]["costo"]):
						migliore = c
				sd["scarti"].erase(migliore)
				sd["mano"].append(migliore)
				sd["gioca_subito"] = int(sd.get("gioca_subito", 0)) + 1
		"sacrificio_dalla_traccia":
			s.spiriti[_destinatario()]["carte_da_guadagnare"].append("minore_gioca")
		"sacrificio_trasformante":
			var dest := _destinatario()
			var sull_isola := s.presenze_sull_isola(dest)
			var quante := 2 if sull_isola >= 6 else (1 if sull_isola >= 3 else 0)
			for i in quante:
				m.distruggi_una_presenza(dest)
				s.spiriti[dest]["carte_da_guadagnare"].append("minore_gioca")
		"bestia_di_pietra_marcata":
			_flag.append("pietra_marcata")
		"bestia_di_pietra":
			s.bestie_pietra.append({"terra": terra, "turno": s.turno, "marcata": "pietra_marcata" in _flag, "id": -1})
			m.effetto("terremoto", terra, ["terra", "animale"])
		# ---- Jagged Earth: La Luce delle Stelle Cerca la sua Forma
		"reimmaginare":
			# lo Spirito bersaglio Dimentica la carta meno costosa (scarti o mano) per guadagnare 2 Poteri Minori
			var dest := _destinatario()
			var sd: Dictionary = s.spiriti[dest]
			var pool: Array = sd["scarti"] if not sd["scarti"].is_empty() else sd["mano"]
			if pool.size() > 0 and sd["mano"].size() + sd["scarti"].size() > 4:
				var peggiore: String = pool[0]
				for c in pool:
					if int(Dati.poteri[c]["costo"]) < int(Dati.poteri[peggiore]["costo"]):
						peggiore = c
				pool.erase(peggiore)
				sd["dimenticate"].append(peggiore)
				sd["carte_da_guadagnare"].append("minore")
				sd["carte_da_guadagnare"].append("minore")
			if dest != spirito:
				m.energia(dest, 1)
		"luce_stelle":
			s.spiriti[spirito]["recuperi_extra"] += 2
		"pace_notte":
			if s.livello_terrore() == 1:
				_salta(terra, "devasta")
		"recupera_una_carta":
			var sd2: Dictionary = s.spiriti[spirito]
			if not sd2["scarti"].is_empty():
				var migliore: String = sd2["scarti"][0]
				for c in sd2["scarti"]:
					if int(Dati.poteri[c]["costo"]) > int(Dati.poteri[migliore]["costo"]):
						migliore = c
				sd2["scarti"].erase(migliore)
				sd2["mano"].append(migliore)
		"carta_spirito_presente":
			# uno Spirito con Presenza nella terra bersaglio guadagna una carta Potere
			var chi := spirito
			for x in s.ordine_spiriti:
				if x != spirito and s.presenza_di(x, terra) > 0:
					chi = x
					break
			if s.presenza_di(chi, terra) > 0 or chi == spirito:
				s.spiriti[chi]["carte_da_guadagnare"].append("minore")
		# ---- Jagged Earth: Memoria Mutevole delle Ere
		"prepara_elemento":
			var sp2: Dictionary = s.spiriti[spirito]
			if not sp2.has("preparati"):
				sp2["preparati"] = {}
			for i in int(op.get("n", 1)):
				var e := s.elemento_da_preparare(spirito)
				sp2["preparati"][e] = int(sp2["preparati"].get(e, 0)) + 1
		"insegnamenti_elementali":
			# fino a 3 segnalini preparati diventano Elementi dello Spirito bersaglio (quelli che gli servono di più)
			var prep: Dictionary = s.spiriti[spirito].get("preparati", {})
			var dest := _destinatario()
			for i in 3:
				var e := s.elemento_da_preparare(dest)
				if int(prep.get(e, 0)) <= 0:
					var altri: Array = prep.keys().filter(func(k): return int(prep[k]) > 0)
					if altri.is_empty():
						break
					e = altri[0]
				if dest == spirito and i >= 1:
					break
				prep[e] = int(prep[e]) - 1
				s.spiriti[dest]["elementi_extra"][e] = int(s.spiriti[dest]["elementi_extra"].get(e, 0)) + 1
		"difesa_scarti_invasori":
			m.difendi(terra, 2 * s.scarti_invasori.size())
		# ---- Jagged Earth: Giorni Spezzati Squarciano il Cielo
		"paga_tempo":
			# il Tempo si spende quando si risolve il Potere; senza Tempo il Potere non fa nulla
			if op.get("facoltativo", false) and int(s.spiriti[spirito].get("tempo", 0)) <= 2:
				return
			if s.spendi_tempo(spirito, int(op.get("n", 1))):
				esegui(op["eff"])
		"stasi_assoluta":
			_salta(terra, "tutte")
			_salta(terra, "isolata")
			_salta(terra, "dahan_protetti")
			_salta(terra, "blocca_flagello")
		"arco_degli_anni":
			if not s.ha_invasori(terra) and s.conta(terra, "dahan") == 0:
				var p := _primo(terra, ["flagello"])
				if not p.is_empty():
					m.rimuovi(p["id"])
			elif s.ha_invasori(terra) and s.conta(terra, "dahan") >= 2 * s.invasori_in(terra).size():
				# solo se i Dahan reggono l'urto: Costruiscono, poi Devastano
				m.costruisci_terra(terra)
				m.devasta_terra(terra)
			if s.conta(terra, "dahan") > 0:
				m.aggiungi("dahan", terra, terra)
				spingi(["dahan"], 2, terra, true)
		"tempo_di_lato":
			var mie: Array = s.terre_con_presenza(spirito)
			if mie.size() >= 2:
				mie.sort_custom(func(a, b): return s.presenza_di(spirito, a) > s.presenza_di(spirito, b))
				var da: String = mie[0]
				var verso: String = mie.filter(func(k): return s.terre[k]["isola"] != s.terre[da]["isola"]).front() if mie.any(func(k): return s.terre[k]["isola"] != s.terre[da]["isola"]) else mie[1]
				for p in s.pezzi_in(da, "presenza"):
					if p["spirito"] == spirito:
						m.sposta(p["id"], verso)
						break
				# sulla plancia di partenza gli Invasori fanno un'azione in meno: qui saltano l'Esplorazione
				for k in s.terre_di_gioco():
					if s.terre[k]["isola"] == s.terre[da]["isola"]:
						_salta(k, "esplora")
		"passato_ritorna":
			var nn := s.ordine_spiriti.size()
			if int(s.spiriti[spirito].get("tempo", 0)) >= nn and int(s.spiriti[spirito]["energia"]) >= nn and not s.mazzo_invasori.is_empty() and not s.scarti_invasori.is_empty():
				var cima: String = s.mazzo_invasori[0]
				var fc := Partita._fase_carta_statica(cima)
				var cand: Array = s.scarti_invasori.filter(func(c): return absi(Partita._fase_carta_statica(c) - fc) <= 1)
				if not cand.is_empty():
					s.spendi_tempo(spirito, nn)
					m.energia(spirito, -nn)
					var vecchia: String = cand[cand.size() - 1]
					s.scarti_invasori.erase(vecchia)
					s.scarti_invasori.append(cima)
					s.mazzo_invasori[0] = vecchia
		"giocata_extra_dest":
			s.spiriti[_destinatario()]["giocate_extra"] += 1
		"visioni_futuro":
			# guarda la prima carta Invasore: se esplora terre dove ci sono più Invasori o Presenze, la manda giù
			if s.mazzo_invasori.size() >= 2:
				var peso := func(c: String) -> int:
					var t := Partita.terreni_carta(c)
					var n := 0
					for k in s.terre_di_gioco():
						if s.terre[k]["terreno"] in t or ("costiera" in t and s.terre[k]["costiera"]):
							n += s.invasori_in(k).size() + s.conta(k, "presenza")
					return n
				if int(peso.call(s.mazzo_invasori[0])) > int(peso.call(s.mazzo_invasori[1])):
					var c0: String = s.mazzo_invasori.pop_front()
					if op.get("fondo", false):
						s.mazzo_invasori.append(c0)
					else:
						s.mazzo_invasori.insert(1, c0)
		# ---- Jagged Earth: Molte Menti si Muovono come Una
		"marea_orrenda":
			var tolti := 0
			for p in s.pezzi_in(terra, "bestia").slice(0, s.conta(terra, "bestia") / 2):
				m.rimuovi(p["id"])
				tolti += 1
			m.aggiungi_paura(2 * tolti)
			if tolti > 0:
				_salta(terra, "devasta")
			if tolti > 1:
				_salta(terra, "costruisci")
			if tolti > 2:
				_salta(terra, "esplora")
		"difesa_presenze_dest":
			var dest := _destinatario()
			for k in s.terre_con_presenza(dest):
				m.difendi(k, s.presenza_di(dest, k))
		"guida_ali":
			var p := _primo(terra, ["bestia"])
			if not p.is_empty():
				var mete: Array = s.entro([terra], 2).filter(func(k): return k != terra and not s.e_oceano(k) and s.ha_invasori(k))
				mete.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				if not mete.is_empty():
					var dah: Array = s.pezzi_in(terra, "dahan").slice(0, 2)
					m.applica(Evento.new(Evento.Tipo.SPOSTA, {"id": p["id"], "da": terra, "verso": mete[0], "tipo": "bestia"}))
					for d2 in dah:
						m.applica(Evento.new(Evento.Tipo.SPOSTA, {"id": d2["id"], "da": terra, "verso": mete[0], "tipo": "dahan"}))
		"inseguimento":
			spingi(["villaggio", "esploratore"], maxi(0, _bestie(terra) - 1), terra)
		"assalire_confondere":
			var b := _bestie(terra)
			var lv := [[{"aria": 4, "terra": 1, "animale": 5}, 5, 6, 10], [{"aria": 3, "animale": 4}, 4, 4, 7], [{"aria": 2, "animale": 3}, 3, 3, 4], [{"aria": 1, "animale": 2}, 2, 2, 2]]
			for l in lv:
				if b >= int(l[1]) and s.soddisfa(spirito, l[0]):
					m.aggiungi_paura(int(l[2]))
					m.difendi(terra, int(l[3]))
					break
		# ---- Jagged Earth: Vendetta come una Peste Ardente
		"epidemia":
			var per := 0
			for lv in [{"fuoco": 1, "animale": 3}, {"fuoco": 2, "acqua": 1, "animale": 4}, {"fuoco": 3, "acqua": 3, "animale": 5}]:
				if s.soddisfa(spirito, lv):
					per += 1
			var mal := s.conta(terra, "malattia")
			_danno(per * mal, {})
			m.danneggia_dahan(terra, per * mal, "epidemia")
			if per >= 3:
				m.aggiungi_paura(mini(5, mal))
				var p := _primo(terra, ["malattia"])
				if not p.is_empty():
					m.rimuovi(p["id"])
		"vendetta_selvaggia":
			var d2 := 1
			if s.soddisfa(spirito, {"fuoco": 4, "animale": 2}):
				d2 += 2
			if s.soddisfa(spirito, {"fuoco": 5, "aria": 2, "animale": 2}):
				d2 += 3
			_danno(d2, {})
		"vendetta_ardente":
			var dest := _destinatario()
			if int(s.spiriti[dest]["presenza_distrutta"]) > 0:
				s.spiriti[dest]["presenza_distrutta"] -= 1
				var sue: Array = s.terre_con_presenza(dest).filter(func(k): return s.ha_invasori(k))
				sue.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				if not sue.is_empty():
					terra = sue[0]
					m.aggiungi_paura(1)
					_danno(1, {})
		"portatori_peste":
			var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
			vie.sort_custom(func(a, b): return s.conta_tipi(a, ["villaggio", "citta"]) > s.conta_tipi(b, ["villaggio", "citta"]))
			if not vie.is_empty():
				for i in 2 * s.conta(terra, "malattia"):
					var p := _primo(terra, ["villaggio", "esploratore", "dahan"])
					if p.is_empty():
						break
					var dest_t: String = vie[i % vie.size()]
					m.sposta(p["id"], dest_t)
					# una Malattia può muoversi con il pezzo Spinto (verso Villaggi e Città)
					var mal := _primo(terra, ["malattia"])
					if not mal.is_empty() and p["tipo"] != "dahan" and s.conta(dest_t, "malattia") == 0:
						m.sposta(mal["id"], dest_t)
		# ---- Jagged Earth: Coltre di Nebbia Silenziosa
		"presenza_sfuggente":
			_salta(terra, "presenza_sfuggente")
		"raccogli_altra_presenza":
			for a in s.terre[terra]["adiacenti"]:
				var fatto := false
				for p in s.pezzi_in(a, "presenza"):
					if p["spirito"] != spirito and s.presenza_di(p["spirito"], a) > 1:
						m.sposta(p["id"], terra)
						fatto = true
						break
				if fatto:
					break
		"danno_distinti_vicini":
			var n := 0
			for a in s.terre[terra]["adiacenti"]:
				if s.presenza_di(spirito, a) > 0:
					n += 1
			var colpiti := 0
			for p in s.invasori_in(terra):
				if colpiti >= n:
					break
				_danno_pezzo(p, 1)
				colpiti += 1
		"danneggiati_inerti":
			s.salta[terra + "#inerti"] = int(op.get("n", 3))
		# ---- Jagged Earth: Briccone Ghignante che Semina Guai
		"aizza_folla":
			var p := {}
			for x in s.invasori_in(terra):
				if s.discordia_di(x) > 0:
					p = x
					break
			if not p.is_empty():
				var prima := s.invasori_in(terra).size()
				var forza := s.danno_di(p["tipo"])
				for x in s.invasori_in(terra):
					if forza <= 0 or x["id"] == p["id"]:
						continue
					var colpo := mini(forza, s.salute_residua(x))
					_danno_pezzo(x, colpo)
					forza -= colpo
				m.aggiungi_paura(prima - s.invasori_in(terra).size())
		"incendio_entusiasta":
			if s.mazzo_minori.is_empty():
				s.mazzo_minori.append_array(s.scarti_minori)
				s.scarti_minori.clear()
				s.mazzo_minori.shuffle()
			if not s.mazzo_minori.is_empty():
				var c: String = s.mazzo_minori.pop_front()
				s.scarti_minori.append(c)
				m.messaggio("carta_scartata", {"carta": c})
				if "fuoco" in Dati.poteri[c]["elementi"]:
					m.aggiungi_paura(1)
					_danno(2, {})
					m.aggiungi_flagello(terra)
		"tigri_inattese":
			var con: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.conta(a, "bestia") > 0)
			if not con.is_empty():
				m.sposta(s.pezzi_in(con[0], "bestia")[0]["id"], terra)
				spingi(["esploratore"], 1, terra)
			else:
				m.aggiungi("bestia", terra, terra)
		"vediamo", "vediamo_tieni":
			if op["id"] == "vediamo_tieni":
				# Dimentica la carta più debole per tenere in mano il Potere appena usato e guadagnare 1 Energia
				var usata: String = s.spiriti[spirito].get("vediamo_ultima", "")
				var sp2: Dictionary = s.spiriti[spirito]
				var pool: Array = sp2["scarti"] + sp2["mano"]
				if usata != "" and not pool.is_empty():
					pool.sort_custom(func(a, b): return int(Dati.poteri[a]["costo"]) < int(Dati.poteri[b]["costo"]))
					var via: String = pool[0]
					sp2["scarti"].erase(via)
					sp2["mano"].erase(via)
					sp2["dimenticate"].append(via)
					s.scarti_minori.erase(usata)
					sp2["mano"].append(usata)
					m.energia(spirito, 1)
				return
			# scarta Poteri Minori finché uno bersaglia una terra; i suoi effetti valgono qui, «fino a» al massimo e «oppure» come «e»
			var trovata := ""
			for i in 20:
				if s.mazzo_minori.is_empty():
					s.mazzo_minori.append_array(s.scarti_minori)
					s.scarti_minori.clear()
					s.mazzo_minori.shuffle()
				if s.mazzo_minori.is_empty():
					break
				var c: String = s.mazzo_minori.pop_front()
				s.scarti_minori.append(c)
				if Dati.poteri[c].get("gittata") != null:
					trovata = c
					break
			if trovata != "":
				s.spiriti[spirito]["vediamo_ultima"] = trovata
				m.messaggio("vediamo", {"carta": trovata})
				_flag.append("senza_pulizia")
				esegui(_tutte_le_opzioni(Dati.poteri[trovata]["effetti"]))
				_flag.erase("senza_pulizia")
		"botte":
			if s.soddisfa(spirito, {"sole": 3}) or s.soddisfa(spirito, {"fuoco": 3}):
				var inv := _primo(terra, ["citta", "villaggio", "esploratore"])
				if not inv.is_empty() and s.conta(terra, "dahan") > 0:
					var forza := s.danno_di(inv["tipo"])
					m.danneggia_dahan(terra, forza, "botte")
					_danno_pezzo(inv, 2)
		# ---- Jagged Earth: Richiamo delle Terre Selvagge Profonde
		"selvaggio_dest":
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest).filter(func(k): return not s.e_oceano(k))
			sue.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not sue.is_empty():
				m.aggiungi("selvaggio", sue[0], sue[0])
		"presenza_in_malattia":
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest).filter(func(k): return s.presenza_di(dest, k) > 1 and s.conta_tipi(k, ["villaggio", "citta"]) > 0)
			if not sue.is_empty():
				for p in s.pezzi_in(sue[0], "presenza"):
					if p["spirito"] == dest:
						m.rimuovi(p["id"])
						m.aggiungi("malattia", sue[0], sue[0])
						break
			else:
				m.energia(dest, 0)
		"inghiottiti":
			_danno(mini(5, s.conta(terra, "bestia") + s.conta(terra, "malattia") + s.conta(terra, "selvaggio") + s.conta(terra, "terre_aride")), {})
		"abbandona_societa":
			# Sostituisce un pezzo con Esploratori e li Raduna nelle terre dello Spirito
			var tipo: String = op.get("tipo", "esploratore")
			var p := _primo(terra, [tipo])
			if p.is_empty() and tipo != "esploratore":
				p = _primo(terra, ["esploratore"])
			if not p.is_empty():
				var n := int(op.get("n", 1)) if p["tipo"] == tipo else 1
				var nuovi_prima := s.pezzi_in(terra, "esploratore").map(func(x): return x["id"])
				if p["tipo"] == "esploratore":
					m.rimuovi(p["id"])
					m.aggiungi("esploratore", terra, terra)
				else:
					m.sostituisci(p["id"], "esploratore", n)
				var nuovi: Array = s.pezzi_in(terra, "esploratore").filter(func(x): return not x["id"] in nuovi_prima)
				var mie: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.presenza_di(spirito, a) > 0)
				if s.presenza_di(spirito, terra) == 0 and not mie.is_empty():
					for x in nuovi:
						m.sposta(x["id"], mie[0])
			if s.conta_tipi(terra, ["villaggio", "citta"]) > 0:
				m.aggiungi_paura(1)
		"mai_piu_ritrovati":
			var prima := s.conta(terra, "esploratore")
			var segni := s.conta(terra, "terre_aride") + s.conta(terra, "bestia") + s.conta(terra, "malattia") + s.conta(terra, "selvaggio")
			for p in s.pezzi_in(terra, "esploratore").slice(0, 2 * segni):
				_distruggi_pezzo(p)
			var tolti := prima - s.conta(terra, "esploratore")
			distrutti["mai_piu"] = int(distrutti.get("mai_piu", 0)) + tolti
			if tolti >= 1:
				m.aggiungi_paura(1)
			if tolti >= 5:
				m.aggiungi_paura(1)
		"paura_esploratori_distrutti":
			if int(distrutti.get("mai_piu", 0)) == 0 and int(distrutti.get("esploratore", 0)) > 0:
				m.aggiungi_paura(1)
		# ---- Jagged Earth: Pietra dalla Sfida Incrollabile
		"flagello_in_scatola":
			var p := _primo(terra, ["flagello"])
			if not p.is_empty():
				m.applica(Evento.new(Evento.Tipo.RIMUOVI, {"id": p["id"], "tipo": "flagello", "terra": terra, "scatola": true}))
		"dahan_immutabili":
			_salta(terra, "dahan_protetti")
			_salta(terra, "dahan_fermi")
		"baluardo":
			s.mod_turno["baluardo_" + spirito] = int(op.get("costo", 2))
		"baluardo_presenze":
			s.mod_turno["baluardo_presenze_" + spirito] = true
		"spezzarsi":
			s.salta[terra + "#spezzarsi"] = maxi(int(s.salta.get(terra + "#spezzarsi", 0)), int(op.get("livello", 1)))
		"spezzarsi_altrove":
			# ripete il Potere su un'altra delle sue terre (quella con più Invasori)
			var lv := int(s.salta.get(terra + "#spezzarsi", 1))
			var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return k != terra and s.ha_invasori(k))
			mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not mie.is_empty():
				s.salta[mie[0] + "#spezzarsi"] = lv
		# ---- Jagged Earth: Vulcano che Torreggia
		"eruzione":
			# Distruggi X tue Presenze nella terra bersaglio; ogni livello chiede abbastanza Presenze distrutte.
			# Il Danno va sia agli Invasori sia ai Dahan. La IA sceglie la X più alta utile, lasciando almeno 1 Presenza.
			var qui := s.presenza_di(spirito, terra)
			# ne restano sempre almeno 3 sull'isola, e si erutta solo se ci sono Invasori da colpire
			var max_x := mini(qui, s.presenze_sull_isola(spirito) - 3)
			if not s.entro([terra], 1).any(func(k): return s.ha_invasori(k)):
				return
			var soglie_x := [[2, {"fuoco": 2, "terra": 2}], [4, {"fuoco": 3, "terra": 3}], [6, {"fuoco": 4, "aria": 2, "terra": 4}], [10, {"fuoco": 5, "aria": 3, "terra": 5}]]
			var x := 0
			for sx in soglie_x:
				if int(sx[0]) <= max_x and s.soddisfa(spirito, sx[1]):
					x = int(sx[0])
			if x < 2:
				return
			for i in x:
				for p in s.pezzi_in(terra, "presenza"):
					if p["spirito"] == spirito:
						m.distruggi(p["id"], "eruzione")
						break
			m.effetto("eruzione", terra, ["fuoco", "terra"])
			# livello 1: X Danni in una terra entro 1
			var vicine: Array = s.entro([terra], 1).filter(func(k): return not s.e_oceano(k))
			vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			var t0 := terra
			if not vicine.is_empty():
				terra = vicine[0]
				_danno(x, {})
				m.danneggia_dahan(terra, x, "eruzione")
				terra = t0
			if x >= 4 and s.soddisfa(spirito, soglie_x[1][1]):
				m.aggiungi_paura(x)
			if x >= 6 and s.soddisfa(spirito, soglie_x[2][1]):
				for k in s.entro([t0], 1):
					if not s.e_oceano(k):
						terra = k
						_danno(4, {})
						m.danneggia_dahan(k, 4, "eruzione")
				terra = t0
				m.aggiungi_flagello(t0, true, false)
			if x >= 10 and s.soddisfa(spirito, soglie_x[3][1]):
				for k in s.entro([t0], 2):
					if not s.e_oceano(k):
						terra = k
						_danno(4, {})
						m.danneggia_dahan(k, 4, "eruzione")
				terra = t0
				for a in s.terre[t0]["adiacenti"]:
					if not s.e_oceano(a) and s.conta(a, "flagello") == 0:
						m.aggiungi_flagello(a, false)
		"esaltazione":
			var fuochi := int(s.elementi(spirito).get("fuoco", 0))
			var dest := _destinatario()
			m.energia(dest, (fuochi + 1) / 2)
			m.energia(spirito, fuochi / 2)
			s.spiriti[dest]["gittata_extra"] += 1
		"pioggia_cenere":
			var libere: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a) and s.presenza_di(spirito, a) == 0)
			if not libere.is_empty():
				libere.sort_custom(func(a, b): return s.conta(a, "dahan") < s.conta(b, "dahan"))
				for t in [["dahan"], ["villaggio", "esploratore"]]:
					for i in 2:
						var p := _primo(terra, t)
						if not p.is_empty():
							m.sposta(p["id"], libere[i % libere.size()])
		"presenza_distrutta_qui":
			if int(s.spiriti[spirito]["presenza_distrutta"]) > 0:
				aggiungi_presenza_da_traccia(spirito, terra, "distrutta")
		"raccogli_presenze":
			var mossi := 0
			for k in s.terre_con_presenza(spirito):
				if k == terra:
					continue
				for p in s.pezzi_in(k, "presenza"):
					if mossi < int(op.get("n", 2)) and p["spirito"] == spirito and s.presenza_di(spirito, k) > 1:
						m.sposta(p["id"], terra)
						mossi += 1
		"presenze_alle_tracce":
			var spr: Dictionary = s.spiriti[spirito]
			for i in int(op.get("n", 2)):
				if int(spr["presenza_distrutta"]) <= 0:
					break
				spr["presenza_distrutta"] -= 1
				if int(spr["rivelate_energia"]) >= int(spr["rivelate_giocate"]) and int(spr["rivelate_energia"]) > 0:
					spr["rivelate_energia"] -= 1
				elif int(spr["rivelate_giocate"]) > 0:
					spr["rivelate_giocate"] -= 1
		# ---- Jagged Earth: Poteri Minori e Maggiori
		"sangue_predatori":
			_salta(terra, "predatori")
		"guardia":
			_salta(terra, "guardia")
		"no_cascata":
			_salta(terra, "no_cascata")
		"sabbie_mobili":
			_salta(terra, "sabbie_mobili")
		"non_guariscono":
			s.mod_turno["non_guariscono"] = true
		"elemento_io":
			_elementi_extra(spirito, 1)
		"giorni_gemelli":
			s.spiriti[_destinatario()]["ripeti_pagando"] += 1
			s.spiriti[spirito]["ripeti_pagando"] += 1
		"pericoli_diffusi":
			# un segnalino presente in una terra adiacente (la Malattia costa 1 Energia)
			var scelto := ""
			for t in ["terre_aride", "bestia", "selvaggio", "discordia", "malattia"]:
				var c := false
				for a in s.terre[terra]["adiacenti"]:
					if (t == "discordia" and s.conta_discordia(a) > 0) or (t != "discordia" and s.conta(a, t) > 0):
						c = true
				if c and (t != "malattia" or int(s.spiriti[spirito]["energia"]) >= 1):
					scelto = t
					break
			if scelto == "malattia":
				m.energia(spirito, -1)
			if scelto == "discordia":
				aggiungi_discordia(terra, Stato.INVASORI)
			elif scelto != "":
				m.aggiungi(scelto, terra, terra)
		"danno_meno_per_invasore":
			s.salta[terra + "#danno_extra"] = int(s.salta.get(terra + "#danno_extra", 0)) - s.invasori_in(terra).size()
		"dono_rinnovamento":
			var dest := _destinatario()
			var comuni: Array = s.terre_con_presenza(spirito).filter(func(k): return s.presenza_di(dest, k) > 0)
			comuni.sort_custom(func(a, b): return s.conta(a, "flagello") > s.conta(b, "flagello"))
			if not comuni.is_empty():
				var k: String = comuni[0]
				var p := _primo(k, ["flagello"])
				if not p.is_empty():
					m.rimuovi(p["id"])
				if int(s.spiriti[dest]["presenza_distrutta"]) > 0:
					aggiungi_presenza_da_traccia(dest, k, "distrutta")
		"urlo_malattia":
			var dest := _destinatario()
			var cand: Array = s.entro(s.terre_con_presenza(dest), 1).filter(func(k): return not s.e_oceano(k) and s.ha_invasori(k))
			cand.sort_custom(func(a, b): return s.conta_tipi(a, ["villaggio", "citta"]) > s.conta_tipi(b, ["villaggio", "citta"]))
			if not cand.is_empty():
				m.aggiungi("malattia", cand[0], cand[0])
		"ritorno_presenza":
			var lettera: String = s.terre[terra]["isola"]
			for x in [spirito] + s.ordine_spiriti:
				if int(s.spiriti[x]["presenza_distrutta"]) > 0 and s.terre_con_presenza(x).any(func(k): return s.terre[k]["isola"] == lettera):
					aggiungi_presenza_da_traccia(x, terra, "distrutta")
					break
		"correnti_spingi":
			var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a) and s.terre[a]["costiera"])
			var p := _primo(terra, ["villaggio", "esploratore"])
			if not vie.is_empty() and not p.is_empty():
				vie.sort_custom(func(a, b): return s.conta(a, "dahan") < s.conta(b, "dahan"))
				m.sposta(p["id"], vie[0])
		"correnti_dahan":
			var coste: Array = s.terre_di_gioco().filter(func(k): return k != terra and s.terre[k]["costiera"])
			if s.ha_invasori(terra):
				coste.sort_custom(func(a, b): return s.conta(a, "dahan") - s.invasori_in(a).size() > s.conta(b, "dahan") - s.invasori_in(b).size())
				if not coste.is_empty():
					for p in s.pezzi_in(coste[0], "dahan").slice(0, 2):
						m.sposta(p["id"], terra)
			elif s.conta(terra, "dahan") > 0:
				coste.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				if not coste.is_empty() and s.ha_invasori(coste[0]):
					for p in s.pezzi_in(terra, "dahan").slice(0, 2):
						m.sposta(p["id"], coste[0])
		"danno_adiacente":
			if terra == "":
				return
			var vicine: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.ha_invasori(a))
			vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not vicine.is_empty():
				var t0 := terra
				terra = vicine[0]
				_danno(int(op.get("n", 1)), {})
				terra = t0
		"terrore_follia":
			match s.livello_terrore():
				1: m.aggiungi_paura(3)
				2: m.aggiungi_paura(2)
				_: aggiungi_discordia(terra, Stato.INVASORI)
		"piangi_perduto":
			var tipi := 0
			for t in Stato.INVASORI:
				if s.conta(terra, t) > 0:
					tipi += 1
			m.aggiungi_paura(tipi)
			spingi(["villaggio", "esploratore"], s.conta(terra, "flagello"), terra, true)
		"orsi_adiacente":
			for a in s.terre[terra]["adiacenti"]:
				if s.conta(a, "bestia") > 0:
					var p := _primo(a, ["villaggio", "esploratore"])
					if not p.is_empty():
						_distruggi_pezzo(p)
						break
		"patti_potere":
			# una Presenza lascia il gioco (con la soglia: dalla traccia); da ora ogni Dahan entro 1 dà Difesa 1
			if not op.get("traccia", false):
				var mie: Array = s.terre_con_presenza(spirito)
				mie.sort_custom(func(a, b): return s.presenza_di(spirito, a) > s.presenza_di(spirito, b))
				if not mie.is_empty() and s.presenze_sull_isola(spirito) > 1:
					for p in s.pezzi_in(mie[0], "presenza"):
						if p["spirito"] == spirito:
							m.rimuovi(p["id"])
							break
			s.spiriti[spirito]["patti"] = int(s.spiriti[spirito].get("patti", 0)) + 1
		"vuoto_divorante":
			for a in s.terre[terra]["adiacenti"]:
				for t in ["esploratore", "villaggio", "citta", "dahan", "bestia"]:
					var p := _primo(a, [t])
					if not p.is_empty():
						m.sposta(p["id"], terra)
			m.aggiungi_paura(4)
			_danno(15, {})
			m.danneggia_dahan(terra, 5, "potere")
			for x in s.ordine_spiriti:
				if s.presenza_di(x, terra) > 0 and s.presenze_sull_isola(x) > 1:
					m.distruggi_una_presenza(x, terra)
			for p in s.pezzi_in(terra, "bestia").slice(0, 2):
				m.distruggi(p["id"], "potere")
		"rimuovi_salute":
			var budget := int(op.get("n", 3))
			for t in ["citta", "villaggio", "esploratore"]:
				for p in s.pezzi_in(terra, t):
					var h := s.salute_residua(p)
					if h <= budget:
						budget -= h
						m.rimuovi(p["id"])
		"angoscia":
			var prima := s.conta_tipi(terra, ["villaggio", "citta"])
			_danno(s.conta(terra, "flagello") * int(op.get("n", 1)), {})
			if s.conta_tipi(terra, ["villaggio", "citta"]) < prima:
				m.aggiungi_paura(5)
		"ossidiana":
			m.aggiungi("terre_aride", terra, terra)
			spingi(["dahan"], 99, terra, false)
			var volte := 2 if s.e_luogo_sacro(spirito, terra) else 1
			for i in volte:
				for p in s.invasori_in(terra):
					if s.pezzi.has(p["id"]):
						_danno_pezzo(p, 1)
		"ragni":
			m.aggiungi_paura(mini(4, s.conta(terra, "bestia")))
			# salta l'azione che fa più male: Devastazione se la terra sta per essere devastata, altrimenti Costruzione
			_salta(terra, "devasta" if s.ha_invasori(terra) and s.conta(terra, "dahan") + s.conta(terra, "presenza") > 0 else "costruisci")
		"terreno_di_caccia":
			s.mod_turno["caccia_" + spirito] = true
		"caccia_extra":
			var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return s.ha_invasori(k))
			mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not mie.is_empty():
				var t0 := terra
				terra = mie[0]
				m.aggiungi_paura(2)
				_danno(2, {})
				terra = t0
		"sonno_eterno", "sonno_eterno_ovunque":
			var tolti := 0
			var dove: Array = [terra] if op["id"] == "sonno_eterno" else s.terre_con_presenza(spirito)
			for k in dove:
				for p in s.pezzi_in(k, "esploratore"):
					if tolti >= int(op.get("n", 2)):
						break
					m.rimuovi(p["id"])
					tolti += 1
			m.aggiungi_paura(tolti / 2)
		"amarezza_adiacenti":
			var k2 := 0
			for a in s.terre[terra]["adiacenti"]:
				if k2 < 3 and not s.e_oceano(a) and s.conta(a, "flagello") > 0:
					m.aggiungi("terre_aride", a, a)
					k2 += 1
		"danno_ciascuno_adiacenti":
			var vicine: Array = s.terre[terra]["adiacenti"].filter(func(a): return s.ha_invasori(a))
			vicine.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			for a in vicine.slice(0, int(op.get("n", 3))):
				for p in s.invasori_in(a):
					_danno_pezzo(p, 1)
		"danno_origine":
			# la terra d'origine (un tuo Luogo Sacro vicino) subisce anch'essa 1 Danno a ogni Invasore
			for k in s.luoghi_sacri(spirito):
				if k != terra and (k in s.terre[terra]["adiacenti"]):
					for p in s.invasori_in(k):
						_danno_pezzo(p, 1)
					break
		"ferita_selvaggia":
			_danno(s.conta(terra, "flagello") + s.conta(terra, "bestia") + s.conta(terra, "selvaggio"), {})
		"oscurita_assassina":
			var dest := _destinatario()
			var sacri: Array = s.luoghi_sacri(dest)
			sacri.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not sacri.is_empty() and s.terre_con_presenza(dest).size() > 1:
				var k: String = sacri[0]
				var n := 0
				for p in s.pezzi_in(k, "presenza"):
					if p["spirito"] == dest:
						m.rimuovi(p["id"])
						m.aggiungi("terre_aride", k, k)
						n += 1
				# la terra resta quella del Luogo Sacro (la soglia colpisce le terre adiacenti)
				terra = k
				m.aggiungi_paura(3)
				_danno(3 * n, {})
		"danno_per_sole":
			_danno(int(s.elementi(spirito).get("sole", 0)), {})
		"torrente":
			var mie: Array = s.terre_con_presenza(spirito).filter(func(k): return s.ha_invasori(k))
			mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			var x := mini(int(s.spiriti[spirito]["energia"]), 6)
			if not mie.is_empty() and x > 0:
				m.energia(spirito, -x)
				var t0 := terra
				terra = mie[0]
				_danno(x, {})
				terra = t0
		"maledizione":
			var fl := s.conta(terra, "flagello")
			for a in s.terre[terra]["adiacenti"]:
				fl += s.conta(a, "flagello")
			var aggiunti := {"terre_aride": 0, "malattia": 0, "discordia": 0}
			for i in fl:
				var t: String = ["terre_aride", "malattia", "discordia"][i % 3]
				if aggiunti[t] >= 3:
					continue
				aggiunti[t] += 1
				if t == "discordia":
					aggiungi_discordia(terra, Stato.INVASORI)
				else:
					m.aggiungi(t, terra, terra)
		"rimuovi_danneggiati":
			for p in s.invasori_in(terra):
				if int(p.get("danno", 0)) > 0:
					m.rimuovi(p["id"])
		"svanisci_ovunque":
			var k3 := 0
			for k in s.terre_di_gioco():
				if k3 < 2 and k != terra and s.invasori_in(k).size() >= 4:
					var p := _primo(k, Stato.INVASORI)
					m.rimuovi(p["id"])
					k3 += 1
		"voce_comando":
			_danno(s.conta(terra, "dahan") + s.conta(terra, "esploratore"), {"pezzi": ["villaggio", "citta"]})
		"intreccia_luoghi":
			# semplificata: la terra unita combatte insieme, i Dahan della terra vicina accorrono
			var vicine: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a))
			vicine.sort_custom(func(a, b): return s.conta(a, "dahan") > s.conta(b, "dahan"))
			if not vicine.is_empty():
				for p in s.pezzi_in(vicine[0], "dahan"):
					m.sposta(p["id"], terra)
		# ---- Feather & Flame: Cercatore di Sentieri Nascosti
		"sentieri_meta", "viaggio_tortuoso":
			# Spingi fino a metà degli Invasori (per difetto o per eccesso); lo stesso, separatamente, per Dahan, tue Presenze e Bestie
			var eccesso: bool = op["id"] == "viaggio_tortuoso"
			var meta := func(n: int) -> int: return (n + 1) / 2 if eccesso else n / 2
			spingi(["citta", "villaggio", "esploratore"], meta.call(s.invasori_in(terra).size()), terra, true)
			# i Dahan si spostano solo se ci sono Invasori da cui allontanarli
			if s.ha_invasori(terra):
				spingi(["dahan"], meta.call(s.conta(terra, "dahan")), terra, true)
			spingi(["bestia"], meta.call(s.conta(terra, "bestia")), terra, true)
		"aiuto_parlaspiriti":
			# per ogni Dahan, sposta 1 Invasore in una sola terra entro 2 che ha Dahan
			var dest := ""
			for k in s.entro([terra], 2):
				if k != terra and not s.e_oceano(k) and s.conta(k, "dahan") > 0:
					if dest == "" or s.conta(k, "dahan") - s.invasori_in(k).size() > s.conta(dest, "dahan") - s.invasori_in(dest).size():
						dest = k
			if dest != "":
				for i in s.conta(terra, "dahan"):
					var p := _primo(terra, ["esploratore", "villaggio", "citta"])
					if p.is_empty():
						break
					m.sposta(p["id"], dest)
		"passaggio_dahan":
			# sposta fino a 4 Dahan tra la terra bersaglio e una tua terra: verso dove ci sono Invasori
			var mia := ""
			for k in s.terre_con_presenza(spirito):
				if k != terra and (mia == "" or s.conta(k, "dahan") > s.conta(mia, "dahan")):
					mia = k
			if mia != "":
				var da := mia if s.ha_invasori(terra) else terra
				var verso := terra if da == mia else mia
				for i in mini(4, s.conta(da, "dahan")):
					m.sposta(s.pezzi_in(da, "dahan")[0]["id"], verso)
		"sentieri_della_natura":
			# sposta fino a 2 Invasori in una terra entro 2 dello stesso terreno (la più sicura per i Dahan)
			var dest := ""
			for k in s.entro([terra], 2):
				if k != terra and not s.e_oceano(k) and s.terre[k]["terreno"] == s.terre[terra]["terreno"]:
					if dest == "" or s.conta(k, "dahan") + s.presenza_di(spirito, k) < s.conta(dest, "dahan") + s.presenza_di(spirito, dest):
						dest = k
			if dest != "":
				for i in 2:
					var p := _primo(terra, ["villaggio", "esploratore", "citta"])
					if p.is_empty():
						break
					m.sposta(p["id"], dest)
		"dono_viandante":
			# lo Spirito bersaglio sposta fino a 3 sue Presenze in una terra del Cercatore (dove servono contro gli Invasori)
			var dest_sp := _destinatario()
			var sue: Array = s.terre_con_presenza(dest_sp)
			var mie: Array = s.terre_con_presenza(spirito)
			if not mie.is_empty():
				mie.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
				var verso: String = mie[0]
				var mossi := 0
				for k in sue:
					if k == verso:
						continue
					while mossi < 3 and s.presenza_di(dest_sp, k) > 1:
						for p in s.pezzi_in(k, "presenza"):
							if p["spirito"] == dest_sp:
								m.sposta(p["id"], verso)
								break
						mossi += 1
		"vie_costa_entroterra":
			# Spingi fino a 2 Invasori in una terra adiacente che sia anch'essa Costiera o Interna come la bersaglio
			var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a) and s.terre[a]["costiera"] == s.terre[terra]["costiera"])
			if not vie.is_empty():
				vie.sort_custom(func(a, b): return s.conta(a, "dahan") < s.conta(b, "dahan"))
				for i in 2:
					var p := _primo(terra, ["villaggio", "esploratore", "citta"])
					if p.is_empty():
						break
					m.sposta(p["id"], vie[i % vie.size()])
		"isola_altra":
			# Chiudere le Vie: ogni livello è un Potere a sé, su un'altra terra entro 1 (quella con più Invasori)
			var cand: Array = s.entro(s.terre_con_presenza(spirito), 1).filter(func(k): return not s.e_oceano(k) and not s.isolata(k))
			cand.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not cand.is_empty():
				_salta(cand[0], "isolata")
				m.effetto("isola", cand[0], ["aria"])
		# ---- Feather & Flame: Pioggia che Inzuppa il Mondo
		"fondamenta_nel_fango":
			if s.e_palude(terra) and s.conta_tipi(terra, ["villaggio", "citta"]) > 1:
				for p in s.pezzi_in(terra, "villaggio") + s.pezzi_in(terra, "citta"):
					_danno_pezzo(p, 1)
			else:
				m.danneggia_invasori(terra, 2, "potere", ["villaggio"])
		"dono_abbondanza":
			# tu o lo Spirito bersaglio aggiungete 1 Presenza distrutta in una Palude dove hai Presenza
			var paludi: Array = s.terre_con_presenza(spirito).filter(func(k): return s.e_palude(k))
			if not paludi.is_empty():
				for chi in [spirito, _destinatario()]:
					if int(s.spiriti[chi]["presenza_distrutta"]) > 0:
						aggiungi_presenza_da_traccia(chi, paludi[0], "distrutta")
						break
		"isola_se_palude":
			if s.e_palude(terra):
				_salta(terra, "isolata")
		"pioggia_e_fango":
			# ogni tua Presenza: Difesa 1 e 1 Danno in meno nel contrattacco dei Dahan, nella sua terra
			for k in s.terre_con_presenza(spirito):
				var n := s.presenza_di(spirito, k)
				m.difendi(k, n)
				s.mod_turno["meno_contrattacco_" + k] = int(s.mod_turno.get("meno_contrattacco_" + k, 0)) + n
		"pioggia_e_fango_3":
			m.aggiungi_paura(2)
			var lista: Array = s.mod_turno.get("salute_meno_terre", [])
			for k in s.terre_con_presenza(spirito):
				if not k in lista:
					lista.append(k)
			s.mod_turno["salute_meno_terre"] = lista
		"acqua_nutre_1":
			# puoi rimuovere 1 Flagello togliendo 1 tua Presenza dalla terra bersaglio
			if s.conta(terra, "flagello") > 0 and s.presenza_di(spirito, terra) > 1:
				for p in s.pezzi_in(terra, "presenza"):
					if p["spirito"] == spirito:
						m.rimuovi(p["id"])
						break
				m.rimuovi(s.pezzi_in(terra, "flagello")[0]["id"])
		# ---- Feather & Flame: Serpente che Dorme Sotto l'Isola
		"assorbi_essenza":
			# +3 Energia; 1 Presenza dello Spirito bersaglio passa sul Sonno Profondo; lui guadagna 1 elemento e 1 Energia
			m.energia(spirito, 3)
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest)
			if sue.size() > 1 or (sue.size() == 1 and s.presenza_di(dest, sue[0]) > 1):
				sue.sort_custom(func(a, b): return s.presenza_di(dest, a) > s.presenza_di(dest, b))
				for p in s.pezzi_in(sue[0], "presenza"):
					if p["spirito"] == dest:
						m.rimuovi(p["id"])
						break
				var sp: Dictionary = s.spiriti[spirito]
				sp["assorbite"] = int(sp.get("assorbite", 0)) + 1
				if not sp.has("assorbite_da"):
					sp["assorbite_da"] = {}
				sp["assorbite_da"][dest] = int(sp["assorbite_da"].get(dest, 0)) + 1
				m.messaggio("presenza_assorbita", {"spirito": spirito, "da": dest, "limite": s.limite_presenze(spirito)})
			_elementi_extra(dest, 1)
			m.energia(dest, 1)
		"egida_elementale":
			var n := 2 + int(s.spiriti[spirito].get("assorbite", 0))
			for k in [terra] + s.terre[terra]["adiacenti"]:
				if s.terre.has(k) and not s.e_oceano(k):
					m.difendi(k, n)
		"dono_potere_fluente":
			# lo Spirito bersaglio gioca subito un'altra carta pagandola, oppure prende Fuoco e Acqua
			var dest := _destinatario()
			var sd: Dictionary = s.spiriti[dest]
			if sd["mano"].any(func(c): return s.costo_carta(c) <= int(sd["energia"]) and s.costo_carta(c) > 0):
				sd["gioca_subito"] = int(sd.get("gioca_subito", 0)) + 1
			else:
				sd["elementi_extra"]["fuoco"] = int(sd["elementi_extra"].get("fuoco", 0)) + 1
				sd["elementi_extra"]["acqua"] = int(sd["elementi_extra"].get("acqua", 0)) + 1
		"dono_abissi":
			# lo Spirito bersaglio guadagna un Potere Minore; qui prende anche Luna e Terra (invece di giocarlo subito)
			var dest := _destinatario()
			var sd: Dictionary = s.spiriti[dest]
			sd["carte_da_guadagnare"].append("minore")
			sd["elementi_extra"]["luna"] = int(sd["elementi_extra"].get("luna", 0)) + 1
			sd["elementi_extra"]["terra"] = int(sd["elementi_extra"].get("terra", 0)) + 1
		"serpente_desta_1":
			m.energia(spirito, 1)
			for x in s.ordine_spiriti:
				if x != spirito and s.assorbite_di(x) >= 1:
					m.energia(x, 1)
		"serpente_desta_2":
			for x in s.ordine_spiriti:
				if x == spirito or s.assorbite_di(x) >= 2:
					var dove: Array = s.entro(s.terre_con_presenza(x), 1).filter(func(k): return not s.e_oceano(k))
					dove.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
					if not dove.is_empty():
						aggiungi_presenza_da_traccia(x, dove[0])
		"serpente_desta_3":
			for x in s.ordine_spiriti:
				if x == spirito or s.assorbite_di(x) >= 3:
					s.spiriti[x]["carte_da_guadagnare"].append("maggiore_libero")
		"serpente_ira_1":
			var el := s.elementi(spirito)
			var coppie := mini(int(el.get("fuoco", 0)), int(el.get("terra", 0)))
			for i in coppie:
				var p := _primo(terra, ["villaggio", "citta"])
				if p.is_empty():
					break
				_danno_pezzo(p, 1)
		"serpente_ira_2":
			var el := s.elementi(spirito)
			var volte := mini(int(el.get("luna", 0)) / 2, int(el.get("terra", 0)) / 2)
			m.aggiungi_paura(2 * volte)
			spingi(["villaggio"], volte, terra)
		"serpente_ira_3":
			# costa 7 Energia: in ogni terra X Danni, X = tue Presenze in quella terra e nelle adiacenti
			if int(s.spiriti[spirito]["energia"]) >= 7:
				m.energia(spirito, -7)
				for k in s.terre_di_gioco():
					var x := 0
					for a in [k] + s.terre[k]["adiacenti"]:
						if s.terre.has(a):
							x += s.presenza_di(spirito, a)
					if x > 0 and s.ha_invasori(k):
						m.danneggia_invasori(k, x, "potere")
		# ---- Feather & Flame: Cuore dell'Incendio
		"furia_della_fiamma":
			# lo Spirito bersaglio fa +1 Danno con ogni Potere che fa Danno, per questo turno
			s.spiriti[_destinatario()]["furia"] = 1
		"fiamme_minacciose":
			# Spingi 1 Esploratore/Villaggio per livello di Terrore verso terre senza la tua Presenza; se non ce ne sono, +2 Paura
			var vie: Array = s.terre[terra]["adiacenti"].filter(func(a): return not s.e_oceano(a) and s.presenza_di(spirito, a) == 0)
			if vie.is_empty():
				m.aggiungi_paura(2)
			else:
				for i in s.livello_terrore():
					var p := _primo(terra, ["villaggio", "esploratore"])
					if p.is_empty():
						break
					m.sposta(p["id"], vie[i % vie.size()])
		"tempesta_divisa":
			# i Danni si possono dividere con le tue terre col Flagello: qui il gioco aggiunge 1 Danno
			# in ognuna delle tue altre terre col Flagello e con Invasori (stima semplice della divisione)
			for k in s.terre_con_presenza(spirito):
				if k != terra and s.conta(k, "flagello") > 0 and s.ha_invasori(k):
					m.danneggia_invasori(k, 1, "potere")
		"tempesta_totale":
			# in una terra col Flagello e la tua Presenza: Spingi tutti i Dahan, distruggi Invasori e Bestie, +1 Flagello
			spingi(["dahan"], 99, terra)
			for t in ["citta", "villaggio", "esploratore", "bestia"]:
				for p in s.pezzi_in(terra, t):
					m.distruggi(p["id"], "potere")
			m.aggiungi_flagello(terra)
		"dahan_protetti_devastazione", "dahan_invulnerabili":
			_salta(terra, "dahan_protetti")
		"dahan_simultanei":
			_salta(terra, "dahan_simultanei")
		"dahan_salute_piu4":
			s.salute_extra_dahan[terra] = 4
		"blocca_flagello":
			_salta(terra, "blocca_flagello")
		"risparmia_dahan":
			_flag.append("risparmia_dahan")
		"tsunami_coste":
			var lettera: String = s.terre[terra]["isola"]
			for k in s.terre_di_terreno("costiera"):
				if k != terra and s.terre[k]["isola"] == lettera:
					var t0 := terra
					terra = k
					m.effetto("tsunami", k, ["acqua"])
					m.aggiungi_paura(1)
					_danno(4, {})
					_distruggi({"pezzi": ["dahan"], "n": 1})
					terra = t0
		"ripeti_in_adiacente":
			var migliore := ""
			for a in s.terre[terra]["adiacenti"]:
				if not s.e_oceano(a) and (migliore == "" or s.invasori_in(a).size() > s.invasori_in(migliore).size()):
					migliore = a
			if migliore != "":
				var t0 := terra
				terra = migliore
				_danno(2 * s.conta(terra, "flagello"), {})
				terra = t0
		"araldi_fulmine":
			var prima := spinti_dahan.size()
			spingi(["dahan"], int(op.get("n", 2)), terra)
			for i in range(prima, spinti_dahan.size()):
				if s.conta_tipi(spinti_dahan[i], ["villaggio", "citta"]) > 0:
					m.aggiungi_paura(1)
					break
		"manto_terrore":
			var dest := _destinatario()
			var migliore := ""
			for k in s.terre_con_presenza(dest):
				if migliore == "" or s.invasori_in(k).size() > s.invasori_in(migliore).size():
					migliore = k
			if migliore != "":
				spingi(["esploratore"], 1, migliore)
				spingi(["villaggio"], 1, migliore)
		"vigore_alba":
			var prima := spinti_dahan.size()
			spingi(["dahan"], 2, terra)
			var t0 := terra
			for i in range(prima, spinti_dahan.size()):
				terra = spinti_dahan[i]
				_danno(2 * s.conta(terra, "dahan"), {})
			terra = t0
		"ali_di_sole":
			if s.conta(terra, "dahan") > 0:
				m.difendi(terra, int(op.get("difesa", 5)))
		"blazing_renewal":
			var dest := _destinatario()
			var sp: Dictionary = s.spiriti[dest]
			var k_best := ""
			for k in s.entro(s.terre_con_presenza(dest), 2):
				if s.e_oceano(k):
					continue
				if k_best == "" or s.conta_tipi(k, ["villaggio", "citta"]) > s.conta_tipi(k_best, ["villaggio", "citta"]):
					k_best = k
			var aggiunte := 0
			while aggiunte < 2 and int(sp["presenza_distrutta"]) > 0 and k_best != "":
				sp["presenza_distrutta"] -= 1
				m.aggiungi("presenza", k_best, "", dest)
				aggiunte += 1
			if aggiunte > 0:
				var t0 := terra
				_terra_rinnovo = k_best
				terra = k_best
				for p in s.invasori_in(k_best):
					if p["tipo"] != "esploratore":
						_danno_pezzo(p, int(op.get("danno", 2)))
				terra = t0
		"blazing_renewal_extra":
			# soglia: 4 Danni nella terra dove è tornata la Presenza
			if _terra_rinnovo != "":
				var t0 := terra
				terra = _terra_rinnovo
				_danno(int(op.get("danno", 4)), {})
				terra = t0
		"apparizioni_difesa":
			_salta(terra, "apparizioni")
		"rivela_paura":
			if not s.mazzo_paura.is_empty():
				m.messaggio("paura_rivelata", {"carta": s.mazzo_paura[0]})
		"dono_marea":
			# lo Spirito bersaglio Spinge 1 Villaggio da una sua terra (verso l'Oceano, se lì c'è la Fame dell'Oceano)
			var dest := _destinatario()
			var cand: Array = s.terre_con_presenza(dest).filter(func(k): return not s.e_oceano(k) and s.conta(k, "villaggio") > 0)
			cand.sort_custom(func(a, b): return int(s.terre[a]["costiera"]) > int(s.terre[b]["costiera"]))
			if not cand.is_empty():
				spingi(["villaggio"], 1, cand[0])
		"entwined_power":
			var dest := _destinatario()
			for x in [[spirito, dest], [dest, spirito]]:
				var lista: Array = s.spiriti[x[0]].get("presenza_alleata", [])
				if not x[1] in lista:
					lista.append(x[1])
				s.spiriti[x[0]]["presenza_alleata"] = lista
			s.spiriti[dest]["carte_da_guadagnare"].append("minore")
			s.spiriti[spirito]["carte_da_guadagnare"].append("minore")
		"entwined_power_extra":
			m.energia(spirito, 3)
			if _destinatario() != spirito:
				m.energia(_destinatario(), 3)
		"esploratori_contro_edifici":
			# soglia di Sciogliere i Legami: prima della Spinta Esploratori ed edifici si danneggiano a vicenda
			var esp := s.conta(terra, "esploratore")
			var forza := 0
			for p in s.pezzi_in(terra, "villaggio") + s.pezzi_in(terra, "citta"):
				forza += s.danno_di(p["tipo"])
			if esp > 0:
				m.danneggia_invasori(terra, esp, "esploratori", ["villaggio", "citta"])
			if forza > 0:
				m.danneggia_invasori(terra, forza, "edifici", ["esploratore"])
		"spingi_dahan_con_difesa":
			# fino a 2 Dahan vanno dove ci sono più Invasori, ognuno porta con sé Difesa 2
			var meta := ""
			for a in s.terre[terra]["adiacenti"]:
				if not s.e_oceano(a) and s.ha_invasori(a) and (meta == "" or s.invasori_in(a).size() > s.invasori_in(meta).size()):
					meta = a
			if meta != "":
				var n := 0
				for p in s.pezzi_in(terra, "dahan"):
					if n >= int(op.get("n", 2)):
						break
					m.sposta(p["id"], meta)
					m.difendi(meta, 2)
					s.difese[terra] = maxi(0, int(s.difese.get(terra, 0)) - 2)
					n += 1
		"vendetta_morti":
			_salta(terra, "vendetta")
		"vendetta_adiacenti":
			_salta(terra, "vendetta_adiacenti")
		# ---------------- Branch & Claw
		"commercio":
			_salta(terra, "devasta_diventa_costruzione")
		"nebbie":
			_salta(terra, "nebbie")
		"presagi":
			_salta(terra, "presagi")
		"salta_costruzione":
			_salta(terra, "costruisci")
		"isola":
			_salta(terra, "isolata")
		"dahan_fuori":
			_salta(terra, "dahan_fuori")
		"crescita_sacrificio":
			# distruggi 1 tua Presenza; lo Spirito bersaglio toglie 1 Flagello da una sua terra o vi aggiunge 1 Presenza
			m.distruggi_una_presenza(spirito)
			var dest := _destinatario()
			var sue: Array = s.terre_con_presenza(dest)
			if sue.is_empty():
				return
			var con_fl := sue.filter(func(k): return s.conta(k, "flagello") > 0)
			var k: String = con_fl[0] if not con_fl.is_empty() else sue[0]
			var entrambi: bool = op.get("entrambi", false)
			if s.conta(k, "flagello") > 0:
				var p := _primo(k, ["flagello"])
				if not p.is_empty():
					m.rimuovi(p["id"])
				if not entrambi:
					return
			var origine := Effetti.origine_consigliata(s, dest)
			if origine != "":
				aggiungi_presenza_da_traccia(dest, k, origine)
		"dahan_salute_piu2":
			s.salute_extra_dahan[terra] = maxi(int(s.salute_extra_dahan.get(terra, 0)), 2)
		"serpenti_guardiani":
			var dest := _destinatario()
			var terre: Array = s.terre_con_presenza(dest).filter(func(k): return not s.e_oceano(k))
			terre.sort_custom(func(a, b): return s.invasori_in(a).size() > s.invasori_in(b).size())
			if not terre.is_empty():
				var k: String = terre[0]
				m.aggiungi("bestia", k, k)
				if s.e_luogo_sacro(dest, k):
					m.difendi(k, 4)
		"caccia_congiunta":
			var dest := _destinatario()
			var migliore := ""
			for k in s.terre_con_presenza(dest):
				if s.e_oceano(k) or not s.ha_invasori(k):
					continue
				var vicini := 0
				for a in s.terre[k]["adiacenti"]:
					vicini += s.conta(a, "dahan")
				if migliore == "" or s.conta(k, "dahan") + vicini > s.conta(migliore, "dahan"):
					migliore = k
			if migliore != "":
				var t0 := terra
				terra = migliore
				raduna(["dahan"], 1, migliore)
				_danno(s.conta(migliore, "dahan"), {})
				terra = t0
		"cielo_alla_costa":
			var dest := _destinatario()
			s.spiriti[dest]["lente_come_veloci"] += 1
			s.spiriti[dest]["gittata_extra"] += 3
		"sprona":
			var dest := _destinatario()
			s.spiriti[dest]["gioca_subito"] = int(s.spiriti[dest].get("gioca_subito", 0)) + 1
		"affonda_plancia":
			var lettera: String = s.terre[terra]["isola"]
			m.effetto("tsunami", terra, ["acqua"])
			for k in s.terre.keys():
				if s.terre[k]["isola"] != lettera or s.e_oceano(k):
					continue
				for p in s.pezzi_in(k):
					if p["tipo"] == "flagello":
						# il Flagello distrutto così esce dal gioco invece di tornare sulla carta
						m.applica(Evento.new(Evento.Tipo.RIMUOVI, {"id": p["id"], "tipo": "flagello", "terra": k, "scatola": true}))
					elif p["tipo"] in Stato.INVASORI:
						_distruggi_pezzo(p)
					else:
						m.distruggi(p["id"], "affonda")
		"seconda_terra":
			var migliore := ""
			for k in s.entro(s.luoghi_sacri(spirito), 2):
				if k == terra or s.e_oceano(k) or not s.ha_invasori(k):
					continue
				if migliore == "" or s.invasori_in(k).size() > s.invasori_in(migliore).size():
					migliore = k
			if migliore != "":
				var t0 := terra
				terra = migliore
				m.effetto("lava", terra, ["fuoco", "acqua"])
				_danno(int(op.get("danno", 4)), {})
				terra = t0
		"sposta_presenza_con_pezzi":
			var dest := _destinatario()
			var da := ""
			for k in s.terre_con_presenza(dest):
				if not s.e_oceano(k) and (da == "" or s.invasori_in(k).size() > s.invasori_in(da).size()):
					da = k
			if da != "" and s.ha_invasori(da):
				var verso := ""
				for a in s.terre[da]["adiacenti"]:
					if not s.e_oceano(a) and (verso == "" or s.invasori_in(a).size() < s.invasori_in(verso).size()):
						verso = a
				if verso != "":
					for p in s.pezzi_in(da, "presenza"):
						if p["spirito"] == dest:
							m.sposta(p["id"], verso)
							break
					for t in op.get("pezzi", ["esploratore", "villaggio", "dahan"]):
						if t == "dahan":
							continue
						for p in s.pezzi_in(da, t).slice(0, 2):
							m.sposta(p["id"], verso)
		"discordia_infligge":
			var forza := 0
			for p in s.invasori_in(terra):
				if s.discordia_di(p) > 0:
					forza += s.danno_di(p["tipo"])
			if forza > 0:
				m.effetto("discordia", terra, ["fuoco"])
				m.danneggia_invasori(terra, forza, "discordia")
		"devastazione_rivolta":
			_salta(terra, "rivolta")
		"devasta_qui":
			m.devasta_terra(terra)
		"devastazione_meno":
			s.salta[terra + "#danno_extra"] = int(s.salta.get(terra + "#danno_extra", 0)) - int(op.get("n", 6))
		"calamita":
			var k := 0
			for t in ["bestia", "malattia", "selvaggio"]:
				for p in s.pezzi_in(terra, t):
					m.rimuovi(p["id"])
					_calamita.append(t)
					k += 1
			for p in s.invasori_in(terra):
				for i in s.discordia_di(p):
					m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia_usata", "terra": terra, "id": p["id"]}))
					_calamita.append("discordia")
					k += 1
			if k > 0:
				m.aggiungi_paura(k)
				_danno(3 * k, {})
		"calamita_ritorno":
			if _calamita.is_empty():
				aggiungi_discordia(terra, Stato.INVASORI)
			else:
				for t in _calamita.slice(0, 2):
					if t == "discordia":
						aggiungi_discordia(terra, Stato.INVASORI)
					else:
						m.aggiungi(t, terra, terra)
		"liana_di_fuoco", "liana_di_fuoco_extra":
			if op["id"] == "liana_di_fuoco":
				for a in [terra] + s.terre[terra]["adiacenti"]:
					if s.terre[a]["terreno"] == "deserto" and s.presenza_di(spirito, a) > 0:
						m.aggiungi("selvaggio", a, a)
						break
			var k := 0
			for a in [terra] + s.terre[terra]["adiacenti"]:
				k += s.conta(a, "selvaggio")
			_danno(k * int(op.get("n", 1)), {})
		"verso_il_mare":
			for p in s.pezzi_in(terra, "esploratore") + s.pezzi_in(terra, "villaggio"):
				if s.terre[terra]["costiera"]:
					m.effetto("annega", terra, ["acqua"])
					m.rimuovi(p["id"])
					continue
				var verso := ""
				for a in s.terre[terra]["adiacenti"]:
					if not s.e_oceano(a) and s.terre[a]["costiera"]:
						verso = a
						break
				if verso == "" and not s.terre[terra]["adiacenti"].is_empty():
					verso = s.terre[terra]["adiacenti"][0]
				if verso != "":
					m.sposta(p["id"], verso)
		"tigri_adiacente":
			var migliore := ""
			for a in s.terre[terra]["adiacenti"]:
				if s.e_oceano(a) or s.conta(a, "flagello") > 0 or not s.ha_invasori(a):
					continue
				if migliore == "" or s.conta(a, "bestia") > s.conta(migliore, "bestia"):
					migliore = a
			if migliore != "":
				var t0 := terra
				terra = migliore
				_danno(1 + s.conta(migliore, "bestia"), {})
				terra = t0
		"ultimatum":
			if s.livello_terrore() >= 2:
				for i in 2:
					var p := _primo(terra, Stato.INVASORI, ["citta", "villaggio", "esploratore"])
					if p.is_empty():
						break
					m.rimuovi(p["id"])
		"maggiore_senza_dimenticare":
			s.spiriti[_destinatario()]["carte_da_guadagnare"].append("maggiore_libero")
		"crescita_inarrestabile":
			var dest := _destinatario()
			var cand: Array = s.entro(s.terre_con_presenza(dest), 1).filter(func(k): return not s.e_oceano(k))
			cand.sort_custom(func(a, b): return s.invasori_in(a).size() + s.conta(a, "flagello") > s.invasori_in(b).size() + s.conta(b, "flagello"))
			if not cand.is_empty():
				_terra_crescita = cand[0]
				aggiungi_presenza_da_traccia(dest, _terra_crescita)
				aggiungi_presenza_da_traccia(dest, _terra_crescita)
				m.aggiungi("selvaggio", _terra_crescita, _terra_crescita)
		"crescita_inarrestabile_extra":
			if _terra_crescita != "":
				m.aggiungi("selvaggio", _terra_crescita, _terra_crescita)
				var b := _primo(_terra_crescita, ["flagello"])
				if not b.is_empty():
					m.rimuovi(b["id"])
			s.spiriti[_destinatario()]["carte_da_guadagnare"].append("minore")
		"eruzione_adiacenti":
			for a in s.terre[terra]["adiacenti"]:
				if s.e_oceano(a):
					continue
				m.effetto("lava", a, ["fuoco", "terra"])
				m.danneggia_invasori(a, 10, "potere")
				for p in s.pezzi_in(a, "dahan") + s.pezzi_in(a, "bestia"):
					m.distruggi(p["id"], "eruzione")
				if s.conta(a, "flagello") == 0:
					m.aggiungi_flagello(a, true)
		"caccia_terrificante":
			var prima := s.invasori_in(terra).size()
			var n := 2 + 2 * s.conta(terra, "bestia")
			spingi(["citta", "villaggio", "esploratore", "dahan"].filter(func(t): return t != "citta"), n, terra, true)
			if s.invasori_in(terra).size() < prima:
				m.aggiungi_paura(2)
		"lente_come_veloci":
			s.spiriti[_destinatario()]["lente_come_veloci"] += int(op.get("n", 2))
		"elemento_posseduto":
			_elementi_extra(_destinatario(), 1)
		"ripeti_costo_max":
			s.spiriti[_destinatario()]["ripeti_costo_max"] = maxi(int(s.spiriti[_destinatario()].get("ripeti_costo_max", -1)), int(op["n"]))
		"ripeti_carta":
			s.spiriti[_destinatario()]["ripeti_pagando"] += int(op.get("volte", 1))
		"aggiungi_presenza_altro":
			var dest := _destinatario()
			var dove := s.entro(s.terre_con_presenza(dest), 1)
			dove = dove.filter(func(k): return not s.e_oceano(k))
			if not dove.is_empty():
				aggiungi_presenza_da_traccia(dest, dove[0])
		_:
			non_automatizzati.append(op["id"])
