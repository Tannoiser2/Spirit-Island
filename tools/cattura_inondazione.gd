extends SceneTree
## Controllo visivo dell'inondazione (Piena improvvisa) su A2.
func _initialize() -> void:
	var uscita := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(uscita)
	var scena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scena)
	await create_timer(0.8).timeout
	scena.camera.inquadra(Vector3(-2.6, 0, 0.6), 6.0)
	scena.camera.beccheggio = deg_to_rad(48)
	scena.camera._aggiorna()
	scena._prova_piena()
	for i in 5:
		await create_timer(0.42).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/piena_%d.png" % [uscita, i])
	quit()
