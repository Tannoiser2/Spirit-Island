extends SceneTree
## Ogni Potere Maggiore di Nature Incarnate eseguito direttamente su un bersaglio valido, con e senza soglie.
func _initialize() -> void:
	Dati.carica()
	var n := 0
	for c in Dati.poteri.values():
		if c.get("espansione", "") != "ni" or c["tipo"] != "maggiore":
			continue
		for soglie in [false, true]:
			var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"]
			var p := Partita.new()
			p.prepara(spiriti, ["A", "B"], 1200 + n, {"espansioni": ["ni", "bc", "je"]})
			for sid in spiriti:
				p.decisori[sid] = Ia.new(1)
			var st := p.s()
			for t in 2:
				await p.turno()
			var sid: String = spiriti[0]
			# Presenze dappertutto, perché ogni origine (Palude, Montagna, Luogo Sacro) abbia una terra
			for k in st.terre_di_gioco():
				if not st.e_oceano(k):
					p.m.aggiungi("presenza", k, "", sid)
					p.m.aggiungi("presenza", k, "", sid)
			p.m.aggiungi("flagello", st.terre_di_gioco()[4])
			p.m.aggiungi("dahan", st.terre_di_gioco()[2])
			p.m.aggiungi("dahan", st.terre_di_gioco()[2])
			if soglie:
				for e in Stato.ELEMENTI:
					st.spiriti[sid]["elementi_extra"][e] = 5
			var cand: Array = p.bersagli_validi(sid, c)
			if cand.is_empty():
				print("maggiore %s: nessun bersaglio" % c["id"])
				continue
			var prima := JSON.stringify(st.pezzi.size())
			var ef := p.crea_effetti(sid, c, cand[0])
			ef.esegui_carta(c)
			await p.turno()
			print("maggiore %s soglie=%s bersaglio %s pezzi %s -> %d, non automatizzati %s, sentieri %s pietra %s esito %s/%s" % [c["id"], soglie, cand[0], prima, st.pezzi.size(), str(ef.non_automatizzati), str(st.sentieri), str(st.bestie_pietra), st.vittoria, st.sconfitta])
			n += 1
	quit()
