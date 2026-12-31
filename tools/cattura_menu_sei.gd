extends SceneTree
## Menu con Jagged Earth: 6 posti in una riga (controllo a varie risoluzioni).
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	g.sel_je.button_pressed = true
	g.sel_bc.button_pressed = true
	g.sel_ff.button_pressed = true
	g.sel_hz.button_pressed = true
	g._posti[3]["sid"] = "rising_heat_of_stone_and_sand"
	g._posti[3]["tipo"].selected = 1
	g._posto_cambiato(3)
	g._posti[4]["tipo"].selected = 1
	g._posto_cambiato(4)
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/menu_sei.png")
	g.sel_je.button_pressed = false
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png((args[0] if args.size() > 0 else "/tmp/menu_sei.png").replace(".png", "_4.png"))
	quit()
