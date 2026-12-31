extends SceneTree
## Partita contro un Avversario: primo piano su un Esploratore della sua nazione. Uso: -- /tmp/file.png avversario
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._avv = args[1]
	g._liv = 1
	seed(4)
	# senza GPU: si disegna solo per lo scatto (richiede --fixed-fps)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	var t := 0.0
	while g.modo != "crescita" and t < 30:
		await create_timer(0.2).timeout
		t += 0.2
	var st: Stato = g.partita.s()
	for p in st.pezzi.values():
		if p["tipo"] == "esploratore":
			var pos: Vector3 = g.tavolo._posizione(p["id"])
			g.camera.beccheggio = deg_to_rad(35.0)
			g.camera.inquadra(pos + Vector3(0, 0.1, 0), 1.6)
			break
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(args[0])
	quit()
