extends SceneTree
## Menu con tutte le espansioni (Nature Incarnate compresa) e l'Asburgo minerario; poi la pagina del regolamento.
func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	for b in [g.sel_bc, g.sel_ff, g.sel_je, g.sel_hz, g.sel_ni]:
		b.button_pressed = true
	g.sel_avv.select(g.NOMI_AVVERSARI.keys().find("miniere"))
	g._aggiorna_sfida()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_viewport().get_texture().get_image().save_png(out + "_menu.png")
	if g.has_method("_apri_regolamento"):
		g._apri_regolamento()
		await create_timer(0.3).timeout
		var r = g.radice.get_child(g.radice.get_child_count() - 1)
		r.vai(19)
		await create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out + "_reg.png")
	quit()
