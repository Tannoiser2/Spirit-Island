extends SceneTree
## Partita con sola IA a velocità alta, poi replay continuo completo.
var g
var finita := false
func _initialize() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.3).timeout
	seed(5)
	g._posti[0]["tipo"].selected = 1
	g._avvia_partita()
	g.tavolo.velocita = 40.0
	g.partita.finita.connect(func(_a, _b): finita = true)
	var t0 := Time.get_ticks_msec()
	while not finita and Time.get_ticks_msec() - t0 < 600000:
		await create_timer(0.5).timeout
	await g.attendi_animazioni()
	print("partita finita: turni ", g.partita.s().turno, " eventi ", g.tavolo.registro.size(), " preparazione ", g.tavolo.fine_preparazione)
	var pezzi_fine: int = g.tavolo.nodi.size()
	var t1 := Time.get_ticks_msec()
	await g.tavolo.avvia_replay(40.0)
	await create_timer(1.0).timeout
	print("replay finito in ", (Time.get_ticks_msec() - t1) / 1000.0, " s; pezzi a fine partita ", pezzi_fine, " dopo replay ", g.tavolo.nodi.size())
	quit()
