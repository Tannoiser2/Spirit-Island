extends SceneTree
## Scenari di Feather & Flame visti sul tavolo (partita di sole IA): Grande Fiume, Furto, Invocazione.
## Uso: ... -s tools/cattura_scenari_ff.gd -- <cartella> <scenario> <secondi>
var g

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var uscita: String = args[0] if args.size() > 0 else "/tmp/cat_scen"
	var scen: String = args[1] if args.size() > 1 else "fiume"
	var attesa: float = float(args[2]) if args.size() > 2 else 40.0
	DirAccess.make_dir_recursive_absolute(uscita)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.8).timeout
	g.sel_ff.button_pressed = true
	g.sel_scen.selected = g.NOMI_SCENARI.keys().find(scen)
	g._posti[0]["tipo"].selected = 1
	g._posti[1]["tipo"].selected = 1
	for i in range(2, g._posti.size()):
		g._posti[i]["tipo"].selected = 4
	seed(5)
	# senza GPU: si disegna solo per lo scatto (richiede --fixed-fps; togliere se arrivano particelle GPU)
	RenderingServer.render_loop_enabled = false
	g._avvia_partita()
	await create_timer(attesa).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [uscita, scen])
	print("scatto ", scen, " turno ", g.partita.s().turno)
	quit()
