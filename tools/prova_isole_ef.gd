extends SceneTree
## Partite con sole IA sulle plance E e F di Jagged Earth.
func _initialize() -> void:
	Dati.carica()
	for isole in [["E"], ["F"], ["E", "F"]]:
		var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"].slice(0, isole.size())
		var p := Partita.new()
		p.prepara(spiriti, isole, 990, {"espansioni": ["je", "bc"]})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var st := p.s()
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		print("%s esito %s/%s turni %d" % [str(isole), st.vittoria, st.sconfitta, st.turno])
	quit()
