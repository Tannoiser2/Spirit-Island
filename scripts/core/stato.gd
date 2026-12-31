class_name Stato
extends RefCounted
## Stato puro della partita (nessun nodo grafico). Clonabile per le simulazioni della IA.

const SALUTE := {"esploratore": 1, "villaggio": 2, "citta": 3, "dahan": 2}
const DANNO_INFLITTO := {"esploratore": 1, "villaggio": 2, "citta": 3}
const INVASORI := ["esploratore", "villaggio", "citta"]
## Segnalini di Branch & Claw (pezzi senza salute: Bestie, Malattia, Terre Selvagge, Terre Aride).
const SEGNALINI := ["bestia", "malattia", "selvaggio", "terre_aride", "vitalita", "scossa", "abisso", "ricrescita"]
const ELEMENTI := ["sole", "luna", "fuoco", "aria", "acqua", "terra", "pianta", "animale"]

## chiave "A3" -> {chiave, isola, n, terreno, costiera, adiacenti:Array}
var terre: Dictionary = {}
## id -> {id, tipo, terra, danno, spirito}
var pezzi: Dictionary = {}
var prossimo_id: int = 1

var paura: int = 0
var paura_per_carta: int = 4
var carte_paura_guadagnate: int = 0      # carte guadagnate e non ancora risolte
var paura_da_risolvere: Array = []      # id delle carte guadagnate, in ordine
var mazzo_paura: Array = []             # id delle carte ancora da guadagnare
var paura_risolte: int = 0
var soglie_terrore: Array = [3, 3, 3]
var flagello_carta: int = 2
var isola_flagellata: bool = false      # carta Flagello girata sul lato «Isola Flagellata»
var carta_flagello: String = ""         # id della carta Flagello (vuoto = spazio della plancia Invasori)
var flagello_francia := 0               # Francia 5: Flagello tolto in attesa sulla scheda
var mazzo_eventi: Array = []           # Branch & Claw: carte Evento ancora da pescare
var comando_bestie: Array = []         # senza Eventi: fasi (2, 3) in cui si possono ancora Comandare le Bestie
var reliquie: Dictionary = {}          # Poteri Dimenticati: terra -> numero nascosto (0 = niente)
var reliquie_trovate: Dictionary = {}  # numero (testo) -> "spiriti" / "invasori"
var terre_proibite: Array = []         # reliquia 8 degli Invasori: terre che i Poteri non bersagliano
var una_giocata_turno := -1            # reliquia 4 degli Invasori: turno con 1 sola giocata
var paura_usate: Array = []
var ondata := 0                        # Seconda Ondata: numero dell'ondata (0 = partita normale)
var assistenza: Array = []             # carte messe da parte dagli Spiriti della partita prima
var flagello_dopo_giro := -1           # Flagello rimasto accanto alla carta (si usa quando si gira)           # carte Paura già risolte (Custodire le Coste le rimescola)
var spigoli: Array = []               # Invocazione Elementale: spigoli delle terre
var elementi_spigoli: Dictionary = {}  # id spigolo -> elemento del segnalino
var terra_elementi := ""               # terra bersaglio del Potere in corso (i suoi spigoli contano per le soglie)
var ladri_riserva: Array = []          # Furto Spregevole: valori dei Ladri coperti nella riserva
var ladri_usciti: Array = []           # Ladri usciti dall'isola in questo turno
var fiume_fuggiti := 0                 # Il Grande Fiume: Villaggi fuggiti dal bordo est
var mod_turno: Dictionary = {}         # modifiche degli Eventi che valgono fino a fine turno
var mod_persistenti: Dictionary = {}   # modifiche degli Eventi che valgono fino alla prossima Devastazione
## Carte Flagello: Flagello per giocatore sul lato Flagellata e regola
const CARTE_FLAGELLO := {
	"downward_spiral": {"n": 5, "esp": ""},
	"memory_fades_to_dust": {"n": 4, "esp": ""},
	"back_against_the_wall": {"n": 2, "esp": "bc"},
	"promising_farmlands": {"n": 4, "esp": "bc"},
	"disintegrating_ecosystem": {"n": 5, "esp": "bc"},
	"aid_from_lesser_spirits": {"n": 2, "esp": "bc"},
	"erosion_of_will": {"n": 3, "esp": "bc"},
	"a_pall_upon_the_land": {"n": 3, "esp": "bc"},
	# Jagged Earth («sana» = Isola Ancora Sana: girata, se ne pesca subito un'altra già girata)
	"all_things_weaken": {"n": 3, "esp": "je"},
	"invaders_find_the_land_to_their_liking": {"n": 2, "esp": "je", "sana": true},
	"power_corrodes_the_spirit": {"n": 4, "esp": "je"},
	"strong_earth_shatters_slowly": {"n": 2, "esp": "je", "sana": true},
	"thriving_communities": {"n": 4, "esp": "je"},
	"unnatural_proliferation": {"n": 3, "esp": "je"},
	"untended_land_crumbles": {"n": 4, "esp": "je"},
	# Nature Incarnate
	"attenuated_essence": {"n": 4, "esp": "ni"},
	"blight_corrodes_the_spirit": {"n": 4, "esp": "ni"},
	"burn_brightest_before_the_end": {"n": 2, "esp": "ni"},
	"intensifying_exploitation": {"n": 5, "esp": "ni"},
	"shattered_fragments_of_power": {"n": 2, "esp": "ni"},
	"slow_dissolution_of_will": {"n": 3, "esp": "ni"},
	"the_border_of_life_and_death": {"n": 1, "esp": "ni", "sana": true},
	"thriving_crops": {"n": 2, "esp": "ni", "sana": true},
}
var turno_indebolimento := -1
# Jagged Earth, Avversari: Asburgo (danno irreparabile), Russia (Bestie sulla scheda)
var danni_irreparabili := 0
var bestie_scheda := 0
var carte_invasori_rivelate := 0
var carte_paura_totali := 0
var scarti_invasori: Array = []         # carte Invasore uscite dalla Devastazione (Il Passato Ritorna Ancora)           # Tutto si Indebolisce: turno da cui vale
var difese: Dictionary = {}
var salta: Dictionary = {}              # terra -> Array di azioni saltate ("devasta", "costruisci", "esplora", "tutte")
var salute_extra_dahan: Dictionary = {} # terra -> salute in più
var turno: int = 1
# Avversario e Scenario
var avversario: String = ""             # "prussia", "inghilterra", "svezia"
var livello_avv: int = 0
var scenario: String = ""               # "blitz", "cuore_isola", "insurrezione", "rituali"
var alta_immigrazione: String = ""      # Inghilterra 3+: carta sul riquadro di Costruzione in più
var riquadro_immigrazione: bool = false
var paura_risolta_fase: bool = false
var terre_interne: Array = []           # Scenario «Proteggere il cuore dell'isola»
var rituali: int = 0                    # Scenario «Rituali del Terrore»
var espansioni: Array = []              # "bc" = Branch & Claw
var salute_meno_discordia: bool = false
var salta_prossima: Dictionary = {}     # carte Paura: «salta la prossima Costruzione/Esplorazione normale» # carte Paura: Invasori con -1 Salute per Discordia (fino a fine turno)
var fase: String = "preparazione"
var sconfitta: String = ""
var vittoria: String = ""

var mazzo_invasori: Array = []
var slot_esplora: String = ""
var slot_costruisci: String = ""
var slot_devasta: String = ""
var mazzo_minori: Array = []
var mazzo_maggiori: Array = []
var scarti_minori: Array = []
var scarti_maggiori: Array = []

## id spirito -> dati dello Spirito in partita
var spiriti: Dictionary = {}
var ordine_spiriti: Array = []


func clona() -> Stato:
	var s := Stato.new()
	for p in get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v = get(p["name"])
			if v is Dictionary or v is Array:
				s.set(p["name"], v.duplicate(true))
			else:
				s.set(p["name"], v)
	return s


func carica_isole(dati_isole: Dictionary, lettere: Array) -> void:
	terre.clear()
	for lettera in lettere:
		var isola: Dictionary = dati_isole[lettera]
		for t in isola["terre"]:
			var chiave := "%s%d" % [lettera, int(t["n"])]
			var adiacenti: Array = []
			for a in t["adiacenti"]:
				adiacenti.append("%s%d" % [lettera, int(a)])
			terre[chiave] = {
				"chiave": chiave, "isola": lettera, "n": int(t["n"]),
				"terreno": t["terreno"], "costiera": bool(t["costiera"]),
				"adiacenti": adiacenti,
			}


# ---------------------------------------------------------------- terre e pezzi

func e_oceano(chiave: String) -> bool:
	return terre[chiave]["terreno"] == "oceano"


func terre_di_gioco() -> Array:
	var r: Array = []
	for k in terre.keys():
		if not e_oceano(k):
			r.append(k)
	r.sort()
	return r


func pezzi_in(terra: String, tipo: String = "") -> Array:
	var r: Array = []
	for p in pezzi.values():
		if p["terra"] == terra and (tipo == "" or p["tipo"] == tipo):
			r.append(p)
	r.sort_custom(func(a, b): return a["id"] < b["id"])
	return r


func conta(terra: String, tipo: String) -> int:
	var n := 0
	for p in pezzi.values():
		if p["terra"] == terra and p["tipo"] == tipo:
			n += 1
	return n


func conta_tipi(terra: String, tipi: Array) -> int:
	var n := 0
	for t in tipi:
		n += conta(terra, t)
	return n


func invasori_in(terra: String) -> Array:
	var r: Array = []
	for t in INVASORI:
		r.append_array(pezzi_in(terra, t))
	return r


func ha_invasori(terra: String) -> bool:
	return conta_tipi(terra, INVASORI) > 0


func presenza_di(spirito: String, terra: String) -> int:
	var n := 0
	for p in pezzi.values():
		if p["terra"] == terra and p["tipo"] == "presenza" and p["spirito"] == spirito:
			n += 1
	return n


func terre_con_presenza(spirito: String) -> Array:
	var r: Array = []
	for k in terre.keys():
		if presenza_di(spirito, k) > 0:
			r.append(k)
	r.sort()
	return r


func e_luogo_sacro(spirito: String, terra: String) -> bool:
	var n := presenza_di(spirito, terra)
	if n >= 2:
		return true
	# Il Fiume: la Presenza nelle Paludi conta come Luogo Sacro
	if n >= 1 and terre[terra]["terreno"] == "palude" and _ha_regola(spirito, "dominio_del_fiume"):
		return true
	# Viaggio: le terre con 4 o più Dahan contano come Luoghi Sacri
	if n >= 1 and _ha_regola(spirito, "popolo_del_fiume") and conta(terra, "dahan") >= 4:
		return true
	return false


func luoghi_sacri(spirito: String) -> Array:
	var r: Array = []
	for k in terre_con_presenza(spirito):
		if e_luogo_sacro(spirito, k):
			r.append(k)
	return r


func _ha_regola(spirito: String, regola: String) -> bool:
	if not Dati.spiriti.has(spirito):
		return false
	return regola in Dati.spiriti[spirito].get("regole_speciali", [])


func terre_di_terreno(terreno: String) -> Array:
	var r: Array = []
	for k in terre.keys():
		var t: Dictionary = terre[k]
		if t["terreno"] == "oceano":
			continue
		# Cercatori di Fortuna (Evento): la carta Esplorazione vale per tutte le terre senza Villaggi/Città
		if terreno == "senza_edifici":
			if conta_tipi(k, ["villaggio", "citta"]) == 0:
				r.append(k)
			continue
		# Asburgo minerario, Depositi di Sale: in Devastazione le terre Miniera, altrimenti le altre
		if terreno == "sale":
			if terra_miniera(k) == (fase == "devasta"):
				r.append(k)
			continue
		if t["terreno"] == terreno or (terreno == "costiera" and t["costiera"]):
			r.append(k)
	r.sort()
	return r


func distanza(a: String, b: String, limite: int = 99) -> int:
	if a == b:
		return 0
	var visti := {a: 0}
	var coda := [a]
	while not coda.is_empty():
		var x: String = coda.pop_front()
		var d: int = visti[x]
		if d >= limite:
			continue
		for y in terre[x]["adiacenti"]:
			if not visti.has(y):
				visti[y] = d + 1
				if y == b:
					return d + 1
				coda.append(y)
	return 999


func entro(origini: Array, gittata: int) -> Array:
	var r: Array = []
	for k in terre.keys():
		for o in origini:
			if distanza(o, k, gittata) <= gittata:
				r.append(k)
				break
	r.sort()
	return r


## Nature Incarnate: la terra dove si trova l'Incarna dello Spirito ("" se non è sull'isola).
func incarna_di(sid: String) -> String:
	for p in pezzi.values():
		if p["tipo"] == "incarna" and p.get("spirito", "") == sid:
			return p["terra"]
	return ""


## Radici Torreggianti: all'Albero-Cuore Invasori, Dahan e Bestie non subiscono Danni né vengono distrutti.
func protetta_da_incarna(terra: String) -> bool:
	for sid in ordine_spiriti:
		if _ha_regola(sid, "albero_cuore") and incarna_di(sid) == terra:
			return true
	return false


## Asburgo minerario: terra Miniera = 3 o più Invasori.
func terra_miniera(k: String) -> bool:
	return invasori_in(k).size() >= 3


## Danza dei Terremoti: quante caselle con quel testo sono scoperte sulle due tracce.
func caselle_scoperte(sid: String, testo: String) -> int:
	var n := 0
	for tr in ["energia", "giocate"]:
		var traccia: Array = Dati.spiriti[sid][tr]
		for i in range(0, mini(int(spiriti[sid]["rivelate_" + tr]) + 1, traccia.size())):
			if str(traccia[i]) == testo:
				n += 1
	return n


func avv(id: String, livello: int) -> bool:
	return avversario == id and livello_avv >= livello


## Danno inflitto in Devastazione (Svezia 3: acciaio fine per attrezzi e armi).
func danno_di(tipo: String) -> int:
	if avv("svezia", 3):
		if tipo == "villaggio":
			return 3
		if tipo == "citta":
			return 5
	return int(DANNO_INFLITTO.get(tipo, 0))


## Salute di base (Inghilterra 5: autonomia locale, Villaggi e Città +1).
func salute_di(tipo: String) -> int:
	var h := int(SALUTE.get(tipo, 1))
	if avv("inghilterra", 5) and tipo in ["villaggio", "citta"]:
		h += 1
	# Eventi di Branch & Claw
	if not mod_turno.is_empty():
		if tipo in ["villaggio", "citta"]:
			h += int(mod_turno.get("salute_edifici", 0))
			if mod_turno.has("salute_meno_edifici") or mod_turno.has("salute_meno_tutti"):
				h = maxi(1, h - 1)
		elif tipo == "esploratore":
			h += int(mod_turno.get("salute_esploratori", 0))
		elif tipo == "dahan" and mod_turno.has("salute_meno_tutti"):
			h = maxi(1, h - 1)
		# Eventi di Jagged Earth: Salute di Invasori e Dahan per il turno
		if tipo in INVASORI:
			h = maxi(1, h + int(mod_turno.get("salute_invasori", 0)))
		elif tipo == "dahan":
			h = maxi(1, h + int(mod_turno.get("salute_dahan", 0)))
	return h


## Costo di una carta Potere (Blitz: tutti i Poteri sono Veloci e costano 1 in meno).
func costo_carta(c: String) -> int:
	var k := int(Dati.poteri[c]["costo"])
	if scenario == "blitz":
		k = maxi(0, k - 1)
	return k


## Segnalini Discordia su un Invasore (Branch & Claw).
func discordia_di(p: Dictionary) -> int:
	# Uniti nelle Avversità (Evento): si ignora 1 Discordia per Invasore
	if mod_turno.get("ignora_discordia", false):
		return maxi(0, int(p.get("discordia", 0)) - 1)
	return int(p.get("discordia", 0))


func conta_discordia(terra: String) -> int:
	var n := 0
	for p in invasori_in(terra):
		n += discordia_di(p)
	return n


func salute_residua(p: Dictionary) -> int:
	var base := salute_di(p["tipo"])
	# Resti del Cuore di uno Spirito (Evento): nelle terre con Dahan gli Invasori hanno +1 Salute
	if p["tipo"] in INVASORI and int(mod_turno.get("salute_invasori_con_dahan", 0)) > 0 and conta(p["terra"], "dahan") > 0:
		base += int(mod_turno["salute_invasori_con_dahan"])
	if salute_meno_discordia and p["tipo"] in INVASORI:
		base = maxi(1, base - discordia_di(p))
	if p["tipo"] == "dahan":
		base += int(salute_extra_dahan.get(p["terra"], 0))
	# Pioggia e Fango Soffocano la Lotta: nelle terre della Pioggia Invasori e Dahan hanno -1 Salute
	if (p["tipo"] in INVASORI or p["tipo"] == "dahan") and p["terra"] in mod_turno.get("salute_meno_terre", []):
		base = maxi(1, base - 1)
	# Tutto si Indebolisce (carta Flagello): Invasori e Dahan con -1 Salute
	if turno_indebolimento >= 0 and turno >= turno_indebolimento and (p["tipo"] in INVASORI or p["tipo"] == "dahan"):
		base = maxi(1, base - 1)
	# Calore di Pietra, Calore Bruciante: nei suoi Luoghi Sacri gli Invasori hanno -1 Salute (minimo 1)
	if p["tipo"] in INVASORI:
		for sid in ordine_spiriti:
			if _ha_regola(sid, "calore_bruciante") and e_luogo_sacro(sid, p["terra"]):
				base = maxi(1, base - 1)
				break
	# Veglia del Focolare, Fortificare Cuore e Focolare: nelle sue terre i Dahan hanno +4 Salute
	if p["tipo"] == "dahan":
		for sid in ordine_spiriti:
			if _ha_regola(sid, "fortificare_focolare") and presenza_di(sid, p["terra"]) > 0:
				base += 4
				break
	# Asburgo 4: le mandrie prosperano nelle terre senza Flagello
	if p["tipo"] == "villaggio" and avv("asburgo", 4) and conta(p["terra"], "flagello") == 0:
		base += 2
	return base - int(p.get("danno", 0))


func salta_azione(terra: String, azione: String) -> bool:
	var l: Array = salta.get(terra, [])
	return "tutte" in l or azione in l


# ---------------------------------------------------------------- Spiriti

func spirito(id: String) -> Dictionary:
	return spiriti[id]


# ---- Cercatore di Sentieri Nascosti: traccia Presenza a rete (nodi scoperti lungo i sentieri)

## Aprire le Vie: per Spirito la coppia di terre rese adiacenti.
var vie_aperte: Dictionary = {}
# Il Destino si Compie: scelta dei Poteri del Destino già fatta
var destino_fatto := false
# Nature Incarnate: terre segnate dal Patto dei Sentieri; Bestie di Pietra in attesa
var sentieri: Array = []
var bestie_pietra: Array = []   # [{terra, turno, marcata}]
var buio: Array = []           # Soffio di Tenebra: tipi dei pezzi Rapiti nell'Oscurità Senza Fine
var sfruttamento_turno := -1


func apri_vie(sid: String, a: String, b: String) -> void:
	chiudi_vie(sid)
	if not b in terre[a]["adiacenti"]:
		terre[a]["adiacenti"].append(b)
		terre[b]["adiacenti"].append(a)
		vie_aperte[sid] = [a, b]


func chiudi_vie(sid: String) -> void:
	var v: Array = vie_aperte.get(sid, [])
	if v.size() == 2:
		terre[v[0]]["adiacenti"].erase(v[1])
		terre[v[1]]["adiacenti"].erase(v[0])
	vie_aperte.erase(sid)


# ---- Giorni Spezzati: il Tempo è fatto di Presenze prese dalle tracce

func guadagna_tempo(id: String) -> bool:
	var s: Dictionary = spiriti[id]
	for tr in ["energia", "giocate"]:
		if int(s["rivelate_" + tr]) + 1 < Dati.spiriti[id][tr].size():
			s["rivelate_" + tr] = int(s["rivelate_" + tr]) + 1
			s["tempo"] = int(s.get("tempo", 0)) + 1
			return true
	return false


func spendi_tempo(id: String, n: int) -> bool:
	var s: Dictionary = spiriti[id]
	if int(s.get("tempo", 0)) < n:
		return false
	for i in n:
		s["tempo"] = int(s["tempo"]) - 1
		# torna sulla traccia più avanzata (coprendo una casella), o viene Distrutta
		var tr := "energia" if int(s["rivelate_energia"]) >= int(s["rivelate_giocate"]) else "giocate"
		if int(s["rivelate_" + tr]) > 0:
			s["rivelate_" + tr] = int(s["rivelate_" + tr]) - 1
		else:
			s["presenza_distrutta"] = int(s["presenza_distrutta"]) + 1
	return true


func grafo_di(id: String) -> Dictionary:
	return Dati.spiriti[id].get("grafo", {})


func nodi_rivelati(id: String) -> Array:
	return spiriti[id].get("grafo_rivelati", grafo_di(id).get("inizio", []))


## Nodi ancora coperti raggiungibili da un nodo scoperto (si può andare anche all'indietro).
func nodi_scopribili(id: String) -> Array:
	var g := grafo_di(id)
	var riv := nodi_rivelati(id)
	var r: Array = []
	for a in g.get("archi", []):
		for i in 2:
			var da: String = a[i]
			var verso: String = a[1 - i]
			if da in riv and not verso in riv and not verso in r:
				r.append(verso)
	r.sort()
	return r


func _somma_grafo(id: String, chiave: String) -> int:
	var n := 0
	for k in nodi_rivelati(id):
		n += int(grafo_di(id)["nodi"][k].get(chiave, 0))
	return n


func _max_grafo(id: String, chiave: String) -> int:
	var n := 0
	for k in nodi_rivelati(id):
		n = maxi(n, int(grafo_di(id)["nodi"][k].get(chiave, 0)))
	return n


func gittata_grafo(id: String) -> int:
	return _somma_grafo(id, "gittata_piu") if not grafo_di(id).is_empty() else 0


func energia_per_turno(id: String) -> int:
	if not grafo_di(id).is_empty():
		return _max_grafo(id, "energia") + _somma_grafo(id, "energia_piu")
	var s: Dictionary = spiriti[id]
	var traccia: Array = Dati.spiriti[id]["energia"]
	var m := 0
	for i in range(0, mini(int(s["rivelate_energia"]) + 1, traccia.size())):
		if traccia[i] is float or traccia[i] is int:
			m = maxi(m, int(traccia[i]))
		elif traccia[i] is String and "+" in traccia[i] and traccia[i].split("+")[0].is_valid_int():
			# casella «2, Aria»: Energia e un elemento
			m = maxi(m, int(traccia[i].split("+")[0]))
	# Immensità: la traccia superiore dà il doppio dell'Energia
	if _ha_regola(id, "immenso"):
		m *= 2
	return m


## Palude per gli Spiriti: il terreno stampato o un Luogo Sacro di Pioggia che Inzuppa il Mondo.
func e_palude(k: String) -> bool:
	if not terre.has(k):
		return false
	if terre[k]["terreno"] == "palude":
		return true
	for sid in ordine_spiriti:
		if _ha_regola(sid, "inzuppa_il_paesaggio") and e_luogo_sacro(sid, k):
			return true
	return false


func isolata(terra: String) -> bool:
	if "isolata" in salta.get(terra, []):
		return true
	# Voce Errante, Voce Squillante: l'Incarna potenziata Isola la sua terra
	for sid in ordine_spiriti:
		if _ha_regola(sid, "voce_squillante") and spiriti[sid].get("incarna_potenziata", false) and incarna_di(sid) == terra:
			return true
	return false


## Flagello che si può ancora mettere prima di perdere (comprese le riserve del lato Flagellato).
func flagello_totale() -> int:
	if carta_flagello == "" or isola_flagellata:
		return flagello_carta
	return flagello_carta + int(CARTE_FLAGELLO.get(carta_flagello, {"n": 0})["n"]) * ordine_spiriti.size()


func giocate_per_turno(id: String) -> int:
	var s: Dictionary = spiriti[id]
	var traccia: Array = Dati.spiriti[id]["giocate"]
	# Spalle al Muro (carta Flagello): +1 giocata a turno
	var bonus := 1 if isola_flagellata and carta_flagello == "back_against_the_wall" else 0
	var m := 0
	if not grafo_di(id).is_empty():
		m = _max_grafo(id, "giocate") + _somma_grafo(id, "giocate_piu")
		traccia = []
	for i in range(0, mini(int(s["rivelate_giocate"]) + 1, traccia.size())):
		if traccia[i] is float or traccia[i] is int:
			m = maxi(m, int(traccia[i]))
		elif str(traccia[i]).ends_with("r"):
			# casella «5 e recupera una»
			m = maxi(m, int(str(traccia[i]).trim_suffix("r")))
		elif traccia[i] is String and "+" in traccia[i] and traccia[i].split("+")[0].is_valid_int():
			# casella «2, Terra»: carte giocabili e un elemento
			m = maxi(m, int(traccia[i].split("+")[0]))
	# caselle «+1 carta giocabile» sulla traccia dell'Energia (Pietra dalla Sfida Incrollabile)
	if grafo_di(id).is_empty():
		var te: Array = Dati.spiriti[id]["energia"]
		for i in range(0, mini(int(s["rivelate_energia"]) + 1, te.size())):
			if str(te[i]) == "giocata":
				bonus += 1
	if una_giocata_turno == turno:
		return 1
	# Acque Ferite: la casella «1 Energia, 2 carte giocabili» sta sulla traccia dell'Energia
	var gde: Array = Dati.spiriti[id].get("giocate_da_energia", [])
	if not gde.is_empty() and int(s["rivelate_energia"]) >= int(gde[0]):
		m = maxi(m, int(gde[1]))
	var tot := m + bonus + int(s.get("giocate_extra", 0))
	# Violenza: le Giocate della traccia valgono il doppio (le extra solo per carte di Danno/Distruzione)
	if _ha_regola(id, "violenza"):
		tot += m
	# Immensità: ogni carta costa 2 Giocate
	if _ha_regola(id, "immenso"):
		tot = tot / 2
	return tot


## Violenza: Giocate utilizzabili da carte senza Danno né Distruzione.
func giocate_normali(id: String) -> int:
	if not _ha_regola(id, "violenza"):
		return giocate_per_turno(id)
	var tot := giocate_per_turno(id)
	var traccia: Array = Dati.spiriti[id]["giocate"]
	var m := 0
	for i in range(0, mini(int(spiriti[id]["rivelate_giocate"]) + 1, traccia.size())):
		if traccia[i] is float or traccia[i] is int:
			m = maxi(m, int(traccia[i]))
	return tot - m


func recupera_una_rivelata(id: String) -> bool:
	var traccia: Array = Dati.spiriti[id]["giocate"]
	for i in range(0, mini(int(spiriti[id]["rivelate_giocate"]) + 1, traccia.size())):
		if str(traccia[i]) == "recupera_una" or str(traccia[i]).ends_with("r") or "recupera_una" in str(traccia[i]).split("+"):
			return true
	# il Serpente ha «Recupera una» sulla traccia dell'Energia
	var te: Array = Dati.spiriti[id]["energia"]
	for i in range(0, mini(int(spiriti[id]["rivelate_energia"]) + 1, te.size())):
		if str(te[i]) == "recupera_una" or "recupera_una" in str(te[i]).split("+"):
			return true
	return false


## Serpente, Sonno Profondo: limite di Presenze sull'isola (5, poi 7, 8, 10, 11, 12, 13).
const LIMITI_SONNO := [5, 7, 8, 10, 11, 12, 13]


func limite_presenze(id: String) -> int:
	if not _ha_regola(id, "sonno_profondo"):
		return 999
	return LIMITI_SONNO[mini(int(spiriti[id].get("assorbite", 0)), LIMITI_SONNO.size() - 1)]


func presenze_sull_isola(id: String) -> int:
	var n := 0
	for p in pezzi.values():
		if p["tipo"] == "presenza" and p.get("spirito", "") == id:
			n += 1
	return n


## Presenze di un altro Spirito assorbite dal Serpente.
func assorbite_di(da: String) -> int:
	var n := 0
	for sid in ordine_spiriti:
		n += int(spiriti[sid].get("assorbite_da", {}).get(da, 0))
	return n


## Elementi dello Spirito: tracce scoperte + carte giocate in questo turno + elementi extra.
func elementi(id: String) -> Dictionary:
	var e := {}
	for el in ELEMENTI:
		e[el] = 0
	e["qualsiasi"] = 0
	var s: Dictionary = spiriti[id]
	var tr := elementi_tracce(id)
	for el in tr:
		e[el] += tr[el]
	for cid in s["giocate"]:
		for el in Dati.poteri[cid]["elementi"]:
			e[el] += 1
	for el in s.get("elementi_extra", {}).keys():
		e[el] += int(s["elementi_extra"][el])
	# Memoria Mutevole: segnalini Elemento spesi per l'azione in corso
	for el in s.get("elementi_temp", {}).keys():
		e[el] += int(s["elementi_temp"][el])
	return e


## Memoria Mutevole: elemento da Preparare (quello che manca di poco alle soglie dei suoi innati e carte in mano).
func elemento_da_preparare(id: String) -> String:
	var el := elementi(id)
	var prep: Dictionary = spiriti[id].get("preparati", {})
	var peso := {}
	for e in ELEMENTI:
		peso[e] = 0.0
	var soglie: Array = []
	for inn in Dati.spiriti[id]["innati"]:
		for lv in inn["livelli"]:
			soglie.append(lv["el"])
	for c in spiriti[id]["mano"]:
		for so in Dati.poteri[c].get("soglie", []):
			soglie.append(so["el"])
	for so in soglie:
		var manca := 0
		for e in so:
			manca += maxi(0, int(so[e]) - int(el.get(e, 0)) - int(prep.get(e, 0)))
		if manca == 0:
			continue
		for e in so:
			if int(so[e]) > int(el.get(e, 0)) + int(prep.get(e, 0)):
				peso[e] += 1.0 / manca
	var migliore := "luna"
	for e in peso:
		if float(peso[e]) > float(peso[migliore]):
			migliore = e
	return migliore


## Elementi visibili sulle tracce Presenza (le caselle scoperte); "fuoco+pianta" vale per entrambi.
func elementi_tracce(id: String) -> Dictionary:
	var e := {}
	var s: Dictionary = spiriti[id]
	if not grafo_di(id).is_empty():
		for k in nodi_rivelati(id):
			var el: String = grafo_di(id)["nodi"][k].get("elemento", "")
			if el != "":
				e[el] = int(e.get(el, 0)) + 1
		return e
	for el in s.get("elementi_fissi", {}):
		e[el] = int(e.get(el, 0)) + int(s["elementi_fissi"][el])
	var tracce := [[Dati.spiriti[id]["energia"], s["rivelate_energia"]], [Dati.spiriti[id]["giocate"], s["rivelate_giocate"]]]
	for t in tracce:
		for i in range(0, mini(int(t[1]) + 1, t[0].size())):
			var v = t[0][i]
			if v is String:
				for parte in v.split("+"):
					if parte in ELEMENTI or parte == "qualsiasi":
						e[parte] = int(e.get(parte, 0)) + 1
	return e


## Vero se gli elementi soddisfano la soglia (gli elementi "qualsiasi" coprono le mancanze).
func soddisfa(id: String, soglia: Dictionary) -> bool:
	var e := elementi(id)
	if terra_elementi != "" and not elementi_spigoli.is_empty() and terre.has(terra_elementi):
		var extra := ScenariFF.elementi_terra(self, terra_elementi)
		for el in extra:
			e[el] = int(e.get(el, 0)) + int(extra[el])
	var jolly: int = e["qualsiasi"]
	# Fuoco Oscuro: ogni Luna conta come Fuoco e viceversa
	if _ha_regola(id, "fuoco_oscuro") and (soglia.has("luna") or soglia.has("fuoco")):
		var tot_lf: int = int(e.get("luna", 0)) + int(e.get("fuoco", 0))
		var serve_lf: int = int(soglia.get("luna", 0)) + int(soglia.get("fuoco", 0))
		jolly += mini(0, tot_lf - serve_lf)
		if jolly < 0:
			return false
		for el in soglia.keys():
			if el in ["luna", "fuoco"]:
				continue
			var manca2: int = int(soglia[el]) - int(e.get(el, 0))
			if manca2 > 0:
				jolly -= manca2
				if jolly < 0:
					return false
		return true
	for el in soglia.keys():
		var manca: int = int(soglia[el]) - int(e.get(el, 0))
		if manca > 0:
			jolly -= manca
			if jolly < 0:
				return false
	return true


func livello_terrore() -> int:
	if scenario == "rituali":
		return mini(3, 1 + rituali)
	var r := paura_risolte
	if r >= soglie_terrore[0] + soglie_terrore[1]:
		return 3
	if r >= soglie_terrore[0]:
		return 2
	return 1
