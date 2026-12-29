extends SceneTree
## Cattura schermate di controllo della scena principale.
## Uso: godot --path . --script res://tools/cattura.gd -- <cartella_uscita> [larghezza altezza]

var uscita := "user://catture"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		uscita = args[0]
	if args.size() > 2:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	DirAccess.make_dir_recursive_absolute(uscita)
	var scena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scena)
	_sequenza(scena)


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [uscita, nome])
	print("catturato ", nome)


func _attendi(s: float) -> void:
	await create_timer(s).timeout


func _sequenza(scena: Node) -> void:
	await _attendi(1.0)
	await _scatta("01_preparazione")
	scena.terreno_scelto = "giungla"
	scena.motore.esplora("giungla")
	await _attendi(0.6)
	await _scatta("02_esplora_in_corso")
	await _attendi(2.5)
	scena.motore.costruisci("giungla")
	scena.motore.esplora("palude")
	await _attendi(3.5)
	await _scatta("03_dopo_costruzione")
	scena.motore.costruisci("palude")
	await _attendi(2.0)
	scena._prova_piena()
	await _attendi(1.9)
	await _scatta("04_inondazione")
	await _attendi(2.5)
	scena.motore.devasta("giungla")
	await _attendi(1.6)
	await _scatta("05_devastazione")
	await _attendi(3.0)
	await _scatta("06_finale")
	scena.camera.imbardata = 0.9
	scena.camera.beccheggio = deg_to_rad(32)
	scena.camera.distanza = 7.0
	scena.camera.bersaglio = Vector3(-2.5, 0, 1.0)
	scena.camera._aggiorna()
	await _attendi(0.3)
	await _scatta("07_vista_bassa")
	print(JSON.stringify(scena.motore.registro.slice(-6)))
	quit()
