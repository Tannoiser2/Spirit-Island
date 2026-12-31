class_name Dati
extends RefCounted
## Dati statici del gioco base (carte, Spiriti, mazzi, isole), caricati una volta.

static var _caricati := false
static var poteri: Dictionary = {}        # id -> carta
static var spiriti: Dictionary = {}       # id -> spirito
static var regole_speciali: Dictionary = {}
static var paura: Array = []
static var invasori: Array = []
static var isole: Dictionary = {}
static var mazzo_invasori: Array = [3, 4, 5]
const ESPANSIONI := ["bc", "ff", "je", "hz", "ni"]


static func carica() -> void:
	if _caricati:
		return
	_caricati = true
	var p: Dictionary = _json("res://dati/poteri_base.json")
	# testi e immagini italiane (tools/carte_it.py); l'originale inglese resta in nome_en / immagine_en
	var it: Dictionary = _json("res://dati/carte_it.json")["carte"]
	for c in p["carte"]:
		poteri[c["id"]] = c
		c["nome"] = it.get(c["id"], {}).get("titolo", c["nome_en"])
		c["immagine_en"] = c["immagine"]
		var img_it: String = "res://assets/carte_it/%s/%s.jpg" % [c["immagine"].get_base_dir().get_file(), c["id"]]
		if ResourceLoader.exists(img_it):
			c["immagine"] = img_it
	var s: Dictionary = _json("res://dati/spiriti_base.json")
	spiriti = s["spiriti"]
	for sid in spiriti:
		var pl_it := "res://assets/spiriti_it/%s/plancia.webp" % sid
		if ResourceLoader.exists(pl_it):
			spiriti[sid]["plancia_en"] = spiriti[sid]["plancia"]
			spiriti[sid]["plancia"] = pl_it
	regole_speciali = s["regole_speciali"]
	var m: Dictionary = _json("res://dati/mazzi_base.json")
	paura = m["paura"]
	var it_p: Dictionary = _json("res://dati/carte_it.json").get("paura", {})
	for c in paura:
		c["nome"] = it_p.get(c["id"], {}).get("titolo", c["nome_en"])
		var img_p := "res://assets/carte_it/paura/%s.jpg" % c["id"]
		if ResourceLoader.exists(img_p):
			c["immagine_en"] = c["immagine"]
			c["immagine"] = img_p
	# Espansioni (Branch & Claw, Feather & Flame): carte, Spiriti e regole in più (si usano solo se attive)
	for esp in ESPANSIONI:
		var file := "res://dati/%s.json" % esp
		if not FileAccess.file_exists(file):
			continue
		var bc: Dictionary = _json(file)
		var it_bc: Dictionary = bc.get("italiano", {})
		for c in bc.get("poteri", []):
			c["espansione"] = esp
			c["nome"] = it_bc.get(c["id"], {}).get("titolo", c["nome_en"])
			c["immagine_en"] = c["immagine"]
			var img_bc := "res://assets/carte_it/%s/%s.jpg" % [esp, c["id"]]
			if ResourceLoader.exists(img_bc):
				c["immagine"] = img_bc
			poteri[c["id"]] = c
		for c in bc.get("paura", []):
			c["espansione"] = esp
			c["nome"] = it_bc.get(c["id"], {}).get("titolo", c["nome_en"])
			var img_p := "res://assets/carte_it/%s/%s.jpg" % [esp, c["id"]]
			if ResourceLoader.exists(img_p):
				c["immagine_en"] = c["immagine"]
				c["immagine"] = img_p
			paura.append(c)
		for sid in bc.get("spiriti", {}):
			var sp: Dictionary = bc["spiriti"][sid]
			sp["id"] = sid
			sp["espansione"] = esp
			var pl_bc := "res://assets/spiriti_it/%s/plancia.webp" % sid
			if ResourceLoader.exists(pl_bc):
				sp["plancia_en"] = sp["plancia"]
				sp["plancia"] = pl_bc
			spiriti[sid] = sp
		regole_speciali.merge(bc.get("regole_speciali", {}))
	invasori = m["invasori"]
	for c in invasori:
		var img_i := "res://assets/carte_it/invasori/%s.jpg" % c["id"]
		if ResourceLoader.exists(img_i):
			c["immagine_en"] = c["immagine"]
			c["immagine"] = img_i
	mazzo_invasori = m["mazzo_invasori"]
	isole = _json("res://dati/isole_base.json")["isole"]
	# plance tematiche (retro delle plance): posizione fissa sul tavolo
	var tem: Dictionary = _json("res://dati/isole_tematiche.json")["isole"]
	for l in tem:
		isole[l] = tem[l]
	# Aspetti degli Spiriti e loro carte uniche
	var asp: Dictionary = _json("res://dati/aspetti.json")
	aspetti = asp["aspetti"]
	for c in asp.get("poteri", []):
		c["espansione"] = "ni"
		c["nome"] = asp["italiano"].get(c["id"], {}).get("titolo", c["nome_en"])
		c["immagine_en"] = c["immagine"]
		var img_a := "res://assets/carte_it/aspetti/%s.jpg" % c["id"]
		if ResourceLoader.exists(img_a):
			c["immagine"] = img_a
		poteri[c["id"]] = c


static var aspetti: Dictionary = {}
static var _originali: Dictionary = {}


## Aspetti degli Spiriti di questa partita ({sid: id aspetto}): ogni Spirito scelto con un Aspetto
## usa una copia modificata dei suoi dati. Senza argomenti rimette gli Spiriti com'erano.
static func applica_aspetti(scelti: Dictionary = {}) -> void:
	carica()
	for sid in _originali:
		spiriti[sid] = _originali[sid]
	_originali.clear()
	for sid in scelti:
		var aid: String = String(scelti[sid])
		if aid == "" or not aspetti.has(aid) or not spiriti.has(sid) or aspetti[aid]["spirito"] != sid:
			continue
		_originali[sid] = spiriti[sid]
		var d: Dictionary = spiriti[sid].duplicate(true)
		_modifica(d, aspetti[aid]["mod"])
		d["aspetto"] = aid
		spiriti[sid] = d


## Aspetti disponibili per uno Spirito con le espansioni attive.
static func aspetti_di(sid: String, espansioni: Array) -> Array:
	carica()
	var r: Array = []
	for aid in aspetti:
		var a: Dictionary = aspetti[aid]
		if a["spirito"] == sid and a["esp"] in espansioni:
			r.append(aid)
	return r


static func _modifica(d: Dictionary, mod: Dictionary) -> void:
	var reg: Array = d.get("regole_speciali", []).duplicate()
	for r in mod.get("regole_meno", []):
		reg.erase(r)
	for r in mod.get("regole_piu", []):
		if not r in reg:
			reg.append(r)
	d["regole_speciali"] = reg
	var inn: Array = d["innati"]
	for k in mod.get("innati_sostituisci", {}):
		inn[int(k)] = mod["innati_sostituisci"][k].duplicate(true)
	var via: Array = mod.get("innati_rimuovi", []).duplicate()
	via.sort()
	via.reverse()
	for i in via:
		inn.remove_at(int(i))
	for x in mod.get("innati_aggiungi", []):
		inn.append(x.duplicate(true))
	var carte: Array = d["carte_uniche"]
	for vecchia in mod.get("carte_sostituisci", {}):
		var i := carte.find(vecchia)
		if i >= 0:
			carte[i] = mod["carte_sostituisci"][vecchia]
	for c in mod.get("carte_rimuovi", []):
		carte.erase(c)
	for c in mod.get("carte_aggiungi", []):
		carte.append(c)
	for k in mod.get("crescita_sostituisci", {}):
		d["crescita"][int(k)] = mod["crescita_sostituisci"][k].duplicate(true)
	if mod.has("energia_iniziale"):
		d["energia_iniziale"] = int(d.get("energia_iniziale", 0)) + int(mod["energia_iniziale"])
	if mod.has("energia"):
		d["energia"] = mod["energia"].duplicate()
	if mod.has("preparati_iniziali"):
		d["preparati_iniziali"] = mod["preparati_iniziali"].duplicate()
	if mod.has("elementi_permanenti"):
		d["elementi_permanenti"] = mod["elementi_permanenti"].duplicate()
	var prep: Array = d["preparazione"]
	for k in mod.get("prep_modifica", {}):
		var r2: Dictionary = prep[int(k)]
		for chiave in mod["prep_modifica"][k]:
			var v = mod["prep_modifica"][k][chiave]
			if v is String and v == "":
				r2.erase(chiave)
			else:
				r2[chiave] = v
	for r3 in mod.get("prep_aggiungi", []):
		prep.append(r3.duplicate())


static func _json(percorso: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(percorso))


static func carte_di_tipo(tipo: String, espansioni: Array = []) -> Array:
	var r: Array = []
	for c in poteri.values():
		if c["tipo"] == tipo and (c.get("espansione", "") == "" or c["espansione"] in espansioni):
			r.append(c["id"])
	r.sort()
	return r
