extends SceneTree
## Il Destino si Compie: la scelta del Destino per il giocatore umano.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append("ni"); g._espansioni_cambiate()
	g._scen = "destino"
	g._imposta_tipo(1, 1)
	g._posto_cambiato(1)
	seed(5)
	# senza GPU: si disegna solo per lo scatto (richiede --fixed-fps)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	await create_timer(12.0).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(args[0])
	quit()
