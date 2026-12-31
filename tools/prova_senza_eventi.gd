extends SceneTree
## Senza Eventi: si Comandano le Bestie una volta in fase II e una in fase III.
func _initialize() -> void:
	Dati.carica()
	for i in 3:
		var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"]
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], 1100 + i, {"espansioni": ["je", "bc"], "eventi": false})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var st := p.s()
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		print("partita %d: eventi rimasti %d, comandi non usati %s, esito %s/%s turni %d" % [i, st.mazzo_eventi.size(), str(st.comando_bestie), st.vittoria, st.sconfitta, st.turno])
	quit()
