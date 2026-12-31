extends SceneTree
func _initialize() -> void:
	Dati.carica()
	var q := Partita.new()
	var sid := "starlight_seeks_its_form"
	q.prepara([sid], ["A"], 600, {"espansioni": ["je", "bc"]})
	q.decisori[sid] = Ia.new(2)
	var st := q.s()
	var l := 0
	while not q.terminata and l < 30:
		await q.turno()
		q._controlla_fine()
		var sp: Dictionary = st.spiriti[sid]
		print("t", st.turno, " pres ", st.presenze_sull_isola(sid), " E ", sp["rivelate_energia"], " G ", sp["rivelate_giocate"], " c ", sp["rivelate_c"], " sbl ", sp["sbloccate"].size(), " fissi ", sp.get("elementi_fissi", {}), " en ", sp["energia"], " mano ", sp["mano"].size(), " ept ", st.energia_per_turno(sid), " gpt ", st.giocate_per_turno(sid))
		l += 1
	quit()
