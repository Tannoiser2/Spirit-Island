extends SceneTree
## Nuovo menu: pagina dei giocatori, pagina di espansioni e sfida, finestra degli Aspetti.
## Uso: ... -s tools/cattura_menu_nuovo.gd -- /tmp/prefisso [tutte]
func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var args: Array = OS.get_cmdline_user_args()
	var out: String = args[0]
	if args.size() > 1:
		g._esp_attive = ["bc", "ff", "je", "hz", "ni"]
		g._avv = "svezia"
		g._liv = 3
		g._scen = "blitz"
		g._tematica = true
		g._espansioni_cambiate()
		g._imposta_tipo(1, 2)
		g._imposta_tipo(2, 3)
		g._posti[0]["aspetto"] = "haven"
		g._aggiorna_posto(0)
	await _foto(out + "_p1.png")
	g._mostra_pagina_menu(1)
	await _foto(out + "_p2.png")
	g._mostra_pagina_menu(0)
	g._apri_aspetti(3 if args.size() > 1 else 0)
	await _foto(out + "_asp.png")
	quit()


func _foto(f: String) -> void:
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(f)
