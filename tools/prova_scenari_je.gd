extends SceneTree
## Scenari di Jagged Earth (Una Varietà di Spiriti, Terreni Diversi) con sole IA.
func _initialize() -> void:
	Dati.carica()
	for sc in ["diversita", "terreni"]:
		for i in 3:
			var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"]
			var p := Partita.new()
			p.prepara(spiriti, ["A", "B"], 950 + i, {"scenario": sc, "espansioni": ["je", "bc"]})
			for sid in spiriti:
				p.decisori[sid] = Ia.new(1)
			var st := p.s()
			var l := 0
			while not p.terminata and l < 30:
				await p.turno()
				p._controlla_fine()
				l += 1
			print("%s %d esito %s/%s turni %d" % [sc, i, st.vittoria, st.sconfitta, st.turno])
	quit()
