class_name Descrizioni
extends RefCounted
## Testi italiani generati dai dati (opzioni delle carte, Crescita, fasi, esiti).

const NOMI_PEZZI := {"esploratore": "Esploratore", "villaggio": "Villaggio", "citta": "Città",
	"dahan": "Dahan", "flagello": "Flagello", "presenza": "Presenza",
	"bestia": "Bestia", "malattia": "Malattia", "selvaggio": "Terre Selvagge", "terre_aride": "Terre Aride", "vitalita": "Vitalità", "incarna": "Incarna", "scossa": "Scossa", "abisso": "Abisso", "ricrescita": "Ricrescita", "protezione": "Disegno di Protezione", "fiamma": "Segnale di Fiamma", "reliquia": "Segnalino nascosto"}
const NOMI_PEZZI_PL := {"esploratore": "Esploratori", "villaggio": "Villaggi", "citta": "Città",
	"dahan": "Dahan", "flagello": "Flagello", "presenza": "Presenze",
	"bestia": "Bestie", "malattia": "Malattia", "selvaggio": "Terre Selvagge", "terre_aride": "Terre Aride", "vitalita": "Vitalità", "incarna": "Incarna", "scossa": "Scosse", "abisso": "Abissi", "ricrescita": "Ricrescita",
	"protezione": "Disegni di Protezione", "fiamma": "Segnali di Fiamma", "reliquia": "Segnalini nascosti"}
const TERRENI := {"montagna": "Montagna", "giungla": "Giungla", "palude": "Palude", "deserto": "Deserto",
	"costiera": "Costiere", "oceano": "Oceano"}
const FASI := {"preparazione": "Preparazione", "crescita": "Crescita", "energia": "Energia",
	"carte": "Carte Potere", "veloci": "Poteri Veloci", "invasori": "Fase degli Invasori",
	"devasta": "Devastazione", "costruisci": "Costruzione", "esplora": "Esplorazione",
	"lenti": "Poteri Lenti", "tempo": "Il tempo passa", "paura": "Carta Paura", "fine": "Fine della partita",
	"alta_immigrazione": "Alta immigrazione", "evento": "Evento"}
const ESITI := {
	"terrore_1": "Terrore I: sull'isola non resta nessun Invasore.",
	"terrore_2": "Terrore II: sull'isola non restano Villaggi né Città.",
	"terrore_3": "Terrore III: sull'isola non restano Città.",
	"paura": "Il mazzo Paura è esaurito: gli Invasori fuggono dall'isola.",
	"flagello": "Il Flagello ha consumato l'isola.",
	"presenza": "Uno Spirito ha perso tutta la sua Presenza.",
	"tempo": "Il mazzo Invasori è finito: l'isola è colonizzata.",
	"capitale": "In una terra ci sono 7 o più Villaggi e Città: l'Inghilterra ha la sua capitale.",
	"cuore": "Gli Invasori hanno costruito nel cuore dell'isola.",
	"dahan": "Restano troppo pochi Dahan: l'insurrezione è finita.",
	"insurrezione_fallita": "L'insurrezione coordinata dei Dahan non è bastata a cacciare gli Invasori.",
	"insurrezione": "L'insurrezione coordinata dei Dahan ha cacciato gli Invasori.",
	"rituali": "Il terzo Rituale del Terrore ha messo in fuga gli Invasori.",
	"coste": "Ogni terra costiera è custodita da un Disegno di Protezione: gli Invasori non possono più sbarcare.",
	"fiume": "Troppi Villaggi sono fuggiti oltre il bordo est della mappa: la migrazione degli Invasori ha vinto.",
	"porto": "Troppe terre Costiere hanno una Città: il commercio della Scozia ha vinto.",
	"irreparabile": "Le Devastazioni più violente hanno fatto un danno irreparabile: le mandrie degli Asburgo hanno vinto.",
	"buio": "I pezzi che fuggivano dall'Oscurità Senza Fine non avevano dove andare: gli Spiriti hanno perso.",
	"spogliata": "Una terra è stata spogliata fino all'osso: la spedizione mineraria degli Asburgo ha vinto.",
	"cacciatori": "Sulla scheda della Russia ci sono più Bestie che sull'isola: i cacciatori hanno vinto.",
	"piantagioni": "Non ci sono più Villaggi da piazzare: le piantagioni della Francia hanno vinto.",
}


static func nome_terra(st: Stato, k: String) -> String:
	if not st.terre.has(k):
		return k
	return "%s (%s)" % [k, TERRENI.get(st.terre[k]["terreno"], st.terre[k]["terreno"])]


static func pezzi(tipi: Array, plurale := false) -> String:
	var nomi: Array = []
	for t in tipi:
		nomi.append((NOMI_PEZZI_PL if plurale else NOMI_PEZZI).get(t, t))
	return "/".join(nomi)


static func operazioni(ops: Array) -> String:
	var parti: Array = []
	for op in ops:
		var t := operazione(op)
		if t != "":
			parti.append(t)
	return ". ".join(parti)


static func operazione(op: Dictionary) -> String:
	var n := int(op.get("n", 1))
	var fino := "fino a " if op.get("fino", false) else ""
	var per := ""
	if op.has("per"):
		per = " per " + {"dahan": "Dahan", "flagello": "Flagello", "presenza": "tua Presenza"}.get(op["per"], op["per"])
	match op["op"]:
		"danno": return "%d Danno%s" % [n, per]
		"paura": return "%d Paura%s" % [n, per]
		"difesa": return "Difesa %d%s" % [n, per]
		"spingi": return "Spingi %s%d %s" % [fino, n, pezzi(op["pezzi"], n > 1)] if n < 99 else "Spingi tutti gli %s" % pezzi(op["pezzi"], true)
		"raduna": return "Raduna %s%d %s" % [fino, n, pezzi(op["pezzi"], n > 1)]
		"distruggi": return "Distruggi %d %s" % [n, pezzi(op["pezzi"], n > 1)] if n < 99 else "Distruggi tutti i %s" % pezzi(op["pezzi"], true)
		"rimuovi": return "Rimuovi %d %s" % [n, pezzi(op["pezzi"])]
		"aggiungi": return "Aggiungi %d %s" % [n, NOMI_PEZZI.get(op["pezzo"], op["pezzo"])]
		"sostituisci": return "Sostituisci %d %s con %s" % [n, pezzi(op["da"]), NOMI_PEZZI.get(op["a"], op["a"])]
		"danno_ciascuno": return "%d Danno a ogni %s" % [n, pezzi(op["pezzi"])]
		"danno_uno": return "%d Danno a 1 %s" % [n, pezzi(op["pezzi"])]
		"danno_invasori_distinti": return "1 Danno a un Invasore diverso per ogni Dahan"
		"aggiungi_presenza": return "Aggiungi 1 Presenza"
		"se_invasori": return "Se ci sono Invasori: " + operazioni(op["eff"])
		"se_almeno": return "Se ci sono almeno %d %s: %s" % [n, pezzi(op["pezzi"], true), operazioni(op["eff"])]
		"se_presente": return "Se c'è %s: %s" % [NOMI_PEZZI.get(op["pezzo"], op["pezzo"]), operazioni(op["eff"])]
		"se_presenza_mia_e_invasori": return "Se c'è la tua Presenza e ci sono Invasori: " + operazioni(op["eff"])
		"carta_potere": return "Guadagna un Potere " + ("Maggiore" if op.get("tipo", "") == "maggiore" else "Minore")
	return ""


static func crescita(azioni: Array) -> String:
	var parti: Array = []
	for a in azioni:
		match a["op"]:
			"recupera_carte": parti.append("Recupera le carte")
			"recupera_una": parti.append("Recupera una carta")
			"carta_potere": parti.append("Guadagna un Potere")
			"energia": parti.append("+%d Energia" % int(a["n"]))
			"costo": parti.append("Costa %d Energia" % int(a["n"]))
			"giocata_extra": parti.append("+1 carta giocabile")
			"recupera_meta": parti.append("Recupera metà delle carte")
			"danno_crescita": parti.append("%d Danni a gittata 0" % int(a.get("n", 2)))
			"lente_come_veloci": parti.append("Un tuo Potere è Veloce")
			"raduna_presenza_oceani": parti.append("Raduna 1 Presenza in ogni Oceano")
			"spingi_presenza_oceani": parti.append("Spingi 1 Presenza da ogni Oceano")
			"presenza":
				var t := "Aggiungi Presenza"
				if a.get("g") != null:
					t += " (gittata %d)" % int(a["g"])
				var f = a.get("terreni", null)
				if f is Array:
					t += " in " + "/".join(f.map(func(x): return TERRENI.get(x, x)))
				elif f is String:
					t += " in " + {"costiera": "terra Costiera", "dahan": "terra con Dahan", "dahan_o_invasori": "terra con Dahan o Invasori",
						"selvaggio_o_presenza": "terra con Terre Selvagge o tua Presenza", "senza_flagello": "terra senza Flagello",
						"giungla_o_bestie": "Giungla o terra con Bestie"}.get(f, f)
				parti.append(t)
	return "\n".join(parti)
