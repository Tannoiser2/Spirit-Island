extends SceneTree
## Pagina del regolamento sugli Aspetti e plancia grande con la carta dell'Aspetto.
func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var out: String = OS.get_cmdline_user_args()[0]
	g._apri_regolamento()
	await create_timer(0.3).timeout
	var r = g.radice.get_child(g.radice.get_child_count() - 1)
	r.vai(20)
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "_reg.png")
	quit()
