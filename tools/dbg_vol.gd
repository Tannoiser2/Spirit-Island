extends SceneTree
func _initialize() -> void:
	Dati.carica()
	var sid := "volcano_looming_high"
	var q := Partita.new()
	q.prepara([sid], ["A"], 602, {"espansioni": ["je", "bc"]})
	q.decisori[sid] = Ia.new(2)
	var st := q.s()
	var l := 0
	while not q.terminata and l < 30:
		var r0: int = q.m.registro.size()
		await q.turno()
		for e in q.m.registro.slice(r0):
			var d: Dictionary = e.get("dati", e)
			if str(d.get("tipo", "")) == "presenza" and str(e.get("tipo", "")) in ["DISTRUGGI", "3", "4"]:
				print("turno ", st.turno, " presenza distrutta ", d)
		print("fine turno ", st.turno, " presenze ", st.presenze_sull_isola(sid), " ", st.terre_con_presenza(sid), " energia ", st.spiriti[sid]["energia"], " tracce ", st.spiriti[sid]["rivelate_energia"], "/", st.spiriti[sid]["rivelate_giocate"])
		q._controlla_fine()
		l += 1
	print(st.sconfitta)
	quit()
