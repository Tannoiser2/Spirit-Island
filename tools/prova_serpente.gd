extends SceneTree
## Serpente che Dorme Sotto l'Isola: carte uniche, tracce con la Terra condivisa, limite di Presenze, partite con sole IA.
func _initialize() -> void:
	Dati.carica()
	var sid := "serpent_slumbering_beneath_the_island"
	for c in ["absorb_essence", "elemental_aegis", "gift_of_flowing_power", "gift_of_the_primordial_deeps"]:
		var p := Partita.new()
		p.prepara([sid, "thunderspeaker"], ["A", "B"], 7, {"espansioni": ["ff"]})
		var pot: Dictionary = Dati.poteri[c]
		var b: Array = p.bersagli_validi(sid, pot)
		if not b.is_empty():
			var ef := p.crea_effetti(sid, pot, b[0])
			ef.esegui_carta(pot)
		print("carta %s bersagli %s  assorbite %d limite %d" % [c, str(b), int(p.s().spiriti[sid].get("assorbite", 0)), p.s().limite_presenze(sid)])
	# tracce: la Terra si scopre solo dopo l'Acqua delle giocate
	var p := Partita.new()
	p.prepara([sid], ["A"], 8, {"espansioni": ["ff"]})
	var sp: Dictionary = p.s().spiriti[sid]
	sp["rivelate_energia"] = 3
	print("origini con giocate 0: ", Effetti.origini_presenza(p.s(), sid))
	sp["rivelate_giocate"] = 3
	print("origini con giocate 3: ", Effetti.origini_presenza(p.s(), sid))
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
		print("partita %d spiriti %d esito %s/%s turni %d presenze %d/%d assorbite %d tracce e%d g%d" % [i, spl.size(), st.vittoria, st.sconfitta, st.turno, st.presenze_sull_isola(sid), st.limite_presenze(sid), int(st.spiriti[sid].get("assorbite", 0)), st.spiriti[sid]["rivelate_energia"], st.spiriti[sid]["rivelate_giocate"]])
	quit()
