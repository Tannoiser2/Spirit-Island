extends SceneTree
## Ogni Evento di Jagged Earth risolto in una partita con sole IA, poi due turni per i suoi effetti.
func _initialize() -> void:
	Dati.carica()
	var n := 0
	for id in EventiJE.EVENTI.keys():
		var spiriti := ["river_surges_in_sunlight", "starlight_seeks_its_form"]
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], 900 + n, {"espansioni": ["je", "bc"]})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var st := p.s()
		for t in 2:
			await p.turno()
		if n % 2 == 1:
			st.isola_flagellata = true
		# l'Evento in cima al mazzo, poi due turni
		st.mazzo_eventi.erase(id)
		st.mazzo_eventi.push_front(id)
		for t in 2:
			if p.terminata:
				break
			await p.turno()
			p._controlla_fine()
		print("evento %s ok, esito %s/%s turno %d" % [id, st.vittoria, st.sconfitta, st.turno])
		n += 1
	quit()
