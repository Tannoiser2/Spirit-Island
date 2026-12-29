extends SceneTree
## Controllo visivo degli effetti dei Poteri: uno scatto a metà di ogni effetto.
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
	var terre: Array = g.partita.s().terre_di_gioco()
	var k: String = terre[2]
	for t in terre:
		if g.partita.s().terre[t].get("costiera", false):
			k = t
			break
	c.bersaglio = g.tavolo.isola.centro(k)
	c.distanza = 4.5
	c.beccheggio = deg_to_rad(40)
	c._aggiorna()
	await create_timer(1.0).timeout
	var ef: EffettiVisivi = g.tavolo.effetti
	for nome in ["fuoco", "acqua", "aria", "terra", "pianta", "animale", "sole", "luna"]:
		var d := ef.elemento(nome, k)
		await create_timer(d * 0.45).timeout
		await _scatta(out + "/el_%s.png" % nome)
		await create_timer(d * 0.6 + 0.3).timeout
	for nome in ["fulmine", "tempesta", "tsunami", "inghiotti", "paura", "marea"]:
		var d := ef.esegui(nome, k, [])
		await create_timer(d * (0.15 if nome == "fulmine" else 0.5)).timeout
		await _scatta(out + "/sp_%s.png" % nome)
		await create_timer(d * 0.6 + 0.3).timeout
	quit()
func _scatta(p: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(p)
	print("catturato ", p)
