extends SceneTree
## Verifica che tutti gli script compilino.
func _initialize() -> void:
	var ok := true
	for dir in ["res://scripts/core", "res://scripts/vista", "res://scripts/ui", "res://scripts/ia"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s = load(dir + "/" + f)
				if s == null or not s.can_instantiate():
					print("ERRORE ", f)
					ok = false
	print("verifica ", "OK" if ok else "FALLITA")
	quit()
