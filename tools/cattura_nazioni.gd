extends SceneTree
## Gli Esploratori di ogni nazione, fermi (riposo) e in cammino. Uso: -- /tmp/file.png
func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var radice := Node3D.new()
	root.add_child(radice)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.82, 0.76, 0.6)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.78, 0.72)
	e.ambient_light_energy = 0.55
	env.environment = e
	radice.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-45, 25, 0)
	sole.light_energy = 1.0
	radice.add_child(sole)
	var naz := ["", "prussia", "inghilterra", "svezia", "francia", "scozia", "asburgo", "miniere", "russia"]
	var x := 0.0
	for i in naz.size():
		for camm in ([false] if OS.get_cmdline_user_args().size() > 1 else [false, true]):
			Pezzi3D.nazione = naz[i]
			var n: Node3D = Pezzi3D.crea("esploratore")
			radice.add_child(n)
			n.rotation.y = 0.0
			n.position = Vector3(x, 0, 0)
			Pezzi3D.anima(n, "camminata" if camm else "riposo")
			x += 0.32
		x += 0.12
	var cam := Camera3D.new()
	radice.add_child(cam)
	cam.position = Vector3(x / 2.0 - 0.2, 0.3, 4.2 if OS.get_cmdline_user_args().size() < 2 else 2.6)
	cam.look_at(Vector3(x / 2.0 - 0.2, 0.2, 0))
	cam.fov = 38
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
