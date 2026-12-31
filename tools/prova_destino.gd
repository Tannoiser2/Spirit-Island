extends SceneTree
## Il Destino si Compie: scelta dei Poteri (1, 2 e 4 Spiriti) e guadagno dal Destino.
func _initialize() -> void:
	Dati.carica()
	var tutti := ["river_surges_in_sunlight", "lightning_s_swift_strike", "vital_strength_of_the_earth", "shadows_flicker_like_flame"]
	for n in [1, 2, 4]:
		var p := Partita.new()
		p.prepara(tutti.slice(0, n), ["A", "B", "C", "D"].slice(0, n), 300 + n, {"scenario": "destino", "espansioni": ["bc", "je", "ni"]})
		for sid in tutti.slice(0, n):
			p.decisori[sid] = Ia.new(2)
		var st := p.s()
		var l := 0
		while not p.terminata and l < 12:
			await p.turno()
			if l == 0:
				for sid in st.ordine_spiriti:
					var d: Array = st.spiriti[sid]["destino"]
					var mag := d.filter(func(c): return Dati.poteri[c]["tipo"] == "maggiore").size()
					print("%d spiriti, %s: destino %d carte (%d Maggiori) dopo il turno 1, mano %d" % [n, sid, d.size(), mag, st.spiriti[sid]["mano"].size()])
			p._controlla_fine()
			l += 1
		for sid in st.ordine_spiriti:
			print("  fine: %s destino rimasto %d" % [sid, st.spiriti[sid]["destino"].size()])
		print("  esito %s/%s turni %d" % [st.vittoria, st.sconfitta, st.turno])
	quit()
