extends SceneTree
## Mappa tematica: partite da 1 a 6 Spiriti con le plance tematiche, pezzi stampati, confini, esito.
func _initialize() -> void:
	Dati.carica()
	var tutti := ["river_surges_in_sunlight", "lightning_s_swift_strike", "vital_strength_of_the_earth", "shadows_flicker_like_flame", "thunderspeaker", "ocean_s_hungry_grasp"]
	for n in range(1, 7):
		var spiriti := tutti.slice(0, n)
		var isole: Array = Disposizione.TEMATICHE[n]
		var p := Partita.new()
		p.prepara(spiriti, isole, 2000 + n, {"espansioni": ["bc", "je", "ni"]})
		var st := p.s()
		var tra := 0
		for k in st.terre_di_gioco():
			for a in st.terre[k]["adiacenti"]:
				if not st.terre.has(a):
					print("  ERRORE: %s confina con %s che non c'è" % [k, a])
				elif st.terre[a]["isola"] != st.terre[k]["isola"]:
					tra += 1
		var conta := {}
		for pz in st.pezzi.values():
			conta[pz["tipo"]] = conta.get(pz["tipo"], 0) + 1
		print("%d plance %s: confini fra plance %d, pezzi %s" % [n, isole, tra / 2, conta])
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		print("  esito %s/%s turni %d" % [st.vittoria, st.sconfitta, st.turno])
	quit()
