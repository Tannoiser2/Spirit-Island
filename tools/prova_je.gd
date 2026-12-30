extends SceneTree
## Jagged Earth: ogni Potere e ogni carta Paura si risolve; partite con sole IA con l'espansione attiva.
func _initialize() -> void:
	Dati.carica()
	var errori := 0
	for id in Dati.poteri:
		var pot: Dictionary = Dati.poteri[id]
		if pot.get("espansione", "") != "je":
			continue
		var p := Partita.new()
		p.prepara(["river_surges_in_sunlight", "thunderspeaker"], ["A", "B"], 11, {"espansioni": ["je", "bc"]})
		var st := p.s()
		# un po' di tutto sull'isola
		for k in ["A1", "A2", "A5", "B3"]:
			p.m.aggiungi("bestia", k); p.m.aggiungi("flagello", k); p.m.aggiungi("dahan", k); p.m.aggiungi("villaggio", k)
		st.spiriti["river_surges_in_sunlight"]["energia"] = 9
		st.spiriti["river_surges_in_sunlight"]["presenza_distrutta"] = 1
		for e in Stato.ELEMENTI:
			st.spiriti["river_surges_in_sunlight"]["elementi_extra"][e] = 4
		var b: Array = p.bersagli_validi("river_surges_in_sunlight", pot)
		if b.is_empty():
			print("SENZA BERSAGLI ", id)
			continue
		var ef := p.crea_effetti("river_surges_in_sunlight", pot, b[0])
		ef.esegui_carta(pot)
		if not ef.non_automatizzati.is_empty():
			print("NON AUTOMATIZZATO ", id, ef.non_automatizzati)
			errori += 1
	for c in Dati.paura:
		if c.get("espansione", "") != "je":
			continue
		for lv in [1, 2, 3]:
			var p := Partita.new()
			p.prepara(["river_surges_in_sunlight", "thunderspeaker"], ["A", "B"], 12, {"espansioni": ["je", "bc"]})
			p.m.aggiungi("terre_aride", "A5")
			p.m.aggiungi("dahan", "A2")
			await p.risolvi_paura(c["id"], lv)
	print("poteri e paura provati, errori ", errori)
	for i in 4:
		var spl := ["river_surges_in_sunlight", "thunderspeaker"].slice(0, 1 + i % 2)
		var q := Partita.new()
		q.prepara(spl, ["A", "B"].slice(0, spl.size()), 800 + i, {"espansioni": ["je", "bc"]})
		for x in spl:
			q.decisori[x] = Ia.new(2)
		var s2 := q.s()
		var l := 0
		while not q.terminata and l < 30:
			await q.turno()
			q._controlla_fine()
			l += 1
		print("partita %d esito %s/%s turni %d carta flagello %s" % [i, s2.vittoria, s2.sconfitta, s2.turno, s2.carta_flagello])
	quit()
