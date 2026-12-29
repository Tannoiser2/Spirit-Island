extends SceneTree
## Illustrazioni del regolamento: scatti veri del gioco (isola, miniature, interfaccia, effetti).
## Uso: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x1000 -s tools/cattura_regolamento.gd -- /tmp/reg
var g
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.4).timeout
	seed(11)
	g._posti[0]["tipo"].selected = 0
	g._avvia_partita()
	await create_timer(1.5).timeout
	await _scatta("interfaccia")
	# chiude la finestra della Crescita per gli scatti della mappa
	if g.copertura:
		g.copertura.visible = false
	g.radice.visible = false
	var c: CameraTocco = g.camera
	await create_timer(0.3).timeout
	await _scatta("isola")
	var st = g.partita.s()
	var m = g.partita.m
	var terre: Array = st.terre_di_gioco()
	var k: String = terre[4]
	for t in ["esploratore", "villaggio", "citta", "dahan", "dahan", "flagello"]:
		m.aggiungi(t, k)
	m.aggiungi("presenza", k, "", g.spirito_vista)
	await create_timer(4.0).timeout
	c.bersaglio = g.tavolo.isola.centro(k)
	c.distanza = 3.6
	c.beccheggio = deg_to_rad(34)
	c._aggiorna()
	await create_timer(0.8).timeout
	await _scatta("pezzi")
	# inondazione
	c.distanza = 6.0
	c.beccheggio = deg_to_rad(45)
	c._aggiorna()
	g.tavolo.effetti.velocita = 1.0
	g.tavolo.effetti.onda(k, true)
	await create_timer(1.3).timeout
	await _scatta("inondazione")
	await create_timer(2.0).timeout
	# devastazione
	m.devasta([st.terre[k]["terreno"]])
	await create_timer(1.4).timeout
	await _scatta("devastazione")
	await create_timer(3.0).timeout
	# fulmine e fuoco
	g.tavolo.effetti.fuoco(k)
	await create_timer(0.7).timeout
	await _scatta("fuoco")
	quit()


func _scatta(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + nome + ".png")
	print("catturato ", nome)
