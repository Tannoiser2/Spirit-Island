extends SceneTree
## Scelta a tre opzioni di un Evento di Jagged Earth (I Dahan Commerciano), per controllare l'impaginazione.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append("je"); g._espansioni_cambiate()
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	var t := 0.0
	while g.modo != "crescita" and t < 30:
		await create_timer(0.2).timeout
		t += 0.2
	var ev: Dictionary = EventiJE.EVENTI["dahan_trade_with_the_invaders"]
	var testi: Array = ev["opzioni"].map(func(o): return o["testo"])
	g.chiedi_tra_testi(g.spirito_vista, ev["titolo"], testi)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/ev3.png")
	quit()
