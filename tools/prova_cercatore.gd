extends SceneTree
## Cercatore di Sentieri Nascosti: traccia a rete, carte uniche, Aprire le Vie, Responsabilità, partite con sole IA.
func _initialize() -> void:
	Dati.carica()
	var sid := "finder_of_paths_unseen"
	var p := Partita.new()
	p.prepara([sid, "thunderspeaker"], ["A", "B"], 7, {"espansioni": ["ff"]})
	var st := p.s()
	print("rivelati %s scopribili %s energia %d giocate %d elementi %s" % [str(st.nodi_rivelati(sid)), str(st.nodi_scopribili(sid)), st.energia_per_turno(sid), st.giocate_per_turno(sid), str(st.elementi_tracce(sid))])
	for c in Dati.spiriti[sid].get("carte_uniche", []):
		var q := Partita.new()
		q.prepara([sid, "thunderspeaker"], ["A", "B"], 7, {"espansioni": ["ff"]})
		var pot: Dictionary = Dati.poteri[c]
		var b: Array = q.bersagli_validi(sid, pot)
		if not b.is_empty():
			var ef := q.crea_effetti(sid, pot, b[0])
			ef.esegui_carta(pot)
		print("carta %s bersagli %d" % [c, b.size()])
	for i in 6:
		var spl := [sid] if i % 2 == 0 else [sid, "river_surges_in_sunlight"]
		var q := Partita.new()
		q.prepara(spl, ["A", "B"].slice(0, spl.size()), 700 + i, {"espansioni": ["ff", "bc"]})
		for x in spl:
			q.decisori[x] = Ia.new(2)
		var s2 := q.s()
		var l := 0
		while not q.terminata and l < 30:
			await q.turno()
			q._controlla_fine()
			l += 1
		print("partita %d esito %s/%s turni %d nodi %s e%d g%d vie %s" % [i, s2.vittoria, s2.sconfitta, s2.turno, str(s2.nodi_rivelati(sid)), s2.energia_per_turno(sid), s2.giocate_per_turno(sid), str(s2.vie_aperte)])
	quit()
