extends SceneTree
func _initialize() -> void:
	Dati.carica()
	var sid := "rising_heat_of_stone_and_sand"
	var q := Partita.new()
	q.prepara([sid], ["A"], 600, {"espansioni": ["je", "bc", "hz"]})
	q.decisori[sid] = Ia.new(2)
	Ia.DEBUG_CRESCITA = true
	var st := q.s()
	for l in 6:
		await q.turno()
		var sp: Dictionary = st.spiriti[sid]
		print("t", st.turno, " pres ", st.terre_con_presenza(sid), " E ", sp["rivelate_energia"], " G ", sp["rivelate_giocate"], " en ", sp["energia"], " mano ", sp["mano"].size(), " ", st.sconfitta)
		if q.terminata: break
	quit()
