extends SceneTree
## Pannello del Cercatore: dischi sulla traccia a rete durante «Aggiungi Presenza».
var uscita := "/tmp/cat_cerc"
var g

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		uscita = args[0]
	DirAccess.make_dir_recursive_absolute(uscita)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append("ff"); g._espansioni_cambiate()
	g._posti[0]["sid"] = "finder_of_paths_unseen"
	for i in range(1, g._posti.size()):
		g._imposta_tipo(i, 4)
	seed(7)
	# senza GPU: si disegna solo per lo scatto (richiede --fixed-fps; togliere se arrivano particelle GPU)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	print("avviata")
	var t := 0.0
	while g.modo != "crescita" and t < 20:
		await create_timer(0.2).timeout
		t += 0.2
	print("modo ", g.modo)
	g._rispondi(1)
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
