extends SceneTree
func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	g.sel_je.button_pressed = true
	g.sel_avv.select(g.NOMI_AVVERSARI.keys().find("asburgo"))
	g.sel_scen.select(g.NOMI_SCENARI.keys().find("terreni"))
	g._aggiorna_sfida()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("/tmp/menu_je2.png")
	quit()
