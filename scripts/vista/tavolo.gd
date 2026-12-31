class_name Tavolo
extends Node3D
## Vista 3D del tavolo: isola, mare, miniature e animatore degli eventi.
## Gli eventi del motore arrivano in coda e sono animati uno dopo l'altro;
## lo stesso flusso serve per il replay continuo a fine partita.

signal coda_vuota
signal fase_annunciata(nome: String, terreno: String, dati: Dictionary)

const SHADER_ACQUA := preload("res://scripts/vista/acqua.gdshader")
const COLORE_ELEMENTO := {
	"acqua": Color(0.2, 0.55, 1.0), "fuoco": Color(1.0, 0.4, 0.1), "aria": Color(0.85, 0.85, 1.0),
	"terra": Color(0.55, 0.45, 0.3), "pianta": Color(0.3, 0.85, 0.3), "animale": Color(0.85, 0.3, 0.25),
	"sole": Color(1.0, 0.9, 0.4), "luna": Color(0.7, 0.7, 0.95),
}

@onready var isola: Isola3D = $Isola
@onready var pezzi_radice: Node3D = $Pezzi

var velocita := 1.0
## Durante la preparazione i pezzi compaiono subito, senza animazione.
var istantaneo := false
const SCALA_PEZZI := 1.0
var nodi: Dictionary = {}          # id -> Node3D
var terra_di: Dictionary = {}      # id -> chiave terra (lato vista)
var ordine_in_terra: Dictionary = {}   # chiave -> Array[id]
var _coda: Array = []
var _in_corso := false
## Nel replay continuo gli effetti partono ma non fermano il movimento.
var continuo := false
## Tutorial: chiamato (e atteso) all'inizio di ogni fase e al primo Flagello.
var gancio: Callable
var effetti: EffettiVisivi


var _dati_isole: Dictionary
var _lettere: Array


func prepara(dati_isole: Dictionary, lettere: Array) -> void:
	_dati_isole = dati_isole
	_lettere = lettere
	isola.costruisci(dati_isole, lettere)
	_crea_mare()
	effetti = EffettiVisivi.new()
	effetti.name = "Effetti"
	effetti.isola = isola
	add_child(effetti)


## Passa dalla vista 3D (terreno vero e miniature) alla 2D (plance originali e gettoni) e viceversa.
func cambia_vista(v2d: bool) -> void:
	isola.vista_2d = v2d
	Pezzi3D.vista_2d = v2d
	var evidenziate: Array = isola._evidenziate.keys()
	var colore := Color(1.0, 0.8, 0.3)
	if isola._mat_bordo:
		colore = isola._mat_bordo.albedo_color
		colore.a = 1.0
	isola.togli_evidenza()
	isola.costruisci(_dati_isole, _lettere)
	var mare: MeshInstance3D = get_node_or_null("Mare")
	if mare:
		var sm: ShaderMaterial = mare.material_override
		sm.set_shader_parameter("colore_profondo", Color(0.01, 0.06, 0.12, 0.95) if v2d else Color(0.02, 0.13, 0.22, 0.9))
		sm.set_shader_parameter("colore_chiaro", Color(0.03, 0.12, 0.2, 0.9) if v2d else Color(0.07, 0.32, 0.40, 0.8))
		sm.set_shader_parameter("usa_costa", not v2d)
		sm.set_shader_parameter("schiuma_mare", 0.0 if v2d else 0.08)
	if not evidenziate.is_empty():
		isola.evidenzia(evidenziate, colore)
	for id in nodi.keys():
		var vecchio: Node3D = nodi[id]
		var n := Pezzi3D.crea(vecchio.get_meta("tipo", "esploratore"), vecchio.get_meta("spirito", ""))
		n.scale = Vector3.ONE * SCALA_PEZZI
		pezzi_radice.add_child(n)
		n.position = _posizione(id)
		n.rotation = vecchio.rotation
		Pezzi3D.ferma(n)
		var dis := int(vecchio.get_meta("discordia", 0))
		vecchio.queue_free()
		nodi[id] = n
		if dis > 0:
			_segna_discordia(id, dis)


func _crea_mare() -> void:
	var mare := MeshInstance3D.new()
	mare.name = "Mare"
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	pm.subdivide_width = 120
	pm.subdivide_depth = 120
	mare.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_ACQUA
	sm.set_shader_parameter("inondazione", false)
	sm.set_shader_parameter("scala_onde", 0.55)
	sm.set_shader_parameter("schiuma_mare", 0.08)
	var mc := isola.maschera_costa()
	sm.set_shader_parameter("costa", mc["texture"])
	sm.set_shader_parameter("costa_origine", mc["origine"])
	sm.set_shader_parameter("costa_dimensioni", mc["dimensioni"])
	sm.set_shader_parameter("usa_costa", true)
	mare.material_override = sm
	mare.position.y = -0.005
	add_child(mare)


## Tutti gli eventi della partita, per il replay finale.
var registro: Array = []
var fine_preparazione := 0
var _replay_attivo := false
signal replay_finito


func accoda(e: Evento) -> void:
	if not _replay_attivo:
		registro.append(e)
		if istantaneo:
			fine_preparazione = registro.size()
	if istantaneo:
		_applica_subito(e)
		return
	_coda.append(e)
	if not _in_corso:
		_riproduci()


func _riproduci() -> void:
	_in_corso = true
	while not _coda.is_empty():
		var e: Evento = _coda.pop_front()
		await _anima(e)
	_in_corso = false
	coda_vuota.emit()


func _applica_subito(e: Evento) -> void:
	var d := e.dati
	match e.tipo:
		Evento.Tipo.AGGIUNGI:
			var n := _crea_nodo(d)
			n.scale = Vector3.ONE * SCALA_PEZZI
			pezzi_radice.add_child(n)
			Pezzi3D.ferma(n)
			nodi[d["id"]] = n
			_inserisci(d["id"], d["terra"])
			n.position = _posizione(d["id"])
			_aggiorna_conteggi(d["terra"])
		Evento.Tipo.DISTRUGGI, Evento.Tipo.RIMUOVI:
			if nodi.has(d["id"]):
				var terra: String = terra_di[d["id"]]
				nodi[d["id"]].queue_free()
				nodi.erase(d["id"])
				_togli(d["id"])
				for id in ordine_in_terra.get(terra, []):
					nodi[id].position = _posizione(id)
				_aggiorna_conteggi(terra)
		Evento.Tipo.EFFETTO:
			if d.get("nome", "") in ["discordia", "discordia_usata"] and d.has("id"):
				_segna_discordia(int(d["id"]), 1 if d["nome"] == "discordia" else -1)
			if d.get("nome", "") == "terra_sommersa" and isola.terre.has(d.get("terra", "")):
				isola.sommergi(d["terra"], 0.0)
		Evento.Tipo.SPOSTA:
			if nodi.has(d["id"]):
				var da: String = terra_di[d["id"]]
				_togli(d["id"])
				_inserisci(d["id"], d["verso"])
				nodi[d["id"]].position = _posizione(d["id"])
				_aggiorna_conteggi(da)
				_aggiorna_conteggi(d["verso"])


func _t(s: float) -> float:
	return s / maxf(0.05, velocita)


func _anima(e: Evento) -> void:
	var d := e.dati
	match e.tipo:
		Evento.Tipo.AGGIUNGI:
			await _anima_aggiungi(d)
			if d["tipo"] == "flagello" and not istantaneo:
				effetti.velocita = velocita
				effetti.flagello(d["terra"])
			if d["tipo"] == "flagello" and gancio.is_valid() and not continuo:
				await gancio.call("flagello")
		Evento.Tipo.SPOSTA:
			await _anima_sposta(d["id"], d["verso"])
		Evento.Tipo.DISTRUGGI, Evento.Tipo.RIMUOVI:
			await _anima_distruggi(d["id"], e.tipo == Evento.Tipo.DISTRUGGI)
		Evento.Tipo.DANNO:
			await _anima_danno(d)
		Evento.Tipo.DIFESA:
			var tw_d := isola.lampeggia(d["terra"], Color(0.4, 0.6, 1.0) * 0.5, _t(0.6))
			if not continuo:
				await tw_d.finished
		Evento.Tipo.EFFETTO:
			await _anima_effetto(d)
		Evento.Tipo.FASE:
			fase_annunciata.emit(d["nome"], d.get("terreno", ""), d)
			if gancio.is_valid() and not continuo:
				await gancio.call(d["nome"])
			var attesa := 0.7
			if d["nome"] == "paura":
				attesa = 2.8   # la carta Paura resta in vista prima dei suoi effetti
			await get_tree().create_timer(_t(attesa * (0.4 if continuo else 1.0))).timeout
		_:
			pass


# ---------------------------------------------------------------- miniature

func _anima_aggiungi(d: Dictionary) -> void:
	var id: int = d["id"]
	var n := _crea_nodo(d)
	n.scale = Vector3.ONE * SCALA_PEZZI
	pezzi_radice.add_child(n)
	Pezzi3D.ferma(n)
	nodi[id] = n
	var terra: String = d["terra"]
	_inserisci(id, terra)
	var dest := _posizione(id)
	if d.has("da") and d["da"] != terra and isola.terre.has(d["da"]):
		# arriva camminando (dal mare: sbarca dalla costa)
		var partenza: Vector3
		if isola.terre[d["da"]]["terreno"] == "oceano":
			var c := isola.punto_costa(terra)
			partenza = Vector3(c.x, 0.0, c.y)
			await _arriva_nave(partenza, isola.centro(terra))
		else:
			partenza = isola.centro(d["da"])
		n.position = partenza
		await _cammina(n, partenza, dest, 0.9)
	elif d.has("da") and d["da"] == terra:
		n.position = dest
		await _spunta(n, 0.5)
	else:
		n.position = dest
		if d["tipo"] == "flagello":
			isola.lampeggia(terra, Color(0.45, 0.05, 0.35), _t(1.0))
			await _spunta(n, 0.8)
		elif d["tipo"] in ["villaggio", "citta"]:
			await _costruzione(n, 0.9)
		else:
			await _spunta(n, 0.45)
	_riordina(terra, id)


## Una nave coloniale si avvicina alla costa, sbarca l'Esploratore e torna al largo.
func _arriva_nave(costa: Vector3, interno: Vector3) -> void:
	var nave := Pezzi3D.crea("nave")
	var fuori := (costa - interno)
	fuori.y = 0
	fuori = fuori.normalized() if fuori.length() > 0.01 else Vector3.LEFT
	var arrivo := costa + fuori * 0.55
	var largo := costa + fuori * 2.6
	add_child(nave)
	nave.position = largo
	nave.rotation.y = atan2(-fuori.x, -fuori.z)
	var tw := create_tween()
	tw.tween_property(nave, "position", arrivo, _t(0.7)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	var tw2 := create_tween()
	tw2.tween_interval(_t(0.6))
	tw2.tween_property(nave, "position", largo, _t(1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw2.parallel().tween_property(nave, "scale", Vector3.ONE * 0.3, _t(1.0))
	tw2.tween_callback(nave.queue_free)


func _spunta(n: Node3D, durata: float) -> void:
	n.scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * SCALA_PEZZI, _t(durata)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished


func _costruzione(n: Node3D, durata: float) -> void:
	# l'edificio sale dal terreno a scatti, come se lo stessero tirando su
	var k0 := SCALA_PEZZI
	n.scale = Vector3(k0, 0.01, k0)
	var tw := create_tween()
	for k in 4:
		tw.tween_property(n, "scale", Vector3(k0, k0 * (k + 1) / 4.0, k0), _t(durata / 4.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3(1.08, 0.94, 1.08) * k0, _t(0.08))
	tw.tween_property(n, "scale", Vector3.ONE * k0, _t(0.1))
	_polvere(n.global_position, Color(0.75, 0.68, 0.55), 18)
	if not isola.vista_2d:
		effetti.cantiere(n.global_position, n.name == "citta")
	await tw.finished


func _cammina(n: Node3D, da: Vector3, a: Vector3, durata: float) -> void:
	var direzione := (a - da)
	direzione.y = 0
	if direzione.length() > 0.01:
		n.rotation.y = atan2(direzione.x, direzione.z)
	var dist := da.distance_to(a)
	var passi := maxi(3, int(dist / 0.22))
	var animato := n.has_meta("animazioni")
	# passo d'uomo: circa 0,55 unità al secondo, la camminata va alla stessa cadenza (niente scivolate)
	var tempo := _t(clampf(dist / 0.55, 0.9, 4.0) * durata / 0.8)
	if animato:
		var ciclo := Pezzi3D.anima(n, "camminata", 1.0)
		if ciclo > 0.0:
			var ap: AnimationPlayer = n.get_meta("animazioni")
			# un ciclo di camminata copre circa 0,3 unità
			ap.speed_scale = clampf((dist / tempo) / 0.3 * ciclo, 0.4, 3.0)
	var piatto := isola.vista_2d
	var sc0 := n.scale
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var p := da.lerp(a, t)
		p.y = isola.quota_mondo(Vector2(p.x, p.z)) if not piatto else p.y
		var salto := absf(sin(t * passi * PI))
		if not animato:
			p.y += salto * 0.06
			if piatto:
				n.scale = sc0 * (1.0 + salto * 0.3)
		n.position = p, 0.0, 1.0, tempo)
	await tw.finished
	n.scale = sc0
	if animato:
		var ap2: AnimationPlayer = n.get_meta("animazioni")
		ap2.speed_scale = 1.0
	n.position = a
	Pezzi3D.ferma(n)


func _anima_sposta(id: int, verso: String) -> void:
	if not nodi.has(id):
		return
	var n: Node3D = nodi[id]
	var da_terra: String = terra_di[id]
	_togli(id)
	_inserisci(id, verso)
	await _cammina(n, n.position, _posizione(id), 0.8)
	_riordina(da_terra, -1)
	_riordina(verso, id)


func _anima_distruggi(id: int, distrutto: bool) -> void:
	if not nodi.has(id):
		return
	var n: Node3D = nodi[id]
	var terra: String = terra_di[id]
	_togli(id)
	nodi.erase(id)
	var tw := create_tween()
	if distrutto and n.name in ["villaggio", "citta"]:
		# crollo: l'edificio si schiaccia e sprofonda tra la polvere
		_polvere(n.global_position, Color(0.55, 0.5, 0.45), 30)
		tw.tween_property(n, "rotation:z", 0.25, _t(0.15))
		tw.parallel().tween_property(n, "scale", Vector3(1.15, 0.35, 1.15), _t(0.35)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "position:y", n.position.y - 0.25, _t(0.35))
		tw.parallel().tween_property(n, "scale", Vector3(0.6, 0.05, 0.6), _t(0.35))
	elif distrutto and n.has_meta("animazioni"):
		# la miniatura cade davvero, poi sprofonda nel terreno
		var durata := Pezzi3D.anima(n, "morte", velocita * 1.6)
		tw.tween_interval(maxf(0.3, durata * 0.85))
		tw.tween_property(n, "position:y", n.position.y - 0.25, _t(0.35))
		tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.3, _t(0.35))
	elif distrutto:
		# la figura cade di lato e svanisce nel terreno
		tw.tween_property(n, "rotation:x", PI * 0.5, _t(0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "position:y", n.position.y - 0.2, _t(0.3))
		tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.3, _t(0.3))
	else:
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, _t(0.3))
	await tw.finished
	n.queue_free()
	_riordina(terra, -1)


func _anima_danno(d: Dictionary) -> void:
	var terra: String = d["terra"]
	if not isola.terre.has(terra):
		return
	if d.has("bersaglio_id") and nodi.has(d["bersaglio_id"]):
		var n: Node3D = nodi[d["bersaglio_id"]]
		var p := n.position
		var tw := create_tween()
		for k in 4:
			tw.tween_property(n, "position", p + Vector3(randf_range(-0.04, 0.04), 0, randf_range(-0.04, 0.04)), _t(0.05))
		tw.tween_property(n, "position", p, _t(0.05))
		await tw.finished
	else:
		var dur := 0.0
		if d.get("causa", "") == "devastazione":
			# gli Invasori devastano la terra: gli Esploratori attaccano
			for id in ordine_in_terra.get(terra, []):
				if nodi.has(id) and nodi[id].name == "esploratore":
					dur = maxf(dur, Pezzi3D.anima(nodi[id], "attacco", velocita * 1.5) * 0.6)
		if d.get("causa", "") == "devastazione" and not isola.vista_2d:
			effetti.velocita = velocita
			dur = maxf(dur, effetti.devastazione(terra, int(d.get("quantita", 2))) * (0.5 if continuo else 0.8))
		var tw := isola.lampeggia(terra, Color(0.9, 0.15, 0.1) * 0.55, _t(0.55))
		await tw.finished
		if dur > 0.55:
			await get_tree().create_timer(dur - 0.55).timeout


## Discordia: bandierine rosse sopra l'Invasore, una per segnalino.
func _segna_discordia(id: int, delta: int) -> void:
	if not nodi.has(id):
		return
	var n: Node3D = nodi[id]
	var k: int = maxi(0, int(n.get_meta("discordia", 0)) + delta)
	n.set_meta("discordia", k)
	for c in n.get_children():
		if c.name.begins_with("discordia"):
			c.queue_free()
	for i in k:
		var f := Pezzi3D.segno_discordia()
		f.name = "discordia_%d" % i
		n.add_child(f)
		f.position = Vector3(0.05 + i * 0.05, 0.55 if n.name == "esploratore" else 0.62, 0)
		f.scale = Vector3.ONE * 0.9
		if delta > 0 and i == k - 1 and not istantaneo:
			f.scale = Vector3.ONE * 0.01
			create_tween().tween_property(f, "scale", Vector3.ONE * 0.9, _t(0.3)).set_trans(Tween.TRANS_BACK)


func _anima_effetto(d: Dictionary) -> void:
	var terra: String = d.get("terra", "")
	if d["nome"] in ["discordia", "discordia_usata"] and d.has("id"):
		_segna_discordia(int(d["id"]), 1 if d["nome"] == "discordia" else -1)
		if d["nome"] == "discordia" and isola.terre.has(terra) and not continuo:
			isola.lampeggia(terra, Color(0.7, 0.1, 0.05), _t(0.4))
			await get_tree().create_timer(_t(0.4)).timeout
		return
	if terra == "" or not isola.terre.has(terra):
		return
	match d["nome"]:
		"selvaggio_ferma", "malattia_ferma":
			# le Terre Selvagge o la Malattia fermano gli Invasori: lampo verde o giallo
			var col := Color(0.2, 0.7, 0.15) if d["nome"] == "selvaggio_ferma" else Color(0.75, 0.7, 0.1)
			var tw := isola.lampeggia(terra, col * 0.6, _t(0.7))
			effetti.velocita = velocita
			if d["nome"] == "selvaggio_ferma":
				effetti.pianta(terra)
			else:
				effetti.flagello(terra)
			if not continuo:
				await tw.finished
		"inondazione":
			var origine := isola.punto_costa(terra)
			var tw := isola.inonda(terra, origine, _t(2.6))
			if not continuo:
				await tw.finished
		"contrattacco_dahan":
			var dur := 0.3
			for id in ordine_in_terra.get(terra, []):
				if nodi.has(id) and nodi[id].name == "dahan":
					var n: Node3D = nodi[id]
					var d2 := Pezzi3D.anima(n, "attacco", velocita * 1.5)
					if d2 == 0.0:
						var tw := create_tween()
						tw.tween_property(n, "position:y", n.position.y + 0.12, _t(0.12))
						tw.tween_property(n, "position:y", n.position.y, _t(0.12))
					dur = maxf(dur, d2 * 0.7)
			if not continuo:
				await get_tree().create_timer(dur).timeout
		"immunita":
			# Fiamma Distruttrice: gli Invasori lontani dalle Fiamme non subiscono nulla
			var tw_i := isola.lampeggia(terra, Color(0.55, 0.55, 0.6) * 0.5, _t(0.45))
			if not continuo:
				await tw_i.finished
		"terra_sommersa":
			var tw_s := isola.sommergi(terra, _t(2.6))
			if not continuo:
				await tw_s.finished
		"cascata_flagello":
			var tw := isola.lampeggia(terra, Color(0.5, 0.0, 0.4), _t(0.5))
			if not continuo:
				await tw.finished
		_:
			# effetto per elementi o speciale della carta (EffettiVisivi)
			effetti.velocita = velocita
			var durata := effetti.esegui(d["nome"], terra, d.get("elementi", []))
			if not continuo and durata > 0.0:
				# i pezzi colpiti si muovono mentre l'effetto sfuma
				await get_tree().create_timer(durata * 0.7).timeout


# ---------------------------------------------------------------- replay

## Replay continuo: si riparte dall'isola preparata e si rivedono tutti gli eventi
## senza pause; gli effetti partono e sfumano mentre le miniature continuano a muoversi.
func avvia_replay(vel := 2.5) -> void:
	if _replay_attivo:
		return
	_replay_attivo = true
	_coda.clear()
	for n in nodi.values():
		n.queue_free()
	nodi.clear()
	terra_di.clear()
	ordine_in_terra.clear()
	for lab in _etichette_conteggio.values():
		if is_instance_valid(lab):
			lab.queue_free()
	_etichette_conteggio.clear()
	for c in effetti.get_children():
		c.queue_free()
	isola.togli_acque()
	for i in fine_preparazione:
		_applica_subito(registro[i])
	var vecchia := velocita
	velocita = vel
	continuo = true
	for i in range(fine_preparazione, registro.size()):
		if not _replay_attivo:
			break
		await _anima(registro[i])
	continuo = false
	velocita = vecchia
	_replay_attivo = false
	replay_finito.emit()


func ferma_replay() -> void:
	_replay_attivo = false


func in_replay() -> bool:
	return _replay_attivo


# ---------------------------------------------------------------- disposizione

## Miniatura di un pezzo aggiunto; i segnalini Elemento (Invocazione Elementale) stanno su uno spigolo.
func _crea_nodo(d: Dictionary) -> Node3D:
	var n := Pezzi3D.crea(d["tipo"], d.get("spirito", d.get("elemento", "")))
	if d.has("pos"):
		n.set_meta("pos_norm", Vector2(d["pos"][0], d["pos"][1]))
	return n


func _inserisci(id: int, terra: String) -> void:
	terra_di[id] = terra
	if not ordine_in_terra.has(terra):
		ordine_in_terra[terra] = []
	ordine_in_terra[terra].append(id)


func _togli(id: int) -> void:
	var terra: String = terra_di.get(id, "")
	if terra != "" and ordine_in_terra.has(terra):
		ordine_in_terra[terra].erase(id)
	terra_di.erase(id)


const INGOMBRO_EDIFICIO := {"citta": 0.5, "villaggio": 0.38}
## Posto del gruppo di ogni tipo di edificio fra i primi posti della terra (scelti distanti fra loro).
const POSTO_EDIFICIO := {"citta": 0, "villaggio": 1}
var _etichette_conteggio: Dictionary = {}


func _tipo(id: int) -> String:
	return nodi[id].get_meta("tipo", "") if nodi.has(id) else ""


## Edifici dello stesso tipo nella terra, nell'ordine di arrivo.
func _edifici(terra: String, tipo: String) -> Array:
	return ordine_in_terra.get(terra, []).filter(func(j): return _tipo(j) == tipo)


## Città e Villaggi crescono a moduli: tutte le Città di una terra formano un solo abitato
## attorno al loro posto (la prima al centro, le altre in cerchio, quasi a contatto), e così i
## Villaggi. Ogni pezzo resta una miniatura a sé, quindi danni e distruzioni restano animati.
func _posizione(id: int) -> Vector3:
	if nodi.has(id) and nodi[id].has_meta("pos_norm"):
		return isola.punto_tavolo(nodi[id].get_meta("pos_norm"))
	var terra: String = terra_di[id]
	var slot: Array = isola.terre[terra]["slot"]
	var tipo := _tipo(id)
	if POSTO_EDIFICIO.has(tipo):
		var gruppo := _edifici(terra, tipo)
		var i := gruppo.find(id)
		var base := isola.posizione_slot(terra, mini(POSTO_EDIFICIO[tipo], slot.size() - 1))
		if i <= 0:
			return base
		var r: float = INGOMBRO_EDIFICIO[tipo] * (0.62 if i <= 5 else 1.15)
		var ang: float = float(i) * TAU / 5.0 + 0.4
		return base + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
	# gli altri pezzi: posti liberi fuori dagli abitati
	var altri: Array = ordine_in_terra[terra].filter(func(j): return not POSTO_EDIFICIO.has(_tipo(j)) and not (nodi.has(j) and nodi[j].has_meta("pos_norm")))
	var liberi: Array = []
	for k in range(2, slot.size()):
		var ok := true
		for tp in POSTO_EDIFICIO:
			var quanti: int = _edifici(terra, tp).size()
			if quanti == 0:
				continue
			var e: int = POSTO_EDIFICIO[tp]
			var raggio: float = INGOMBRO_EDIFICIO[tp] * (1.0 if quanti == 1 else 1.7)
			if e < slot.size() and slot[k].distance_to(slot[e]) < raggio:
				ok = false
				break
		if ok:
			liberi.append(k)
	var n := altri.find(id)
	if n < liberi.size():
		return isola.posizione_slot(terra, liberi[n])
	return isola.posizione_slot(terra, 2 + n)


## Con due o più Città (o Villaggi) nella terra, sopra l'abitato fluttua quante sono.
func _aggiorna_conteggi(terra: String) -> void:
	for tipo in POSTO_EDIFICIO:
		var chiave: String = terra + "/" + str(tipo)
		var quanti: int = _edifici(terra, tipo).size()
		var lab: Label3D = _etichette_conteggio.get(chiave)
		if quanti < 2:
			if lab:
				lab.queue_free()
				_etichette_conteggio.erase(chiave)
			continue
		if lab == null or not is_instance_valid(lab):
			lab = Label3D.new()
			lab.font = load("res://assets/font/Cinzel.ttf")
			lab.font_size = 72
			lab.pixel_size = 0.0015
			lab.outline_size = 18
			lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			lab.no_depth_test = true
			lab.render_priority = 5
			pezzi_radice.add_child(lab)
			_etichette_conteggio[chiave] = lab
			var tw := lab.create_tween().set_loops()
			tw.tween_property(lab, "offset", Vector2(0, 10), 1.2).set_trans(Tween.TRANS_SINE)
			tw.tween_property(lab, "offset", Vector2(0, -10), 1.2).set_trans(Tween.TRANS_SINE)
		lab.text = ("%d Città" if tipo == "citta" else "%d Villaggi") % quanti
		lab.modulate = Color(1, 0.88, 0.6) if tipo == "citta" else Color(0.95, 0.9, 0.78)
		lab.outline_modulate = Color(0.15, 0.08, 0.03)
		var slot: Array = isola.terre[terra]["slot"]
		var base := isola.posizione_slot(terra, mini(POSTO_EDIFICIO[tipo], slot.size() - 1))
		lab.position = base + Vector3(0, 0.46 if tipo == "citta" else 0.34, 0)


## Ricompatta le miniature di una terra dopo arrivi e partenze (scivolano al loro posto).
func _riordina(terra: String, escludi: int) -> void:
	if not ordine_in_terra.has(terra):
		return
	_aggiorna_conteggi(terra)
	for id in ordine_in_terra[terra]:
		if id == escludi or not nodi.has(id):
			continue
		var dest := _posizione(id)
		var n: Node3D = nodi[id]
		if n.position.distance_to(dest) > 0.01:
			create_tween().tween_property(n, "position", dest, _t(0.25)).set_trans(Tween.TRANS_SINE)


func _polvere(pos: Vector3, colore: Color, quanti: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = quanti
	p.lifetime = 0.9
	p.explosiveness = 0.9
	var m := SphereMesh.new()
	m.radius = 0.025
	m.height = 0.05
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colore
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -1.6, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	add_child(p)
	p.global_position = pos + Vector3(0, 0.05, 0)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)
