extends SceneTree
## Menu con Jagged Earth: 6 posti in una riga (controllo a varie risoluzioni).
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	g._esp_attive.append("je"); g._espansioni_cambiate()
	g._esp_attive.append("bc"); g._espansioni_cambiate()
	g._esp_attive.append("ff"); g._espansioni_cambiate()
	g._esp_attive.append("hz"); g._espansioni_cambiate()
	g._posti[3]["sid"] = "rising_heat_of_stone_and_sand"
	g._imposta_tipo(3, 1)
	g._posto_cambiato(3)
	g._imposta_tipo(4, 1)
	g._posto_cambiato(4)
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/menu_sei.png")
	g._esp_attive.erase("je"); g._espansioni_cambiate()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png((args[0] if args.size() > 0 else "/tmp/menu_sei.png").replace(".png", "_4.png"))
	quit()
