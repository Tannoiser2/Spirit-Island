extends SceneTree
## Scorre tutte le pagine del regolamento: stampa la dimensione del testo scelta e segnala
## le pagine che non stanno nemmeno al minimo. Salva le pagine indicate e l'indice.
## Uso: ... -s tools/cattura_regolamento.gd -- /tmp/prefisso [pag,pag,...]
func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var args: Array = OS.get_cmdline_user_args()
	var out: String = args[0]
	var foto: Array = []
	if args.size() > 1:
		for x in String(args[1]).split(","):
			foto.append(int(x))
	g._apri_regolamento()
	await create_timer(0.3).timeout
	var r = g.radice.get_child(g.radice.get_child_count() - 1)
	var minimo := 99
	for i in r.pagine.size():
		r.vai(i)
		for k in 22:
			await process_frame
		var t: RichTextLabel = r._testo
		var dim: int = t.get_theme_font_size("normal_font_size")
		var ok: bool = t.get_content_height() <= t.size.y
		minimo = mini(minimo, dim)
		if dim <= 16 or not ok:
			print("PAG %d dim %d %s %s" % [i, dim, "OK" if ok else "NON STA", r.pagine[i]["titolo"]])
		if i in foto:
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png(out + "_%d.png" % i)
	print("minimo ", minimo)
	r._mostra_indice()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "_indice.png")
	quit()
