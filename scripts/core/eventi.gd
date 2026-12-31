class_name Eventi
extends RefCounted
## Carte Evento di Branch & Claw. Ogni carta ha un evento principale (secondo la fase degli Invasori,
## il Livello di Terrore, lo stato dell'isola, oppure una scelta del Gruppo), poi un evento dei
## segnalini e un evento dei Dahan. Le scelte del Gruppo le fa il primo giocatore umano, se c'è.
## Gli effetti passano tutti dal Motore (eventi primitivi), così l'animazione e il replay li vedono.

const EVENTI := {
	"evento_01": {"titolo": "Verso l'Interno / Diaspora Locale", "tipo": "fasi",
		"a": "Verso l'Interno: in ogni terra Costiera, Spingi 1 Esploratore di una terra verso l'interno.",
		"b": "Diaspora Locale: nella terra con più Invasori, Spingi 1 Esploratore/Villaggio in ogni terra adiacente.",
		"seg": "bestie_in_cerca", "dah": "lasciare_la_terra_arida"},
	"evento_02": {"titolo": "Ondata di Ricognizione / Urbanizzazione", "tipo": "fasi",
		"a": "Ondata di Ricognizione: quando si Esplora, 1 Esploratore in più in ogni terra Esplorata.",
		"b": "Urbanizzazione: in ogni terra con almeno 2 Villaggi, sostituisci metà dei Villaggi (per eccesso) con Città.",
		"seg": "colpiti", "dah": "ritirata"},
	"evento_03": {"titolo": "Scoperte Interessanti / Aggressività Crescente", "tipo": "fasi",
		"a": "Scoperte Interessanti: su ogni plancia scegli un Luogo Sacro, Raduna 1 Esploratore nella sua terra e aggiungine 1.",
		"b": "Aggressività Crescente: in questo turno gli Invasori fanno +1 Danno (per terra) quando Devastano.",
		"seg": "febbre_polmonare", "dah": "curare_la_terra"},
	"evento_04": {"titolo": "Strani Racconti / Fortificazione", "tipo": "fasi",
		"a": "Strani Racconti Attirano Esploratori: subito 1 Paura per ogni Spirito con almeno un Luogo Sacro. Dopo lo scorrimento delle carte Invasore, 1 Esploratore in ogni terra con un Luogo Sacro.",
		"b": "Fortificazione: dopo lo scorrimento delle carte Invasore, gli Invasori Costruiscono in un terreno che non compare sotto nessuna Azione.",
		"seg": "assalto_delle_bestie", "dah": "maggiore_eta_montagna_deserto"},
	"evento_05": {"titolo": "Assimilazione Culturale / Rappresaglia contro i Dahan", "tipo": "terrore", "soglia_b": 3,
		"a": "Assimilazione Culturale: su ogni plancia, in una terra con esattamente 1 Dahan che ha o è adiacente a una Città, sostituisci quel Dahan con 1 Villaggio.",
		"b": "Rappresaglia contro i Dahan: su ogni plancia scegli una terra con Dahan e Villaggi/Città: gli Invasori fanno 3 Danni ai Dahan, ignorando la Difesa.",
		"seg": "assalto_delle_bestie", "dah": "offensiva_avventata"},
	"evento_06": {"titolo": "Indagine sui Pericoli / Distruggete l'Innaturale!", "tipo": "terrore", "soglia_b": 2,
		"a": "Indagine sui Pericoli: su ogni plancia aggiungi 1 Esploratore in una terra senza Invasori né Dahan.",
		"b": "Distruggete l'Innaturale!: in questo turno gli Invasori fanno +3 Danni (per terra) quando Devastano nelle terre con Presenza.",
		"seg": "predare_gli_incauti", "dah": "risvegliare_gli_spiriti"},
	"evento_07": {"titolo": "Esplorazione Lontana / Folle Impaurite", "tipo": "terrore", "soglia_b": 2,
		"a": "Esplorazione Lontana: in questo turno gli Invasori Esplorano a distanza +1.",
		"b": "Folle Impaurite: in questo turno gli Invasori fanno +3 Danni (per terra) quando Devastano nelle terre con 3 o più Invasori.",
		"seg": "triste_tributo", "dah": "aspetto_feroce"},
	"evento_08": {"titolo": "Mettere Radici / Il Centro Crolla", "tipo": "salute",
		"a": "Mettere Radici: in una terra Interna di ogni plancia, sostituisci 1 Esploratore con 1 Villaggio.",
		"b": "Il Centro Crolla: su ogni plancia con Invasori aggiungi 1 Flagello in una terra Interna. Si evita distruggendo 3 Presenze sulla plancia.",
		"seg": "colpiti", "dah": "scacciare_gli_intrusi"},
	"evento_09": {"titolo": "In Cerca di Nuove Terre / Coste Devastate", "tipo": "salute",
		"a": "In Cerca di Nuove Terre: in ogni terra con almeno 2 Esploratori, Spingi 1 Esploratore in una terra adiacente senza Invasori.",
		"b": "Coste Devastate: su ogni plancia con Invasori aggiungi 1 Flagello in una terra Costiera. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "caccia_lontana", "dah": "difesa_astuta"},
	"evento_10": {"titolo": "Gli Invasori Avanzano / Distruzione Crescente", "tipo": "salute",
		"a": "Gli Invasori Avanzano verso l'Interno: in una terra Costiera di ogni plancia, sposta 1 Villaggio di una o due terre verso l'interno.",
		"b": "Distruzione Crescente: su ogni plancia aggiungi 1 Flagello in una terra con o adiacente a Villaggi/Città. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "triste_tributo", "dah": "difesa_astuta"},
	"evento_11": {"titolo": "Comunità Unite / Il Flagello si Diffonde", "tipo": "salute",
		"a": "Comunità Unite: per il resto del turno Villaggi e Città hanno +1 Salute.",
		"b": "Il Flagello si Diffonde: su ogni plancia aggiungi 1 Flagello in una terra adiacente a una terra con Flagello. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "predare_gli_incauti", "dah": "maggiore_eta_costiera"},
	"evento_12": {"titolo": "Esploratori Preparati / Il Flagello si Diffonde", "tipo": "salute",
		"a": "Esploratori Ben Preparati: per il resto del turno gli Esploratori hanno +1 Salute.",
		"b": "Il Flagello si Diffonde: su ogni plancia aggiungi 1 Flagello in una terra adiacente a una terra con Flagello. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "bestie_in_cerca", "dah": "maggiore_eta_interna"},
	"evento_13": {"titolo": "La Popolazione Cresce / Il Potere Svanisce", "tipo": "salute",
		"a": "La Popolazione Cresce: su ogni plancia aggiungi 1 Villaggio in una terra con Esploratori/Villaggi.",
		"b": "Il Potere Svanisce: ogni Spirito sceglie se distruggere 2 sue Presenze, dimenticare 2 Poteri o togliere dal gioco 1 Flagello della carta Flagello.",
		"seg": "febbre_delle_sabbie", "dah": "offerte_di_danze"},
	"evento_14": {"titolo": "Sviluppo Urbano / Pozze di Flagello", "tipo": "salute",
		"a": "Sviluppo Urbano: nella prossima Devastazione normale ogni Città fa +2 Danni.",
		"b": "Pozze di Flagello Purulento: su ogni plancia con Invasori aggiungi 1 Flagello in una terra con almeno 2 Flagelli, senza propagazione.",
		"seg": "piaghe_persistenti", "dah": "aspetto_feroce"},
	"evento_15": {"titolo": "Agricoltura Intensiva / Città Sovraffollate", "tipo": "salute",
		"a": "Agricoltura Intensiva: nella prossima Devastazione normale ogni Villaggio fa +1 Danno.",
		"b": "Città Sovraffollate: su ogni plancia con Città aggiungi 1 Flagello in una terra con Città. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "predare_gli_incauti", "dah": "maggiore_eta_giungla_palude"},
	"evento_16": {"titolo": "Terre Promettenti / Nuove Colture", "tipo": "salute",
		"a": "Terre Promettenti: quando si Esplora, una volta per plancia, metti 1 Villaggio invece di 1 Esploratore.",
		"b": "Nuove Colture da Reddito: gli Invasori Devastano subito in un terreno che non compare sotto nessuna Azione. Si evita distruggendo 2 Presenze per plancia.",
		"seg": "bestie_provocate", "dah": "difesa_astuta"},
	"a_strange_madness_among_the_beasts": {"titolo": "Una Strana Follia tra le Bestie", "tipo": "scelta",
		"a": "Lasciale Infuriare fino alla Morte: ogni Bestia distrugge 1 Dahan; togli 1 Bestia da ogni plancia.",
		"b": "Guida la Follia (3 Energia per ogni Bestia da tenere, almeno 3; aiuta Animale): togli quante Bestie vuoi; ogni Spirito può Spingere 1 Bestia.",
		"costo_b": 3, "aiuto_b": "animale", "seg": "frenesia_selvaggia", "dah": "cercare_una_casa_sicura"},
	"farmers_seek_the_dahan_for_aid": {"titolo": "I Coloni Chiedono Aiuto ai Dahan", "tipo": "scelta",
		"a": "Respingere gli Invasori: su ogni plancia 2 Danni ai Dahan in una terra con Villaggi/Città e Dahan; su ogni plancia 1 Flagello in una terra con almeno 2 Villaggi/Città; Villaggi e Città hanno -1 Salute fino a fine turno.",
		"b": "Istruire gli Invasori: su ogni plancia 1 Villaggio in una terra con Dahan; la prossima Devastazione normale diventa una Costruzione.",
		"seg": "nuove_malattie", "dah": ""},
	"missionaries_arrive": {"titolo": "Arrivano i Missionari", "tipo": "scelta",
		"a": "Ignorare i Contatti con i Dahan: per ogni plancia scarta il primo Potere Minore; se ha Sole, Spingi 1 Esploratore da una terra con Dahan, altrimenti sostituisci 1 Dahan con 1 Villaggio.",
		"b": "Maledire le Lingue degli Stranieri (4 Energia per giocatore; aiuta Sole): ogni Spirito aggiunge 1 Malattia in una terra con Città; 2 Paura per giocatore; nella prossima Devastazione normale le Città fanno +3 Danni.",
		"costo_b": 4, "aiuto_b": "sole", "seg": "predare_gli_incauti", "dah": ""},
	"new_species_spread": {"titolo": "Si Diffondono Nuove Specie", "tipo": "scelta",
		"a": "Lasciare Fiorire le Specie Invasive: per ogni plancia scarta il primo Potere Minore; se è Veloce, 1 Flagello in una terra con Villaggi/Città.",
		"b": "Trasmutare la Peggiore delle Specie (4 Energia per giocatore; aiuta Luna): 1 Paura per giocatore; su ogni plancia 1 Bestia in una terra con Villaggi/Città.",
		"costo_b": 4, "aiuto_b": "luna", "seg": "nuove_malattie", "dah": "offerte_di_danze"},
	"outpaced": {"titolo": "Superati in Velocità", "tipo": "scelta",
		"a": "Restare Calmi e Lenti: ogni Spirito scarta i Poteri Lenti giocati in questo turno e guadagna 1 Energia più il loro costo.",
		"b": "Tenere il Loro Passo: ogni Spirito paga 3 Energia o distrugge 2 Presenze, e può risolvere subito i suoi Poteri Lenti.",
		"seg": "piaghe_persistenti", "dah": "incursioni_in_forze"},
	"rising_interest_in_the_island": {"titolo": "Cresce l'Interesse per l'Isola", "tipo": "scelta",
		"a": "Ignorare la Curiosità: rimetti nella scatola la prima carta del mazzo Invasori; su ogni plancia 1 Villaggio in una terra senza Villaggi.",
		"b": "Tessere Menzogne (4 Energia per giocatore; aiuta Aria): rimetti nella scatola la prima carta Paura; nella prossima Devastazione normale ogni Villaggio/Città fa +1 Danno.",
		"costo_b": 4, "aiuto_b": "aria", "seg": "bestie_della_giungla", "dah": "trappole_e_lacci"},
	"sacred_sites_under_threat": {"titolo": "Luoghi Sacri Minacciati", "tipo": "scelta",
		"a": "Lasciare che la Forza dell'Isola li Respinga: ogni Luogo Sacro Spinge 1 Esploratore/Villaggio in una terra adiacente; togli 1 Flagello per giocatore dalla carta Flagello.",
		"b": "Difenderli da Sé (3 Energia per terra; aiuta Fuoco): in ogni terra con Luogo Sacro e Invasori, 2 Danni.",
		"costo_b": 3, "aiuto_b": "fuoco", "seg": "bestie_in_cerca", "dah": "oratori_degli_spiriti"},
	"war_touches_the_island_s_shores": {"titolo": "La Guerra Tocca le Coste dell'Isola", "tipo": "scelta",
		"a": "Permettere gli Attacchi: per ogni plancia scarta il primo Potere Maggiore; nella terra Costiera con più Villaggi/Città, tanti Danni agli Invasori e alla terra quanta la sua Energia.",
		"b": "Aiutare a Respingere i Nuovi Arrivati (1 Energia per giocatore): una carta Paura in più in cima al mazzo Paura.",
		"costo_b": 1, "aiuto_b": "", "seg": "bestie_nuove_case", "dah": "riconquistare_il_territorio"},
	"years_of_little_rain": {"titolo": "Anni di Poca Pioggia", "tipo": "scelta",
		"a": "Lasciar Morire le Piante: per ogni plancia scarta il primo Potere Minore; se non ha Acqua, 1 Flagello in un Deserto. Villaggi, Città e Dahan hanno -1 Salute fino a fine turno.",
		"b": "Alleviare la Siccità (4 Energia per giocatore; aiuta Acqua): ogni Spirito può aggiungere 1 Presenza in una sua terra con Dahan.",
		"costo_b": 4, "aiuto_b": "acqua", "seg": "assalto_delle_bestie", "dah": "difesa_astuta"},
}

const SEGNALINI := {
	"bestie_in_cerca": "Le Bestie si Aggirano: ogni Bestia fa 1 Paura se ci sono Invasori, altrimenti si sposta in una terra adiacente.",
	"colpiti": "Colpiti: nelle terre con Malattia o Discordia gli Invasori saltano la Devastazione.",
	"febbre_polmonare": "Febbre Polmonare: su ogni plancia 1 Malattia nella Giungla o Palude con più Villaggi/Città (almeno 1).",
	"assalto_delle_bestie": "Assalto delle Bestie: ogni Bestia fa 2 Danni. Togli ogni segnalino che distrugge un Villaggio o una Città.",
	"predare_gli_incauti": "Predare gli Incauti: ogni Bestia distrugge 1 Esploratore. Aggiungi 1 Bestia su una plancia che non ne ha.",
	"triste_tributo": "Triste Tributo: su ogni plancia, in una terra con Malattia, 2 Danni agli Invasori e 2 Danni ai Dahan.",
	"caccia_lontana": "Caccia Lontana: su ogni plancia Spingi 1 Bestia in una terra adiacente senza Flagello, dove fa 1 Danno.",
	"febbre_delle_sabbie": "Febbre delle Sabbie: su ogni plancia 1 Malattia nel Deserto o Montagna con più Villaggi/Città (almeno 1).",
	"piaghe_persistenti": "Piaghe Persistenti: su ogni plancia aggiungi 1 Malattia; in questa fase la Malattia non ferma le Costruzioni.",
	"bestie_provocate": "Bestie Provocate: su ogni plancia 1 Bestia in una terra senza Flagello che ha Villaggi.",
	"nuove_malattie": "Nuove Malattie: su metà delle plance (per eccesso) 1 Malattia in una terra con Dahan e Invasori, e 2 Danni ai Dahan lì.",
	"bestie_della_giungla": "Bestie della Giungla: su ogni plancia 1 Bestia in una Giungla senza Flagello; 1 Paura se ci sono Invasori.",
	"bestie_nuove_case": "Le Bestie Trovano Nuove Case: su ogni plancia Spingi 1 Bestia in una terra adiacente senza Flagello; 1 Paura se ci sono Invasori.",
	"frenesia_selvaggia": "Frenesia Selvaggia: ogni Bestia distrugge 1 Esploratore e fa 2 Danni.",
}

const DAHAN := {
	"lasciare_la_terra_arida": "Lasciare la Terra Arida: su ogni plancia Spingi 2 Dahan da una terra con Flagello in una senza.",
	"ritirata": "Ritirata: su ogni plancia Spingi 2 Dahan da una terra con Città in una senza.",
	"curare_la_terra": "Curare la Terra: su ogni plancia togli 1 Flagello da una terra con almeno 2 Dahan.",
	"maggiore_eta_montagna_deserto": "Maggiore Età: su ogni plancia 1 Dahan in una Montagna o Deserto con Dahan.",
	"maggiore_eta_costiera": "Maggiore Età: su ogni plancia 1 Dahan in una terra Costiera con Dahan.",
	"maggiore_eta_interna": "Maggiore Età: su ogni plancia 1 Dahan in una terra Interna con Dahan.",
	"maggiore_eta_giungla_palude": "Maggiore Età: su ogni plancia 1 Dahan in una Giungla o Palude con Dahan.",
	"offensiva_avventata": "Offensiva Avventata: su ogni plancia, in una terra con almeno 2 Dahan e 2 Villaggi/Città, ogni Dahan distrugge 1 Villaggio/Città; aggiungi 1 Flagello.",
	"risvegliare_gli_spiriti": "Risvegliare gli Spiriti: ogni Spirito con almeno 3 Dahan nelle sue terre può usare subito un Potere Lento.",
	"aspetto_feroce": "Aspetto Feroce: 1 Paura per ogni terra con Invasori dove i Dahan sono più numerosi di Villaggi/Città.",
	"scacciare_gli_intrusi": "Scacciare gli Intrusi: ogni giocatore può Spingere 1 Esploratore/Villaggio da una terra con Dahan.",
	"difesa_astuta": "Difesa Astuta: durante la Devastazione, in ogni terra, Difesa 1 per ogni Dahan.",
	"offerte_di_danze": "Offerte di Forme e Danze: ogni Spirito con almeno 2 Dahan nelle sue terre guadagna 1 Energia.",
	"incursioni_in_forze": "Incursioni in Forze: ogni Spirito sceglie una terra diversa dove i Dahan superano Villaggi/Città: ogni Dahan fa 1 Danno.",
	"trappole_e_lacci": "Trappole e Lacci: su ogni plancia 1 Terra Selvaggia in una terra con Dahan.",
	"oratori_degli_spiriti": "Gli Oratori Risolvono gli Enigmi del Potere: ogni Spirito con almeno 4 Dahan nelle sue terre guadagna un Potere Minore.",
	"riconquistare_il_territorio": "Riconquistare il Territorio: ogni giocatore può Spingere 1 Dahan in una terra adiacente, facendo 1 Danno lì.",
	"cercare_una_casa_sicura": "Cercare una Casa Sicura: su ogni plancia Spingi 2 Dahan da una terra con Bestie/Malattia/Selvaggio in una senza.",
}


## Francia 2 (Lavoro Forzato): la Rivolta degli Schiavi entra nel mazzo come 3o o 4o Evento.
const RIVOLTA := "rivolta_degli_schiavi"
const RIVOLTA_TITOLO := "Rivolta degli Schiavi"
const RIVOLTA_TESTI := {
	"a": "Piccola Sommossa: su ogni plancia aggiungi 1 Discordia a 1 Villaggio. Poi si pesca un altro Evento e questa carta torna nel mazzo degli Eventi.",
	"b": "Rivolta: su ogni plancia distruggi 1 Villaggio e aggiungi 1 Discordia a 2 Villaggi o Città. Poi ogni Invasore subisce 1 Danno per ogni Discordia che ha. Si pesca un altro Evento e questa carta viene scartata.",
	"aiuto": "Sostenere la Rivolta: gli Invasori con Discordia subiscono 1 Danno per ogni Dahan presente. Aggiungi 1 Dahan per ogni Villaggio o Città distrutti così.",
}


static func inserisci_rivolta(st: Stato) -> void:
	st.mazzo_eventi.erase(RIVOLTA)
	st.mazzo_eventi.insert(mini(st.mazzo_eventi.size(), 2 + randi() % 2), RIVOLTA)


static func _danneggia_pezzo(m: Motore, pz: Dictionary, quanti: int, causa: String) -> bool:
	var st := m.stato
	if quanti <= 0 or not st.pezzi.has(pz["id"]):
		return false
	if quanti >= st.salute_residua(pz):
		m.distruggi(pz["id"], causa)
		return true
	m.applica(Evento.new(Evento.Tipo.DANNO, {"terra": pz["terra"], "quantita": quanti, "bersaglio_id": pz["id"]}))
	return false


static func _rivolta_degli_schiavi(p: Partita) -> void:
	var st := p.s()
	var m := p.m
	m.fase("evento", {"carta": RIVOLTA})
	var fase3 := fase_invasori(st) >= 3
	m.messaggio("evento", {"carta": RIVOLTA, "titolo": RIVOLTA_TITOLO, "corpo": RIVOLTA_TESTI["b" if fase3 else "a"]})
	var discordia := func(pz: Dictionary) -> void:
		m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia", "terra": pz["terra"], "id": pz["id"], "elementi": ["fuoco"]}))
	for lettera in _plance(st):
		var con_villaggi := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0)
		if not fase3:
			if not con_villaggi.is_empty():
				# dove ci sono più Dahan, così il Sostegno colpisce
				discordia.call(st.pezzi_in(_migliore(con_villaggi, func(t): return st.conta(t, "dahan")), "villaggio")[0])
			continue
		if not con_villaggi.is_empty():
			m.distruggi(st.pezzi_in(_migliore(con_villaggi, func(t): return st.conta(t, "dahan")), "villaggio")[0]["id"], "rivolta")
		var edifici: Array = []
		for k in _terre(st, lettera):
			edifici.append_array(st.pezzi_in(k, "citta") + st.pezzi_in(k, "villaggio"))
		edifici.sort_custom(func(x, y): return st.conta(x["terra"], "dahan") > st.conta(y["terra"], "dahan"))
		for i in mini(2, edifici.size()):
			discordia.call(edifici[i])
	if fase3:
		for k in st.terre_di_gioco():
			for pz in st.invasori_in(k):
				_danneggia_pezzo(m, pz, st.discordia_di(pz), "rivolta")
	if st.sconfitta != "" or st.vittoria != "":
		return
	# Sostenere la Rivolta (Evento dei Dahan)
	m.messaggio("evento", {"carta": RIVOLTA, "titolo": "Evento dei Dahan", "corpo": RIVOLTA_TESTI["aiuto"]})
	for k in st.terre_di_gioco():
		var dahan := st.conta(k, "dahan")
		if dahan == 0:
			continue
		var nuovi := 0
		for pz in st.invasori_in(k):
			if st.discordia_di(pz) > 0 and _danneggia_pezzo(m, pz, dahan, "dahan") and pz["tipo"] != "esploratore":
				nuovi += 1
		for i in nuovi:
			m.aggiungi("dahan", k)
	if not fase3:
		inserisci_rivolta(st)
	if not st.mazzo_eventi.is_empty() and st.sconfitta == "" and st.vittoria == "":
		var altro: String = st.mazzo_eventi.pop_front()
		if altro == RIVOLTA:
			if st.mazzo_eventi.is_empty():
				return
			var dopo: String = st.mazzo_eventi.pop_front()
			st.mazzo_eventi.insert(0, RIVOLTA)
			altro = dopo
		await risolvi(p, altro)


static func mazzo() -> Array:
	var r: Array = EVENTI.keys()
	r.shuffle()
	return r


## Fase degli Invasori: la più alta tra le carte già rivelate.
static func fase_invasori(st: Stato) -> int:
	var f := 1
	for slot in [st.slot_devasta, st.slot_costruisci, st.slot_esplora]:
		if slot != "":
			f = maxi(f, Partita._fase_carta_statica(slot))
	return f


# ---------------------------------------------------------------- risoluzione

static func risolvi(p: Partita, id: String) -> void:
	var st := p.s()
	var m := p.m
	p.m.nuovo_contesto("")
	if id == RIVOLTA:
		await _rivolta_degli_schiavi(p)
		return
	if EventiJE.EVENTI.has(id):
		await EventiJE.risolvi(p, id)
		return
	if EventiNI.EVENTI.has(id):
		await EventiNI.risolvi(p, id)
		return
	var ev: Dictionary = EVENTI[id]
	m.fase("evento", {"carta": id})
	var parte := "a"
	match ev["tipo"]:
		"fasi":
			parte = "a" if fase_invasori(st) == 1 else "b"
		"terrore":
			parte = "b" if st.livello_terrore() >= int(ev["soglia_b"]) else "a"
		"salute":
			parte = "b" if st.isola_flagellata else "a"
		"scelta":
			parte = await _scelta(p, id, ev)
	m.messaggio("evento", {"carta": id, "titolo": ev["titolo"], "corpo": ev[parte]})
	await _principale(p, id, parte)
	if st.sconfitta != "":
		return
	if ev["seg"] != "":
		m.messaggio("evento", {"carta": id, "titolo": "Evento dei segnalini", "corpo": SEGNALINI[ev["seg"]]})
		_segnalini(p, ev["seg"])
	if st.sconfitta != "":
		return
	if ev["dah"] != "":
		m.messaggio("evento", {"carta": id, "titolo": "Evento dei Dahan", "corpo": DAHAN[ev["dah"]]})
		await _dahan(p, ev["dah"])


## Scelta del Gruppo: il primo umano decide; altrimenti una regola semplice.
static func _scelta(p: Partita, id: String, ev: Dictionary) -> String:
	var st := p.s()
	var costo := _costo(p, ev)
	var energia := 0
	for sid in st.ordine_spiriti:
		energia += int(st.spiriti[sid]["energia"])
	var puo_b: bool = costo <= energia
	var umano := _umano(p)
	var testi := [ev["a"], ev["b"] + ("" if puo_b else "  [Energia insufficiente]")]
	if umano != "":
		var i: int = await p.decisori[umano].scegli_tra_testi(p, umano, ev["titolo"], testi)
		if i == 1 and puo_b:
			_paga(p, costo)
			return "b"
		return "a"
	# IA: sceglie la parte b quando è economica o quando la parte a farebbe molto male
	var preferisci_b := false
	match id:
		"a_strange_madness_among_the_beasts":
			preferisci_b = false
		"farmers_seek_the_dahan_for_aid":
			preferisci_b = st.flagello_totale() <= 6
		"outpaced":
			preferisci_b = false
		"war_touches_the_island_s_shores":
			preferisci_b = puo_b
		_:
			preferisci_b = puo_b and costo <= energia - st.ordine_spiriti.size() * 2
	if preferisci_b and puo_b:
		_paga(p, costo)
		return "b"
	return "a"


static func _umano(p: Partita) -> String:
	for sid in p.s().ordine_spiriti:
		if p.decisori.has(sid) and p.decisori[sid].has_method("scegli_tra_testi") and not p.decisori[sid].has_method("pianifica"):
			return sid
	return ""


## Costo della parte b: per giocatore (o per terra), meno 1 per ogni elemento che aiuta tra le carte giocate.
static func _costo(p: Partita, ev: Dictionary) -> int:
	var st := p.s()
	if not ev.has("costo_b"):
		return 0
	var n := st.ordine_spiriti.size()
	var costo: int = int(ev["costo_b"]) * n
	if ev.get("aiuto_b", "") != "":
		var aiuti := 0
		for sid in st.ordine_spiriti:
			aiuti += int(st.elementi(sid).get(ev["aiuto_b"], 0))
		costo = maxi(0, costo - aiuti)
	return costo


static func _paga(p: Partita, costo: int) -> void:
	var st := p.s()
	var resto := costo
	var ordine: Array = st.ordine_spiriti.duplicate()
	ordine.sort_custom(func(a, b): return int(st.spiriti[a]["energia"]) > int(st.spiriti[b]["energia"]))
	while resto > 0:
		var pagato := false
		for sid in ordine:
			if resto > 0 and int(st.spiriti[sid]["energia"]) > 0:
				p.m.energia(sid, -1)
				resto -= 1
				pagato = true
		if not pagato:
			break


# ---------------------------------------------------------------- utilità

static func _plance(st: Stato) -> Array:
	var r: Array = []
	for k in st.terre_di_gioco():
		if not st.terre[k]["isola"] in r:
			r.append(st.terre[k]["isola"])
	return r


static func _terre(st: Stato, lettera: String, filtro: Callable = Callable()) -> Array:
	var r: Array = []
	for k in st.terre_di_gioco():
		if st.terre[k]["isola"] == lettera and (not filtro.is_valid() or filtro.call(k)):
			r.append(k)
	return r


static func _edifici(st: Stato, k: String) -> int:
	return st.conta_tipi(k, ["villaggio", "citta"])


static func _primo(st: Stato, k: String, tipi: Array) -> Dictionary:
	for t in tipi:
		var l: Array = st.pezzi_in(k, t)
		if not l.is_empty():
			return l[0]
	return {}


static func _adiacenti(st: Stato, k: String) -> Array:
	return st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a))


static func _migliore(lista: Array, valore: Callable) -> String:
	var best := ""
	var bv := -INF
	for k in lista:
		var v: float = valore.call(k)
		if v > bv:
			bv = v
			best = k
	return best


## Flagello con prevenzione: si evita distruggendo n Presenze sulla plancia (decide il primo umano, o l'IA).
static func _flagello_evitabile(p: Partita, lettera: String, terra: String, n: int) -> void:
	var st := p.s()
	var m := p.m
	if terra == "":
		return
	var presenze: Array = []
	for k in _terre(st, lettera):
		presenze.append_array(st.pezzi_in(k, "presenza"))
	if presenze.size() >= n:
		var evita := false
		var umano := _umano(p)
		if umano != "":
			var i: int = await p.decisori[umano].scegli_tra_testi(p, umano, "Flagello sulla plancia " + lettera,
				["Lascia arrivare il Flagello in " + terra, "Distruggi %d Presenze sulla plancia per evitarlo" % n])
			evita = i == 1
		else:
			# l'IA lo evita quando il Flagello è pericoloso (propagazione o riserva bassa) e le Presenze avanzano
			evita = (st.conta(terra, "flagello") > 0 or st.flagello_totale() <= 4) and presenze.size() >= n + 2
		if evita:
			presenze.sort_custom(func(a, b): return st.presenza_di(a["spirito"], a["terra"]) > st.presenza_di(b["spirito"], b["terra"]))
			for i in n:
				m.distruggi(presenze[i]["id"], "evento")
			return
	m.aggiungi_flagello(terra)


static func _scarta_minore(st: Stato) -> String:
	if st.mazzo_minori.is_empty():
		st.mazzo_minori.append_array(st.scarti_minori)
		st.scarti_minori.clear()
		st.mazzo_minori.shuffle()
	if st.mazzo_minori.is_empty():
		return ""
	var c: String = st.mazzo_minori.pop_front()
	st.scarti_minori.append(c)
	return c


# ---------------------------------------------------------------- eventi principali

static func _principale(p: Partita, id: String, parte: String) -> void:
	var st := p.s()
	var m := p.m
	var mod := st.mod_turno
	match id + "_" + parte:
		"evento_01_a":
			for k in st.terre_di_gioco():
				if st.terre[k]["costiera"] and st.conta(k, "esploratore") > 0:
					var interne := _adiacenti(st, k).filter(func(a): return not st.terre[a]["costiera"])
					if not interne.is_empty():
						m.sposta(st.pezzi_in(k, "esploratore")[0]["id"], interne[0])
		"evento_01_b":
			var piena := _migliore(st.terre_di_gioco(), func(k): return st.invasori_in(k).size())
			if piena != "":
				for a in _adiacenti(st, piena):
					var pz := _primo(st, piena, ["esploratore", "villaggio"])
					if pz.is_empty():
						break
					m.sposta(pz["id"], a)
		"evento_02_a":
			mod["esplora_extra"] = 1
		"evento_02_b":
			for k in st.terre_di_gioco():
				var v := st.conta(k, "villaggio")
				if v >= 2:
					for i in int(ceil(v / 2.0)):
						m.sostituisci(st.pezzi_in(k, "villaggio")[0]["id"], "citta")
		"evento_03_a":
			for lettera in _plance(st):
				var sacri := _terre(st, lettera, func(k):
					for sid in st.ordine_spiriti:
						if st.e_luogo_sacro(sid, k):
							return true
					return false)
				if sacri.is_empty():
					continue
				var k: String = sacri[0]
				for a in _adiacenti(st, k):
					if st.conta(a, "esploratore") > 0:
						m.sposta(st.pezzi_in(a, "esploratore")[0]["id"], k)
						break
				m.aggiungi("esploratore", k)
		"evento_03_b":
			mod["devasta_extra"] = int(mod.get("devasta_extra", 0)) + 1
		"evento_04_a":
			var n := 0
			for sid in st.ordine_spiriti:
				if not st.luoghi_sacri(sid).is_empty():
					n += 1
			m.aggiungi_paura(n)
			mod["dopo_scorrimento_racconti"] = true
		"evento_04_b":
			mod["dopo_scorrimento_fortificazione"] = true
		"evento_05_a":
			for lettera in _plance(st):
				for k in _terre(st, lettera):
					if st.conta(k, "dahan") != 1:
						continue
					var vicino_citta: bool = st.conta(k, "citta") > 0 or _adiacenti(st, k).any(func(a): return st.conta(a, "citta") > 0)
					if vicino_citta:
						m.sostituisci(st.pezzi_in(k, "dahan")[0]["id"], "villaggio")
						break
		"evento_05_b":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and _edifici(st, k) > 0)
				var k := _migliore(cand, func(t): return st.conta(t, "dahan"))
				if k != "":
					m.danneggia_dahan(k, 3, "evento")
		"evento_06_a":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return not st.ha_invasori(k) and st.conta(k, "dahan") == 0)
				if not cand.is_empty():
					m.aggiungi("esploratore", cand[0])
		"evento_06_b":
			mod["devasta_presenza"] = 3
		"evento_07_a":
			mod["esplora_distanza"] = true
		"evento_07_b":
			mod["devasta_affollata"] = 3
		"evento_08_a":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return not st.terre[k]["costiera"] and st.conta(k, "esploratore") > 0)
				if not cand.is_empty():
					m.sostituisci(st.pezzi_in(cand[0], "esploratore")[0]["id"], "villaggio")
		"evento_08_b":
			for lettera in _plance(st):
				if _terre(st, lettera, func(k): return st.ha_invasori(k)).is_empty():
					continue
				var cand := _terre(st, lettera, func(k): return not st.terre[k]["costiera"])
				await _flagello_evitabile(p, lettera, _migliore(cand, func(k): return -st.conta(k, "flagello") * 10 - st.conta(k, "presenza")), 3)
		"evento_09_a":
			for k in st.terre_di_gioco():
				if st.conta(k, "esploratore") >= 2:
					var libere := _adiacenti(st, k).filter(func(a): return not st.ha_invasori(a))
					if not libere.is_empty():
						m.sposta(st.pezzi_in(k, "esploratore")[0]["id"], libere[0])
		"evento_09_b", "evento_10_b", "evento_11_b", "evento_12_b", "evento_15_b":
			for lettera in _plance(st):
				var cand: Array = []
				match id:
					"evento_09":
						if _terre(st, lettera, func(k): return st.ha_invasori(k)).is_empty():
							continue
						cand = _terre(st, lettera, func(k): return st.terre[k]["costiera"])
					"evento_10":
						cand = _terre(st, lettera, func(k): return _edifici(st, k) > 0 or _adiacenti(st, k).any(func(a): return _edifici(st, a) > 0))
					"evento_11", "evento_12":
						cand = _terre(st, lettera, func(k): return _adiacenti(st, k).any(func(a): return st.conta(a, "flagello") > 0))
					"evento_15":
						cand = _terre(st, lettera, func(k): return st.conta(k, "citta") > 0)
				if cand.is_empty():
					continue
				# si sceglie la terra dove fa meno male: senza Flagello (niente propagazione) e senza Presenze
				var k := _migliore(cand, func(t): return -st.conta(t, "flagello") * 10 - st.conta(t, "presenza"))
				await _flagello_evitabile(p, lettera, k, 2)
				if st.sconfitta != "":
					return
		"evento_10_a":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.terre[k]["costiera"] and st.conta(k, "villaggio") > 0)
				if cand.is_empty():
					continue
				var k: String = cand[0]
				var interne := _adiacenti(st, k).filter(func(a): return not st.terre[a]["costiera"])
				if not interne.is_empty():
					m.sposta(st.pezzi_in(k, "villaggio")[0]["id"], interne[0])
		"evento_11_a":
			mod["salute_edifici"] = 1
		"evento_12_a":
			mod["salute_esploratori"] = 1
		"evento_13_a":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta_tipi(k, ["esploratore", "villaggio"]) > 0)
				if not cand.is_empty():
					m.aggiungi("villaggio", cand[0])
		"evento_13_b":
			for sid in st.ordine_spiriti:
				var sp: Dictionary = st.spiriti[sid]
				var carte: int = sp["mano"].size() + sp["scarti"].size()
				var i := 2
				if p.decisori.has(sid) and p.decisori[sid].has_method("scegli_tra_testi") and not p.decisori[sid].has_method("pianifica"):
					i = await p.decisori[sid].scegli_tra_testi(p, sid, "Il Potere Svanisce",
						["Distruggi 2 tue Presenze", "Dimentica 2 Poteri", "Togli dal gioco 1 Flagello della carta Flagello"])
				elif st.flagello_totale() > 5:
					i = 2
				elif carte >= 6:
					i = 1
				else:
					i = 0
				match i:
					0:
						m.distruggi_una_presenza(sid)
						m.distruggi_una_presenza(sid)
					1:
						for j in mini(2, carte):
							var c: String = await p.decisori[sid].scegli_carta_da_dimenticare(p, sid)
							p.dimentica(sid, c)
					2:
						m.applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": st.flagello_carta - 1}))
						if st.flagello_carta <= 0 and st.isola_flagellata:
							st.sconfitta = "flagello"
							return
		"evento_14_a":
			st.mod_persistenti["citta_extra"] = 2
		"evento_14_b":
			for lettera in _plance(st):
				if _terre(st, lettera, func(k): return st.ha_invasori(k)).is_empty():
					continue
				var cand := _terre(st, lettera, func(k): return st.conta(k, "flagello") >= 2)
				if not cand.is_empty():
					m.aggiungi_flagello(cand[0], false)
		"evento_15_a":
			st.mod_persistenti["villaggi_extra"] = 1
		"evento_16_a":
			mod["esplora_villaggio"] = true
		"evento_16_b":
			var terreno := _terreno_non_mostrato(st)
			if terreno != "":
				for lettera in _plance(st):
					var cand := _terre(st, lettera, func(k): return st.terre[k]["terreno"] == terreno and st.ha_invasori(k))
					if cand.is_empty():
						continue
					var presenze := 0
					for k in _terre(st, lettera):
						presenze += st.conta(k, "presenza")
					var evita := false
					var umano := _umano(p)
					if presenze >= 2 and umano != "":
						var i: int = await p.decisori[umano].scegli_tra_testi(p, umano, "Nuove Colture sulla plancia " + lettera,
							["Lascia Devastare (" + terreno + ")", "Distruggi 2 Presenze sulla plancia per evitarlo"])
						evita = i == 1
					elif presenze >= 4:
						evita = true
					if evita:
						for j in 2:
							for k in _terre(st, lettera):
								if st.conta(k, "presenza") > 0:
									m.distruggi(st.pezzi_in(k, "presenza")[0]["id"], "evento")
									break
						continue
					for k in cand:
						m.devasta_terra(k)
		"a_strange_madness_among_the_beasts_a":
			for k in st.terre_di_gioco():
				for i in st.conta(k, "bestia"):
					if st.conta(k, "dahan") > 0:
						m.distruggi(st.pezzi_in(k, "dahan")[0]["id"], "bestie")
			for lettera in _plance(st):
				for k in _terre(st, lettera):
					if st.conta(k, "bestia") > 0:
						m.rimuovi(st.pezzi_in(k, "bestia")[0]["id"])
						break
		"a_strange_madness_among_the_beasts_b":
			pass   # le Bestie restano dove sono: il costo è stato pagato per tenerle tutte
		"farmers_seek_the_dahan_for_aid_a":
			for lettera in _plance(st):
				var c1 := _terre(st, lettera, func(k): return _edifici(st, k) > 0 and st.conta(k, "dahan") > 0)
				if not c1.is_empty():
					m.danneggia_dahan(c1[0], 2, "evento")
				var c2 := _terre(st, lettera, func(k): return _edifici(st, k) >= 2)
				if not c2.is_empty():
					m.aggiungi_flagello(_migliore(c2, func(k): return -st.conta(k, "flagello")))
					if st.sconfitta != "":
						return
			mod["salute_meno_edifici"] = 1
		"farmers_seek_the_dahan_for_aid_b":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0)
				if not cand.is_empty():
					m.aggiungi("villaggio", cand[0])
			st.mod_persistenti["devasta_diventa_costruzione"] = true
		"missionaries_arrive_a":
			for lettera in _plance(st):
				var c := _scarta_minore(st)
				var con_dahan := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0)
				if con_dahan.is_empty():
					continue
				if c != "" and "sole" in Dati.poteri[c]["elementi"]:
					for k in con_dahan:
						if st.conta(k, "esploratore") > 0:
							var adj := _adiacenti(st, k)
							if not adj.is_empty():
								m.sposta(st.pezzi_in(k, "esploratore")[0]["id"], adj[0])
							break
				else:
					m.sostituisci(st.pezzi_in(con_dahan[0], "dahan")[0]["id"], "villaggio")
		"missionaries_arrive_b":
			for sid in st.ordine_spiriti:
				var cand := st.terre_di_gioco().filter(func(k): return st.conta(k, "citta") > 0)
				if not cand.is_empty():
					m.aggiungi("malattia", cand[0])
			m.aggiungi_paura(2 * st.ordine_spiriti.size())
			st.mod_persistenti["citta_extra"] = int(st.mod_persistenti.get("citta_extra", 0)) + 3
		"new_species_spread_a":
			for lettera in _plance(st):
				var c := _scarta_minore(st)
				if c != "" and Dati.poteri[c]["velocita"] == "veloce":
					var cand := _terre(st, lettera, func(k): return _edifici(st, k) > 0)
					if not cand.is_empty():
						m.aggiungi_flagello(_migliore(cand, func(k): return -st.conta(k, "flagello")))
						if st.sconfitta != "":
							return
		"new_species_spread_b":
			m.aggiungi_paura(st.ordine_spiriti.size())
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return _edifici(st, k) > 0)
				if not cand.is_empty():
					m.aggiungi("bestia", cand[0])
		"outpaced_a":
			for sid in st.ordine_spiriti:
				var sp: Dictionary = st.spiriti[sid]
				for c in sp["giocate"].duplicate():
					if Dati.poteri.has(c) and Dati.poteri[c]["velocita"] == "lenta":
						sp["giocate"].erase(c)
						sp["scarti"].append(c)
						m.energia(sid, 1 + st.costo_carta(c))
		"outpaced_b":
			for sid in st.ordine_spiriti:
				if int(st.spiriti[sid]["energia"]) >= 3:
					m.energia(sid, -3)
				else:
					m.distruggi_una_presenza(sid)
					m.distruggi_una_presenza(sid)
			await p.usa_lenti_subito()
		"rising_interest_in_the_island_a":
			if not st.mazzo_invasori.is_empty():
				st.mazzo_invasori.pop_front()
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "villaggio") == 0)
				if not cand.is_empty():
					m.aggiungi("villaggio", cand[0])
		"rising_interest_in_the_island_b":
			if not st.mazzo_paura.is_empty():
				st.mazzo_paura.pop_front()
			st.mod_persistenti["villaggi_extra"] = int(st.mod_persistenti.get("villaggi_extra", 0)) + 1
			st.mod_persistenti["citta_extra"] = int(st.mod_persistenti.get("citta_extra", 0)) + 1
		"sacred_sites_under_threat_a":
			for sid in st.ordine_spiriti:
				for k in st.luoghi_sacri(sid):
					var pz := _primo(st, k, ["esploratore", "villaggio"])
					var adj := _adiacenti(st, k)
					if not pz.is_empty() and not adj.is_empty():
						m.sposta(pz["id"], adj[0])
			var n := st.ordine_spiriti.size()
			m.applica(Evento.new(Evento.Tipo.FLAGELLO, {"carta_rimasti": maxi(1, st.flagello_carta - n)}))
		"sacred_sites_under_threat_b":
			for k in st.terre_di_gioco():
				var sacro := false
				for sid in st.ordine_spiriti:
					sacro = sacro or st.e_luogo_sacro(sid, k)
				if sacro and st.ha_invasori(k):
					m.danneggia_invasori(k, 2, "evento")
		"war_touches_the_island_s_shores_a":
			for lettera in _plance(st):
				if st.mazzo_maggiori.is_empty():
					break
				var c: String = st.mazzo_maggiori.pop_front()
				st.scarti_maggiori.append(c)
				var danno: int = int(Dati.poteri[c]["costo"])
				var cand := _terre(st, lettera, func(k): return st.terre[k]["costiera"])
				var k := _migliore(cand, func(t): return _edifici(st, t))
				if k == "":
					continue
				var netto := maxi(0, danno - int(st.difese.get(k, 0)))
				if netto > 0:
					m.danneggia_invasori(k, netto, "guerra")
					if netto >= 2:
						m.aggiungi_flagello(k)
						if st.sconfitta != "":
							return
		"war_touches_the_island_s_shores_b":
			if not st.mazzo_paura.is_empty():
				st.paura_da_risolvere.append(st.mazzo_paura.pop_front())
		"years_of_little_rain_a":
			for lettera in _plance(st):
				var c := _scarta_minore(st)
				if c != "" and not "acqua" in Dati.poteri[c]["elementi"]:
					var cand := _terre(st, lettera, func(k): return st.terre[k]["terreno"] == "deserto")
					if not cand.is_empty():
						m.aggiungi_flagello(_migliore(cand, func(k): return -st.conta(k, "flagello")))
						if st.sconfitta != "":
							return
			mod["salute_meno_tutti"] = 1
		"years_of_little_rain_b":
			for sid in st.ordine_spiriti:
				var cand: Array = st.terre_con_presenza(sid).filter(func(k): return st.conta(k, "dahan") > 0)
				var origine := Effetti.origine_consigliata(st, sid)
				if not cand.is_empty() and origine != "":
					Effetti.new(m, sid).aggiungi_presenza_da_traccia(sid, cand[0], origine)


## Terreno che non compare sotto nessuna Azione degli Invasori (il più affollato, a parità).
static func _terreno_non_mostrato(st: Stato) -> String:
	var mostrati: Array = []
	for slot in [st.slot_devasta, st.slot_costruisci, st.slot_esplora]:
		if slot != "":
			mostrati.append_array(Partita.terreni_carta(slot))
	var best := ""
	var bv := -1
	for t in ["montagna", "giungla", "palude", "deserto"]:
		if t in mostrati:
			continue
		var n := 0
		for k in st.terre_di_terreno(t):
			n += st.invasori_in(k).size()
		if n > bv:
			bv = n
			best = t
	return best


## Effetti rinviati a dopo lo scorrimento delle carte Invasore.
static func dopo_scorrimento(p: Partita) -> void:
	var st := p.s()
	var m := p.m
	if st.mod_turno.get("dopo_scorrimento_racconti", false):
		for k in st.terre_di_gioco():
			for sid in st.ordine_spiriti:
				if st.e_luogo_sacro(sid, k):
					m.aggiungi("esploratore", k)
					break
	if st.mod_turno.get("dopo_scorrimento_fortificazione", false):
		var t := _terreno_non_mostrato(st)
		if t != "":
			m.costruisci([t], "costruisci")


# ---------------------------------------------------------------- eventi dei segnalini

static func _segnalini(p: Partita, chiave: String) -> void:
	var st := p.s()
	var m := p.m
	var mod := st.mod_turno
	match chiave:
		"bestie_in_cerca":
			for k in st.terre_di_gioco():
				for b in st.pezzi_in(k, "bestia"):
					if st.ha_invasori(k):
						m.aggiungi_paura(1)
					else:
						var adj := _adiacenti(st, k)
						if not adj.is_empty():
							m.sposta(b["id"], adj[randi() % adj.size()])
		"colpiti":
			for k in st.terre_di_gioco():
				if st.conta(k, "malattia") > 0 or st.conta_discordia(k) > 0:
					if not st.salta.has(k):
						st.salta[k] = []
					st.salta[k].append("devasta")
		"febbre_polmonare", "febbre_delle_sabbie":
			var terreni := ["giungla", "palude"] if chiave == "febbre_polmonare" else ["deserto", "montagna"]
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.terre[k]["terreno"] in terreni and _edifici(st, k) > 0)
				var k := _migliore(cand, func(t): return _edifici(st, t))
				if k != "":
					m.aggiungi("malattia", k)
		"assalto_delle_bestie":
			for k in st.terre_di_gioco():
				var n := st.conta(k, "bestia")
				if n > 0 and st.ha_invasori(k):
					var edifici := _edifici(st, k)
					m.danneggia_invasori(k, 2 * n, "bestie")
					if _edifici(st, k) < edifici:
						m.rimuovi(st.pezzi_in(k, "bestia")[0]["id"])
		"predare_gli_incauti":
			for k in st.terre_di_gioco():
				for i in st.conta(k, "bestia"):
					if st.conta(k, "esploratore") > 0:
						m.distruggi(st.pezzi_in(k, "esploratore")[0]["id"], "bestie")
			for lettera in _plance(st):
				if _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0).is_empty():
					var cand := _terre(st, lettera, func(k): return st.ha_invasori(k))
					if cand.is_empty():
						cand = _terre(st, lettera)
					m.aggiungi("bestia", cand[0])
					break
		"triste_tributo":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "malattia") > 0)
				var k := _migliore(cand, func(t): return st.invasori_in(t).size() - st.conta(t, "dahan"))
				if k != "":
					m.danneggia_invasori(k, 2, "malattia")
					m.danneggia_dahan(k, 2, "malattia")
		"caccia_lontana", "bestie_nuove_case":
			for lettera in _plance(st):
				var con_b := _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0)
				if con_b.is_empty():
					continue
				var da: String = con_b[0]
				var adj := _adiacenti(st, da).filter(func(a): return st.conta(a, "flagello") == 0)
				if adj.is_empty():
					continue
				var verso := _migliore(adj, func(a): return st.invasori_in(a).size())
				m.sposta(st.pezzi_in(da, "bestia")[0]["id"], verso)
				if chiave == "caccia_lontana":
					m.danneggia_invasori(verso, 1, "bestie")
				elif st.ha_invasori(verso):
					m.aggiungi_paura(1)
		"piaghe_persistenti":
			mod["malattia_non_ferma"] = true
			for lettera in _plance(st):
				var k := _migliore(_terre(st, lettera), func(t): return _edifici(st, t) * 2 + st.invasori_in(t).size())
				if k != "":
					m.aggiungi("malattia", k)
		"bestie_provocate":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "flagello") == 0 and st.conta(k, "villaggio") > 0)
				if not cand.is_empty():
					m.aggiungi("bestia", cand[0])
		"nuove_malattie":
			var plance := _plance(st)
			for i in int(ceil(plance.size() / 2.0)):
				var cand := _terre(st, plance[i], func(k): return st.conta(k, "dahan") > 0 and st.ha_invasori(k))
				if not cand.is_empty():
					m.aggiungi("malattia", cand[0])
					m.danneggia_dahan(cand[0], 2, "malattia")
		"bestie_della_giungla":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.terre[k]["terreno"] == "giungla" and st.conta(k, "flagello") == 0)
				if not cand.is_empty():
					m.aggiungi("bestia", cand[0])
					if st.ha_invasori(cand[0]):
						m.aggiungi_paura(1)
		"frenesia_selvaggia":
			for k in st.terre_di_gioco():
				var n := st.conta(k, "bestia")
				for i in n:
					if st.conta(k, "esploratore") > 0:
						m.distruggi(st.pezzi_in(k, "esploratore")[0]["id"], "bestie")
				if n > 0 and st.ha_invasori(k):
					m.danneggia_invasori(k, 2 * n, "bestie")


# ---------------------------------------------------------------- eventi dei Dahan

## Terreno Proibito (Custode delle Terre Selvagge Proibite): gli Eventi dei Dahan
## non spostano mai Dahan nei suoi Luoghi Sacri.
static func _vietata_ai_dahan(st: Stato, k: String) -> bool:
	for sid in st.ordine_spiriti:
		if sid == "keeper_of_the_forbidden_wilds" and st.e_luogo_sacro(sid, k):
			return true
	return false


static func _dahan(p: Partita, chiave: String) -> void:
	var st := p.s()
	var m := p.m
	var mod := st.mod_turno
	match chiave:
		"lasciare_la_terra_arida", "ritirata", "cercare_una_casa_sicura":
			for lettera in _plance(st):
				var cattiva := func(k: String) -> bool:
					match chiave:
						"lasciare_la_terra_arida":
							return st.conta(k, "flagello") > 0
						"ritirata":
							return st.conta(k, "citta") > 0
						_:
							return st.conta_tipi(k, ["bestia", "malattia", "selvaggio"]) > 0
				var da := _terre(st, lettera, func(k): return cattiva.call(k) and st.conta(k, "dahan") > 0)
				if da.is_empty():
					continue
				var dest := _adiacenti(st, da[0]).filter(func(a): return not cattiva.call(a) and not _vietata_ai_dahan(st, a))
				if dest.is_empty():
					continue
				for i in mini(2, st.conta(da[0], "dahan")):
					m.sposta(st.pezzi_in(da[0], "dahan")[0]["id"], dest[0])
		"curare_la_terra":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") >= 2 and st.conta(k, "flagello") > 0)
				if not cand.is_empty():
					m.rimuovi(st.pezzi_in(cand[0], "flagello")[0]["id"])
		"maggiore_eta_montagna_deserto", "maggiore_eta_costiera", "maggiore_eta_interna", "maggiore_eta_giungla_palude":
			for lettera in _plance(st):
				var adatta := func(k: String) -> bool:
					match chiave:
						"maggiore_eta_montagna_deserto":
							return st.terre[k]["terreno"] in ["montagna", "deserto"]
						"maggiore_eta_costiera":
							return st.terre[k]["costiera"]
						"maggiore_eta_interna":
							return not st.terre[k]["costiera"]
						_:
							return st.terre[k]["terreno"] in ["giungla", "palude"]
				var cand := _terre(st, lettera, func(k): return adatta.call(k) and st.conta(k, "dahan") > 0)
				if not cand.is_empty():
					m.aggiungi("dahan", _migliore(cand, func(t): return st.invasori_in(t).size()))
		"offensiva_avventata":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") >= 2 and _edifici(st, k) >= 2)
				if cand.is_empty():
					continue
				var k: String = cand[0]
				for i in st.conta(k, "dahan"):
					var pz := _primo(st, k, ["villaggio", "citta"])
					if pz.is_empty():
						break
					m.distruggi(pz["id"], "dahan")
				m.aggiungi_flagello(k)
				if st.sconfitta != "":
					return
		"risvegliare_gli_spiriti":
			var chi: Array = []
			for sid in st.ordine_spiriti:
				var n := 0
				for k in st.terre_con_presenza(sid):
					n += st.conta(k, "dahan")
				if n >= 3:
					chi.append(sid)
			if not chi.is_empty():
				await p.usa_lenti_subito(chi, 1)
		"aspetto_feroce":
			var n := 0
			for k in st.terre_di_gioco():
				if st.ha_invasori(k) and st.conta(k, "dahan") > _edifici(st, k):
					n += 1
			m.aggiungi_paura(n)
		"scacciare_gli_intrusi":
			var usate: Array = []
			for sid in st.ordine_spiriti:
				var cand: Array = st.terre_di_gioco().filter(func(k): return st.conta(k, "dahan") > 0 and st.conta_tipi(k, ["esploratore", "villaggio"]) > 0 and not k in usate)
				if cand.is_empty():
					break
				var k := _migliore(cand, func(t): return st.invasori_in(t).size())
				usate.append(k)
				var adj := _adiacenti(st, k)
				if not adj.is_empty():
					m.sposta(_primo(st, k, ["villaggio", "esploratore"])["id"], _migliore(adj, func(a): return -st.invasori_in(a).size()))
		"difesa_astuta":
			mod["difesa_dahan"] = true
		"offerte_di_danze":
			for sid in st.ordine_spiriti:
				var n := 0
				for k in st.terre_con_presenza(sid):
					n += st.conta(k, "dahan")
				if n >= 2:
					m.energia(sid, 1)
		"incursioni_in_forze":
			var usate: Array = []
			for sid in st.ordine_spiriti:
				var cand: Array = st.terre_di_gioco().filter(func(k): return st.ha_invasori(k) and st.conta(k, "dahan") > _edifici(st, k) and not k in usate)
				if cand.is_empty():
					break
				var k := _migliore(cand, func(t): return st.conta(t, "dahan"))
				usate.append(k)
				m.danneggia_invasori(k, st.conta(k, "dahan"), "dahan")
		"trappole_e_lacci":
			for lettera in _plance(st):
				var cand := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0)
				if not cand.is_empty():
					m.aggiungi("selvaggio", _migliore(cand, func(t): return st.invasori_in(t).size()))
		"oratori_degli_spiriti":
			for sid in st.ordine_spiriti:
				var n := 0
				for k in st.terre_con_presenza(sid):
					n += st.conta(k, "dahan")
				if n >= 4:
					await p.guadagna_carta(sid, "minore")
		"riconquistare_il_territorio":
			for sid in st.ordine_spiriti:
				var cand: Array = st.terre_di_gioco().filter(func(k): return st.conta(k, "dahan") > 0 and _adiacenti(st, k).any(func(a): return st.ha_invasori(a)))
				if cand.is_empty():
					break
				var k: String = cand[0]
				var vie := _adiacenti(st, k).filter(func(a): return not _vietata_ai_dahan(st, a))
				if vie.is_empty():
					continue
				var verso := _migliore(vie, func(a): return st.invasori_in(a).size())
				m.sposta(st.pezzi_in(k, "dahan")[0]["id"], verso)
				m.danneggia_invasori(verso, 1, "dahan")
