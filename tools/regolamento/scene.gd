extends SceneTree
## Scene illustrative per il regolamento: situazioni preparate su una plancia e fotografate
## prima e dopo un'azione. Uso: ... -s tools/regolamento/scene.gd -- cartella_uscita
var g
var out := ""
var lettera := "A"


func _k(n: int) -> String:
	return "%s%d" % [lettera, n]


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append_array(["bc", "je", "ni"]); g._espansioni_cambiate()
	g._eventi_on = false
	seed(int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 3)
	# senza GPU: si disegna solo per gli scatti (richiede --fixed-fps)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	var t := 0.0
	while g.modo != "crescita" and t < 30:
		await create_timer(0.2).timeout
		t += 0.2
	_nascondi_interfaccia(g)
	lettera = g.partita.lettere[0]
	print("PLANCIA ", lettera)
	if lettera != "A":
		quit()
		return
	g.tavolo.istantaneo = true
	var m: Motore = g.partita.m
	var st: Stato = g.partita.s()
	# isola intera all'inizio
	await _foto_isola("isola_inizio")
	# tutte le terre vuote
	for id in st.pezzi.keys().duplicate():
		m.rimuovi(id)
	await _attendi()
	await _foto_isola("isola_vuota")
	# --- Devastazione: Esploratore + Villaggio contro 2 Dahan
	_metti(m, _k(5), ["esploratore", "villaggio", "dahan", "dahan"])
	await _foto_terra(_k(5), "devasta_prima")
	m.devasta_terra(_k(5))
	await _attendi()
	await _foto_terra(_k(5), "devasta_dopo")
	_svuota(m, st, [_k(5)])
	# --- Costruzione
	_metti(m, _k(8), ["esploratore"])
	_metti(m, _k(7), ["villaggio", "esploratore"])
	await _foto_terre([_k(8), _k(7)], "costruisci_prima")
	m.costruisci_terra(_k(8))
	m.costruisci_terra(_k(7))
	await _attendi()
	await _foto_terre([_k(8), _k(7)], "costruisci_dopo")
	_svuota(m, st, [_k(8), _k(7)])
	# --- Esplorazione: dalla costa e da un villaggio vicino
	_metti(m, _k(6), ["villaggio"])
	await _foto_terre([_k(1), _k(6), _k(5)], "esplora_prima")
	m.esplora(["montagna"])
	await _attendi()
	await _foto_terre([_k(1), _k(6), _k(5)], "esplora_dopo")
	_svuota(m, st, [_k(1), _k(6), _k(5)])
	# --- Radunare e Spingere
	_metti(m, _k(4), ["dahan"])
	_metti(m, _k(5), ["esploratore", "esploratore"])
	await _foto_terre([_k(4), _k(5), _k(7)], "sposta_prima")
	m.sposta(st.pezzi_in(_k(4), "dahan")[0]["id"], _k(5))
	m.sposta(st.pezzi_in(_k(5), "esploratore")[0]["id"], _k(7))
	await _attendi()
	await _foto_terre([_k(4), _k(5), _k(7)], "sposta_dopo")
	_svuota(m, st, [_k(4), _k(5), _k(7)])
	# --- Presenza e Luogo Sacro
	var sid: String = st.ordine_spiriti[0]
	_metti(m, _k(2), ["presenza", "presenza"], sid)
	_metti(m, _k(3), ["presenza"], sid)
	await _foto_terre([_k(2), _k(3)], "presenza")
	_svuota(m, st, [_k(2), _k(3)])
	# --- Flagello a cascata
	_metti(m, _k(4), ["flagello"])
	await _foto_terre([_k(4), _k(1), _k(2), _k(3), _k(5)], "cascata_prima")
	m.aggiungi_flagello(_k(4))
	await _attendi()
	await _foto_terre([_k(4), _k(1), _k(2), _k(3), _k(5)], "cascata_dopo")
	_svuota(m, st, [_k(4), _k(5), _k(2), _k(1), _k(3)])
	# --- Segnalini di Branch & Claw e Jagged Earth
	_metti(m, _k(5), ["bestia", "malattia", "selvaggio", "terre_aride"])
	_metti(m, _k(8), ["villaggio"])
	var vid: int = st.pezzi_in(_k(8), "villaggio")[0]["id"]
	m.applica(Evento.new(Evento.Tipo.EFFETTO, {"nome": "discordia", "terra": _k(8), "id": vid}))
	await _foto_terre([_k(5), _k(8)], "segnalini")
	_svuota(m, st, [_k(5), _k(8)])
	# --- Nature Incarnate: Vitalità, Scossa, Abisso, Incarna
	_metti(m, _k(5), ["vitalita", "scossa"])
	_metti(m, _k(2), ["abisso"])
	_metti(m, _k(8), ["incarna"], sid)
	await _foto_terre([_k(5), _k(2), _k(8)], "segnalini_ni")
	_svuota(m, st, [_k(5), _k(2), _k(8)])
	# --- Invasori e Dahan in primo piano
	_metti(m, _k(5), ["esploratore", "villaggio", "citta", "dahan", "flagello"])
	await _foto_terra(_k(5), "pezzi")
	_svuota(m, st, [_k(5)])
	# --- ogni pezzo da solo, in primo piano su un Deserto
	for tipo in ["esploratore", "villaggio", "citta", "dahan", "flagello", "presenza", "bestia", "malattia", "selvaggio", "terre_aride", "vitalita", "scossa", "abisso", "incarna"]:
		var id := m.aggiungi(tipo, _k(7), "", sid if tipo in ["presenza", "incarna"] else "")
		await _attendi()
		var pos: Vector3 = g.tavolo._posizione(id)
		var cam = g.camera
		cam.beccheggio = deg_to_rad(38.0)
		cam.imbardata = 0.0
		cam.inquadra(pos + Vector3(0, 0.12, 0), 0.9)
		await _scatta("pezzo_" + tipo)
		m.rimuovi(id)
		await _attendi()
	quit()


func _nascondi_interfaccia(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			c.visible = false
		elif c is Control:
			c.visible = false


func _metti(m: Motore, terra: String, tipi: Array, sid := "") -> void:
	for t in tipi:
		m.aggiungi(t, terra, "", sid if t in ["presenza", "incarna"] else "")


func _svuota(m: Motore, st: Stato, terre: Array) -> void:
	for id in st.pezzi.keys().duplicate():
		if st.pezzi.has(id) and st.pezzi[id]["terra"] in terre:
			m.rimuovi(id)


func _attendi() -> void:
	for i in 60:
		await process_frame
	if g.has_method("attendi_animazioni"):
		await g.attendi_animazioni()


func _centro(terre: Array) -> Vector3:
	var c := Vector2.ZERO
	var h := 0.0
	for k in terre:
		c += g.tavolo.isola.terre[k]["cuore"]
		h += float(g.tavolo.isola.terre[k]["altezza"])
	c /= terre.size()
	return Vector3(c.x, h / terre.size(), c.y)


func _foto_terra(k: String, nome: String) -> void:
	await _foto_terre([k], nome, 2.3)


func _foto_terre(terre: Array, nome: String, dist := 0.0) -> void:
	var cam = g.camera
	cam.beccheggio = deg_to_rad(52.0)
	cam.imbardata = 0.0
	var d := dist
	if d == 0.0:
		var mx := 0.0
		var c := _centro(terre)
		for k in terre:
			var q: Vector2 = g.tavolo.isola.terre[k]["cuore"]
			mx = maxf(mx, q.distance_to(Vector2(c.x, c.z)))
		d = clampf(2.3 + mx * 1.4, 2.3, 6.0)
	cam.inquadra(_centro(terre), d)
	await _scatta(nome)


func _foto_isola(nome: String) -> void:
	var cam = g.camera
	cam.beccheggio = deg_to_rad(60.0)
	cam.imbardata = 0.0
	cam.inquadra(Vector3(0, 0, 0), 11.0)
	await _scatta(nome)


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, nome])
	RenderingServer.render_loop_enabled = false
