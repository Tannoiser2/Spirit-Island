extends SceneTree
## Partite con sole IA con Branch & Claw: i due Spiriti nuovi e gli 8 del base, motore che regge.
func _initialize() -> void:
	Dati.carica()
	var coppie := [["keeper_of_the_forbidden_wilds", "sharp_fangs_behind_the_leaves"], ["sharp_fangs_behind_the_leaves", "river_surges_in_sunlight"], ["keeper_of_the_forbidden_wilds", "thunderspeaker"]]
	var i := 0
	for spiriti in coppie:
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], 700 + i, {"espansioni": ["bc"]})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(2)
		var limite := 0
		while not p.terminata and limite < 30:
			await p.turno()
			p._controlla_fine()
			limite += 1
		var st := p.s()
		var seg := {}
		var non_auto := {}
		for ev in p.m.registro:
			if ev["tipo"] == "AGGIUNGI" and ev["dati"]["tipo"] in Stato.SEGNALINI:
				seg[ev["dati"]["tipo"]] = seg.get(ev["dati"]["tipo"], 0) + 1
			if ev["dati"].get("testo", "") == "effetto_non_automatizzato":
				non_auto[ev["dati"]["parte"]] = true
			if ev["dati"].get("testo", "") == "carta_giocata":
				pass
		print("%s esito %s/%s turni %d segnalini %s non auto %s" % [str(spiriti), st.vittoria, st.sconfitta, st.turno, str(seg), str(non_auto.keys())])
		i += 1
	quit()
