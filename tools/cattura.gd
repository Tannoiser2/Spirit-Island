extends SceneTree
## Schermate di controllo dell'interfaccia (menu, Crescita, Presenza, carte, bersaglio).
## Uso: godot --path . --script res://tools/cattura.gd -- <cartella> [larghezza altezza]

var uscita := "user://catture"
var g


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		uscita = args[0]
	if args.size() > 2:
		root.get_window().size = Vector2i(int(args[1]), int(args[2]))
	DirAccess.make_dir_recursive_absolute(uscita)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	_sequenza()


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [uscita, nome])
	print("catturato ", nome)


func _attendi(s: float) -> void:
	await create_timer(s).timeout


func _attendi_modo(m: String, limite := 20.0) -> bool:
	var t := 0.0
	while g.modo != m and t < limite:
		await create_timer(0.2).timeout
		t += 0.2
	return g.modo == m


func _sequenza() -> void:
	await _attendi(0.8)
	await _scatta("01_menu")
	seed(7)
	g._avvia_partita()
	if await _attendi_modo("crescita"):
		await _attendi(0.4)
		await _scatta("02_crescita")
		g._rispondi(1)
	if await _attendi_modo("presenza"):
		await _attendi(0.4)
		await _scatta("03_presenza")
		g._scegli_origine(g.origini_valide[0])
		g._tocca_terra(g.terre_valide[0])
	if await _attendi_modo("presenza", 3.0):
		g._scegli_origine(g.origini_valide[0])
		g._tocca_terra(g.terre_valide[-1])
	if await _attendi_modo("carte"):
		var sp: Dictionary = g.partita.s().spiriti[g.spirito_vista]
		for c in sp["mano"]:
			g._tocca_carta(c)
		await _attendi(0.4)
		await _scatta("04_carte")
		g._mostra_anteprima(sp["mano"][0])
		await _attendi(0.2)
		await _scatta("04b_anteprima")
		g._mostra_anteprima("")
		g._apri_plancia()
		await _attendi(0.2)
		await _scatta("04c_plancia")
		g._apri_plancia()
		g._rispondi(g.selezione.duplicate())
	if await _attendi_modo("potere"):
		await _attendi(0.4)
		await _scatta("05_potere")
		if not g.poteri_disp.is_empty():
			g._usa_voce(g.poteri_disp[0])
	await _attendi(0.6)
	if g.modo == "bersaglio_terra" or g.modo == "bersaglio_spirito":
		await _scatta("06_bersaglio")
		if g.modo == "bersaglio_terra":
			g._tocca_terra(g.terre_valide[0])
		else:
			g._rispondi(g.partita.s().ordine_spiriti[0])
	await _attendi(3.0)
	await _scatta("07_dopo_potere")
	quit()
