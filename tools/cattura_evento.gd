extends SceneTree
## Controllo visivo del riquadro degli Eventi di Branch & Claw.
func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.5).timeout
	g._posti[0]["tipo"].selected = 2
	g._avvia_partita()
	await create_timer(0.5).timeout
	g.partita.decisori.clear()
	g.partita.terminata = true
	var ev: Dictionary = Eventi.EVENTI["evento_08"]
	g._mostra_evento(ev["titolo"], ev["b"])
	g._mostra_evento("Evento dei segnalini", Eventi.SEGNALINI[ev["seg"]])
	g._mostra_evento("Evento dei Dahan", Eventi.DAHAN[ev["dah"]])
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/evento.png")
	print("catturato")
	quit()
