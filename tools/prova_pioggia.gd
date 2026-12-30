extends SceneTree
## Serpente che Dorme Sotto l'Isola: carte uniche, tracce con la Terra condivisa, limite di Presenze, partite con sole IA.
func _initialize() -> void:
	Dati.carica()
	var sid := "downpour_drenches_the_world"
	for c in ["dark_skies_loose_a_stinging_rain", "foundations_sink_into_mud", "gift_of_abundance", "unbearable_deluge"]:
		var p := Partita.new()
		p.prepara([sid, "thunderspeaker"], ["A", "B"], 7, {"espansioni": ["ff"]})
		var pot: Dictionary = Dati.poteri[c]
		var b: Array = p.bersagli_validi(sid, pot)
		if not b.is_empty():
			var ef := p.crea_effetti(sid, pot, b[0])
			ef.esegui_carta(pot)
		print("carta %s bersagli %s" % [c, str(b)])
	for i in 6:
		var spl := [sid] if i % 2 == 0 else [sid, "river_surges_in_sunlight"]
		var q := Partita.new()
		q.prepara(spl, ["A", "B"].slice(0, spl.size()), 600 + i, {"espansioni": ["ff", "bc"]})
		for x in spl:
			q.decisori[x] = Ia.new(2)
		var st := q.s()
		var l := 0
		while not q.terminata and l < 30:
			await q.turno()
			q._controlla_fine()
			l += 1
		print("partita %d spiriti %d esito %s/%s turni %d presenze %d tracce e%d g%d energia/turno %d" % [i, spl.size(), st.vittoria, st.sconfitta, st.turno, st.presenze_sull_isola(sid), st.spiriti[sid]["rivelate_energia"], st.spiriti[sid]["rivelate_giocate"], st.energia_per_turno(sid)])
	quit()

