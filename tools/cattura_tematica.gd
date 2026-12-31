extends SceneTree
## Mappa tematica: vista del tavolo all'inizio (3D e 2D). Uso: -- /tmp/prefisso numero_spiriti
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[1]) if args.size() > 1 else 4
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g._esp_attive.append_array(["bc", "je", "ni"]); g._espansioni_cambiate()
	g._tematica = true
	for i in range(1, n):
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
	await _foto(args[0] + "_3d.png")
	await g._cambia_vista()
	await create_timer(0.5).timeout
	await _foto(args[0] + "_2d.png")
	print("plance ", g.partita.lettere, " modo ", g.modo)
	quit()


func _foto(f: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(f)
	RenderingServer.render_loop_enabled = false
