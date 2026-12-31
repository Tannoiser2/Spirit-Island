extends SceneTree
## Replay a schermo intero: partita con sola IA, poi «Rivedi la partita»; scatto durante il replay.
## Uso: -- /tmp/file.png
var g
var finita := false
func _initialize() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.3).timeout
	# senza GPU: si disegna solo per lo scatto (richiede --fixed-fps)
	RenderingServer.render_loop_enabled = false
	seed(5)
	g._imposta_tipo(0, 1)
	g._avvia_partita()
	g.tavolo.velocita = 40.0
	g.partita.finita.connect(func(_a, _b): finita = true)
	var t0 := Time.get_ticks_msec()
	while not finita and Time.get_ticks_msec() - t0 < 600000:
		await create_timer(0.5).timeout
	await g.attendi_animazioni()
	await create_timer(1.0).timeout
	var finte := Control.new()
	g.radice.add_child(finte)
	g._replay(finte, "sconfitta", "flagello")
	await create_timer(3.0).timeout
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
