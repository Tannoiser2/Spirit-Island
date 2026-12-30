class_name Reliquie
extends RefCounted
## Scenario «Poteri Dimenticati» (Branch & Claw): sull'isola sono nascoste fonti di potere.
## Una terra con 3 o più Dahan viene perquisita dagli Spiriti; una con 2 o più Invasori (3 contro la
## Francia) dagli Invasori. Il segnalino si gira: se ha un numero, la reliquia va a chi l'ha trovata.

const NOMI := {
	1: "La scaglia di lucertola che arde per sempre",
	2: "L'anello di bronzo con le pietre rosse",
	3: "L'enorme dente seghettato che gocciola acqua",
	4: "La costola coperta di ghiaccio perenne",
	5: "La brace grande come un pugno",
	6: "La corda intrecciata col vento",
	7: "La colonna di luce troppo calda per avvicinarsi",
	8: "Il sacco di cuoio con la bocca cucita",
}
const EFFETTI := {
	1: {"invasori": "I Poteri col Fuoco non danneggiano né distruggono gli Invasori se lo Spirito non spende 1 Energia in più (per Potere).",
		"spiriti": "I Poteri col Fuoco che fanno Danno ne fanno 1 in più (per Potere)."},
	2: {"invasori": "Per Esplorare e Costruire, gli Invasori in un Deserto contano come presenti in tutti i Deserti.",
		"spiriti": "Le Presenze in un Deserto contano come presenti in tutti i Deserti per la Gittata."},
	3: {"invasori": "Quando gli Invasori Esplorano una Palude, ci Costruiscono subito.",
		"spiriti": "Ogni Spirito guadagna 2 Energia nei turni in cui non recupera carte."},
	4: {"invasori": "Nel prossimo turno gli Spiriti hanno 1 sola giocata.",
		"spiriti": "Nella prossima Devastazione normale gli Invasori fanno 3 Danni in meno per terra."},
	5: {"invasori": "Quando un Villaggio o una Città arriva in una Giungla o Palude che non ne aveva, arriva anche 1 Flagello.",
		"spiriti": "Gli Spiriti non devono Dimenticare un Potere quando ne prendono uno Maggiore."},
	6: {"invasori": "I Poteri non Spingono né Radunano Invasori se lo Spirito non spende 1 Energia in più (per Potere).",
		"spiriti": "Tutti i Poteri hanno +1 Gittata."},
	7: {"invasori": "Subito: su ogni plancia, nella terra con più Villaggi e Città, distruggi tutti i Dahan e i segnalini degli Spiriti e aggiungi 1 Flagello.",
		"spiriti": "Subito: guadagni 2 carte Paura e i Dahan di una terra fanno Danno."},
	8: {"invasori": "Il segnalino resta nella terra: per il resto della partita nessun Potere può bersagliarla.",
		"spiriti": "Subito: dalla terra con più Invasori si toglie tutto, tranne le Presenze."},
}


static func attiva(st: Stato, n: int, lato: String) -> bool:
	return st.reliquie_trovate.get(str(n), "") == lato


## Preparazione: 1 numerata più 1 per plancia e 3 vuote per plancia meno una, 4 per plancia in terre senza Dahan.
static func prepara(m: Motore, lettere: Array) -> void:
	var st := m.stato
	var numeri: Array = [1, 2, 3, 4, 5, 6, 7, 8]
	numeri.shuffle()
	var pool: Array = numeri.slice(0, 1 + lettere.size())
	for i in 3 * lettere.size() - 1:
		pool.append(0)
	pool.shuffle()
	for lettera in lettere:
		var cand: Array = st.terre_di_gioco().filter(func(k): return st.terre[k]["isola"] == lettera and st.conta(k, "dahan") == 0)
		cand.shuffle()
		for k in cand.slice(0, 4):
			if pool.is_empty():
				break
			st.reliquie[k] = pool.pop_front()
			m.aggiungi("reliquia", k)


static var _in_corso := false


## Dopo ogni arrivo di pezzi: la terra viene perquisita?
static func controlla(m: Motore, terra: String) -> void:
	var st := m.stato
	if _in_corso or not st.reliquie.has(terra) or st.fase == "preparazione":
		return
	var lato := ""
	if st.conta(terra, "dahan") >= 3:
		lato = "spiriti"
	elif st.invasori_in(terra).size() >= (3 if st.avversario == "francia" else 2):
		lato = "invasori"
	if lato == "":
		return
	_in_corso = true
	var n: int = int(st.reliquie[terra])
	st.reliquie.erase(terra)
	var resta := n == 8 and lato == "invasori"
	if not resta:
		for pz in st.pezzi_in(terra, "reliquia"):
			m.rimuovi(pz["id"])
	if n > 0:
		st.reliquie_trovate[str(n)] = lato
		m.effetto("reliquia", terra, ["luna", "terra"])
		m.messaggio("reliquia", {"numero": n, "lato": lato, "terra": terra})
		_subito(m, n, lato, terra)
	else:
		m.messaggio("reliquia_vuota", {"terra": terra})
	_in_corso = false


static func _subito(m: Motore, n: int, lato: String, terra: String) -> void:
	var st := m.stato
	match [n, lato]:
		[4, "invasori"]:
			st.una_giocata_turno = st.turno + 1
		[4, "spiriti"]:
			st.mod_persistenti["devasta_meno3"] = true
		[7, "invasori"]:
			var plance := {}
			for k in st.terre_di_gioco():
				var l: String = st.terre[k]["isola"]
				if st.conta_tipi(k, ["villaggio", "citta"]) > 0 and (not plance.has(l) or st.conta_tipi(k, ["villaggio", "citta"]) > st.conta_tipi(plance[l], ["villaggio", "citta"])):
					plance[l] = k
			for l in plance:
				var k: String = plance[l]
				for t in ["dahan"] + Stato.SEGNALINI:
					for pz in st.pezzi_in(k, t):
						m.distruggi(pz["id"], "reliquia")
				m.aggiungi_flagello(k)
				if st.sconfitta != "":
					return
		[7, "spiriti"]:
			m.aggiungi_paura(st.paura_per_carta * 2)
			var best := ""
			for k in st.terre_di_gioco():
				if st.ha_invasori(k) and st.conta(k, "dahan") > 0 and (best == "" or st.conta(k, "dahan") > st.conta(best, "dahan")):
					best = k
			if best != "":
				m.nuovo_contesto("")
				m.danneggia_invasori(best, 2 * st.conta(best, "dahan"), "dahan")
		[8, "invasori"]:
			if not terra in st.terre_proibite:
				st.terre_proibite.append(terra)
		[8, "spiriti"]:
			var best := ""
			for k in st.terre_di_gioco():
				if st.ha_invasori(k) and (best == "" or st.invasori_in(k).size() > st.invasori_in(best).size()):
					best = k
			if best != "":
				m.effetto("reliquia", best, ["aria", "luna"])
				for pz in st.pezzi.values().duplicate():
					if pz["terra"] == best and pz["tipo"] != "presenza":
						m.rimuovi(pz["id"])
