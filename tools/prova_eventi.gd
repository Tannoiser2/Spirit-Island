extends SceneTree
## Prova di tutte le carte Evento di Branch & Claw, in ogni loro parte, su una partita a metà.
func _initialize() -> void:
	Dati.carica()
	var sp := ["keeper_of_the_forbidden_wilds", "river_surges_in_sunlight"]
	var ok := 0
	var errori := 0
	for id in Eventi.EVENTI:
		for parte in ["a", "b"]:
			var p := Partita.new()
			seed(77)
			p.prepara(sp, ["A", "B"], 77, {"espansioni": ["bc"]})
			for s2 in sp:
				p.decisori[s2] = Ia.new(1)
			for t in 3:
				await p.turno()
				p._controlla_fine()
			if p.terminata:
				continue
			var st := p.s()
			var prima := st.pezzi.size()
			var ev: Dictionary = Eventi.EVENTI[id]
			# forza la parte da provare
			match ev["tipo"]:
				"fasi":
					pass
				"salute":
					st.isola_flagellata = parte == "b"
			await Eventi._principale(p, id, parte)
			if ev["seg"] != "":
				Eventi._segnalini(p, ev["seg"])
			if ev["dah"] != "":
				await Eventi._dahan(p, ev["dah"])
			await p.turno()
			ok += 1
			print("ok ", id, " ", parte, " pezzi ", prima, " -> ", st.pezzi.size())
	print("EVENTI provati ", ok)
	quit()
