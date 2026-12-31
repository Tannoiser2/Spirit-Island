extends SceneTree
## Partita a 6 Spiriti (Jagged Earth): vista del tavolo e del pannello all'inizio.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append("je"); g._espansioni_cambiate()
	for i in range(1, 6):
		g._imposta_tipo(i, 1)
		g._posto_cambiato(i)
	seed(5)
	# senza GPU: si disegna solo per lo scatto (richiede --fixed-fps)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	var t := 0.0
	while g.modo != "crescita" and t < 30:
		await create_timer(0.2).timeout
		t += 0.2
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/sei.png")
	print("plance ", g.partita.lettere, " modo ", g.modo)
	quit()
