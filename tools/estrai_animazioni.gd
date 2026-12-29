extends SceneTree
## Estrae le animazioni dai GLB di Meshy (camminata, attacco, morte) in risorse leggere.
func _initialize() -> void:
	for k in ["esploratore", "dahan"]:
		for n in ["camminata", "attacco", "morte", "riposo"]:
			var sc: PackedScene = load("res://assets/modelli/%s_%s.glb" % [k, n])
			var nodo := sc.instantiate()
			var ap: AnimationPlayer = nodo.find_children("*", "AnimationPlayer", true, false)[0]
			var nomi := ap.get_animation_list()
			var anim: Animation = ap.get_animation(nomi[0]).duplicate(true)
			ResourceSaver.save(anim, "res://assets/modelli/anim/%s_%s.res" % [k, n])
			print(k, " ", n, " -> ", nomi, " durata ", anim.length, " tracce ", anim.get_track_count(), " es. ", anim.track_get_path(0))
		var rig: Node = (load("res://assets/modelli/%s_rig.glb" % k) as PackedScene).instantiate()
		var aps := rig.find_children("*", "AnimationPlayer", true, false)
		var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
		print(k, " rig: player ", aps.size(), " scheletro ", rig.get_path_to(sk), " ossa ", sk.get_bone_count())
	quit()
