extends SceneTree
## Controllo visivo delle miniature Meshy: preparazione, sbarco dalla nave, devastazione.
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
	var c: CameraTocco = g.camera
	var k: String = g.partita.s().terre_di_gioco()[2]
	var centro: Vector3 = g.tavolo.isola.centro(k)
	c.bersaglio = centro
	c.distanza = 4.2
	c.beccheggio = deg_to_rad(38)
	c._aggiorna()
	await create_timer(1.0).timeout
	await _scatta(out + "/01_vicino.png")
	g.partita.m.esplora(["costiera"])
	await create_timer(1.0).timeout
	await _scatta(out + "/02_nave.png")
	await create_timer(1.2).timeout
	await _scatta(out + "/03_sbarco.png")
	await create_timer(4.0).timeout
	g.partita.m.costruisci(["montagna", "giungla", "palude", "deserto"])
	await create_timer(4.0).timeout
	g.partita.m.devasta(["montagna", "giungla", "palude", "deserto"])
	await create_timer(1.6).timeout
	await _scatta(out + "/04_devasta.png")
	await create_timer(1.5).timeout
	await _scatta(out + "/05_devasta2.png")
	quit()

func _scatta(p: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(p)
	print("catturato ", p)
