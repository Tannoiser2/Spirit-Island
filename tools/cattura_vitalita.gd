extends SceneTree
## Controllo visivo dei segnalini Meshy di Branch & Claw.
var g
func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	seed(3)
	g._posti[0]["tipo"].selected = 2
	g._avvia_partita()
	await create_timer(0.5).timeout
	g.partita.decisori.clear()
	g.partita.terminata = true
	var terre: Array = g.partita.s().terre_di_gioco()
	var k: String = terre[2]
	for t in ["vitalita", "vitalita", "malattia", "terre_aride", "bestia"]:
		g.partita.m.aggiungi(t, k)
	g.partita.m.aggiungi("esploratore", k)
	for i in 2:
		g.partita.m.aggiungi("dahan", k)
	var c: CameraTocco = g.camera
	c.bersaglio = g.tavolo.isola.centro(k)
	c.distanza = 2.2
	c.beccheggio = deg_to_rad(40)
	c._aggiorna()
	await create_timer(10.0).timeout
	await _scatta(out + "/seg_vicino.png")
	c.distanza = 7.0
	c._aggiorna()
	await create_timer(1.0).timeout
	await _scatta(out + "/seg_lontano.png")
	quit()

func _scatta(p: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(p)
	print("catturato ", p)
