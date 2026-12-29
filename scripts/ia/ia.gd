class_name Ia
extends RefCounted
## IA degli Spiriti. Valuta le mosse simulandole su una copia dello stato.
## forza: 1 = principiante (sceglie spesso a caso), 2 = esperta, 3 = maestra (più simulazioni).

var forza := 2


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
			danno += int(Stato.DANNO_INFLITTO[p["tipo"]])
			salute += st.salute_residua(p)
		v -= salute * 0.6
		v -= st.conta(k, "villaggio") * 1.0 + st.conta(k, "citta") * 1.8
		if in_dev and danno > 0 and not st.salta_azione(k, "devasta"):
			var minaccia := danno - int(st.difese.get(k, 0))
			if minaccia >= 2:
				v -= 6.0
			v -= maxf(0, minaccia) * 0.8
		if in_cos and danno > 0 and not st.salta_azione(k, "costruisci"):
			v -= 2.5
			# le terre della Costruzione saranno devastate al turno dopo
			if danno + 2 >= 2:
				v -= 2.0
		if not in_dev and not in_cos and danno >= 2:
			v -= 0.8
		v -= st.conta(k, "flagello") * 4.0
		v += st.conta(k, "dahan") * 1.2
		for p in st.pezzi_in(k, "presenza"):
			v += 2.5
	v += st.paura * 1.0 + (st.paura_risolte + st.paura_da_risolvere.size()) * st.paura_per_carta * 1.0
	v += st.flagello_carta * 2.0
	for sid in st.ordine_spiriti:
		v += int(st.spiriti[sid]["energia"]) * 0.4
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


static func valuta_potere(p: Partita, sid: String, voce: Dictionary, b: String, scelte: Array) -> float:
	var base := valuta(p.s())
	var m2 := p.m.copia_per_simulazione()
	var pot := p.dati_potere(sid, voce)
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
	return valuta(m2.stato) - base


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
	for k in terre:
		var v := 0.0
		if st.presenza_di(sid, k) == 1:
			v += 2.5
		v -= st.conta(k, "flagello") * 3.0
		for vic in st.entro([k], 1):
			v += st.invasori_in(vic).size() * 0.4
		v += st.conta(k, "dahan") * 0.4
		var minacciate := _terre_minacciate(st)
		for vic in st.entro([k], 1):
			if vic in minacciate:
				v += 1.2
		if st.e_oceano(k):
			v += 0.5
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
	var stime: Array = []
	for c in sp["mano"]:
		var voce := {"tipo": "carta", "id": c, "velocita": Dati.poteri[c]["velocita"]}
		var g: float = _miglior_uso(p, sid, voce)[1]
		g += valore_statico(st, sid, c) * 0.25
		if forza == 1:
			g += randf() * 4.0
		stime.append([c, g])
	stime.sort_custom(func(a, b): return a[1] / (1.0 + Dati.poteri[a[0]]["costo"] * 0.3) > b[1] / (1.0 + Dati.poteri[b[0]]["costo"] * 0.3))
	var energia := int(sp["energia"])
	var max_g := st.giocate_per_turno(sid)
	var scelte: Array = []
	for x in stime:
		if scelte.size() >= max_g:
			break
		var costo := int(Dati.poteri[x[0]]["costo"])
		if costo <= energia and x[1] > -0.5:
			scelte.append(x[0])
			energia -= costo
	return scelte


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
