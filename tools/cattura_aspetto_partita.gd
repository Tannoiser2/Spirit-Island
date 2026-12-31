extends SceneTree
## Partita con un Aspetto: pannello dello Spirito e plancia grande con la carta dell'Aspetto.
func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var out: String = OS.get_cmdline_user_args()[0]
	g._esp_attive = ["je", "ni"]
	g._espansioni_cambiate()
	g._posti[0]["aspetto"] = "haven"
	g._avvia_partita()
	await create_timer(6.0).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "_gioco.png")
	g._apri_plancia()
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "_plancia.png")
	quit()
