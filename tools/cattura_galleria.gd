extends SceneTree
## Galleria degli Spiriti con tutte le espansioni (tutti e una scheda). Uso: -- /tmp/prefisso
func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	g._esp_attive = ["bc", "ff", "je", "hz", "ni"]
	g._espansioni_cambiate()
	g._imposta_tipo(1, 2)
	g._apri_galleria(0)
	await _foto(out + "_tutti.png")
	g._apri_galleria(0, "je")
	await _foto(out + "_je.png")
	quit()


func _foto(f: String) -> void:
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(f)
