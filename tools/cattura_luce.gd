extends SceneTree
## Luce delle Stelle: dischi delle tracce di Crescita durante «Aggiungi Presenza», con le plance di Jagged Earth.
var uscita := "/tmp/cat_luce"
var g

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		uscita = args[0]
	var seme := int(args[1]) if args.size() > 1 else 7
	DirAccess.make_dir_recursive_absolute(uscita)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append("je"); g._espansioni_cambiate()
	g._posti[0]["sid"] = "starlight_seeks_its_form"
	for i in range(1, g._posti.size()):
		g._imposta_tipo(i, 4)
	seed(seme)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	print("plance ", g.partita.lettere)
	var t := 0.0
	while g.modo != "crescita" and t < 20:
		await create_timer(0.2).timeout
		t += 0.2
	# la Luce delle Stelle sceglie tre opzioni di Crescita: la seconda (Aggiungi Presenza) e poi le altre
	for volta in 3:
		if g.modo == "crescita":
			g._rispondi(1 if volta == 0 else 0)
			await create_timer(0.5).timeout
	t = 0.0
	while g.modo != "presenza" and t < 20:
		await create_timer(0.2).timeout
		t += 0.2
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(uscita + "/presenza.png")
	print("modo ", g.modo)
	quit()
